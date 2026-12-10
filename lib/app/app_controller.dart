import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import '../demo/demo_fleet.dart';
import 'event_log.dart';
import 'fleet.dart';
import 'settings.dart';
import 'undo_history.dart';

export 'undo_history.dart' show UndoOutcome, UndoStep;

/// Live: real amps over UDP. Demo: simulated amps inside the app. Offline
/// (show file without hardware) comes with U7.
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
    EventLog? eventLog,
    AppSettings initialSettings = const AppSettings(),
  }) : settingsStore = settingsStore ?? MemorySettingsStore(initialSettings),
       eventLog = eventLog ?? EventLog(),
       _settings = initialSettings;

  final FleetFactory fleetFactory;
  final SettingsStore settingsStore;
  final EventLog eventLog;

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

  bool _uiLocked = false;

  /// View-only lock (section 3.1). App-side only.
  bool get uiLocked => _uiLocked;

  bool _disposed = false;

  /// Loads the settings and enters [mode].
  Future<void> start({AppMode mode = AppMode.live}) async {
    _settings = await settingsStore.load();
    await setMode(mode);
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
        for (final h in _settings.manualHosts) {
          next.addHost(h);
        }
      } catch (e) {
        _transportError = e.toString();
        eventLog.add(EventKind.transportFailed, EventSeverity.error, detail: _transportError);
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
        ..onExternalChanges = _logExternalChanges;
      next.addListener(notifyListeners);
      next.start();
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
    eventLog.add(kind, severity, device: d.displayName, detail: d.state?.error);
  }

  void _logWrite(FleetDevice d, FleetWriteKind kind, String what, ParameterWriteResult r) {
    final EventKind ev;
    final EventSeverity sev;
    if (kind == FleetWriteKind.muteAll || kind == FleetWriteKind.unmuteAll) {
      ev = kind == FleetWriteKind.muteAll ? EventKind.muteAll : EventKind.unmuteAll;
      sev = r.ok ? EventSeverity.info : EventSeverity.warning;
      eventLog.add(ev, sev, device: d.displayName, detail: r.ok ? null : (r.error ?? 'deviating'));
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
    eventLog.add(ev, sev, device: d.displayName, detail: '$what$attempts$why');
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

  /// Adds a manual IP (live mode). Returns false for an invalid address.
  bool addManualHost(String host) {
    final h = host.trim();
    if (!DeviceDiscovery.isValidIpv4(h)) return false;
    if (!_settings.manualHosts.contains(h)) {
      updateSettings(_settings.copyWith(manualHosts: [..._settings.manualHosts, h]));
    }
    if (_mode == AppMode.live) _fleet?.addHost(h);
    eventLog.add(EventKind.hostAdded, EventSeverity.info, detail: h);
    return true;
  }

  /// Opens an amp from the discovery list (live mode). Its IP is kept like
  /// a manual one, so it is opened again on the next start. [replacing] is
  /// the IP the same amp (same MAC) had before; that entry goes and its
  /// label moves over.
  void openDiscovered(String host, {String? replacing}) {
    if (_mode != AppMode.live) return;
    final label = replacing == null ? null : _fleet?.device(replacing)?.label;
    if (replacing != null) removeManualHost(replacing);
    addManualHost(host);
    final d = _fleet?.device(host);
    if (d != null && label != null) d.label = label;
  }

  void removeManualHost(String host) {
    updateSettings(
      _settings.copyWith(manualHosts: [..._settings.manualHosts.where((h) => h != host)]),
    );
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
    unawaited(shutdown());
    super.dispose();
  }
}
