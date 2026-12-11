import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';

/// Where a [NetworkChange] is.
enum NetworkChangePhase {
  /// Sending the new setup and waiting for the amp at its new address.
  waitingNew,

  /// Found: reading the setup back from the new address.
  verifying,

  /// Not found at the new address: sending the previous setup again.
  reverting,

  /// Looking for the amp's MAC at any address ("search again").
  searching,
  done,
}

/// How a [NetworkChange] ended.
enum NetworkChangeOutcome {
  /// Found at the new address, setup read back and as requested.
  applied,

  /// Found at the new address, but the read-back failed or differs.
  appliedUnverified,

  /// Found at the new address; the amp is not open in this show, so
  /// nothing was read back (started from the discovery list).
  found,

  /// Not found at the new address; the previous setup was sent again and
  /// the amp answered with it.
  reverted,

  /// Not found, neither at the new address nor (after sending the previous
  /// setup again, when known) at the old one.
  notFound,

  /// Nothing sent: the setup was invalid or the system refused to send.
  failed,
}

/// One network setup change of one amp (U8): send the new setup by
/// broadcast with the amp's MAC (function 4), wait until the amp answers
/// discovery at its new address, move the amp in the show to that
/// address, read the setup back. When the amp is not found in time and
/// the previous setup is known, that setup is sent again the same way
/// (the app-side way back: a broadcast reaches the amp whatever address it
/// has).
///
/// **Not verified on hardware:** when the amp applies a setup (at once or
/// after a restart) and whether it keeps it. Without a DHCP server the amp
/// may end up with a link-local address. The flow treats "found at the new
/// address" as the only proof.
class NetworkChange extends ChangeNotifier {
  NetworkChange({
    required this.fleet,
    required this.host,
    required this.target,
    this.previous,
    this.opened = true,
    this.onMoved,
    this.onFinished,
    this.verifyWithin = const Duration(seconds: 8),
  }) : currentHost = host;

  final Fleet fleet;

  /// The amp's address when the change started.
  final String host;

  /// The setup to send (carries the MAC).
  final NetworkConfig target;

  /// The setup to go back to, as read from the amp before; null when it
  /// could not be read (started from the discovery list).
  final NetworkConfig? previous;

  /// The amp is open in the show: it is moved to its new address and the
  /// setup is read back.
  final bool opened;

  /// The amp answered at another address: move it in the show.
  final void Function(String from, String to)? onMoved;

  /// Called once per finished run (event log).
  final void Function(NetworkChange change)? onFinished;

  /// How long to wait for the moved amp to connect before reading back.
  final Duration verifyWithin;

  NetworkChangePhase _phase = NetworkChangePhase.waitingNew;
  NetworkChangePhase get phase => _phase;

  NetworkChangeOutcome? _outcome;
  NetworkChangeOutcome? get outcome => _outcome;

  /// Where the amp answered last (starts at [host]).
  String currentHost;

  /// The setup as read back after the change (opened amps only).
  NetworkConfig? readBack;

  /// Why it failed, when it did.
  AppProblem? problem;
  String? error;

  bool _disposed = false;
  bool get running => _phase != NetworkChangePhase.done;

  void _set(NetworkChangePhase p) {
    _phase = p;
    if (!_disposed) notifyListeners();
  }

  void _finish(NetworkChangeOutcome o) {
    _outcome = o;
    _set(NetworkChangePhase.done);
    onFinished?.call(this);
  }

  /// Runs the change once. Never throws.
  Future<void> run() async {
    final cfg = fleet.networkConfigurator();
    _set(NetworkChangePhase.waitingNew);
    NetworkConfigResult r;
    try {
      r = await cfg.apply(target, alsoProbe: [host]);
    } on ValidationException catch (e) {
      problem = e.problem;
      error = e.message;
      _finish(NetworkChangeOutcome.failed);
      return;
    }
    if (r.datagramsSent == 0) {
      problem = r.problem;
      error = r.error;
      _finish(NetworkChangeOutcome.failed);
      return;
    }
    if (r.ok) {
      await _arrived(r.found!.host);
      return;
    }
    problem = r.problem;
    error = r.error;
    final back = previous;
    if (back == null || back.mode == null) {
      _finish(NetworkChangeOutcome.notFound);
      return;
    }
    _set(NetworkChangePhase.reverting);
    NetworkConfigResult rb;
    try {
      rb = await cfg.apply(
        back,
        alsoProbe: [host, if (target.mode == NetworkMode.staticIp) target.ipText],
      );
    } on ValidationException {
      _finish(NetworkChangeOutcome.notFound);
      return;
    }
    if (rb.ok) {
      _move(rb.found!.host);
      _finish(NetworkChangeOutcome.reverted);
    } else {
      _finish(NetworkChangeOutcome.notFound);
    }
  }

  /// After [NetworkChangeOutcome.notFound]: looks for the amp's MAC at any
  /// address once more (sends nothing but discovery). An amp that applies
  /// the setup only after a restart shows up here.
  Future<void> searchAgain() async {
    if (running) return;
    _set(NetworkChangePhase.searching);
    final found = await fleet.networkConfigurator().find(
      target.mac,
      alsoProbe: {
        host,
        if (target.mode == NetworkMode.staticIp) target.ipText,
        if (previous?.mode == NetworkMode.staticIp) previous!.ipText,
      },
    );
    if (found == null) {
      _finish(NetworkChangeOutcome.notFound);
      return;
    }
    final atTarget = target.mode == NetworkMode.dhcp || found.host == target.ipText;
    if (atTarget) {
      problem = null;
      error = null;
      await _arrived(found.host);
    } else {
      _move(found.host);
      _finish(NetworkChangeOutcome.reverted);
    }
  }

  void _move(String to) {
    if (opened && to != currentHost) onMoved?.call(currentHost, to);
    currentHost = to;
  }

  Future<void> _arrived(String at) async {
    _move(at);
    if (!opened) {
      _finish(NetworkChangeOutcome.found);
      return;
    }
    _set(NetworkChangePhase.verifying);
    // The moved amp connects on its next discovery reply (read only).
    final step = const Duration(milliseconds: 200);
    for (var waited = Duration.zero; waited < verifyWithin; waited += step) {
      final d = fleet.device(at);
      if (d != null && d.controllable && d.hasDeviceFunctions) break;
      await Future<void>.delayed(step);
    }
    final back = await fleet.readNetworkConfig(at);
    readBack = back;
    _finish(
      back != null && matches(back, target)
          ? NetworkChangeOutcome.applied
          : NetworkChangeOutcome.appliedUnverified,
    );
  }

  /// [read] carries the requested setup: same mode, and for a static setup
  /// the same IP, mask and gateway.
  static bool matches(NetworkConfig read, NetworkConfig wanted) {
    if (read.mode != wanted.mode) return false;
    if (wanted.mode != NetworkMode.staticIp) return true;
    return read.ipText == wanted.ipText &&
        read.maskText == wanted.maskText &&
        read.gatewayText == wanted.gatewayText;
  }

  /// Disposing only stops notifying: a started change always runs to its
  /// end (including sending the previous setup back).
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
