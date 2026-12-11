import 'dart:async';
import 'dart:io' show Directory, File, InternetAddressType, NetworkInterface;

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import '../demo/demo_fleet.dart';
import 'diagnostics.dart';
import 'eq_workbench.dart';
import 'fir_files.dart';
import 'event_log.dart';
import 'log_store.dart';
import 'fleet.dart';
import 'group_controller.dart';
import 'network_change.dart';
import 'next_step.dart';
import 'problem_center.dart';
import 'scene_controller.dart';
import 'settings.dart';
import 'show_library.dart';
import 'show_session.dart';
import 'undo_history.dart';

export 'eq_workbench.dart';
export 'group_controller.dart';
export 'fir_files.dart';
export 'network_change.dart';
export 'next_step.dart' show NextStep;
export 'problem_center.dart' show ActiveProblem, ProblemCenter, ProblemPlace;
export 'scene_controller.dart';
export 'show_library.dart' show ShowEntry;
export 'undo_history.dart' show UndoOutcome, UndoStep;

/// Live: real amps over UDP. Demo: simulated amps inside the app (the demo
/// show). Offline (show without hardware) comes with U7.
enum AppMode { live, demo }

/// Creates the fleet of a mode. Injected so tests and goldens control the
/// clock, the transport and the demo animation.
abstract class FleetFactory {
  Future<Fleet> live();
  DemoFleet demo();
}

/// Production factory: UDP on the controller port; demo with moving meters.
class DefaultFleetFactory implements FleetFactory {
  const DefaultFleetFactory();

  @override
  Future<Fleet> live() async => Fleet(
    transport: await UdpDatagramTransport.bind(),
    // Discovery probes (read only) go to the limited broadcast and to every
    // manual IP. Amps found this way are only listed; the user opens them.
    broadcastAddresses: const ['255.255.255.255'],
  )..localAddresses = localIpv4Addresses;

  /// This computer's IPv4 addresses (network setup subnet check, U8).
  static Future<List<String>> localIpv4Addresses() async {
    try {
      final list = await NetworkInterface.list(type: InternetAddressType.IPv4);
      return [
        for (final i in list)
          for (final a in i.addresses)
            if (!a.isLoopback) a.address,
      ];
    } on Object {
      return const [];
    }
  }

  @override
  DemoFleet demo() => DemoFleet.create();
}

/// App-wide state the widgets read: settings, mode, fleet, event log and
/// the UI lock. Widgets get it injected (spec section 15); no widget opens a
/// socket or starts a timer itself.
class AppController extends ChangeNotifier implements ProblemSource {
  AppController({
    required this.fleetFactory,
    SettingsStore? settingsStore,
    ShowLibrary? library,
    EventLog? eventLog,
    AppSettings initialSettings = const AppSettings(),
    this.autosaveEvery = const Duration(seconds: 30),
    this.logStore,
    this.diagnosticsFolder,
    FirFileSource? firFiles,
  }) : firFiles = firFiles ?? MemoryFirFileSource(),
       settingsStore = settingsStore ?? MemorySettingsStore(initialSettings),
       library = library ?? MemoryShowLibrary(),
       eventLog = eventLog ?? EventLog(),
       _settings = initialSettings {
    problems = ProblemCenter(this, clock: this.eventLog.now);
    groups = GroupController(session: () => _show, fleet: () => _fleet)
      ..addListener(notifyListeners);
    scenes = SceneController(
      session: () => _show,
      fleet: () => _fleet,
      uiLocked: () => _uiLocked,
      clock: this.eventLog.now,
    )..addListener(notifyListeners);
    final store = logStore;
    if (store != null) this.eventLog.sink = store.append;
  }

  /// The problems that are true right now (top bar counter and list,
  /// messages at the affected spot).
  late final ProblemCenter problems;

  /// Where FIR coefficient files come from (system dialog in the app, a
  /// prepared file in tests).
  final FirFileSource firFiles;

  /// Groups of the open show: create, relative volume, mute, group PEQ
  /// with per-member results (U6).
  late final GroupController groups;

  /// Show scenes stored in and recalled from device slots (U7).
  late final SceneController scenes;

  /// Computed EQ responses, A/B sets and the EQ clipboard (U4).
  final EqWorkbench eq = EqWorkbench();

  final FleetFactory fleetFactory;
  final SettingsStore settingsStore;
  final ShowLibrary library;
  final EventLog eventLog;

  /// Autosave interval of the open show (addendum decision 3).
  final Duration autosaveEvery;

  /// The event log on disk; null keeps it in memory only.
  final FileLogStore? logStore;

  /// Where "save diagnostic file" writes (Downloads on desktop, the app's
  /// documents on iPad); null when there is no such folder.
  final Future<Directory?> Function()? diagnosticsFolder;

  ShowSession? _show;

  /// The open show; null on the start screen.
  ShowSession? get show => _show;

  List<ShowEntry> _recent = const [];

  /// The library, newest first (start screen).
  List<ShowEntry> get recentShows => _recent;

  Timer? _autosave;
  bool _saving = false;

  AppSettings _settings;
  AppSettings get settings => _settings;

  AppMode? _mode;
  AppMode? get mode => _mode;

  Fleet? _fleet;
  @override
  Fleet? get fleet => _fleet;
  DemoFleet? get demoFleet => _fleet is DemoFleet ? _fleet as DemoFleet : null;

  /// Live mode could not open its socket.
  String? _transportError;
  String? get transportError => _transportError;

  AppProblem? _transportProblem;

  /// Why live mode could not open the network ([ProblemCode.netPortInUse],
  /// [ProblemCode.netBindFailed]); null otherwise.
  @override
  AppProblem? get transportProblem => _transportProblem;

  bool _uiLocked = false;

  /// View-only lock (section 3.1). App-side only.
  bool get uiLocked => _uiLocked;

  bool _disposed = false;

  /// Loads the settings and the library. Without [mode] the app shows the
  /// start screen; tests start straight into the demo show ([AppMode.demo])
  /// or a new live show ([AppMode.live]).
  Future<void> start({AppMode? mode, String newShowName = 'Untitled show'}) async {
    _settings = await settingsStore.load();
    await _reloadLibrary();
    switch (mode) {
      case AppMode.demo:
        await openDemoShow('Demo show');
      case AppMode.live:
        await newShow(newShowName);
      case null:
        notifyListeners();
    }
  }

  Future<void> _reloadLibrary() async {
    try {
      _recent = await library.entries();
    } on Object catch (e) {
      _recent = const [];
      eventLog.add(EventKind.showSaveFailed, EventSeverity.warning, detail: e.toString());
    }
  }

  /// A new, empty live show named [baseName] (numbered if the name is
  /// taken), saved right away. [findAmps] opens the discovery list.
  /// [groups] are empty groups of a show template (addendum 4.1: Top/Sub,
  /// Monitor); they fill when matching channels are found or picked.
  Future<void> newShow(
    String baseName, {
    bool findAmps = true,
    List<String> groups = const [],
  }) async {
    await closeShow();
    final names = {for (final e in _recent) e.name};
    var name = baseName;
    for (var i = 2; names.contains(name); i++) {
      name = '$baseName $i';
    }
    final now = eventLog.now();
    final session = ShowSession(
      id: 'show-${now.toUtc().microsecondsSinceEpoch}',
      show: ShowFile(name: name, created: now.toUtc(), modified: now.toUtc()),
    );
    session.dirty = true;
    await _openSession(session, AppMode.live);
    if (!findAmps) _fleet?.setDiscoveryOpen(false);
    if (groups.isNotEmpty) this.groups.addEmptyGroups(groups);
    await saveShow();
  }

  /// Opens a show of the library in live mode: every amp of the show is
  /// opened read only (spec 7.1); nothing of the show is sent.
  Future<bool> openShow(String id) async {
    final entry = _recent.where((e) => e.id == id).firstOrNull;
    final file = entry == null ? null : await library.load(id);
    if (entry == null || file == null) {
      eventLog.add(EventKind.showOpenFailed, EventSeverity.warning, detail: entry?.name ?? id);
      await _reloadLibrary();
      notifyListeners();
      return false;
    }
    await closeShow();
    final session = ShowSession(
      id: id,
      show: file,
      hosts: entry.hosts,
      dismissedHints: entry.dismissedHints,
    );
    await _openSession(session, AppMode.live);
    return true;
  }

  /// The demo show: simulated amps, never saved (addendum decision 4).
  Future<void> openDemoShow(String name) async {
    await closeShow();
    await _openSession(
      ShowSession(
        id: 'demo',
        show: ShowFile(name: name),
        demo: true,
      ),
      AppMode.demo,
    );
  }

  Future<void> _openSession(ShowSession session, AppMode mode) async {
    _show = session;
    eventLog.add(EventKind.showOpened, EventSeverity.info, detail: session.name);
    await setMode(mode);
    _autosave?.cancel();
    if (!session.demo) {
      _autosave = Timer.periodic(autosaveEvery, (_) => unawaited(saveShow()));
    }
  }

  /// Saves the open show if anything changed (autosave, on close, when the
  /// app goes to the background). The demo show is never saved.
  Future<bool> saveShow() async {
    final s = _show;
    if (s == null || s.demo || _saving) return false;
    final f = _fleet;
    if (f != null) s.capture(f);
    if (!s.dirty) return false;
    _saving = true;
    try {
      final now = eventLog.now();
      s.show.modified = now.toUtc();
      s.dirty = false;
      await library.save(s.entry(now), s.show);
      s.savedAt = now;
      problems.dismiss(_saveProblemKey);
      await _reloadLibrary();
      if (!_disposed) notifyListeners();
      return true;
    } on Object catch (e) {
      s.dirty = true;
      eventLog.add(
        EventKind.showSaveFailed,
        EventSeverity.warning,
        detail: e.toString(),
        code: ProblemCode.fileIo,
      );
      problems.report(AppProblem(ProblemCode.fileIo, technical: 'show save: $e', cause: e));
      return false;
    } finally {
      _saving = false;
    }
  }

  static final String _saveProblemKey = 'once:-:${ProblemCode.fileIo.id}';

  /// Saves and closes the open show; the start screen follows.
  Future<void> closeShow() async {
    if (_show == null) return;
    _autosave?.cancel();
    _autosave = null;
    await saveShow();
    _show = null;
    eq.clear();
    groups.reset();
    scenes.reset();
    final old = _fleet;
    _fleet = null;
    _mode = null;
    _uiLocked = false;
    if (old != null) {
      old.removeListener(notifyListeners);
      await old.shutdown();
    }
    await _reloadLibrary();
    if (!_disposed) notifyListeners();
  }

  /// Removes a show from the library (start screen).
  Future<void> deleteShow(String id) async {
    if (_show?.id == id) return;
    await library.delete(id);
    await _reloadLibrary();
    notifyListeners();
  }

  void renameShow(String name) {
    if (_uiLocked) return;
    if (_show?.rename(name) ?? false) notifyListeners();
  }

  /// App-side amp name (the device name stays). False before the amp's
  /// state is read.
  bool renameAmp(String host, String label) {
    final f = _fleet;
    final s = _show;
    if (f == null || s == null || _uiLocked) return false;
    final ok = s.setAmpLabel(f, host, label);
    if (ok) notifyListeners();
    return ok;
  }

  bool setAmpLocation(String host, String location) {
    final f = _fleet;
    final s = _show;
    if (f == null || s == null || _uiLocked) return false;
    final ok = s.setLocation(f, host, location);
    if (ok) notifyListeners();
    return ok;
  }

  String locationOf(String host) => _show?.locationOf(host) ?? '';

  /// The next-step hint, or null (setting off, nothing left, no show).
  NextStep? get nextStep {
    final s = _show;
    final f = _fleet;
    if (s == null || f == null || !_settings.showNextStepHints) return null;
    s.capture(f);
    return nextStepOf(s, f);
  }

  void dismissHint(NextStep step) {
    _show?.dismissHint(step.name);
    notifyListeners();
  }

  Future<void> setMode(AppMode mode) async {
    if (_mode == mode && _fleet != null) return;
    final old = _fleet;
    _fleet = null;
    eq.clear();
    groups.reset();
    scenes.reset();
    if (old != null) {
      old.removeListener(notifyListeners);
      await old.shutdown();
    }
    _mode = mode;
    _transportError = null;
    _transportProblem = null;
    eventLog.add(
      mode == AppMode.demo ? EventKind.modeDemo : EventKind.modeLive,
      EventSeverity.info,
    );
    Fleet? next;
    if (mode == AppMode.demo) {
      next = fleetFactory.demo();
    } else {
      try {
        next = await fleetFactory.live();
        for (final h in _show?.hosts ?? const <String>[]) {
          next.addHost(h);
        }
      } catch (e) {
        _transportError = e is TransportException ? e.message : e.toString();
        _transportProblem = e is ProblemException
            ? e.problem
            : AppProblem(ProblemCode.netBindFailed, technical: e.toString(), cause: e);
        eventLog.addProblem(_transportProblem!, kind: EventKind.transportFailed);
      }
    }
    if (_disposed) {
      await next?.shutdown();
      return;
    }
    if (next != null) {
      next
        ..onHealthChanged = _logHealth
        ..onWrite = _logWrite
        ..onFirWrite = _logFirWrite
        ..onReconnected = _logReconnected
        ..onExternalChanges = _logExternalChanges
        ..onProblem = _logProblem;
      next.addListener(notifyListeners);
      next.start();
      _show?.capture(next);
      // Live without a known amp: show the discovery list right away.
      if (mode == AppMode.live && next.devices.isEmpty) next.setDiscoveryOpen(true);
    }
    _fleet = next;
    notifyListeners();
  }

  void _logHealth(FleetDevice d, FleetHealth from, FleetHealth to) {
    // Right after connecting the first heartbeat is still on its way; that
    // short "stale" is not news.
    if (to == FleetHealth.telemetryStale &&
        (from == FleetHealth.connecting || from == FleetHealth.noAnswer)) {
      return;
    }
    final (kind, severity) = switch (to) {
      FleetHealth.noAnswer => (EventKind.deviceNoAnswer, EventSeverity.warning),
      FleetHealth.unsupported => (EventKind.deviceUnsupported, EventSeverity.warning),
      FleetHealth.offline => (EventKind.deviceOffline, EventSeverity.warning),
      FleetHealth.connecting => (EventKind.deviceConnecting, EventSeverity.info),
      FleetHealth.locked => (EventKind.deviceLocked, EventSeverity.info),
      FleetHealth.error => (EventKind.deviceError, EventSeverity.error),
      FleetHealth.deviating => (EventKind.deviceDeviating, EventSeverity.warning),
      FleetHealth.telemetryStale => (EventKind.deviceTelemetryStale, EventSeverity.warning),
      FleetHealth.inSync => (EventKind.deviceInSync, EventSeverity.info),
      FleetHealth.sending => (null, EventSeverity.info),
    };
    if (kind == null) return;
    final problem = to == FleetHealth.unsupported ? d.supportProblem : d.state?.problem;
    eventLog.add(
      kind,
      severity,
      device: d.displayName,
      detail: problem?.technical ?? d.state?.error,
      code: problem?.code,
    );
  }

  void _logProblem(FleetDevice? d, AppProblem p) => eventLog.addProblem(p, device: d?.displayName);

  void _logWrite(FleetDevice d, FleetWriteKind kind, String what, ParameterWriteResult r) {
    final EventKind ev;
    final EventSeverity sev;
    if (kind == FleetWriteKind.muteAll || kind == FleetWriteKind.unmuteAll) {
      ev = kind == FleetWriteKind.muteAll ? EventKind.muteAll : EventKind.unmuteAll;
      sev = r.ok ? EventSeverity.info : EventSeverity.warning;
      eventLog.add(
        ev,
        sev,
        device: d.displayName,
        detail: r.ok ? null : (r.error ?? 'deviating'),
        code: r.ok ? null : r.problem?.code,
      );
      return;
    }
    if ((kind == FleetWriteKind.undo || kind == FleetWriteKind.redo) && r.ok) {
      eventLog.add(
        kind == FleetWriteKind.undo ? EventKind.undone : EventKind.redone,
        EventSeverity.info,
        device: d.displayName,
        detail: what,
      );
      return;
    }
    if (r.ok) {
      ev = EventKind.writeConfirmed;
      sev = EventSeverity.info;
    } else if (r.deviating.isNotEmpty && r.error == null) {
      ev = EventKind.writeDeviating;
      sev = EventSeverity.warning;
    } else {
      ev = EventKind.writeFailed;
      sev = EventSeverity.warning;
    }
    final attempts = r.rounds > 1 ? ' (${r.rounds})' : '';
    final why = r.ok || r.error == null ? '' : ': ${r.error}';
    eventLog.add(
      ev,
      sev,
      device: d.displayName,
      detail: '$what$attempts$why',
      code: r.ok ? null : r.problem?.code,
    );
  }

  void _logFirWrite(FleetDevice d, FirWriteResult r) {
    final out = 'Out ${r.channel + 1}';
    if (r.ok) {
      eventLog.add(
        r.operation == 'remove' ? EventKind.firRemoved : EventKind.firLoaded,
        EventSeverity.info,
        device: d.displayName,
        detail: r.operation == 'remove' ? out : '$out "${d.firs[r.channel]?.filter?.name ?? ''}"',
      );
      return;
    }
    eventLog.add(
      EventKind.firFailed,
      EventSeverity.warning,
      device: d.displayName,
      detail: '$out ${r.operation}: ${r.error ?? 'not verified'}',
      code: r.problem?.code,
    );
  }

  void _logReconnected(FleetDevice d, List<ExternalChange> changes) {
    eventLog.add(EventKind.deviceOnline, EventSeverity.info, device: d.displayName);
    _logExternalChanges(d, changes);
  }

  void _logExternalChanges(FleetDevice d, List<ExternalChange> changes) {
    for (final c in changes) {
      eventLog.add(
        EventKind.changedOnDevice,
        EventSeverity.info,
        device: d.displayName,
        detail: '${c.parameter.name}: ${c.oldValue} → ${c.newValue}',
      );
    }
  }

  /// Opens the network of live mode again (after [ProblemCode.netPortInUse],
  /// [ProblemCode.netSocketLost] …). The show and its amps stay; their
  /// states are read again, nothing is sent.
  Future<void> retryNetwork() async {
    if (_mode != AppMode.live) return;
    final old = _fleet;
    _fleet = null;
    if (old != null) {
      old.removeListener(notifyListeners);
      await old.shutdown();
    }
    await setMode(AppMode.live);
  }

  DateTime? _pausedAt;

  /// The app went to the background (lifecycle, F1b).
  void onPaused() => _pausedAt ??= eventLog.now();

  /// Away at least this long: the amps' states are read again on resume.
  static const resumeRefreshAfter = Duration(seconds: 2);

  /// Back from the background. After [resumeRefreshAfter] every amp is read
  /// again (read only), so changes made meanwhile show as `changed on
  /// device`; the event log says so ([ProblemCode.devResumed]).
  void onResumed() {
    final since = _pausedAt;
    _pausedAt = null;
    final f = _fleet;
    if (since == null || f == null) return;
    final away = eventLog.now().difference(since);
    if (away < resumeRefreshAfter) return;
    eventLog.addProblem(
      AppProblem(ProblemCode.devResumed, technical: 'resumed after ${away.inSeconds} s'),
    );
    for (final d in f.devices) {
      unawaited(f.refresh(d.host));
    }
  }

  DateTime? _lastUnexpectedAt;
  String? _lastUnexpected;

  /// An error nothing else caught (global handler, F1b): logged with its
  /// type and the top of the stack, listed until the user clears it. The
  /// same error again within a second is not logged twice.
  void reportUnexpected(Object error, [StackTrace? stack]) {
    if (_disposed) return;
    final text = '${error.runtimeType}: $error';
    final now = eventLog.now();
    if (text == _lastUnexpected &&
        _lastUnexpectedAt != null &&
        now.difference(_lastUnexpectedAt!) < const Duration(seconds: 1)) {
      return;
    }
    _lastUnexpected = text;
    _lastUnexpectedAt = now;
    final top = stack?.toString().split('\n').where((l) => l.trim().isNotEmpty).take(8).join(' | ');
    final p = AppProblem(
      ProblemCode.appUnexpected,
      technical: top == null || top.isEmpty ? text : '$text @ $top',
      cause: error,
    );
    eventLog.addProblem(p);
    problems.report(p);
  }

  /// The diagnostic file's text (see [Diagnostics]).
  Future<String> diagnosticsText() => Diagnostics.build(this, store: logStore);

  /// Saves the diagnostic file; returns it, or null if there is no folder
  /// or writing failed (then the log says why).
  Future<File?> saveDiagnostics() async {
    try {
      final dir = await diagnosticsFolder?.call();
      if (dir == null) return null;
      await dir.create(recursive: true);
      final f = File('${dir.path}/${Diagnostics.fileName(eventLog.now())}');
      await f.writeAsString(await diagnosticsText());
      return f;
    } on Object catch (e) {
      eventLog.addProblem(AppProblem(ProblemCode.fileIo, technical: 'diagnostics: $e', cause: e));
      return null;
    }
  }

  /// Wall-clock time of a time on the fleet's clock ("offline since").
  DateTime? wallTime(Duration? fleetTime) {
    final f = _fleet;
    if (f == null || fleetTime == null) return null;
    return eventLog.now().subtract(f.now() - fleetTime);
  }

  /// Re-reads one amp (channel workspace opened, spec 7.4). Read only.
  void refreshDevice(String host) => unawaited(_fleet?.refresh(host));

  /// Mutes (or unmutes) every output of every online amp; logs per amp.
  /// Not while the UI is locked (addendum 8).
  Future<List<FleetMuteResult>> muteAll({bool muted = true}) async {
    if (_uiLocked) return const [];
    final r = await _fleet?.muteAll(muted: muted) ?? const <FleetMuteResult>[];
    _reportMuteResults(r, muted: muted);
    return r;
  }

  /// A mute all that did not reach every amp stays in the problem list
  /// until the user clears it or the next mute all reaches every amp.
  void _reportMuteResults(List<FleetMuteResult> results, {required bool muted}) {
    final failed = [
      for (final r in results)
        if (!r.ok) r,
    ];
    final key = 'once:-:${ProblemCode.muteAllPartial.id}';
    if (failed.isEmpty) {
      problems.dismiss(key);
      return;
    }
    problems.report(
      AppProblem(
        ProblemCode.muteAllPartial,
        // Unmute that did not reach an amp is a warning, not a safety issue.
        severity: muted ? null : ProblemSeverity.warning,
        facts: {
          ProblemFact.count: failed.length,
          ProblemFact.deviceName: failed.map((r) => r.device.displayName).join(', '),
        },
        technical:
            '${muted ? 'mute' : 'unmute'} all: ${failed.length} of ${results.length} amps '
            'failed: ${failed.map((r) => '${r.device.host} ${r.problem?.code.id ?? r.error ?? '?'}').join(', ')}',
      ),
    );
  }

  /// Unmute after mute all: restores the previous mute states.
  Future<List<FleetMuteResult>> restoreMutes() async {
    if (_uiLocked) return const [];
    final r = await _fleet?.restoreMutes() ?? const <FleetMuteResult>[];
    if (r.isNotEmpty) eventLog.add(EventKind.mutesRestored, EventSeverity.info);
    _reportMuteResults(r, muted: false);
    return r;
  }

  /// Undo / redo of the app's own writes (addendum 8). Not while the UI is
  /// locked.
  Future<UndoOutcome> undo({bool force = false}) async =>
      _uiLocked ? UndoOutcome.unavailable : await _fleet?.undo(force: force) ?? UndoOutcome.empty;

  Future<UndoOutcome> redo({bool force = false}) async =>
      _uiLocked ? UndoOutcome.unavailable : await _fleet?.redo(force: force) ?? UndoOutcome.empty;

  /// Adds a manual IP to the show (live mode). Returns false for an
  /// invalid address.
  bool addManualHost(String host) {
    final h = host.trim();
    if (!DeviceDiscovery.isValidIpv4(h)) return false;
    _show?.addHost(h);
    if (_mode == AppMode.live) _fleet?.addHost(h);
    eventLog.add(EventKind.hostAdded, EventSeverity.info, detail: h);
    return true;
  }

  /// Opens an amp from the discovery list (live mode). Its IP joins the
  /// show, so it is opened again with the show. [replacing] is the IP the
  /// same amp (same MAC) had before; the show entry moves over.
  void openDiscovered(String host, {String? replacing}) {
    if (_mode != AppMode.live) return;
    final label = replacing == null ? null : _fleet?.device(replacing)?.label;
    if (replacing != null) {
      _show?.moveHost(replacing, host);
      _fleet?.removeHost(replacing);
    }
    addManualHost(host);
    final d = _fleet?.device(host);
    if (d != null && label != null) d.label = label;
  }

  /// The same amp (same MAC) now answers at [to]: the show entry, the
  /// label and the open amp move over; the amp is read again there (read
  /// only). Live and demo mode.
  void moveAmp(String from, String to) {
    if (from == to) return;
    final f = _fleet;
    final label = f?.device(from)?.label;
    _show?.moveHost(from, to);
    if (f != null && f.device(from) != null) {
      f.removeHost(from);
      f.addHost(to).label ??= label;
    }
    eventLog.add(EventKind.hostMoved, EventSeverity.info, detail: '$from → $to');
    notifyListeners();
  }

  /// Starts changing the network setup of the amp at [host] (U8) to
  /// [target]. [previous] is the setup read before (the way back);
  /// [opened] is false when started from the discovery list for an amp
  /// that is not in the show. The caller shows the returned change and
  /// disposes it.
  NetworkChange startNetworkChange(
    String host,
    NetworkConfig target, {
    NetworkConfig? previous,
    bool opened = true,
  }) {
    final f = _fleet!;
    final name = f.device(host)?.displayName ?? host;
    final change = NetworkChange(
      fleet: f,
      host: host,
      target: target,
      previous: previous,
      opened: opened,
      onMoved: moveAmp,
      onFinished: (c) {
        final what = c.target.mode == NetworkMode.staticIp ? c.target.ipText : 'DHCP';
        switch (c.outcome) {
          case NetworkChangeOutcome.applied || NetworkChangeOutcome.found:
            eventLog.add(
              EventKind.networkChanged,
              EventSeverity.info,
              device: name,
              detail: '$what (${c.currentHost})',
            );
          case NetworkChangeOutcome.appliedUnverified:
            eventLog.add(
              EventKind.networkChanged,
              EventSeverity.warning,
              device: name,
              detail: '$what (${c.currentHost}), not read back',
            );
          case NetworkChangeOutcome.reverted:
            eventLog.add(
              EventKind.networkReverted,
              EventSeverity.warning,
              device: name,
              detail: c.currentHost,
            );
          case NetworkChangeOutcome.notFound || NetworkChangeOutcome.failed || null:
            eventLog.add(
              EventKind.networkNotFound,
              EventSeverity.error,
              device: name,
              detail: what,
              code: c.problem?.code,
            );
        }
      },
    );
    unawaited(change.run());
    return change;
  }

  /// Removes an amp from the show (live mode).
  void removeManualHost(String host) {
    _show?.removeHost(host);
    if (_mode == AppMode.live) _fleet?.removeHost(host);
    eventLog.add(EventKind.hostRemoved, EventSeverity.info, detail: host);
  }

  void updateSettings(AppSettings next) {
    if (next == _settings) return;
    _settings = next;
    unawaited(settingsStore.save(next));
    notifyListeners();
  }

  void lockUi() {
    if (_uiLocked) return;
    _uiLocked = true;
    eventLog.add(EventKind.uiLocked, EventSeverity.info);
    notifyListeners();
  }

  void unlockUi() {
    if (!_uiLocked) return;
    _uiLocked = false;
    eventLog.add(EventKind.uiUnlocked, EventSeverity.info);
    notifyListeners();
  }

  /// Stops every timer and closes the network. Tests await this before
  /// they end.
  Future<void> shutdown() async {
    _autosave?.cancel();
    _autosave = null;
    await saveShow();
    _disposed = true;
    final f = _fleet;
    _fleet = null;
    if (f != null) {
      f.removeListener(notifyListeners);
      await f.shutdown();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    problems.dispose();
    eq.dispose();
    groups.dispose();
    scenes.dispose();
    unawaited(shutdown());
    super.dispose();
  }
}
