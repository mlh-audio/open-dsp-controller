import 'dart:async';
import 'dart:convert';
import 'dart:io' show Directory, File, InternetAddressType, NetworkInterface;

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import '../demo/demo_fleet.dart';
import 'channel_clipboard.dart';
import 'device_tools.dart';
import 'diagnostics.dart';
import 'eq_workbench.dart';
import 'event_log.dart';
import 'fir_files.dart';
import 'fleet.dart';
import 'group_controller.dart';
import 'host_system.dart';
import 'log_store.dart';
import 'network_change.dart';
import 'next_step.dart';
import 'problem_center.dart';
import 'scene_controller.dart';
import 'settings.dart';
import 'show_files.dart';
import 'show_library.dart';
import 'show_session.dart';
import 'show_sync_controller.dart';
import 'speaker_presets.dart';
import 'undo_history.dart';

export 'channel_clipboard.dart';
export 'device_tools.dart';
export 'eq_workbench.dart';
export 'fir_files.dart';
export 'group_controller.dart';
export 'network_change.dart';
export 'next_step.dart' show NextStep;
export 'problem_center.dart' show ActiveProblem, ProblemCenter, ProblemPlace;
export 'scene_controller.dart';
export 'show_files.dart';
export 'show_library.dart' show ShowEntry;
export 'show_sync_controller.dart';
export 'speaker_presets.dart';
export 'undo_history.dart' show UndoOutcome, UndoStep;

/// Live: real amps over UDP. Demo: simulated amps inside the app (the demo
/// show). Offline (U7): the show is edited without amps; stand-ins built
/// from the show's states take the edits, nothing is sent to a network.
enum AppMode { live, demo, offline }

/// Operating lock (DECISIONS 10): three fixed levels, switched in the top
/// bar (⌘L Betrieb, ⌥⌘L Gesperrt). Back to Bearbeiten needs a 2 s hold.
enum OperatingLevel {
  /// Bearbeiten: everything.
  edit,

  /// Betrieb: only level, mute and scene recall (also on the live page);
  /// everything else view only.
  operate,

  /// Gesperrt: view only; "Alle stummschalten" still works, restoring
  /// needs unlocking.
  locked,
}

/// Outcome of `Open show file`.
enum ShowFileOpen { opened, cancelled, invalid, newer }

/// Creates the fleet of a mode. Injected so tests and goldens control the
/// clock, the transport and the demo animation.
abstract class FleetFactory {
  const FleetFactory();

  Future<Fleet> live();
  DemoFleet demo();

  /// Stand-ins for the amps of a show (offline mode).
  DemoFleet offline(List<ShowAmp> amps) => offlineFleet(amps);
}

/// Offline stand-ins: one simulated amp per show amp, at its IP, holding
/// its state; quiet (no signal).
DemoFleet offlineFleet(List<ShowAmp> amps, {Duration Function()? now}) => DemoFleet.offline([
  for (final a in amps)
    (
      host: a.host!,
      state: a.state,
      newerPlatform: a.platform == ShowPlatform.v119,
      mac: a.mac == null ? null : [for (final p in a.mac!.split(':')) int.parse(p, radix: 16)],
    ),
], now: now);

/// Production factory: UDP on the controller port; demo with moving meters.
class DefaultFleetFactory extends FleetFactory {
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
    ShowFileSource? showFiles,
    SpeakerPresetStore? speakerPresetStore,
    this.hostSystem,
    this.interfaceRefreshEvery = const Duration(seconds: 10),
  }) : firFiles = firFiles ?? MemoryFirFileSource(),
       showFiles = showFiles ?? MemoryShowFileSource(),
       settingsStore = settingsStore ?? MemorySettingsStore(initialSettings),
       library = library ?? MemoryShowLibrary(),
       eventLog = eventLog ?? EventLog(),
       _settings = initialSettings {
    problems = ProblemCenter(this, clock: this.eventLog.now)
      ..onAppeared = _logChannelProblem
      ..onEnded = _logChannelProblemEnded;
    groups = GroupController(session: () => _show, fleet: () => _fleet)
      ..addListener(notifyListeners);
    scenes = SceneController(
      session: () => _show,
      fleet: () => _fleet,
      uiLocked: () => _uiLocked,
      // Betrieb may recall scenes (DECISIONS 10); Gesperrt may not.
      recallLocked: () => _level == OperatingLevel.locked,
      clock: this.eventLog.now,
      onOutcome: _logScene,
      offline: () => _mode == AppMode.offline,
    )..addListener(notifyListeners);
    showSync = ShowSyncController(
      session: () => _show,
      fleet: () => _mode == AppMode.live ? _fleet : null,
      uiLocked: () => _uiLocked,
    )..addListener(notifyListeners);
    speakerPresets = SpeakerPresetController(
      store: speakerPresetStore ?? MemorySpeakerPresetStore(),
      session: () => _show,
      fleet: () => _fleet,
      log: this.eventLog,
      uiLocked: () => _uiLocked,
      clock: this.eventLog.now,
    )..addListener(notifyListeners);
    final store = logStore;
    if (store != null) this.eventLog.sink = store.append;
  }

  /// Speaker presets: library, show copies, apply, lock (tools package).
  late final SpeakerPresetController speakerPresets;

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

  /// The show file against the amps after offline work (U7).
  late final ShowSyncController showSync;

  /// Where show files are opened from and saved to (system dialogs in the
  /// app, prepared files in tests).
  final ShowFileSource showFiles;

  /// Computed EQ responses, A/B sets and the EQ clipboard (U4).
  final EqWorkbench eq = EqWorkbench();

  /// Copied channel settings (copy/paste of a whole channel).
  final ChannelClipboard clipboard = ChannelClipboard();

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

  /// Network connections and screen sleep of this device; null in tests
  /// that do not need them (then discovery keeps its own targets).
  final HostSystem? hostSystem;

  /// How often the network connections are read again (a cable plugged
  /// in, WLAN joined).
  final Duration interfaceRefreshEvery;

  List<HostInterface> _interfaces = const [];
  Timer? _interfaceTimer;
  bool? _screenOn;

  /// This device's IPv4 connections, as last read.
  List<HostInterface> get interfaces => _interfaces;

  /// The connection chosen for the amps; null for "Automatisch" or while
  /// the chosen one is not there (cable out, WLAN off).
  HostInterface? get ampInterface {
    final id = _settings.ampNetwork;
    if (id.isEmpty) return null;
    return _interfaces.where((i) => i.id == id).firstOrNull;
  }

  /// A connection is chosen but not there: no broadcast goes out, only
  /// manual IPs are asked.
  bool get ampInterfaceMissing => _settings.ampNetwork.isNotEmpty && ampInterface == null;

  /// Where discovery broadcasts (design v4 DECISIONS 10, gap A6).
  /// Automatisch: 255.255.255.255 (leaves through the connection the
  /// system picks) plus the subnet broadcast of every connection, so amps
  /// on a second network are found too. One connection: only its subnet
  /// broadcast (255.255.255.255 when the system did not give its subnet).
  List<String> get ampBroadcastTargets {
    if (_settings.ampNetwork.isEmpty) {
      return [
        '255.255.255.255',
        ...{for (final i in _interfaces) ?i.broadcast},
      ];
    }
    final i = ampInterface;
    if (i == null) return const [];
    return [i.broadcast ?? '255.255.255.255'];
  }

  /// Reads the network connections again and updates where discovery
  /// broadcasts.
  Future<void> refreshInterfaces() async {
    final h = hostSystem;
    if (h == null) return;
    final list = await h.interfaces();
    if (_disposed) return;
    if (!listEquals(list, _interfaces)) {
      _interfaces = List.unmodifiable(list);
      notifyListeners();
    }
    _applyBroadcastTargets();
  }

  void _applyBroadcastTargets() {
    final f = _fleet;
    if (f == null || hostSystem == null || _mode != AppMode.live) return;
    f.setBroadcastTargets(ampBroadcastTargets);
  }

  /// iPad: the screen stays on while a show is open and the setting is on.
  void _syncScreen() {
    final h = hostSystem;
    if (h == null || !h.canKeepScreenOn || _disposed) return;
    final on = _settings.keepScreenOn && _show != null;
    if (on == _screenOn) return;
    _screenOn = on;
    unawaited(h.keepScreenOn(on));
  }

  @override
  void notifyListeners() {
    _syncScreen();
    super.notifyListeners();
  }

  ShowSession? _show;

  /// The open show; null on the start screen.
  ShowSession? get show => _show;

  List<ShowEntry> _recent = const [];

  /// The library, newest first (start screen).
  List<ShowEntry> get recentShows => _recent;

  Timer? _autosave;

  /// Completes when the save that is running now has ended; null when none.
  Completer<void>? _saveRunning;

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

  OperatingLevel _level = OperatingLevel.edit;

  /// Operating lock (DECISIONS 10): Bearbeiten, Betrieb (only level, mute
  /// and scene recall) or Gesperrt (view only; mute all still works).
  /// App-side only.
  OperatingLevel get level => _level;

  bool get _uiLocked => _level != OperatingLevel.edit;

  /// Editing is locked (Betrieb or Gesperrt): every change except level,
  /// mute and scene recall is refused.
  bool get uiLocked => _uiLocked;

  /// Level, mute and scene recall are locked too (Gesperrt).
  bool get operateLocked => _level == OperatingLevel.locked;

  DateTime? _muteAllSince;

  /// When the active "mute all" started (wall clock); null when not active.
  DateTime? get muteAllSince => (_fleet?.muteAllActive ?? false) ? _muteAllSince : null;

  bool _disposed = false;

  /// Loads the settings and the library. Without [mode] the app shows the
  /// start screen; tests start straight into the demo show ([AppMode.demo])
  /// or a new live show ([AppMode.live]).
  Future<void> start({AppMode? mode, String newShowName = 'Untitled show'}) async {
    _settings = await settingsStore.load();
    if (hostSystem != null) {
      await refreshInterfaces();
      _interfaceTimer = Timer.periodic(
        interfaceRefreshEvery,
        (_) => unawaited(refreshInterfaces()),
      );
    }
    await _reloadLibrary();
    await speakerPresets.load();
    switch (mode) {
      case AppMode.demo:
        await openDemoShow('Demo show');
      case AppMode.live || AppMode.offline:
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
    final name = _freeName(baseName.trim().isEmpty ? 'Show' : baseName.trim());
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
      eventLog.add(
        EventKind.showOpenFailed,
        EventSeverity.warning,
        detail: entry?.name ?? id,
        subject: LogSubject(name: entry?.name),
      );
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
      preparedOffline: entry.offline && _canGoOffline(file),
      pendingSend: entry.pendingSend,
      offlineBase: entry.offlineBase,
    );
    if (session.preparedOffline) session.beginOffline();
    await _openSession(session, session.preparedOffline ? AppMode.offline : AppMode.live);
    return true;
  }

  void _logScene(SceneOutcome o) {
    final kind = switch (o.operation) {
      SceneOperation.store || SceneOperation.update => EventKind.sceneStored,
      SceneOperation.recall || SceneOperation.restore => EventKind.sceneRecalled,
    };
    final failed = [
      for (final a in o.amps)
        if (!a.ok) a.label,
    ];
    eventLog.add(
      kind,
      failed.isEmpty && !o.noSlot ? EventSeverity.info : EventSeverity.warning,
      subject: LogSubject(name: o.sceneName, count: failed.length),
      detail: [
        '"${o.sceneName}"',
        if (o.operation == SceneOperation.restore) 'previous state',
        if (o.slot != null) 'slot ${o.slot! + 1}',
        if (o.noSlot) 'no free slot, show only',
        if (failed.isNotEmpty) 'not done: ${failed.join(', ')}',
      ].join(', '),
    );
  }

  /// Every amp of [show] has an IP to stand in for (offline mode).
  static bool _canGoOffline(ShowFile show) => show.amps.every((a) => a.host != null);

  /// Opens a show file the user picks (U7): it joins the library as a new
  /// show and opens offline, so nothing reaches an amp until the user
  /// connects and sends. Amps without an IP get one from the documentation
  /// range (198.51.100.x, never routed) to stand in at.
  Future<ShowFileOpen> openShowFile() async {
    PickedFile? picked;
    try {
      picked = await showFiles.open();
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'open show file: $e', e);
      return ShowFileOpen.invalid;
    }
    if (picked == null) return ShowFileOpen.cancelled;
    return openPickedShowFile(picked);
  }

  /// Opens a show file the user picked or dragged into the window, as
  /// [openShowFile] does.
  Future<ShowFileOpen> openPickedShowFile(PickedFile picked) async {
    final file = _decodePicked(picked);
    if (file == null) return _lastDecodeResult;
    _standInHosts(file);
    await closeShow();
    final now = eventLog.now();
    final session =
        ShowSession(
            id: 'show-${now.toUtc().microsecondsSinceEpoch}',
            show: file,
            preparedOffline: true,
          )
          ..dirty = true
          ..beginOffline();
    eventLog.add(
      EventKind.showOpened,
      EventSeverity.info,
      detail: '${file.name} (${picked.name})',
      subject: LogSubject(name: file.name),
    );
    await _openSession(session, AppMode.offline);
    await saveShow();
    return ShowFileOpen.opened;
  }

  /// Amps without an IP get one that is never routed, to stand in at.
  static void _standInHosts(ShowFile file) {
    var n = 0;
    final used = {for (final a in file.amps) ?a.host};
    for (final a in file.amps) {
      if (a.host != null) continue;
      String host;
      do {
        host = '198.51.100.${++n}';
      } while (used.contains(host));
      used.add(host);
      a.host = host;
    }
  }

  ShowFileOpen _lastDecodeResult = ShowFileOpen.invalid;

  /// The show in [picked], or null (then [_lastDecodeResult] says why and
  /// the problem list has the message).
  ShowFile? _decodePicked(PickedFile picked) {
    try {
      if (picked.bytes.length > showFileMaxBytes) {
        throw ShowFormatException('file larger than ${showFileMaxBytes >> 20} MB');
      }
      return ShowFile.decode(utf8.decode(picked.bytes));
    } on Object catch (e) {
      final newer = e is ShowFormatException && e.toString().contains('newer app');
      _fileProblem(
        newer ? ProblemCode.fileShowNewer : ProblemCode.fileShowInvalid,
        'show file: $e',
        e,
      );
      _lastDecodeResult = newer ? ShowFileOpen.newer : ShowFileOpen.invalid;
      return null;
    }
  }

  void _fileProblem(ProblemCode code, String technical, Object cause) {
    final p = AppProblem(code, technical: technical, cause: cause);
    eventLog.addProblem(p);
    problems.report(p);
  }

  /// Saves the open show as a file the user picks (U7). Returns where it
  /// went, or null (cancelled, or the write failed: then the problem list
  /// says so).
  Future<String?> saveShowFile() async {
    final s = _show;
    if (s == null) return null;
    final f = _fleet;
    if (f != null) s.capture(f);
    try {
      final where = await showFiles.save(
        showFileName(s.name),
        Uint8List.fromList(utf8.encode(s.show.encode())),
      );
      if (where != null) {
        eventLog.add(
          EventKind.showSaved,
          EventSeverity.info,
          detail: '${s.name} → $where',
          subject: LogSubject(name: s.name),
        );
      }
      return where;
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'save show file: $e', e);
      return null;
    }
  }

  // -- Device › Tools: scene slots and preset (.sd) files (U7, spec 8) -----

  /// Lets the user pick a preset file for [host] and reads what it holds;
  /// nothing is sent. Null when cancelled.
  Future<PresetFileInfo?> pickPresetFile(String host) async {
    final d = _fleet?.devices.where((x) => x.host == host).firstOrNull;
    if (d == null) return null;
    final PickedFile? picked;
    try {
      picked = await showFiles.openPreset();
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'open preset file: $e', e);
      return null;
    }
    if (picked == null) return null;
    return PresetFileInfo.describe(
      picked.name,
      picked.bytes,
      ampNewer: d.hasDeviceFunctions,
      ampClass: d.identity?.gainClass,
    );
  }

  /// Imports [info] on [host] with the verified import (device locked
  /// meanwhile). [conversion] is how an older-platform file comes to a
  /// newer amp; the import dialog asks per file (DECISIONS 10).
  Future<DeviceApplyReport?> importPresetFile(
    String host,
    PresetFileInfo info, {
    bool applyFir = false,
    V118Conversion conversion = V118Conversion.deviceConverts,
  }) async {
    final f = _fleet;
    if (f == null || !info.importable || _mode == AppMode.offline) return null;
    final r = await f.importPresetFile(
      host,
      info.bytes,
      applyFir: applyFir && info.hasFir,
      muteDuringFirTransfer: _settings.muteDuringFirLoad,
      v118Conversion: conversion,
    );
    if (r != null) {
      eventLog.add(
        EventKind.presetImported,
        r.ok ? EventSeverity.info : EventSeverity.warning,
        device: _label(host),
        host: host,
        detail: [
          info.fileName,
          if (info.converts) conversion == V118Conversion.literal ? 'values 1:1' : 'adapted',
          if (!r.ok) r.error ?? 'differs',
        ].join(', '),
        subject: LogSubject(name: info.fileName),
      );
    }
    return r;
  }

  /// Reads [host] (and with [includeFir] its FIR filters) and saves it as a
  /// preset file the user picks. Returns where it went; null when cancelled
  /// or failed (the problem list says why).
  Future<String?> exportPresetFile(String host, {bool includeFir = true}) async {
    final f = _fleet;
    final d = f?.devices.where((x) => x.host == host).firstOrNull;
    if (f == null || d == null || _mode == AppMode.offline) return null;
    final PresetFile? file;
    try {
      file = await f.exportPresetFile(host, includeFir: includeFir);
    } on ProblemException {
      return null; // reported by the fleet
    }
    if (file == null) return null;
    try {
      final where = await showFiles.savePreset(
        presetFileName(d.displayName, d.sceneName),
        file.encode(includeFir: includeFir),
      );
      if (where != null) {
        eventLog.add(
          EventKind.presetExported,
          EventSeverity.info,
          device: _label(host),
          host: host,
          detail: where,
          subject: LogSubject(name: where.split(RegExp(r'[/\\]')).last),
        );
      }
      return where;
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'save preset file: $e', e);
      return null;
    }
  }

  /// Stores the current state of [host] in device slot [slot] (Tools).
  Future<PresetSlotResult?> saveDeviceSlot(String host, int slot, String name) async {
    final f = _fleet;
    if (f == null || _mode == AppMode.offline) return null;
    final r = await f.saveScene(host, slot, name);
    if (r != null) {
      eventLog.add(
        EventKind.sceneStored,
        r.ok ? EventSeverity.info : EventSeverity.warning,
        device: _label(host),
        host: host,
        detail: '"$name", device slot ${slot + 1}${r.ok ? '' : ', ${r.error ?? 'not verified'}'}',
        subject: LogSubject(name: name),
      );
    }
    return r;
  }

  /// Recalls device slot [slot] on [host] (Tools).
  Future<DeviceApplyReport?> recallDeviceSlot(String host, int slot, String name) async {
    final f = _fleet;
    if (f == null || _mode == AppMode.offline) return null;
    final r = await f.recallScene(host, slot);
    if (r != null) {
      eventLog.add(
        EventKind.sceneRecalled,
        r.ok ? EventSeverity.info : EventSeverity.warning,
        device: _label(host),
        host: host,
        detail: '"$name", device slot ${slot + 1}${r.ok ? '' : ', ${r.error ?? 'differs'}'}',
        subject: LogSubject(name: name),
      );
    }
    return r;
  }

  /// Sends [state] (the amp's own read-back from before a slot recall)
  /// back with the verified import: "Zurück zum vorherigen Stand" after a
  /// recall raised a limiter or removed a high-pass (DECISIONS 16).
  Future<DeviceApplyReport?> restoreDeviceState(String host, Uint8List state) async {
    final f = _fleet;
    if (f == null || _mode == AppMode.offline) return null;
    final r = await f.importPresetFile(
      host,
      PresetFile(state: state).encode(includeFir: false),
      muteDuringFirTransfer: _settings.muteDuringFirLoad,
    );
    if (r != null) {
      eventLog.add(
        EventKind.presetImported,
        r.ok ? EventSeverity.info : EventSeverity.warning,
        device: _label(host),
        host: host,
        detail: ['state before slot recall', if (!r.ok) r.error ?? 'differs'].join(', '),
      );
    }
    return r;
  }

  /// Show scenes stored in a device slot of [host] (slot list tag
  /// "Show-Szene", overwrite and clear-names dialogs; DECISIONS 16).
  List<ShowScene> showScenesIn(String host) {
    final amp = _show?.ampOf(host);
    if (amp == null) return const [];
    return [
      for (final s in scenes.scenes)
        if (s.slot != null && s.storedIn.contains(amp.id)) s,
    ]..sort((a, b) => a.slot!.compareTo(b.slot!));
  }

  /// Clears the names of all device slots of [host]. With
  /// [resaveShowScenes] the show scenes that lived in this amp are saved
  /// again right after (DECISIONS 16) where the amp holds exactly the
  /// scene now: saving stores what the amp plays, so a scene that differs
  /// from the amp is not saved over (its recall then sends it completely).
  Future<SlotClearOutcome?> clearDeviceSlotNames(
    String host, {
    bool resaveShowScenes = false,
  }) async {
    final f = _fleet;
    if (f == null || _mode == AppMode.offline) return null;
    final affected = showScenesIn(host);
    final r = await f.clearSceneNames(host);
    if (r == null) return null;
    eventLog.add(
      EventKind.sceneNamesCleared,
      r.ok ? EventSeverity.info : EventSeverity.warning,
      device: _label(host),
      host: host,
      detail: r.ok ? null : r.error ?? 'not verified',
    );
    final saved = <String>[];
    final notSaved = <String>[];
    final amp = _show?.ampOf(host);
    if (r.ok && resaveShowScenes && amp != null) {
      for (final s in affected) {
        if (scenes.differencesOn(s, amp) != 0) {
          notSaved.add(s.name);
          continue;
        }
        final saveResult = await saveDeviceSlot(
          host,
          s.slot!,
          ShowEditor.deviceSlotName(s.name, s.slot!),
        );
        (saveResult?.ok ?? false) ? saved.add(s.name) : notSaved.add(s.name);
      }
    }
    return SlotClearOutcome(result: r, resaved: saved, notResaved: notSaved);
  }

  String _label(String host) =>
      _fleet?.devices.where((x) => x.host == host).firstOrNull?.displayName ?? host;

  /// Offline: values of the amp at [host] changed since offline work
  /// began (design v4 11, "n Änderungen vorbereitet"), only those [where]
  /// accepts. 0 in live and demo mode.
  int preparedChanges(String host, {bool Function(DeviceParameter p)? where}) {
    final s = _show;
    final f = _fleet;
    if (s == null || f == null || _mode != AppMode.offline) return 0;
    return s.preparedChanges(host, f, where: where);
  }

  /// Offline: [p] of the amp at [host] was changed since offline work
  /// began ("vorbereitet, noch nicht gesendet", design v4 11).
  bool isPrepared(String host, DeviceParameter p) =>
      preparedChanges(host, where: (x) => x == p) > 0;

  /// Live show → offline (U7): the amps are closed, the show keeps their
  /// last read states and stand-ins take the edits. Not for the demo show
  /// or a show with amps whose state is not read yet.
  Future<bool> workOffline() async {
    final s = _show;
    final f = _fleet;
    if (s == null || s.demo || _mode != AppMode.live || _uiLocked) return false;
    if (f != null) s.capture(f);
    if (s.show.amps.isEmpty || !_canGoOffline(s.show)) return false;
    s
      ..preparedOffline = true
      ..dirty = true
      ..beginOffline();
    await setMode(AppMode.offline);
    await saveShow();
    return true;
  }

  /// Offline → live (U7): the show's amps are opened read only; every amp
  /// is compared first and waits for `Send` or `Take` (nothing is sent
  /// automatically, spec 8.3).
  Future<void> connectShow() async {
    final s = _show;
    if (s == null || _mode != AppMode.offline || _uiLocked) return;
    final f = _fleet;
    if (f != null) s.capture(f);
    s
      ..pendingSend.addAll(s.show.amps.map((a) => a.id))
      ..preparedOffline = false
      ..dirty = true
      ..offlineBase.clear();
    for (final a in s.show.amps) {
      if (a.host != null) s.addHost(a.host!);
    }
    await setMode(AppMode.live);
    await saveShow();
  }

  /// Sends the prepared show to [ampIds] (the user confirmed): verified
  /// import per amp, in parallel; logged per amp.
  Future<List<ShowSendResult>> sendShow(List<String> ampIds) async {
    final r = await showSync.send(ampIds);
    for (final x in r) {
      eventLog.add(
        EventKind.showSent,
        x.ok ? EventSeverity.info : EventSeverity.warning,
        device: x.label,
        detail: x.ok ? null : '${x.remaining} values differ',
        code: x.ok ? null : x.problem?.code,
        subject: x.ok ? null : LogSubject(count: x.remaining),
      );
    }
    if (r.isNotEmpty) await saveShow();
    return r;
  }

  /// Applies the choices of the dialog "Show und Amps unterscheiden sich"
  /// (design v4 12): sends or takes per amp; logged per amp.
  Future<List<ShowSendResult>> applyShowSync() async {
    final r = await showSync.apply();
    for (final x in r) {
      if (x.result == SyncOutcome.taken) {
        eventLog.add(EventKind.showTaken, EventSeverity.info, device: x.label);
        continue;
      }
      eventLog.add(
        EventKind.showSent,
        x.ok ? EventSeverity.info : EventSeverity.warning,
        device: x.label,
        detail: x.ok ? null : '${x.remaining} values differ',
        code: x.ok ? null : x.problem?.code,
        subject: x.ok ? null : LogSubject(count: x.remaining),
      );
    }
    if (r.isNotEmpty) await saveShow();
    return r;
  }

  /// The show amp [ampId] is the device at [host] from now on (design v4
  /// 12, "Anderen Amp zuordnen"); nothing is sent.
  bool assignShowAmp(String ampId, String host) {
    final label = _show?.show.ampOrNull(ampId)?.label;
    final ok = showSync.assign(ampId, host);
    if (ok) {
      eventLog.add(
        EventKind.hostMoved,
        EventSeverity.info,
        device: label,
        host: host,
        subject: LogSubject(name: host),
      );
      unawaited(saveShow());
    }
    return ok;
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
    eventLog.add(
      EventKind.showOpened,
      EventSeverity.info,
      detail: session.name,
      subject: LogSubject(name: session.name),
    );
    await setMode(mode);
    _autosave?.cancel();
    if (!session.demo) {
      _autosave = Timer.periodic(autosaveEvery, (_) => unawaited(saveShow()));
    }
  }

  /// Saves the open show if anything changed (autosave, on close, when the
  /// app goes to the background). The demo show is never saved.
  Future<bool> saveShow() async {
    // A save is running: wait for it, then save what changed since (an edit
    // made meanwhile must not get lost when the show closes right after).
    while (_saveRunning != null) {
      await _saveRunning!.future;
    }
    final s = _show;
    if (s == null || s.demo) return false;
    final f = _fleet;
    if (f != null) s.capture(f);
    if (!s.dirty) return false;
    final running = _saveRunning = Completer<void>();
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
      _saveRunning = null;
      running.complete();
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
    clipboard.clear();
    groups.reset();
    scenes.reset();
    showSync.reset();
    final old = _fleet;
    _fleet = null;
    _mode = null;
    _level = OperatingLevel.edit;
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

  /// A name not used by another show of the library: [base], else
  /// `base 2`, `base 3`, …
  String _freeName(String base, {String? except}) {
    final names = {
      for (final e in _recent)
        if (e.id != except) e.name,
    };
    var name = base;
    for (var i = 2; names.contains(name); i++) {
      name = '$base $i';
    }
    return name;
  }

  /// Renames a show of the library (start screen row menu, design v4
  /// section 1). The show file and its file name follow. False when the
  /// show cannot be read or the name is empty.
  Future<bool> renameLibraryShow(String id, String name) async {
    final trimmed = name.trim();
    final entry = _recent.where((e) => e.id == id).firstOrNull;
    if (trimmed.isEmpty || entry == null || _show?.id == id) return false;
    if (trimmed == entry.name) return true;
    final file = await library.load(id);
    if (file == null) return false;
    final now = eventLog.now();
    file
      ..name = _freeName(trimmed, except: id)
      ..modified = now.toUtc();
    try {
      await library.save(entry.copyWith(name: file.name, modified: now), file);
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'rename show: $e', e);
      return false;
    }
    await _reloadLibrary();
    notifyListeners();
    return true;
  }

  /// A copy of a show of the library, named `<name> <copyWord>` (numbered
  /// when taken). Returns the new show's id, or null.
  Future<String?> duplicateShow(String id, String copyWord) async {
    final entry = _recent.where((e) => e.id == id).firstOrNull;
    final file = entry == null ? null : await library.load(id);
    if (entry == null || file == null) return null;
    final now = eventLog.now();
    final copy = ShowFile.decode(file.encode())
      ..name = _freeName('${entry.name} $copyWord')
      ..created = now.toUtc()
      ..modified = now.toUtc();
    var newId = 'show-${now.toUtc().microsecondsSinceEpoch}';
    while (_recent.any((e) => e.id == newId)) {
      newId = '$newId-2';
    }
    try {
      await library.save(entry.copyWith(id: newId, name: copy.name, modified: now), copy);
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'duplicate show: $e', e);
      return null;
    }
    await _reloadLibrary();
    notifyListeners();
    return newId;
  }

  /// A show whose file is gone: the user picks the file ("Suchen …"); its
  /// content becomes the show's file again. Nothing is sent to any amp.
  Future<ShowFileOpen> relinkShow(String id) async {
    final entry = _recent.where((e) => e.id == id).firstOrNull;
    if (entry == null) return ShowFileOpen.invalid;
    PickedFile? picked;
    try {
      picked = await showFiles.open();
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'find show file: $e', e);
      return ShowFileOpen.invalid;
    }
    if (picked == null) return ShowFileOpen.cancelled;
    final file = _decodePicked(picked);
    if (file == null) return _lastDecodeResult;
    final now = eventLog.now();
    try {
      await library.save(
        ShowEntry(
          id: id,
          name: file.name,
          modified: now,
          ampCount: file.amps.length,
          groupCount: file.groups.length,
          sceneCount: file.scenes.length,
          hosts: [for (final a in file.amps) ?a.host],
          dismissedHints: entry.dismissedHints,
          // Offline first, as every show file the user brings in (U7).
          offline: file.amps.every((a) => a.host != null),
        ),
        file,
      );
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'find show file: $e', e);
      return ShowFileOpen.invalid;
    }
    eventLog.add(
      EventKind.showOpened,
      EventSeverity.info,
      detail: '${file.name} (${picked.name})',
      subject: LogSubject(name: file.name),
    );
    await _reloadLibrary();
    notifyListeners();
    return ShowFileOpen.opened;
  }

  /// Puts an earlier version of a show back (the open show is closed
  /// first) and opens it offline; what the show was until now stays as a
  /// version. Nothing is sent to any amp.
  Future<bool> restoreShowVersion(String id, String key) async {
    if (_show?.id == id) await closeShow();
    final entry = _recent.where((e) => e.id == id).firstOrNull;
    final file = await library.loadVersion(id, key);
    if (entry == null || file == null) {
      const why = 'show version cannot be read';
      _fileProblem(ProblemCode.fileShowInvalid, why, why);
      return false;
    }
    final now = eventLog.now();
    file
      ..name = entry.name
      ..modified = now.toUtc();
    try {
      await _saveOffline(id, file, now, dismissedHints: entry.dismissedHints, keepVersion: true);
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'restore show version: $e', e);
      return false;
    }
    eventLog.add(
      EventKind.showRestored,
      EventSeverity.info,
      detail: '${file.name}: $key',
      subject: LogSubject(name: file.name),
    );
    await _reloadLibrary();
    return openShow(id);
  }

  /// Saves a show the user brings in; it opens offline (U7).
  Future<void> _saveOffline(
    String id,
    ShowFile file,
    DateTime modified, {
    Set<String> dismissedHints = const {},
    bool keepVersion = false,
  }) {
    _standInHosts(file);
    return library.save(
      ShowEntry(
        id: id,
        name: file.name,
        modified: modified,
        ampCount: file.amps.length,
        groupCount: file.groups.length,
        sceneCount: file.scenes.length,
        hosts: [for (final a in file.amps) ?a.host],
        dismissedHints: dismissedHints,
        offline: file.amps.isNotEmpty,
      ),
      file,
      keepVersion: keepVersion,
    );
  }

  /// All shows of the library in one file (backup, move to another
  /// computer). How many went in and how many could not be read; null when
  /// cancelled or when the file could not be written (problem list).
  Future<({int shows, int unreadable})?> exportAllShows(String name) async {
    await saveShow();
    final shows = <ShowFile>[];
    var unreadable = 0;
    for (final e in _recent) {
      final f = await library.load(e.id);
      f == null ? unreadable++ : shows.add(f);
    }
    if (shows.isEmpty) return null;
    try {
      final where = await showFiles.saveAllShows(
        ShowLibrary.fileNameOf(name, extension: showArchiveExtension),
        Uint8List.fromList(utf8.encode(ShowArchive.encode(shows, exported: eventLog.now()))),
      );
      return where == null ? null : (shows: shows.length, unreadable: unreadable);
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'export all shows: $e', e);
      return null;
    }
  }

  /// Adds the shows of such a file to the library. One that is there
  /// already is skipped, a taken name gets a number. Null when cancelled;
  /// throws [ShowFormatException] for another kind of file.
  Future<({int added, int known, int renamed, int unreadable})?> importAllShows() async {
    final picked = await showFiles.openAllShows();
    if (picked == null) return null;
    if (picked.bytes.length > showArchiveMaxBytes) throw ShowFormatException('file too large');
    final String text;
    try {
      text = utf8.decode(picked.bytes);
    } on FormatException {
      throw ShowFormatException('not text');
    }
    final read = ShowArchive.decode(text);
    await saveShow();
    // Without the time and the stand-in IPs of amps that had none.
    String content(ShowFile f) {
      final c = ShowFile.decode(f.encode())..modified = null;
      _standInHosts(c);
      return c.encode();
    }

    final there = {for (final e in _recent) e.id: await library.load(e.id)};
    final known = {
      for (final f in there.values)
        if (f != null) content(f),
    };
    final now = eventLog.now();
    var added = 0;
    var skipped = 0;
    var renamed = 0;
    final base = now.toUtc().microsecondsSinceEpoch;
    try {
      for (final (i, f) in read.shows.indexed) {
        if (!known.add(content(f))) {
          skipped++;
          continue;
        }
        final name = _freeName(f.name);
        if (name != f.name) renamed++;
        f.name = name;
        await _saveOffline('show-$base-$i', f, f.modified ?? now);
        await _reloadLibrary();
        added++;
      }
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'import shows: $e', e);
    }
    notifyListeners();
    return (added: added, known: skipped, renamed: renamed, unreadable: read.unreadable);
  }

  /// Shows the show file of [id] in Finder, Explorer or the Files app.
  Future<bool> revealShow(String id) async {
    final path = await library.pathOf(id);
    if (path == null) return false;
    try {
      return await showFiles.reveal(path);
    } on Object catch (e) {
      _fileProblem(ProblemCode.fileIo, 'reveal show file: $e', e);
      return false;
    }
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

  /// Rated output voltage of an amp from its data sheet (class check,
  /// app-side only). Null clears it.
  bool setRatedVrms(String host, double? volts) {
    final f = _fleet;
    final s = _show;
    if (f == null || s == null || _uiLocked) return false;
    final ok = s.setRatedVrms(f, host, volts);
    if (ok) notifyListeners();
    return ok;
  }

  double? ratedVrmsOf(String host) => _show?.ratedVrmsOf(host);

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
    clipboard.clear();
    groups.reset();
    scenes.reset();
    showSync.reset();
    if (old != null) {
      old.removeListener(notifyListeners);
      await old.shutdown();
    }
    _mode = mode;
    _transportError = null;
    _transportProblem = null;
    eventLog.add(switch (mode) {
      AppMode.demo => EventKind.modeDemo,
      AppMode.live => EventKind.modeLive,
      AppMode.offline => EventKind.modeOffline,
    }, EventSeverity.info);
    Fleet? next;
    if (mode == AppMode.demo) {
      next = fleetFactory.demo();
    } else if (mode == AppMode.offline) {
      next = fleetFactory.offline([...?_show?.show.amps]);
    } else {
      try {
        next = await fleetFactory.live();
        if (hostSystem != null) next.setBroadcastTargets(ampBroadcastTargets);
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
      // An active "mute all" saved with the show carries on: returning amps
      // are muted at once (DECISIONS 17). Offline nothing is sent.
      final record = _show?.show.muteAll;
      if (record != null && mode != AppMode.offline) {
        _muteAllSince = record.since.toLocal();
        next.loadMuteAll({
          for (final e in record.before.entries) ?_show!.show.ampOrNull(e.key)?.host: e.value,
        });
      }
      // Live without a known amp: show the discovery list right away.
      if (mode == AppMode.live && next.devices.isEmpty) next.setDiscoveryOpen(true);
    }
    _fleet = next;
    notifyListeners();
  }

  void _logHealth(FleetDevice d, FleetHealth from, FleetHealth to) {
    if (to == FleetHealth.inSync) d.confirmedAt = eventLog.now();
    // Only an amp that comes back: a channel the user makes loud again on
    // purpose while all is muted stays loud.
    if (!from.answers && d.controllable && (_fleet?.muteAllActive ?? false)) {
      unawaited(_muteJoining(d));
    }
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
      FleetHealth.deviating when d.onlyPeakUnverified => (
        EventKind.devicePeakUnverified,
        EventSeverity.warning,
      ),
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
      host: d.host,
      detail: problem?.technical ?? d.state?.error,
      code: problem?.code,
    );
  }

  /// A channel problem came or went (protection, temperature, open load):
  /// one line each in the log ("Delay L · Kanalschutz aktiv").
  void _logChannelProblem(ActiveProblem p) => eventLog.addProblem(
    p.problem,
    device: p.deviceName,
    host: p.host,
    subject: LogSubject(channel: p.channel, io: p.io),
  );

  void _logChannelProblemEnded(ActiveProblem p) => eventLog.add(
    EventKind.problemEnded,
    EventSeverity.info,
    device: p.deviceName,
    host: p.host,
    code: p.code,
    detail: p.problem.technical,
    subject: LogSubject(channel: p.channel, io: p.io),
  );

  void _logProblem(FleetDevice? d, AppProblem p) =>
      eventLog.addProblem(p, device: d?.displayName, host: d?.host);

  void _logWrite(
    FleetDevice d,
    FleetWriteKind kind,
    LogSubject what,
    String technical,
    ParameterWriteResult r,
  ) {
    if (r.ok) d.confirmedAt = eventLog.now();
    final EventKind ev;
    final EventSeverity sev;
    if (kind == FleetWriteKind.muteAll || kind == FleetWriteKind.unmuteAll) {
      ev = kind == FleetWriteKind.muteAll ? EventKind.muteAll : EventKind.unmuteAll;
      sev = r.ok ? EventSeverity.info : EventSeverity.warning;
      eventLog.add(
        ev,
        sev,
        device: d.displayName,
        host: d.host,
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
        host: d.host,
        detail: technical,
        subject: what,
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
      host: d.host,
      detail: '$technical$attempts$why',
      code: r.ok ? null : r.problem?.code,
      subject: what,
    );
  }

  void _logFirWrite(FleetDevice d, FirWriteResult r) {
    final out = 'Out ${r.channel + 1}';
    if (r.ok) {
      eventLog.add(
        r.operation == 'remove' ? EventKind.firRemoved : EventKind.firLoaded,
        EventSeverity.info,
        device: d.displayName,
        host: d.host,
        detail: r.operation == 'remove' ? out : '$out "${d.firs[r.channel]?.filter?.name ?? ''}"',
        subject: LogSubject(
          channel: r.channel,
          io: ChannelIo.output,
          block: LogBlock.fir,
          name: r.operation == 'remove' ? null : d.firs[r.channel]?.filter?.name,
        ),
      );
      return;
    }
    eventLog.add(
      EventKind.firFailed,
      EventSeverity.warning,
      device: d.displayName,
      host: d.host,
      detail: '$out ${r.operation}: ${r.error ?? 'not verified'}',
      code: r.problem?.code,
      subject: LogSubject(channel: r.channel, io: ChannelIo.output, block: LogBlock.fir),
    );
  }

  void _logReconnected(FleetDevice d, List<ExternalChange> changes) {
    eventLog.add(EventKind.deviceOnline, EventSeverity.info, device: d.displayName, host: d.host);
    _logExternalChanges(d, changes);
  }

  void _logExternalChanges(FleetDevice d, List<ExternalChange> changes) {
    for (final c in changes) {
      eventLog.add(
        EventKind.changedOnDevice,
        EventSeverity.info,
        device: d.displayName,
        host: d.host,
        detail: '${c.parameter.name}: ${c.oldValue} → ${c.newValue}',
        subject: LogSubject.ofValues({c.parameter: c.newValue}),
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
  /// Muting works on every lock level, also Gesperrt (DECISIONS 17: the
  /// emergency action); unmuting ("Alle wieder laut") needs Betrieb or
  /// Bearbeiten. Not offline (nothing is sent). The state is saved with
  /// the show right away.
  Future<List<FleetMuteResult>> muteAll({bool muted = true}) async {
    final f = _fleet;
    if (f == null || _mode == AppMode.offline || (!muted && operateLocked)) return const [];
    if (muted && !f.muteAllActive) _muteAllSince = eventLog.now();
    final r = await f.muteAll(muted: muted);
    _reportMuteResults(r, muted: muted);
    _saveMuteAll();
    return r;
  }

  /// Writes the active "mute all" into the show (or removes it) and saves
  /// at once, so a crash or restart keeps it (DECISIONS 17).
  void _saveMuteAll() {
    final s = _show;
    final f = _fleet;
    if (s == null || f == null || _mode == AppMode.offline) return;
    final MuteAllRecord? next;
    if (f.muteAllActive) {
      next = MuteAllRecord(
        since: (_muteAllSince ?? eventLog.now()).toUtc(),
        before: {
          for (final e in f.muteSnapshot.entries)
            if (s.ampOf(e.key) case final a?) a.id: List.of(e.value),
        },
      );
    } else {
      next = null;
    }
    final had = s.show.muteAll;
    if (had == null && next == null) return;
    s.show.muteAll = next;
    s.dirty = true;
    if (!s.demo) unawaited(saveShow());
  }

  /// An amp reached while "mute all" is active is muted at once (safer, no
  /// question, logged; DECISIONS 17).
  Future<void> _muteJoining(FleetDevice d) async {
    final f = _fleet;
    if (f == null || !f.muteAllActive || _mode == AppMode.offline) return;
    final r = await f.muteJoining(d.host);
    if (r == null) return;
    eventLog.add(
      EventKind.muteAllJoined,
      r.ok ? EventSeverity.info : EventSeverity.warning,
      device: d.displayName,
      host: d.host,
      detail: r.ok ? null : (r.error ?? 'deviating'),
      code: r.ok ? null : r.problem?.code,
    );
    if (!r.ok) _reportMuteResults([r], muted: true);
    _saveMuteAll();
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

  /// Unmute after mute all: restores the previous mute states. Needs
  /// Betrieb or Bearbeiten (restore from Gesperrt needs unlocking first).
  Future<List<FleetMuteResult>> restoreMutes() async {
    if (operateLocked || _mode == AppMode.offline) return const [];
    final r = await _fleet?.restoreMutes() ?? const <FleetMuteResult>[];
    if (r.isNotEmpty) eventLog.add(EventKind.mutesRestored, EventSeverity.info);
    _reportMuteResults(r, muted: false);
    _saveMuteAll();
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
    eventLog.add(
      EventKind.hostAdded,
      EventSeverity.info,
      host: h,
      detail: h,
      subject: LogSubject(name: h),
    );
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
    eventLog.add(
      EventKind.hostMoved,
      EventSeverity.info,
      device: label,
      host: to,
      detail: '$from → $to',
      subject: LogSubject(name: '$from → $to'),
    );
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
              host: c.currentHost,
              detail: '$what (${c.currentHost})',
              subject: LogSubject(name: what),
            );
          case NetworkChangeOutcome.appliedUnverified:
            eventLog.add(
              EventKind.networkChanged,
              EventSeverity.warning,
              device: name,
              host: c.currentHost,
              detail: '$what (${c.currentHost}), not read back',
              subject: LogSubject(name: what),
            );
          case NetworkChangeOutcome.reverted:
            eventLog.add(
              EventKind.networkReverted,
              EventSeverity.warning,
              device: name,
              host: c.currentHost,
              detail: c.currentHost,
            );
          case NetworkChangeOutcome.notFound || NetworkChangeOutcome.failed || null:
            eventLog.add(
              EventKind.networkNotFound,
              EventSeverity.error,
              device: name,
              host: host,
              detail: what,
              code: c.problem?.code,
              subject: LogSubject(name: what),
            );
        }
      },
    );
    unawaited(change.run());
    return change;
  }

  /// Removes an amp from the show (live mode). Nothing changes on the amp
  /// (it keeps playing); the show loses its channels, its group
  /// memberships and its scene snapshots. One undo step brings it all back
  /// (show only, nothing is sent; DECISIONS 16).
  void removeManualHost(String host) {
    final s = _show;
    final f = _fleet;
    final label = f?.device(host)?.label;
    final name = f?.device(host)?.displayName ?? host;
    final removed = s?.removeHost(host);
    if (_mode == AppMode.live) f?.removeHost(host);
    eventLog.add(
      EventKind.hostRemoved,
      EventSeverity.info,
      host: host,
      detail: host,
      subject: LogSubject(name: host),
    );
    if (removed != null && f != null) {
      f.history.record(
        UndoStep.showOnly(
          name: name,
          what: UndoWhat.removeAmp,
          onTravel: (undo) {
            final session = _show;
            if (session == null) return;
            if (undo) {
              session.restoreRemoved(removed);
              if (_mode == AppMode.live) _fleet?.addHost(host).label ??= label;
            } else {
              session.removeHost(host);
              if (_mode == AppMode.live) _fleet?.removeHost(host);
            }
            groups.showEdited();
            notifyListeners();
          },
        ),
      );
    }
    groups.showEdited();
    notifyListeners();
  }

  /// What "Aus der Show entfernen" takes from the show (mac_60f): per
  /// group the number of this amp's channels in it, and the scenes that
  /// hold a snapshot of it.
  RemovalPreview removalPreview(String host) {
    final s = _show;
    final amp = s?.ampOf(host);
    if (s == null || amp == null) return const RemovalPreview(groups: {}, scenes: []);
    return RemovalPreview(
      groups: {
        for (final g in s.show.groups)
          if (g.members.any((m) => m.ampId == amp.id))
            g.name: g.members.where((m) => m.ampId == amp.id).length,
      },
      scenes: [
        for (final sc in s.show.scenes)
          if (sc.amps.containsKey(amp.id)) sc.name,
      ],
    );
  }

  /// Asks [host] once whether an amp answers there (DECISIONS 16,
  /// mac_60d/e): only the discovery probe goes out, nothing is written and
  /// the address is not kept. Null when nothing answered.
  Future<DiscoveredDevice?> probeHost(String host) async {
    final f = _fleet;
    final h = host.trim();
    if (f == null || !DeviceDiscovery.isValidIpv4(h)) return null;
    final found = await f.discovery.scan(also: [h]);
    return found.where((d) => d.host == h && d.answered).firstOrNull;
  }

  /// [host] is already in the show.
  bool hasHost(String host) => _show?.hosts.contains(host.trim()) ?? false;

  void updateSettings(AppSettings next) {
    if (next == _settings) return;
    final network = next.ampNetwork != _settings.ampNetwork;
    _settings = next;
    unawaited(settingsStore.save(next));
    if (network) {
      _applyBroadcastTargets();
      // Search at once on the new connection.
      if (_mode == AppMode.live) _fleet?.scan();
    }
    notifyListeners();
  }

  /// Switches the operating lock (DECISIONS 10). Stricter levels are
  /// instant; the UI asks for a 2 s hold before going back to Bearbeiten.
  void setLevel(OperatingLevel next) {
    if (next == _level) return;
    _level = next;
    eventLog.add(switch (next) {
      OperatingLevel.edit => EventKind.uiUnlocked,
      OperatingLevel.operate => EventKind.uiOperate,
      OperatingLevel.locked => EventKind.uiLocked,
    }, EventSeverity.info);
    notifyListeners();
  }

  /// Gesperrt: view only, mute all still works.
  void lockUi() => setLevel(OperatingLevel.locked);

  /// Back to Bearbeiten (after the 2 s hold).
  void unlockUi() => setLevel(OperatingLevel.edit);

  /// Stops every timer and closes the network. Tests await this before
  /// they end.
  Future<void> shutdown() async {
    _autosave?.cancel();
    _autosave = null;
    _interfaceTimer?.cancel();
    _interfaceTimer = null;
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
    clipboard.dispose();
    groups.dispose();
    scenes.dispose();
    showSync.dispose();
    speakerPresets.dispose();
    unawaited(shutdown());
    super.dispose();
  }
}

/// Result of clearing the slot names of one amp, with the show scenes saved
/// again afterwards and those that were not (the amp holds another state).
class SlotClearOutcome {
  const SlotClearOutcome({
    required this.result,
    this.resaved = const [],
    this.notResaved = const [],
  });

  final PresetSlotResult result;
  final List<String> resaved;
  final List<String> notResaved;
}

/// See [AppController.removalPreview].
class RemovalPreview {
  const RemovalPreview({required this.groups, required this.scenes});

  /// Group name -> channels of the amp in it.
  final Map<String, int> groups;

  /// Scene names that hold a snapshot of the amp.
  final List<String> scenes;
}
