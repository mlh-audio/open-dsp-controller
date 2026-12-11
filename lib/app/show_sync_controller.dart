import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';
import 'show_session.dart';

/// How a show amp prepared offline relates to the amp at its IP (spec 8.3,
/// `ShowBinder`).
enum ShowAmpLink {
  /// The amp answers and fits: the show can be sent to it.
  bound,

  /// No amp answers at the IP yet (or it is not read yet).
  notFound,

  /// The amp at the IP has another MAC: another device.
  otherDevice,

  /// Platform or gain class differ.
  mismatch,
}

/// One amp of the show that differs from its device after offline work.
class ShowAmpSync {
  const ShowAmpSync({
    required this.amp,
    required this.link,
    this.host,
    this.differences,
    this.reason,
  });

  final ShowAmp amp;
  final ShowAmpLink link;
  final String? host;

  /// Values the show would change on the amp; null while it cannot be
  /// compared.
  final int? differences;

  /// Why it does not fit ([ShowAmpLink.mismatch]), technical English.
  final String? reason;

  bool get canSend => link == ShowAmpLink.bound;
}

/// Result of sending the show to one amp.
class ShowSendResult {
  const ShowSendResult({
    required this.ampId,
    required this.label,
    required this.ok,
    this.remaining = 0,
    this.peakUnverified = const [],
    this.problem,
  });

  final String ampId;
  final String label;
  final bool ok;
  final int remaining;
  final List<int> peakUnverified;
  final AppProblem? problem;
}

/// The show file against the amps after offline work (U7, spec 8.3):
/// per amp the binding and the number of differences; `Send to amp`
/// (verified import, confirmed by the user) or `Take from amp` (the show
/// takes the device's state). Nothing is sent automatically.
class ShowSyncController extends ChangeNotifier {
  ShowSyncController({required this.session, required this.fleet, this.uiLocked});

  final ShowSession? Function() session;
  final Fleet? Function() fleet;
  final bool Function()? uiLocked;

  final Set<String> _sending = {};
  bool isSending(String ampId) => _sending.contains(ampId);
  bool get sending => _sending.isNotEmpty;

  List<ShowSendResult> _results = const [];

  /// Results of the last send, until dismissed.
  List<ShowSendResult> get results => _results;

  void dismissResults() {
    _results = const [];
    notifyListeners();
  }

  void reset() {
    _sending.clear();
    _results = const [];
  }

  bool get _locked => uiLocked?.call() ?? false;

  /// Amps that wait for `Send` or `Take` (live mode only).
  List<ShowAmpSync> get pending {
    final s = session();
    if (s == null) return const [];
    return [
      for (final a in s.show.amps)
        if (s.pendingSend.contains(a.id)) of(a),
    ];
  }

  ShowAmpSync of(ShowAmp amp) {
    final host = amp.host;
    final d = host == null ? null : fleet()?.device(host);
    final identity = d?.identity;
    final image = d?.parameters?.store.image;
    if (d == null || identity == null || image == null) {
      return ShowAmpSync(amp: amp, link: ShowAmpLink.notFound, host: host);
    }
    final mac = d.info?.macText?.toUpperCase();
    if (amp.mac != null && mac != null && ShowAmp.isValidMac(mac) && mac != amp.mac) {
      return ShowAmpSync(amp: amp, link: ShowAmpLink.otherDevice, host: host, reason: mac);
    }
    final mismatch = ShowBinder.mismatch(amp, identity);
    if (mismatch != null || image.length != amp.platform.stateLength) {
      return ShowAmpSync(
        amp: amp,
        link: ShowAmpLink.mismatch,
        host: host,
        reason: mismatch?.$2 ?? 'state size differs',
      );
    }
    final diff = ShowDiff.compare(amp, image);
    final n =
        diff.parameters.where((p) => !p.notTaken).length +
        diff.otherFields.where((f) => !f.notTaken).length;
    return ShowAmpSync(amp: amp, link: ShowAmpLink.bound, host: host, differences: n);
  }

  /// Sends the show's state of [ampIds] to their amps with the verified
  /// import, all amps in parallel; one result per amp.
  Future<List<ShowSendResult>> send(List<String> ampIds) async {
    final s = session();
    final f = fleet();
    if (s == null || f == null || _locked) return const [];
    final targets = [
      for (final id in ampIds)
        if (s.show.ampOrNull(id) case final a? when of(a).canSend && !isSending(id)) a,
    ];
    if (targets.isEmpty) return const [];
    _sending.addAll(targets.map((a) => a.id));
    notifyListeners();
    final results = await Future.wait([for (final a in targets) _sendOne(f, s, a)]);
    _sending.removeAll(targets.map((a) => a.id));
    _results = results;
    s.dirty = true;
    notifyListeners();
    return results;
  }

  Future<ShowSendResult> _sendOne(Fleet f, ShowSession s, ShowAmp a) async {
    final r = await f.importState(a.host!, a.toPresetFile().encode(includeFir: false));
    final after = of(a);
    final remaining = after.differences ?? 1;
    if (r != null && remaining == 0) s.pendingSend.remove(a.id);
    return ShowSendResult(
      ampId: a.id,
      label: a.label,
      ok: r != null && remaining == 0,
      remaining: remaining,
      peakUnverified: r?.limiters?.peakUnverifiedChannels ?? const [],
      problem:
          r?.problem ??
          (remaining == 0
              ? null
              : AppProblem(
                  ProblemCode.showSendPartial,
                  technical: 'show "${s.name}" amp ${a.label}: $remaining values differ',
                )),
    );
  }

  /// The show takes the device's state of [ampId] (the user confirmed);
  /// its prepared state is dropped.
  bool take(String ampId) {
    final s = session();
    final f = fleet();
    final a = s?.show.ampOrNull(ampId);
    if (s == null || f == null || a == null || _locked) return false;
    if (of(a).link != ShowAmpLink.bound) return false;
    s.pendingSend.remove(ampId);
    s.capture(f);
    s.dirty = true;
    notifyListeners();
    return true;
  }
}
