import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';
import 'quiet_after_dispose.dart';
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

/// What counts for one amp (design v4 12): the show's state goes to the
/// amp, or the show takes the amp's state.
enum SyncChoice { send, take }

/// One amp of the show against its device after offline work.
class ShowAmpSync {
  const ShowAmpSync({
    required this.amp,
    required this.link,
    this.host,
    this.differences,
    this.reason,
    this.values = const [],
    this.firChannels = const [],
    this.pending = false,
  });

  final ShowAmp amp;
  final ShowAmpLink link;
  final String? host;

  /// Values the show would change on the amp; null while it cannot be
  /// compared.
  final int? differences;

  /// Why it does not fit ([ShowAmpLink.mismatch]), technical English.
  final String? reason;

  /// The differing values the import takes, in parameter order.
  final List<ParameterDifference> values;

  /// Outputs whose FIR in the show differs from the one read from the amp.
  final List<int> firChannels;

  /// The show still waits for a choice for this amp.
  final bool pending;

  bool get canSend => link == ShowAmpLink.bound;

  /// Bound and nothing differs: nothing to do.
  bool get matches => link == ShowAmpLink.bound && (differences ?? 0) == 0;

  /// Bound with differences: the user chooses send or take.
  bool get needsChoice => link == ShowAmpLink.bound && (differences ?? 0) > 0;
}

/// What happened to one amp when the choices were applied.
enum SyncOutcome {
  /// Sent and read back: the amp has the show's state.
  sent,

  /// Sent, but values still differ or the import failed.
  failed,

  /// The show took the amp's state.
  taken,

  /// Nothing differed.
  matched,

  /// Another device, no amp or a mismatch: nothing sent, the show keeps
  /// its state.
  unassigned,
}

/// Result of sending the show to one amp (or taking its state).
class ShowSendResult {
  const ShowSendResult({
    required this.ampId,
    required this.label,
    required this.ok,
    this.outcome,
    this.values = 0,
    this.remaining = 0,
    this.peakUnverified = const [],
    this.problem,
  });

  final String ampId;
  final String label;
  final bool ok;
  final SyncOutcome? outcome;

  /// Values sent (differences before sending).
  final int values;
  final int remaining;
  final List<int> peakUnverified;
  final AppProblem? problem;

  SyncOutcome get result => outcome ?? (ok ? SyncOutcome.sent : SyncOutcome.failed);
}

/// The show file against the amps after connecting (design v4 12, spec
/// 8.3): per amp the binding and the differing values; the user chooses
/// per amp "An Amp senden" (verified import incl. FIR) or "Vom Amp
/// übernehmen" and applies all choices with one button. An amp at the
/// IP that is another device can be assigned instead. Nothing is sent
/// automatically.
class ShowSyncController extends ChangeNotifier with QuietAfterDispose {
  ShowSyncController({required this.session, required this.fleet, this.uiLocked});

  final ShowSession? Function() session;
  final Fleet? Function() fleet;
  final bool Function()? uiLocked;

  final Set<String> _sending = {};
  bool isSending(String ampId) => _sending.contains(ampId);
  bool get sending => _sending.isNotEmpty;

  final Map<String, SyncChoice> _choices = {};

  /// Amps the dialog already asked about (it opens by itself once).
  final Set<String> _asked = {};

  List<ShowSendResult> _results = const [];

  /// Results of the last apply, until [reset].
  List<ShowSendResult> get results => _results;

  void reset() {
    _sending.clear();
    _choices.clear();
    _asked.clear();
    _results = const [];
  }

  /// The result view was closed: the next opening shows the choices.
  void clearResults() {
    if (_results.isEmpty) return;
    _results = const [];
    notifyListeners();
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

  /// Every amp of the show with an IP, pending ones first: what the dialog
  /// lists.
  List<ShowAmpSync> get all {
    final s = session();
    if (s == null) return const [];
    final list = [
      for (final a in s.show.amps)
        if (a.host != null) of(a),
    ];
    return [...list.where((x) => x.pending), ...list.where((x) => !x.pending)];
  }

  /// Pending amps that can be compared and were not asked about yet: the
  /// dialog opens by itself for them.
  bool get shouldAsk => pending.any(
    (p) => !_asked.contains(p.amp.id) && (p.needsChoice || p.link == ShowAmpLink.otherDevice),
  );

  /// The dialog was shown for the current pending amps.
  void markAsked() => _asked.addAll(pending.map((p) => p.amp.id));

  SyncChoice choiceOf(String ampId) => _choices[ampId] ?? SyncChoice.send;

  void choose(String ampId, SyncChoice c) {
    if (choiceOf(ampId) == c) return;
    _choices[ampId] = c;
    notifyListeners();
  }

  ShowAmpSync of(ShowAmp amp) {
    final host = amp.host;
    final pending = session()?.pendingSend.contains(amp.id) ?? false;
    final d = host == null ? null : fleet()?.device(host);
    final identity = d?.identity;
    final image = d?.parameters?.store.image;
    if (d == null || identity == null || image == null) {
      return ShowAmpSync(amp: amp, link: ShowAmpLink.notFound, host: host, pending: pending);
    }
    final mac = d.info?.macText?.toUpperCase();
    if (amp.mac != null && mac != null && ShowAmp.isValidMac(mac) && mac != amp.mac) {
      return ShowAmpSync(
        amp: amp,
        link: ShowAmpLink.otherDevice,
        host: host,
        reason: mac,
        pending: pending,
      );
    }
    final mismatch = ShowBinder.mismatch(amp, identity);
    if (mismatch != null || image.length != amp.platform.stateLength) {
      return ShowAmpSync(
        amp: amp,
        link: ShowAmpLink.mismatch,
        host: host,
        reason: mismatch?.$2 ?? 'state size differs',
        pending: pending,
      );
    }
    if (!pending) {
      return ShowAmpSync(amp: amp, link: ShowAmpLink.bound, host: host, differences: 0);
    }
    final diff = ShowDiff.compare(amp, image);
    final values = [
      for (final p in diff.parameters)
        if (!p.notTaken) p,
    ];
    final firs = _firChannels(amp, d);
    final n = values.length + diff.otherFields.where((f) => !f.notTaken).length + firs.length;
    return ShowAmpSync(
      amp: amp,
      link: ShowAmpLink.bound,
      host: host,
      differences: n,
      values: values,
      firChannels: firs,
      pending: true,
    );
  }

  /// Outputs whose show FIR differs from the FIR read from the amp (only
  /// outputs both know).
  static List<int> _firChannels(ShowAmp amp, FleetDevice d) {
    final firs = amp.firs;
    if (firs == null) return const [];
    return [
      for (var ch = 0; ch < firs.length; ch++)
        if (d.firs[ch]?.filter case final f? when !firs[ch].compareTo(f).matches) ch,
    ];
  }

  /// Devices [ampId] can be assigned to (design v4 12, gap A1): the amp
  /// answering at its IP (a replacement) and connected amps of the same
  /// platform that no other amp of the show uses.
  List<FleetDevice> candidates(String ampId) {
    final s = session();
    final f = fleet();
    final a = s?.show.ampOrNull(ampId);
    if (s == null || f == null || a == null) return const [];
    final used = {
      for (final o in s.show.amps)
        if (o.id != ampId && o.host != null) o.host!,
    };
    return [
      for (final d in f.devices)
        if (!used.contains(d.host) &&
            d.identity != null &&
            d.parameters?.store.image != null &&
            ShowPlatform.of(d.identity!.generation) == a.platform)
          d,
    ];
  }

  /// The show amp [ampId] is the device at [host] from now on (its MAC is
  /// taken). Nothing is sent: it is compared and waits for a choice.
  bool assign(String ampId, String host) {
    final s = session();
    final a = s?.show.ampOrNull(ampId);
    if (s == null || a == null || _locked) return false;
    final d = candidates(ampId).where((x) => x.host == host).firstOrNull;
    if (d == null) return false;
    final mac = d.info?.macText?.toUpperCase();
    final from = a.host;
    a.host = host;
    a.mac = mac != null && ShowAmp.isValidMac(mac) ? mac : null;
    if (from != null && from != host) {
      final i = s.hosts.indexOf(from);
      if (i >= 0 && !s.hosts.contains(host)) {
        s.hosts[i] = host;
      } else if (!s.hosts.contains(host)) {
        s.hosts.add(host);
      }
    }
    d.label = a.label;
    s.pendingSend.add(ampId);
    _asked.add(ampId);
    s.dirty = true;
    notifyListeners();
    return true;
  }

  /// Applies every choice: sends the show to the amps set to
  /// [SyncChoice.send] (all in parallel) and lets the show take the
  /// others. One result per listed amp.
  Future<List<ShowSendResult>> apply() async {
    final s = session();
    final f = fleet();
    if (s == null || f == null || _locked) return const [];
    final list = all;
    final send = [
      for (final p in list)
        if (p.needsChoice && choiceOf(p.amp.id) == SyncChoice.send) p,
    ];
    final take = [
      for (final p in list)
        if (p.needsChoice && choiceOf(p.amp.id) == SyncChoice.take) p,
    ];
    if (send.isEmpty && take.isEmpty) return const [];
    final taken = <ShowSendResult>[
      for (final p in take)
        if (_take(s, f, p.amp)) _result(p, SyncOutcome.taken),
    ];
    final sent = await _sendAll(f, s, send);
    _results = [
      ...sent,
      ...taken,
      for (final p in list)
        if (!p.needsChoice) _result(p, p.matches ? SyncOutcome.matched : SyncOutcome.unassigned),
    ];
    notifyListeners();
    return [...sent, ...taken];
  }

  static ShowSendResult _result(ShowAmpSync p, SyncOutcome o) =>
      ShowSendResult(ampId: p.amp.id, label: p.amp.label, ok: o != SyncOutcome.failed, outcome: o);

  /// Sends the show's state of [ampIds] to their amps (verified import
  /// incl. FIR), all amps in parallel; one result per amp.
  Future<List<ShowSendResult>> send(List<String> ampIds) async {
    final s = session();
    final f = fleet();
    if (s == null || f == null || _locked) return const [];
    final targets = [
      for (final id in ampIds)
        if (s.show.ampOrNull(id) case final a?) of(a),
    ];
    final r = await _sendAll(f, s, targets);
    _results = r;
    notifyListeners();
    return r;
  }

  Future<List<ShowSendResult>> _sendAll(Fleet f, ShowSession s, List<ShowAmpSync> list) async {
    final targets = [
      for (final p in list)
        if (p.canSend && !isSending(p.amp.id)) p,
    ];
    if (targets.isEmpty) return const [];
    _sending.addAll(targets.map((p) => p.amp.id));
    notifyListeners();
    final results = await Future.wait([for (final p in targets) _sendOne(f, s, p)]);
    _sending.removeAll(targets.map((p) => p.amp.id));
    s.dirty = true;
    return results;
  }

  Future<ShowSendResult> _sendOne(Fleet f, ShowSession s, ShowAmpSync p) async {
    final a = p.amp;
    final withFir = a.firs != null;
    final r = await f.importPresetFile(
      a.host!,
      a.toPresetFile().encode(includeFir: withFir),
      applyFir: withFir,
    );
    final after = of(a);
    final remaining = after.differences ?? 1;
    final ok = r != null && r.problem == null && remaining == 0;
    if (ok) s.pendingSend.remove(a.id);
    return ShowSendResult(
      ampId: a.id,
      label: a.label,
      ok: ok,
      values: p.differences ?? 0,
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

  bool _take(ShowSession s, Fleet f, ShowAmp a) {
    if (of(a).link != ShowAmpLink.bound) return false;
    s.pendingSend.remove(a.id);
    s.capture(f);
    // The show's FIR becomes the amp's where the amp's is known.
    final d = f.device(a.host!);
    final firs = a.firs;
    if (d != null && firs != null) {
      a.firs = [for (var ch = 0; ch < firs.length; ch++) d.firs[ch]?.filter ?? firs[ch]];
    }
    s.dirty = true;
    return true;
  }
}
