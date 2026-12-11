import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import '../demo/demo_fleet.dart';
import 'event_log.dart';
import 'fleet.dart';
import 'next_step.dart';
import 'settings.dart';
import 'show_library.dart';
import 'show_session.dart';
import 'undo_history.dart';

export 'next_step.dart' show NextStep;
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
  );

  @override
  DemoFleet demo() => DemoFleet.create();
}

/// App-wide state the widgets read: settings, mode, fleet, event log and
/// the UI lock. Widgets get it injected (spec section 15); no widget opens a
/// socket or starts a timer itself.
class AppController extends ChangeNotifier {
  AppController({
    required this.fleetFactory,
    SettingsStore? settingsStore,
    ShowLibrary? library,
    EventLog? eventLog,
    AppSettings initialSettings = const AppSettings(),
    this.autosaveEvery = const Duration(seconds: 30),
  }) : settingsStore = settingsStore ?? MemorySettingsStore(initialSettings),
       library = library ?? MemoryShowLibrary(),
       eventLog = eventLog ?? EventLog(),
       _settings = initialSettings;

  final FleetFactory fleetFactory;
  final SettingsStore settingsStore;
  final ShowLibrary library;
  final EventLog eventLog;

  /// Autosave interval of the open show (addendum decision 3).
  final Duration autosaveEvery;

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
  Fleet? get fleet => _fleet;
  DemoFleet? get demoFleet => _fleet is DemoFleet ? _fleet as DemoFleet : null;

  /// Live mode could not open its socket.
  String? _transportError;
  String? get transportError => _transportError;

  AppProblem? _transportProblem;

  /// Why live mode could not open the network ([ProblemCode.netPortInUse],
  /// [ProblemCode.netBindFailed]); null otherwise.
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
  Future<void> newShow(String baseName, {bool findAmps = true}) async {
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
      await _reloadLibrary();
      if (!_disposed) notifyListeners();
      return true;
    } on Object catch (e) {
      s.dirty = true;
      eventLog.add(EventKind.showSaveFailed, EventSeverity.warning, detail: e.toString());
      return false;
    } finally {
      _saving = false;
    }
  }

  /// Saves and closes the open show; the start screen follows.
  Future<void> closeShow() async {
    if (_show == null) return;
    _autosave?.cancel();
    _autosave = null;
    await saveShow();
    _show = null;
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
    return await _fleet?.muteAll(muted: muted) ?? const [];
  }

  /// Unmute after mute all: restores the previous mute states.
  Future<List<FleetMuteResult>> restoreMutes() async {
    if (_uiLocked) return const [];
    final r = await _fleet?.restoreMutes() ?? const <FleetMuteResult>[];
    if (r.isNotEmpty) eventLog.add(EventKind.mutesRestored, EventSeverity.info);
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
    unawaited(shutdown());
    super.dispose();
  }
}
