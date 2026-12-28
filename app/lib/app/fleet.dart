import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'event_log.dart' show LogBlock, LogSubject;
import 'undo_history.dart';

/// One amp the app opened (manual IP, or picked from the discovery list),
/// with its monitor and parameter model once the discovery reply told the
/// platform.
class FleetDevice {
  FleetDevice(this.host, {required this.addedAt});

  final String host;
  Duration addedAt;

  /// Optional user label (set by `AppController.renameAmp`).
  String? label;

  /// Wall-clock time the amp last confirmed the app's values (a verified
  /// write, or the state read that brought it in sync). The pages' header
  /// says "Am Amp bestätigt · 14:03" (design v4 save model). Set by
  /// `AppController`; null before the first confirmation.
  DateTime? confirmedAt;
  DiscoveryInfo? info;
  DeviceMonitor? monitor;
  DeviceState? state;

  /// Latest heartbeat values. A new snapshot notifies only
  /// [telemetryListenable], not the fleet, so a heartbeat (5 Hz per amp)
  /// repaints the live values of this amp and nothing else.
  TelemetrySnapshot? get telemetry => _telemetry.value;
  set telemetry(TelemetrySnapshot? t) {
    for (final c in t?.channels ?? const <ChannelTelemetry>[]) {
      if (c.loadEstimateOhm != null &&
          c.status.condition != ChannelCondition.openLoad &&
          c.channel >= 0 &&
          c.channel < _hadLoad.length) {
        _hadLoad[c.channel] = true;
      }
    }
    _telemetry.value = t;
  }

  /// Per output: a load was measured (current above 0.1 A) since the app
  /// connected. Open load on such a channel is a lost load (a warning);
  /// on a channel that never had one it is only a hint (DECISIONS 9,
  /// derived; confirm open-load detection on a device).
  bool hadLoad(int channel) => channel >= 0 && channel < _hadLoad.length && _hadLoad[channel];
  final List<bool> _hadLoad = List.filled(4, false);
  final ValueNotifier<TelemetrySnapshot?> _telemetry = ValueNotifier(null);

  /// Notifies on every new heartbeat snapshot of this amp.
  ValueListenable<TelemetrySnapshot?> get telemetryListenable => _telemetry;

  /// Verified writes and the parameter model (read-back values). Null
  /// before the discovery reply and for unsupported devices.
  ParameterController? parameters;

  /// No discovery reply within [MonitorConfig.offlineAfter] after adding.
  bool noAnswer = false;

  /// Why this app does not control the device (unknown platform, firmware
  /// or layout), or null. Nothing is sent to such a device.
  AppProblem? supportProblem;

  /// FIR of each output as last read from the device, by channel (U4). The
  /// FIR is not part of the state image: it is read when its panel opens.
  final Map<int, FirReadResult> firs = {};

  /// Why the last FIR read of a channel failed, by channel.
  final Map<int, AppProblem> firReadProblems = {};

  /// Result of the last FIR load or remove, by channel.
  final Map<int, FirWriteResult> firResults = {};

  /// The FIR in place before the last load or remove, by channel; the panel
  /// offers to load it again (undo with the same confirmation, addendum 8).
  final Map<int, FirFilter> firBefore = {};

  /// Outputs with a FIR read or transfer running.
  final Map<int, FirActivity> firActivity = {};

  /// Device info (serial, run time; newer platform, function 71) as last
  /// read, and why the last read failed (U5).
  DeviceInfo? deviceInfo;
  AppProblem? deviceInfoProblem;
  bool deviceInfoReading = false;

  /// Network setup (newer platform, function 4) as last read, and why the
  /// last read failed (U8). The network setup dialog needs it as the
  /// setup to go back to.
  NetworkConfig? networkConfig;
  AppProblem? networkProblem;
  bool networkReading = false;

  /// Scene slot directory as last read, why the last read failed, and
  /// whether a read runs (U7).
  SceneDirectory? sceneDirectory;
  AppProblem? sceneDirectoryProblem;
  bool sceneDirectoryReading = false;

  /// A scene save, recall or import runs on this amp (U7).
  SceneJob? sceneJob;

  /// The amp's own name (customer name, function 60, newer platform) as
  /// last read back, why the last read or write failed, and whether a
  /// write runs. Not part of the state image (design v4 amp page).
  String? customerName;
  AppProblem? customerNameProblem;
  bool customerNameBusy = false;

  /// Identify ("wink") as last read back; null before the first read.
  bool? identify;
  AppProblem? identifyProblem;
  bool identifyBusy = false;
  IdentifyControl? _identify;

  /// True while this app turned identify on and the auto-off timer runs.
  bool get identifyTimerRunning => _identify?.active ?? false;

  /// The platform has identify, device info and customer name (newer
  /// platform only).
  bool get hasDeviceFunctions => switch (parameters?.adapter) {
    final StateImageAdapter a => a.hasDeviceFunctions,
    _ => false,
  };

  /// The platform has the RMS limiter auto flag (newer platform only).
  bool get supportsRmsAuto => switch (parameters?.adapter) {
    final StateImageAdapter a => a.supportsRmsAuto,
    _ => false,
  };

  /// Failed transactions in a row (no answer, refused send); reset by any
  /// confirmed write. See [Fleet.commFailuresBeforeError].
  int _commFailuresInRow = 0;

  final List<StreamSubscription<Object?>> _subs = [];
  bool _wasOffline = false;

  String get displayName => label ?? info?.name ?? host;

  PlatformGeneration? get generation => info?.identity.generation;
  DeviceIdentity? get identity => info?.identity;

  /// Overall state as the UI shows it (section 7.2).
  FleetHealth get health {
    if (supportProblem != null) return FleetHealth.unsupported;
    final s = state;
    if (s != null) {
      final h = FleetHealth.fromDevice(s.health);
      // Online but the first state read is still on its way: the values
      // are not known yet, so the card stays "connecting" (spec 4).
      if (h != FleetHealth.offline &&
          h != FleetHealth.unsupported &&
          parameters != null &&
          parameters!.store.image == null) {
        return FleetHealth.connecting;
      }
      return h;
    }
    return noAnswer ? FleetHealth.noAnswer : FleetHealth.connecting;
  }

  /// Quick controls are usable: online, state known, not locked.
  bool get controllable {
    final h = health;
    return parameters?.store.image != null &&
        h != FleetHealth.offline &&
        h != FleetHealth.locked &&
        h != FleetHealth.connecting &&
        h != FleetHealth.noAnswer &&
        h != FleetHealth.unsupported;
  }

  /// Read-back value of [p], or null before the first read.
  Object? value(DeviceParameter p) => parameters?.store.valueOf(p);

  ParameterSyncState stateOf(DeviceParameter p) =>
      parameters?.store.stateOf(p) ?? ParameterSyncState.unknown;

  /// Value this app sent for [p] that the amp has not confirmed (a
  /// deviating parameter keeps it for "Erneut senden"), or null.
  Object? targetOf(DeviceParameter p) => parameters?.store.entry(p).target;

  double? outputVolume(int ch) => value(DeviceParameter.volume(ch, ChannelIo.output)) as double?;
  bool? outputMuted(int ch) => value(DeviceParameter.mute(ch, ChannelIo.output)) as bool?;
  bool? get standby => value(DeviceParameter.standby) as bool?;
  String? get sceneName => value(DeviceParameter.sceneName) as String?;
  String? speakerName(int ch) => value(DeviceParameter.speakerName(ch)) as String?;

  /// Read-back value of an input or output channel's level, mute, delay.
  double? volume(int ch, ChannelIo io) => value(DeviceParameter.volume(ch, io)) as double?;
  bool? muted(int ch, ChannelIo io) => value(DeviceParameter.mute(ch, io)) as bool?;
  double? delay(int ch, ChannelIo io) => value(DeviceParameter.delay(ch, io)) as double?;
  String? sourceName(int ch) => value(DeviceParameter.sourceName(ch)) as String?;

  /// Why this app cannot write [p] on this amp, or null when it can.
  /// Writability does not depend on the moment (offline, locked): that is
  /// [controllable].
  WriteBlock? writeBlock(DeviceParameter p) {
    final g = generation;
    if (p.writePathOn(g ?? PlatformGeneration.unknown) == WritePath.readOnly) {
      return WriteBlock.ownEditor;
    }
    if (p.newerPlatformOnly && g != PlatformGeneration.v119) return WriteBlock.notOnPlatform;
    // The newer platform does not take these fields from an import (emulator,
    // KnownIssue.importIgnoresFields) and has no known single command.
    if (g == PlatformGeneration.v119 &&
        p.writePathOn(g!) == WritePath.stateImport &&
        PresetV119.importIgnores(p.offset)) {
      return WriteBlock.notTakenByImport;
    }
    // The older platform stores the input priorities but its firmware never
    // reads them (E2 analysis, emulator): there is no switching on signal
    // loss to set up, so they are not offered.
    if (g == PlatformGeneration.v118 && _priorityKinds.contains(p.kind)) {
      return WriteBlock.notOnPlatform;
    }
    return null;
  }

  static const Set<ParameterKind> _priorityKinds = {
    ParameterKind.priorityFirst,
    ParameterKind.prioritySecond,
    ParameterKind.priorityBackup,
    ParameterKind.priorityThreshold,
  };

  /// True if this amp switches between sources on signal loss (input
  /// priorities and the source "automatic"). The older platform's firmware
  /// never reads its priority bytes (E2 analysis, emulator), and without an
  /// audio card there is nothing to switch to. An amp that is set to
  /// automatic anyway keeps showing its settings.
  bool get hasFailover =>
      writeBlock(DeviceParameter.priorityFirst(0)) != WriteBlock.notOnPlatform &&
      (offeredSources.length > 1 ||
          [for (var ch = 0; ch < 4; ch++) value(DeviceParameter.source(ch))]
              .any((v) => v is int && InputSource.isAutomatic(v)));

  /// Value ranges of this amp's encoders (app-side placeholders).
  ChannelLimits get limits => parameters?.commands.limits ?? const ChannelLimits();

  /// Input source codes ([InputSource]) this amp offers (UI spec 10). Older
  /// platform: analog and AES; its Dante block has no hardware. Newer
  /// platform: analog plus what the interface digit of the name announces
  /// ([DeviceIdentity.cardSources]).
  List<int> get offeredSources => switch (generation) {
    PlatformGeneration.v119 => [
      InputSource.analog,
      ...identity?.cardSources ?? const [InputSource.network, InputSource.aes],
    ],
    _ => const [InputSource.analog, InputSource.aes],
  };

  /// Limiter maxima of output [ch] as the amp stores them (from its gain
  /// class), or null while unknown or not plausible.
  ClassMaximum? classMaximum(int ch) {
    final image = parameters?.store.image;
    return image == null ? null : ClassMaximum.fromImage(image, ch);
  }

  /// Whether output [ch] can be switched to [mode]: a 70 V or 100 V line
  /// needs that much RMS voltage from the amp. True while the maximum is
  /// unknown, and always for the mode the output already has.
  bool offersOutputMode(int ch, OutputMode mode) {
    if (value(DeviceParameter.outputMode(ch)) == mode.code) return true;
    final max = classMaximum(ch)?.rmsVolts;
    final line = mode.lineVolts;
    return max == null || line == null || ChannelLimits.canDriveLine(line, max);
  }

  /// How output pair [pair] (0 = outputs 1+2, 1 = 3+4) works together, as
  /// the amp stores it. Null while unknown or for a value without a known
  /// meaning.
  PairMode? pairMode(int pair) => switch (value(DeviceParameter.bridge(pair))) {
    final int v => PairMode.fromCode(v),
    _ => null,
  };

  /// Whether output pair [pair] is bridged, null while unknown.
  bool? bridged(int pair) => switch (pairMode(pair)) {
    null => null,
    final m => m == PairMode.bridged,
  };

  /// The amp counts as deviating only because a peak limiter could not be
  /// checked: no value differs from what was sent.
  bool get onlyPeakUnverified =>
      health == FleetHealth.deviating && (state?.deviatingCount ?? 0) == 0;

  /// [p] can be written right now.
  bool canWrite(DeviceParameter p) => controllable && writeBlock(p) == null;

  /// True if any output shows voltage or signal in the latest telemetry.
  bool get carriesSignal =>
      telemetry?.channels.any((c) => (c.outputVoltage ?? 0) > 0.5 || (c.signalLevel ?? 0) > 0.01) ??
      false;

  /// Output [ch] carries signal right now (same rule as [carriesSignal]).
  bool carriesSignalOn(int ch) {
    final c = telemetry?.channels.elementAtOrNull(ch);
    return c != null && ((c.outputVoltage ?? 0) > 0.5 || (c.signalLevel ?? 0) > 0.01);
  }
}

/// Why a parameter cannot be written on an amp (see [FleetDevice.writeBlock]).
enum WriteBlock {
  /// Written by its own editor (filters, limiters, output mode).
  ownEditor,

  /// Only the other platform has this parameter.
  notOnPlatform,

  /// This platform does not take the field from an import and no single
  /// command is known for it (newer platform: scene name; priorities and
  /// the rotary lock have single commands there since M11; older platform:
  /// rotary lock).
  notTakenByImport,
}

/// A FIR operation running on one output.
enum FirActivity { reading, loading, removing }

/// A scene operation running on one amp (U7).
enum SceneJob { saving, recalling, importing, clearing, exporting }

/// What a control did, for the event log.
enum FleetWriteKind {
  volume,
  mute,
  standby,
  muteAll,
  unmuteAll,
  channel,
  eq,
  fir,
  group,
  undo,
  redo,
}

/// Result of mute all / unmute all for one amp.
class FleetMuteResult {
  FleetMuteResult(this.device, this.result, {this.error, AppProblem? problem})
    : problem = (result?.ok ?? false) ? null : (problem ?? result?.problem);
  final FleetDevice device;
  final ParameterWriteResult? result;
  final String? error;

  /// Why this amp was not muted/unmuted, or null when it was.
  final AppProblem? problem;
  bool get ok => result?.ok ?? false;
}

/// [DeviceHealth] plus the states before a monitor exists.
enum FleetHealth {
  noAnswer,
  unsupported,
  offline,
  connecting,
  locked,
  error,
  deviating,
  sending,
  telemetryStale,
  inSync;

  static FleetHealth fromDevice(DeviceHealth h) => switch (h) {
    DeviceHealth.unsupported => unsupported,
    DeviceHealth.offline => offline,
    DeviceHealth.connecting => connecting,
    DeviceHealth.locked => locked,
    DeviceHealth.error => error,
    DeviceHealth.deviating => deviating,
    DeviceHealth.sending => sending,
    DeviceHealth.telemetryStale => telemetryStale,
    DeviceHealth.inSync => inSync,
  };

  /// The amp answers and takes changes in this state (its values are read
  /// and nobody has it locked).
  bool get answers => switch (this) {
    noAnswer || unsupported || offline || connecting || locked => false,
    error || deviating || sending || telemetryStale || inSync => true,
  };

  /// Lower index = worse; used for the fleet sync summary.
  int get rank => switch (this) {
    error => 0,
    noAnswer => 1,
    offline => 2,
    unsupported => 3,
    locked => 4,
    deviating => 5,
    telemetryStale => 6,
    connecting => 7,
    sending => 8,
    inSync => 9,
  };
}

/// The set of amps the app talks to over one transport: discovery for the
/// platform, then one [DeviceMonitor] per amp. Connecting only reads
/// (principle 6): nothing here writes a parameter.
///
/// Live mode runs it on UDP, demo mode on the simulated network
/// ([DemoFleet]); the code path is the same.
class Fleet extends ChangeNotifier {
  Fleet({
    required this.transport,
    List<String> broadcastAddresses = const [],
    this.config = const MonitorConfig(),
    Duration Function()? now,
    this.tickInterval = const Duration(seconds: 1),
    this.probeEveryTicks = 4,
    this.parameterConfig = const ParameterControllerConfig(),
  }) : _now = now ?? _stopwatchClock() {
    router = DeviceRouter(transport);
    discovery = DeviceDiscovery(transport, broadcastAddresses: broadcastAddresses, now: _now);
    _discoverySub = discovery.changes.listen(_onDiscovered);
    _problemSubs.add(discovery.problems.listen((p) => onProblem?.call(null, p)));
    final t = transport;
    if (t is TransportHealth) {
      _problemSubs.add(
        (t as TransportHealth).problems.listen((p) {
          _lastNetworkProblem = p;
          onProblem?.call(null, p);
          notifyListeners();
        }),
      );
    }
  }

  final List<StreamSubscription<AppProblem>> _problemSubs = [];
  AppProblem? _lastNetworkProblem;

  /// The socket reported an error or was closed ([ProblemCode.netSocketLost]);
  /// the app shows a banner until the transport is opened again.
  AppProblem? get networkProblem => _lastNetworkProblem;

  static Duration Function() _stopwatchClock() {
    final sw = Stopwatch()..start();
    return () => sw.elapsed;
  }

  final DatagramTransport transport;

  /// Where discovery probes broadcast to (see [setBroadcastTargets]).
  List<String> get broadcastAddresses => discovery.broadcastAddresses;
  final MonitorConfig config;
  final Duration tickInterval;

  /// Probe period in ticks: 4 x 1 s = the observed 4 s rescan interval
  /// ([DeviceDiscovery.observedRescanInterval]).
  final int probeEveryTicks;
  final ParameterControllerConfig parameterConfig;
  final Duration Function() _now;

  late final DeviceRouter router;
  late final DeviceDiscovery discovery;
  late final StreamSubscription<DiscoveredDevice> _discoverySub;

  final Map<String, FleetDevice> _devices = {};
  Timer? _ticker;
  int _ticks = 0;
  bool _disposed = false;

  /// Called when a device's overall state changes (event log).
  void Function(FleetDevice device, FleetHealth from, FleetHealth to)? onHealthChanged;

  /// Called after every quick-control write (event log): [what] names the
  /// values in parts for the user's language, [technical] for diagnostics.
  void Function(
    FleetDevice device,
    FleetWriteKind kind,
    LogSubject what,
    String technical,
    ParameterWriteResult result,
  )?
  onWrite;

  /// Called after every FIR load or remove (event log, problems).
  void Function(FleetDevice device, FirWriteResult result)? onFirWrite;

  /// Called when an amp came back online and was read again (event log).
  void Function(FleetDevice device, List<ExternalChange> changes)? onReconnected;

  /// Called with the changes made outside this app that a [refresh] found.
  void Function(FleetDevice device, List<ExternalChange> changes)? onExternalChanges;

  /// Problems that are not a device state change or a write result: the
  /// socket was lost, a probe or heartbeat could not be sent, a heartbeat
  /// was unreadable (event log; [device] is null for network problems).
  void Function(FleetDevice? device, AppProblem problem)? onProblem;

  /// Failed transactions in a row before an amp shows as
  /// [FleetHealth.error] with [ProblemCode.devCommError].
  static const int commFailuresBeforeError = 3;

  /// Codes that mean "the amp did not answer or could not be reached".
  static const Set<ProblemCode> commFailureCodes = {
    ProblemCode.writeNoAck,
    ProblemCode.writeNoReadback,
    ProblemCode.netSendFailed,
  };

  /// Undo/redo of the app's own confirmed writes in this session
  /// (addendum 8). Ends with the fleet.
  final UndoHistory history = UndoHistory();

  /// Output mutes of each amp before "mute all", per host (addendum 8,
  /// DECISIONS 17: restore brings them back). Kept until restored; the app
  /// controller saves them with the show.
  final Map<String, List<bool>> _muteSnapshot = {};

  /// "Mute all" is active: set when muting all, cleared when restored (or
  /// unmuted). While active, an amp that comes back is muted at once.
  bool _muteAllActive = false;

  /// Amps that did not confirm the last "mute all" (they may still play).
  final Set<String> _muteUnconfirmed = {};

  /// Amps being muted because they came back during "mute all".
  final Set<String> _joining = {};

  /// A restore (or unmute all) is being sent. Its own health changes must
  /// not count as an amp coming back, or it would be muted again.
  bool _unmuting = false;

  bool _discoveryOpen = false;
  int _probesWhileOpen = 0;

  /// The discovery list is shown: probe (broadcast and manual IPs) every
  /// [probeEveryTicks] ticks, the observed 4 s rescan interval.
  bool get discoveryOpen => _discoveryOpen;

  void setDiscoveryOpen(bool open) {
    if (open == _discoveryOpen) return;
    _discoveryOpen = open;
    _probesWhileOpen = 0;
    if (open) _probe();
    notifyListeners();
  }

  /// Sends one discovery probe now (scan button).
  void scan() {
    _probe();
    notifyListeners();
  }

  void _probe() {
    if (_disposed) return;
    discovery.probe();
    if (_discoveryOpen) _probesWhileOpen++;
  }

  /// Probes sent while the list was open.
  int get probesWhileOpen => _probesWhileOpen;

  /// Every device that answered a probe, newest name first by host.
  List<DiscoveredDevice> get discovered => [
    for (final d in discovery.devices)
      if (d.answered) d,
  ]..sort((a, b) => _hostOrder(a.host).compareTo(_hostOrder(b.host)));

  static int _hostOrder(String host) =>
      host.split('.').fold(0, (v, p) => v * 256 + (int.tryParse(p) ?? 0));

  /// Nothing answered after two probes with the list open (spec 3.1 empty
  /// state).
  bool get discoveryEmpty => _probesWhileOpen >= 2 && discovered.isEmpty;

  /// The opened device that carried [mac] before, at another IP, if any
  /// (same MAC = same amp, spec 3.1).
  FleetDevice? previousHostOf(DiscoveredDevice d) {
    final mac = d.info?.macText;
    if (mac == null) return null;
    for (final f in _devices.values) {
      if (f.host != d.host && f.info?.macText == mac) return f;
    }
    return null;
  }

  List<FleetDevice> get devices => List.unmodifiable(_devices.values);
  FleetDevice? device(String host) => _devices[host];
  Duration now() => _now();

  /// Worst state over all devices, and how many are in it.
  ({FleetHealth health, int count})? get summary {
    if (_devices.isEmpty) return null;
    final worst = _devices.values.map((d) => d.health).reduce((a, b) => a.rank <= b.rank ? a : b);
    return (health: worst, count: _devices.values.where((d) => d.health == worst).length);
  }

  /// Adds a manual IP and probes it. Throws [FormatException] for anything
  /// that is not an IPv4 address; loopback (127.x.x.x) is allowed.
  FleetDevice addHost(String host) {
    final h = host.trim();
    discovery.addManualHost(h);
    final d = _devices.putIfAbsent(h, () => FleetDevice(h, addedAt: _now()));
    discovery.probe();
    notifyListeners();
    return d;
  }

  /// Tries again: a fresh probe, and for an amp that never answered a new
  /// "no answer" window. An offline amp is polled anyway; this only asks
  /// now. Read only.
  void retry(String host) {
    final d = _devices[host];
    if (d == null) return;
    if (d.noAnswer) {
      final from = d.health;
      d.noAnswer = false;
      d.addedAt = _now();
      onHealthChanged?.call(d, from, d.health);
    }
    _probe();
    d.monitor?.refresh();
    notifyListeners();
  }

  void removeHost(String host) {
    final d = _devices.remove(host);
    if (d == null) return;
    _muteSnapshot.remove(host);
    _muteUnconfirmed.remove(host);
    discovery.removeManualHost(host);
    _closeDevice(d);
    notifyListeners();
  }

  void start() {
    if (_ticker != null) return;
    _ticker = Timer.periodic(tickInterval, (_) => _tick());
    discovery.probe();
  }

  void _tick() {
    _ticks++;
    if (_ticks % probeEveryTicks == 0 &&
        (_discoveryOpen || _devices.values.any((d) => d.info == null))) {
      _probe();
    }
    // The list shows "seen n s ago" and the empty state: redraw it.
    var changed = _discoveryOpen;
    for (final d in _devices.values) {
      if (d.info == null && !d.noAnswer && _now() - d.addedAt >= config.offlineAfter) {
        final from = d.health;
        d.noAnswer = true;
        onHealthChanged?.call(d, from, d.health);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void _onDiscovered(DiscoveredDevice found) {
    final d = _devices[found.host];
    final info = found.info;
    if (d == null || info == null || d.monitor != null) {
      // A new reply for the list (status, last seen).
      if (_discoveryOpen) notifyListeners();
      return;
    }
    final from = d.health;
    d.info = info;
    d.noAnswer = false;
    final session = router.session(DeviceAddress(d.host));
    // The adapter first: the newer platform switches the session's
    // packetisation. Unsupported names get no adapter and nothing is sent.
    try {
      final adapter = PlatformAdapters.forDevice(session, info.identity);
      d.parameters = ParameterController(
        adapter,
        store: ParameterStore(
          now: _now,
          parameters: adapter.generation == PlatformGeneration.v119
              ? DeviceParameter.allNewerPlatform
              : DeviceParameter.all,
        ),
        config: parameterConfig,
      );
      d.supportProblem = null;
    } on UnsupportedError catch (e) {
      d.parameters = null;
      d.supportProblem =
          info.identity.supportProblem ??
          AppProblem(ProblemCode.devUnsupportedFirmware, technical: '${e.message}');
    }
    final monitor = DeviceMonitor(session, info.identity.generation, config: config, now: _now);
    d.monitor = monitor;
    d.state = monitor.state;
    d._subs.add(monitor.problems.listen((p) => onProblem?.call(d, p)));
    final params = d.parameters;
    if (params != null) {
      d._subs.add(
        params.store.updates.listen((_) {
          final before = d.health;
          _reportCounts(d);
          if (before != d.health) onHealthChanged?.call(d, before, d.health);
          notifyListeners();
        }),
      );
    }
    d._subs
      ..add(
        monitor.states.listen((s) {
          final before = d.health;
          d.state = s;
          final offline = s.connection == ConnectionState.offline;
          if (d._wasOffline && !offline) {
            // Back online: read everything again, show differences as
            // "changed on device", send nothing (spec 7.2, principle 6).
            final p = d.parameters;
            if (p != null) {
              unawaited(p.refresh().then((c) => onReconnected?.call(d, c)));
            }
          }
          d._wasOffline = offline;
          if (before != d.health) onHealthChanged?.call(d, before, d.health);
          notifyListeners();
        }),
      )
      ..add(
        // Live values listen to the device's own notifier; the fleet (and
        // with it the whole app) is not rebuilt per heartbeat.
        monitor.telemetry.listen((t) => d.telemetry = t),
      );
    onMonitorCreated(d);
    // Nothing is sent to a device this app does not control, not even the
    // heartbeat poll.
    if (d.supportProblem == null) monitor.start();
    if (params != null) {
      // Connecting is read-only: one full state read, then the idle re-read
      // that finds changes made on the device (spec 7.4).
      unawaited(params.refresh());
      params.startIdleRefresh();
    }
    if (from != d.health) onHealthChanged?.call(d, from, d.health);
    notifyListeners();
  }

  /// Hook for [DemoFleet].
  @protected
  void onMonitorCreated(FleetDevice device) {}

  /// Deviating/unverified parameters the demo adds on top of the model.
  @protected
  ({int deviating, int unverified}) extraParameterCounts(FleetDevice device) =>
      (deviating: 0, unverified: 0);

  void _reportCounts(FleetDevice d) {
    final store = d.parameters?.store;
    final m = d.monitor;
    if (store == null || m == null) return;
    final extra = extraParameterCounts(d);
    final deviating = store.inState(ParameterSyncState.deviating).length + extra.deviating;
    final unverified = store.inState(ParameterSyncState.unverified).length + extra.unverified;
    if (m.state.deviatingCount != deviating || m.state.unverifiedCount != unverified) {
      m.reportParameters(deviating: deviating, unverified: unverified);
    }
  }

  /// Re-reports the parameter counts (demo scenario change).
  @protected
  void reportCounts(FleetDevice d) => _reportCounts(d);

  // -- Quick controls (spec 4). Every write is verified by a read-back; the
  // UI shows the read-back value only (principle 1).

  Future<ParameterWriteResult?> setOutputVolume(String host, int ch, double db) =>
      _write(host, FleetWriteKind.volume, {DeviceParameter.volume(ch, ChannelIo.output): db});

  Future<ParameterWriteResult?> setOutputMute(String host, int ch, bool muted) =>
      _write(host, FleetWriteKind.mute, {DeviceParameter.mute(ch, ChannelIo.output): muted});

  Future<ParameterWriteResult?> setStandby(String host, bool standby) =>
      _write(host, FleetWriteKind.standby, {DeviceParameter.standby: standby});

  // -- Dynamics, output and device functions (U5). The engines verify by
  // read-back; the model shows sending / confirmed / deviating.

  /// Writes limiter values of output [ch] (spec 5.5). A value the core
  /// refuses is reported as a failed write; nothing is sent. One undo step,
  /// or part of the step gathered in [into].
  Future<LimiterWriteResult?> setLimiter(
    String host,
    int ch,
    LimiterTarget target, {
    UndoCollector? into,
  }) => _setLimiter(host, ch, target, FleetWriteKind.channel, into: into);

  Future<LimiterWriteResult?> _setLimiter(
    String host,
    int ch,
    LimiterTarget target,
    FleetWriteKind kind, {
    bool record = true,
    UndoCollector? into,
  }) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || target.isEmpty) return null;
    final technical = 'out${ch + 1}.limiter $target';
    final what = LogSubject.ofValues(_limiterValues(ch, target));
    LimiterWriteResult refused(String message, AppProblem? problem) {
      final r = LimiterWriteResult(
        channel: ch,
        ok: false,
        readBackVerified: false,
        rounds: 0,
        error: message,
        problem: problem,
      );
      onWrite?.call(d, kind, what, technical, _asWrite(r.ok, r.error, r.problem));
      return r;
    }

    // Auto on also sets attack and release: every limiter value counts.
    final fields = [for (final k in DeviceParameter.limiterKinds) DeviceParameter.limiter(k, ch)];
    final before = record ? _snapshot(d, fields) : null;

    // The core checks the values before sending and refuses with an
    // exception; ParameterController.setLimiter is async, so the refusal
    // arrives with the future, not at the call.
    final Future<LimiterWriteResult> future;
    try {
      future = p.setLimiter(ch, target);
    } on ValidationException catch (e) {
      return refused(e.message, e.problem);
    }
    notifyListeners();
    final LimiterWriteResult r;
    try {
      r = await future;
    } on ValidationException catch (e) {
      notifyListeners();
      return refused(e.message, e.problem);
    } on UnsupportedError catch (e) {
      notifyListeners();
      return refused(
        '${e.message}',
        AppProblem(ProblemCode.writeBlockedPlatform, technical: '${e.message}'),
      );
    }
    if (_disposed) return r;
    if (r.ok && before != null) _recordChange(d, before, fields, into);
    onWrite?.call(
      d,
      kind,
      what,
      technical,
      _asWrite(r.ok, r.error, r.problem, verified: r.readBackVerified, rounds: r.rounds),
    );
    notifyListeners();
    return r;
  }

  /// The known values of [params] right now.
  static Map<DeviceParameter, Object> _snapshot(FleetDevice d, Iterable<DeviceParameter> params) =>
      {for (final p in params) p: ?d.value(p)};

  /// Records what changed since [before] among [params] as an undo step (or
  /// into [into]).
  void _recordChange(
    FleetDevice d,
    Map<DeviceParameter, Object> before,
    Iterable<DeviceParameter> params,
    UndoCollector? into, {
    Map<int, FirFilter> firBefore = const {},
    Map<int, FirFilter> firAfter = const {},
  }) {
    final after = _snapshot(d, params.where(before.containsKey));
    final known = {for (final k in after.keys) k: before[k]!};
    final changed = UndoStep.changedSince(known, (k) => after[k]);
    if (changed.isEmpty && firBefore.isEmpty) return;
    final step = UndoStep(
      host: d.host,
      deviceName: d.displayName,
      before: {for (final k in changed) k: known[k]!},
      after: {for (final k in changed) k: after[k]!},
      firBefore: firBefore,
      firAfter: firAfter,
    );
    into == null ? history.record(step) : into.add(step);
  }

  /// Records everything gathered in [c] as one undo step named [name] ·
  /// [what]. [onTravel] puts app-side values back (undo) or forward (redo).
  /// When no amp value changed, the step is about the show alone.
  void recordCollected(
    UndoCollector c, {
    required String name,
    required String what,
    void Function(bool undo)? onTravel,
  }) {
    if (_disposed) return;
    if (!c.isEmpty) {
      history.record(UndoStep.compound(name: name, what: what, parts: c.parts, onTravel: onTravel));
    } else if (onTravel != null) {
      history.record(UndoStep.showOnly(name: name, what: what, onTravel: onTravel));
    } else {
      return;
    }
    notifyListeners();
  }

  /// The values of a limiter write, for the event log.
  static Map<DeviceParameter, Object?> _limiterValues(int ch, LimiterTarget t) {
    DeviceParameter p(ParameterKind k) => DeviceParameter.limiter(k, ch);
    return {
      if (t.rmsAttackMs != null) p(ParameterKind.rmsAttack): t.rmsAttackMs,
      if (t.rmsRelease != null) p(ParameterKind.rmsRelease): t.rmsRelease,
      if (t.rmsThresholdVrms != null) p(ParameterKind.rmsThreshold): t.rmsThresholdVrms,
      if (t.rmsBypass != null) p(ParameterKind.rmsBypass): t.rmsBypass,
      if (t.peakHoldMs != null) p(ParameterKind.peakHold): t.peakHoldMs,
      if (t.peakDecayMs != null) p(ParameterKind.peakDecay): t.peakDecayMs,
      if (t.peakThresholdVp != null) p(ParameterKind.peakThreshold): t.peakThresholdVp,
      if (t.peakBypass != null) p(ParameterKind.peakBypass): t.peakBypass,
      if (t.rmsAuto != null) p(ParameterKind.rmsAuto): t.rmsAuto,
    };
  }

  /// Writes the stored peak threshold of output [ch] again (spec 5.5).
  Future<PeakRefreshResult?> refreshPeakThreshold(String host, int ch) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable) return null;
    final future = p.refreshPeakThreshold(ch);
    notifyListeners();
    final r = await future;
    if (_disposed) return r;
    onWrite?.call(
      d,
      FleetWriteKind.channel,
      LogSubject(
        channel: ch,
        io: ChannelIo.output,
        block: LogBlock.limiter,
        parameter: ParameterKind.peakThreshold,
      ),
      'out${ch + 1}.peakThreshold again',
      _asWrite(r.ok, r.error, r.problem),
    );
    notifyListeners();
    return r;
  }

  // -- Device scene slots (U7) ------------------------------------------------

  /// Reads the scene slot directory of [host] (read only).
  Future<SceneDirectory?> readSceneDirectory(String host) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || d.sceneDirectoryReading) {
      return d?.sceneDirectory;
    }
    d.sceneDirectoryReading = true;
    notifyListeners();
    try {
      d.sceneDirectory = await p.readSceneDirectory();
      d.sceneDirectoryProblem = null;
    } on ProblemException catch (e) {
      d.sceneDirectoryProblem = e.problem;
      onProblem?.call(d, e.problem);
    } finally {
      d.sceneDirectoryReading = false;
    }
    if (!_disposed) notifyListeners();
    return d.sceneDirectory;
  }

  /// Stores the current state of [host] in scene [slot] under [name]
  /// (verified by the directory read-back).
  Future<PresetSlotResult?> saveScene(String host, int slot, String name) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || d.sceneJob != null) return null;
    d.sceneJob = SceneJob.saving;
    notifyListeners();
    PresetSlotResult r;
    try {
      r = await p.savePreset(slot, name);
    } on ProblemException catch (e) {
      r = PresetSlotResult(
        operation: 'save',
        slot: slot,
        acknowledged: false,
        error: e.problem.technical ?? e.toString(),
        problem: e.problem,
      );
    } finally {
      d.sceneJob = null;
    }
    if (r.directory != null) d.sceneDirectory = r.directory;
    if (!r.ok && r.problem != null) onProblem?.call(d, r.problem!);
    if (!_disposed) notifyListeners();
    return r;
  }

  /// Recalls device scene [slot] on [host] (device locked meanwhile, limiter
  /// check afterwards). [expectedFile] is the scene the app believes is in
  /// the slot.
  Future<DeviceApplyReport?> recallScene(String host, int slot, {Uint8List? expectedFile}) =>
      _sceneApply(
        host,
        SceneJob.recalling,
        (p) => p.recallPreset(slot, expectedFile: expectedFile),
      );

  /// Sends a whole state (preset file form) to [host] with the verified
  /// import (workaround when the device slot does not hold the scene).
  Future<DeviceApplyReport?> importState(String host, Uint8List file) =>
      _sceneApply(host, SceneJob.importing, (p) => p.importPreset(file));

  /// Imports a preset (.sd) file on [host] (Device › Tools, spec 8.2): the
  /// verified import, FIR blocks only with [applyFir]. [v118Conversion]
  /// decides how an older-platform file goes onto the newer platform.
  Future<DeviceApplyReport?> importPresetFile(
    String host,
    Uint8List file, {
    bool applyFir = false,
    bool muteDuringFirTransfer = true,
    V118Conversion? v118Conversion,
  }) async {
    final r = await _sceneApply(
      host,
      SceneJob.importing,
      (p) => p.importPreset(
        file,
        applyFir: applyFir,
        muteDuringFirTransfer: muteDuringFirTransfer,
        v118Conversion: v118Conversion,
      ),
    );
    final results = r?.firResults;
    final d = _devices[host];
    if (results != null && d != null && !_disposed) {
      // A FIR that read back as sent is the device's FIR now.
      final firs = PresetFile.parse(file).firs;
      for (final w in results) {
        final filter = firs != null && w.channel < firs.length ? firs[w.channel] : null;
        if (w.verified && filter != null) {
          d.firs[w.channel] = FirReadResult(
            channel: w.channel,
            filter: filter,
            bypassed: d.firs[w.channel]?.bypassed,
          );
        } else {
          d.firs.remove(w.channel);
        }
      }
      notifyListeners();
    }
    return r;
  }

  /// Reads the state of [host] (and, with [includeFir], the FIR of every
  /// output) as a preset file. Read only. Throws [ProblemException] when a
  /// part cannot be read; null when the amp is busy or not controllable.
  Future<PresetFile?> exportPresetFile(String host, {bool includeFir = true}) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || d.sceneJob != null) return null;
    d.sceneJob = SceneJob.exporting;
    notifyListeners();
    try {
      return await p.adapter.exportPresetFile(includeFir: includeFir);
    } on ProblemException catch (e) {
      onProblem?.call(d, e.problem);
      rethrow;
    } finally {
      d.sceneJob = null;
      if (!_disposed) notifyListeners();
    }
  }

  /// Clears the names of ALL scene slots of [host]; the device has no
  /// single-slot delete and keeps the slot data (spec 8.1). Verified by the
  /// directory read-back.
  Future<PresetSlotResult?> clearSceneNames(String host) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || d.sceneJob != null) return null;
    d.sceneJob = SceneJob.clearing;
    notifyListeners();
    PresetSlotResult r;
    try {
      r = await p.clearPresetNames();
    } on ProblemException catch (e) {
      r = PresetSlotResult(
        operation: 'clearNames',
        slot: null,
        acknowledged: false,
        error: e.problem.technical ?? e.toString(),
        problem: e.problem,
      );
    } finally {
      d.sceneJob = null;
    }
    if (r.directory != null) d.sceneDirectory = r.directory;
    if (!r.ok && r.problem != null) onProblem?.call(d, r.problem!);
    if (!_disposed) notifyListeners();
    return r;
  }

  Future<DeviceApplyReport?> _sceneApply(
    String host,
    SceneJob job,
    Future<DeviceApplyReport> Function(ParameterController p) run,
  ) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || d.sceneJob != null) return null;
    d.sceneJob = job;
    notifyListeners();
    final DeviceApplyReport r;
    try {
      r = await run(p);
    } finally {
      d.sceneJob = null;
    }
    if (_disposed) return r;
    if (r.problem != null) onProblem?.call(d, r.problem!);
    _reportCounts(d);
    notifyListeners();
    return r;
  }

  /// The user measured output [ch] and accepts its peak threshold as it is
  /// (spec 5.5): the unverified mark goes. Nothing is sent.
  void dismissPeakUnverified(String host, int ch) {
    final d = _devices[host];
    final params = d?.parameters;
    if (d == null || params == null) return;
    params.store.clearUnverified(DeviceParameter.limiter(ParameterKind.peakThreshold, ch));
    _reportCounts(d);
    notifyListeners();
  }

  /// Sets the output mode of output [ch] (spec 9; the UI confirms first).
  /// One undo step with everything the amp changed along with it (the newer
  /// platform's 70 V moves the output's high-pass, emulator).
  Future<DeviceApplyReport?> setOutputMode(String host, int ch, OutputMode mode) =>
      _setOutputMode(host, ch, mode, FleetWriteKind.channel);

  Future<DeviceApplyReport?> _setOutputMode(
    String host,
    int ch,
    OutputMode mode,
    FleetWriteKind kind, {
    bool record = true,
  }) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || !d.offersOutputMode(ch, mode)) return null;
    final fields = [
      DeviceParameter.outputMode(ch),
      for (var i = 0; i < filterSlotCount; i++) DeviceParameter.filterBand(ch, ChannelIo.output, i),
      for (final k in DeviceParameter.limiterKinds) DeviceParameter.limiter(k, ch),
    ];
    final before = record ? _snapshot(d, fields) : null;
    final future = p.setOutputMode(ch, mode);
    notifyListeners();
    final r = await future;
    if (_disposed) return r;
    final stored = d.value(DeviceParameter.outputMode(ch)) == mode.code;
    if (stored && before != null) _recordChange(d, before, fields, null);
    onWrite?.call(
      d,
      kind,
      LogSubject(channel: ch, io: ChannelIo.output, block: LogBlock.output),
      'out${ch + 1}.outputMode=${mode.name}',
      _asWrite(r.error == null && stored, r.error, r.problem),
    );
    notifyListeners();
    return r;
  }

  /// Reads serial number and run time (function 71, newer platform).
  Future<void> readDeviceInfo(String host) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.hasDeviceFunctions || d.deviceInfoReading) return;
    if (!d.controllable) return;
    d.deviceInfoReading = true;
    notifyListeners();
    DeviceValueResult<DeviceInfo> r;
    try {
      r = await p.adapter.readDeviceInfo();
    } on DeviceCommException catch (e) {
      r = DeviceValueResult(operation: 'device info', error: e.message, problem: e.problem);
    }
    if (_disposed) return;
    d.deviceInfoReading = false;
    d.deviceInfo = r.value ?? d.deviceInfo;
    d.deviceInfoProblem = r.ok ? null : r.problem;
    notifyListeners();
  }

  /// Reads the network setup (function 4, newer platform).
  Future<NetworkConfig?> readNetworkConfig(String host) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.hasDeviceFunctions || d.networkReading) return null;
    if (!d.controllable) return null;
    d.networkReading = true;
    notifyListeners();
    DeviceValueResult<NetworkConfig> r;
    try {
      r = await p.adapter.readNetworkConfig();
    } on DeviceCommException catch (e) {
      r = DeviceValueResult(operation: 'network setup', error: e.message, problem: e.problem);
    }
    if (_disposed) return null;
    d.networkReading = false;
    d.networkConfig = r.value ?? d.networkConfig;
    d.networkProblem = r.ok ? null : r.problem;
    notifyListeners();
    return r.value;
  }

  /// Where a network setup write goes (broadcast with the MAC in the body,
  /// like the vendor software).
  List<String> networkSetupTargets = const ['255.255.255.255'];

  /// Sets where discovery probes and network setup writes are broadcast
  /// (network connection setting, design v4 DECISIONS 10). The network
  /// setup keeps 255.255.255.255: it must reach an amp whose address lies
  /// outside every subnet of this computer; the MAC in the body picks the
  /// amp.
  void setBroadcastTargets(List<String> targets) {
    discovery.broadcastAddresses = targets;
    networkSetupTargets = List.unmodifiable({'255.255.255.255', ...targets});
  }

  /// How long the network setup waits for the amp at its new address before
  /// it sends the previous setup again. Placeholder: the real device's
  /// timing is not known.
  Duration networkChangeTimeout = const Duration(seconds: 15);

  /// This computer's IPv4 addresses, for the "same subnet" check of the
  /// network setup. Null where they are not known (demo, tests).
  Future<List<String>> Function()? localAddresses;

  /// The configurator for a network setup change (U8).
  NetworkConfigurator networkConfigurator() =>
      NetworkConfigurator(discovery, targets: networkSetupTargets, timeout: networkChangeTimeout);

  /// Reads whether identify is on (function 83, newer platform).
  Future<void> readIdentify(String host) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.hasDeviceFunctions || !d.controllable) return;
    DeviceValueResult<bool> r;
    try {
      r = await p.adapter.readIdentify();
    } on DeviceCommException catch (e) {
      r = DeviceValueResult(operation: 'identify', error: e.message, problem: e.problem);
    }
    if (_disposed) return;
    if (r.value != null) d.identify = r.value;
    notifyListeners();
  }

  /// Turns identify on (the amp shows itself; off again after
  /// [identifyAutoOff]) or off. Verified by read-back.
  Future<DeviceValueResult<bool>?> setIdentify(String host, bool on) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.hasDeviceFunctions || !d.controllable || d.identifyBusy) {
      return null;
    }
    final control = d._identify ??= IdentifyControl(
      p.adapter,
      autoOff: identifyAutoOff,
      onAutoOff: (r) {
        if (_disposed) return;
        if (r.value != null) d.identify = r.value;
        notifyListeners();
      },
    );
    d.identifyBusy = true;
    notifyListeners();
    DeviceValueResult<bool> r;
    try {
      r = on ? await control.start() : await control.stop();
    } on DeviceCommException catch (e) {
      r = DeviceValueResult(operation: 'identify', error: e.message, problem: e.problem);
    }
    if (_disposed) return r;
    d.identifyBusy = false;
    if (r.value != null) d.identify = r.value;
    d.identifyProblem = r.verified ? null : r.problem;
    onWrite?.call(
      d,
      FleetWriteKind.channel,
      LogSubject(block: LogBlock.identify, value: on),
      'identify=$on',
      _asWrite(r.verified, r.error, r.problem, rounds: r.attempts),
    );
    notifyListeners();
    return r;
  }

  /// Reads the amp's own name (function 60, newer platform). Read only.
  Future<void> readCustomerName(String host) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.hasDeviceFunctions || !d.controllable) return;
    DeviceValueResult<String> r;
    try {
      r = await p.adapter.readCustomerName();
    } on DeviceCommException catch (e) {
      r = DeviceValueResult(operation: 'customer name', error: e.message, problem: e.problem);
    }
    if (_disposed) return;
    if (r.value != null) d.customerName = r.value;
    if (!d.customerNameBusy) d.customerNameProblem = r.ok ? null : r.problem;
    notifyListeners();
  }

  /// Writes the amp's own name (function 60, newer platform), verified by
  /// read-back. Throws [ValidationException] for a name the amp cannot
  /// store (more than 32 bytes, characters outside Latin-1).
  Future<DeviceValueResult<String>?> setCustomerName(String host, String name) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.hasDeviceFunctions || !d.controllable) return null;
    if (d.customerNameBusy) return null;
    const ParameterCommands().customerName(name); // validates before anything is sent
    d.customerNameBusy = true;
    notifyListeners();
    DeviceValueResult<String> r;
    try {
      r = await p.adapter.setCustomerName(name);
    } on DeviceCommException catch (e) {
      r = DeviceValueResult(operation: 'customer name', error: e.message, problem: e.problem);
    }
    if (_disposed) return r;
    d.customerNameBusy = false;
    if (r.value != null) d.customerName = r.value;
    d.customerNameProblem = r.verified ? null : r.problem;
    onWrite?.call(
      d,
      FleetWriteKind.channel,
      LogSubject(block: LogBlock.name, value: name),
      'customerName="$name"',
      _asWrite(r.verified, r.error, r.problem, rounds: r.attempts),
    );
    notifyListeners();
    return r;
  }

  /// How long identify stays on (placeholder chosen by this project).
  Duration identifyAutoOff = const Duration(seconds: 30);

  static ParameterWriteResult _asWrite(
    bool ok,
    String? error,
    AppProblem? problem, {
    bool? verified,
    int rounds = 1,
  }) => ParameterWriteResult(
    ok: ok,
    verified: verified ?? ok,
    path: WritePath.singleCommand,
    rounds: rounds,
    error: error ?? (ok ? null : 'not confirmed by the device'),
    problem: ok ? null : problem,
  );

  /// The user accepts the amp's value of a deviating parameter (help page
  /// of [ProblemCode.writeDeviating]). Nothing is sent.
  void acceptDeviceValue(String host, DeviceParameter p) {
    final d = _devices[host];
    final params = d?.parameters;
    if (d == null || params == null) return;
    params.store.acceptDeviceValue(p);
    _reportCounts(d);
    notifyListeners();
  }

  /// Reads the full state of [host] again (read only), for example when its
  /// channel workspace opens (spec 7.4). Differences show as `changed on
  /// device`; nothing is sent back.
  Future<void> refresh(String host) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || d.health == FleetHealth.offline) return;
    final changes = await p.refresh();
    if (_disposed || changes.isEmpty) return;
    onExternalChanges?.call(d, changes);
  }

  /// Sets one parameter of the channel workspace (U3): level, mute, delay,
  /// polarity, matrix cells, source, priorities, gain matching, names.
  /// Single-command parameters are verified by a read-back; the others go
  /// through a full verified import (workaround, see [WritePath]). A value
  /// the core refuses is reported as a failed write, nothing is sent.
  Future<ParameterWriteResult?> setParameter(String host, DeviceParameter p, Object value) {
    final d = _devices[host];
    if (d == null || d.writeBlock(p) != null) return Future.value();
    return _write(host, FleetWriteKind.channel, {p: value});
  }

  /// Sets several single-command values of [host] at once (channel paste,
  /// speaker presets): one verified write and one undo step. Parameters the
  /// amp cannot write here are left out.
  Future<ParameterWriteResult?> setChannelValues(
    String host,
    Map<DeviceParameter, Object> values, {
    UndoCollector? into,
  }) {
    final d = _devices[host];
    if (d == null) return Future.value();
    final ok = {
      for (final e in values.entries)
        if (d.writeBlock(e.key) == null) e.key: e.value,
    };
    if (ok.isEmpty) return Future.value();
    return _write(host, FleetWriteKind.channel, ok, into: into);
  }

  /// Sets filter bands of one or more channels of [host] (EQ editor, A/B,
  /// paste). Only the fields that differ are sent (codes 30–34), then the
  /// state is read back; the band shows the read-back only.
  ///
  /// A curve drag calls this with [record] false for every intermediate
  /// value (later calls replace queued ones, PR 26) and once more on
  /// release with [undoBefore] = the bands at the start of the drag: the
  /// whole drag is one undo step (addendum 8).
  Future<ParameterWriteResult?> setBands(
    String host,
    Map<DeviceParameter, FilterBand> bands, {
    bool record = true,
    Map<DeviceParameter, Object>? undoBefore,
  }) {
    final d = _devices[host];
    if (d == null || bands.isEmpty) return Future.value();
    if (bands.keys.any((p) => p.kind != ParameterKind.filterBand)) {
      throw ArgumentError('setBands takes filter bands only');
    }
    return _write(host, FleetWriteKind.eq, bands, record: record, undoBefore: undoBefore);
  }

  /// Switches the FIR of output [ch] active (false) or bypassed (true);
  /// verified by read-back like any single command.
  Future<ParameterWriteResult?> setFirBypass(String host, int ch, bool bypassed) =>
      _write(host, FleetWriteKind.fir, {DeviceParameter.firBypass(ch): bypassed});

  /// Reads the FIR (name, taps) and FIR bypass of output [ch]. Returns null
  /// when the amp cannot be reached right now or a FIR operation is
  /// already running on that output.
  Future<FirReadResult?> readFir(String host, int ch) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || d.firActivity.containsKey(ch)) return null;
    return _readFir(d, p, ch);
  }

  Future<FirReadResult> _readFir(FleetDevice d, ParameterController p, int ch) async {
    d.firActivity[ch] = FirActivity.reading;
    notifyListeners();
    FirReadResult r;
    try {
      r = await p.adapter.readFir(ch);
    } on DeviceCommException catch (e) {
      r = FirReadResult(
        channel: ch,
        error: e.message,
        problem: e.problem.copyWith(facts: {ProblemFact.channel: ch}),
      );
    }
    if (_disposed) return r;
    d.firActivity.remove(ch);
    if (r.filter != null) {
      d.firs[ch] = r;
      d.firReadProblems.remove(ch);
    } else {
      final problem =
          r.problem ??
          AppProblem(
            ProblemCode.firNoReadback,
            facts: {ProblemFact.channel: ch},
            technical: r.error,
          );
      d.firReadProblems[ch] = problem;
      onProblem?.call(d, problem);
    }
    notifyListeners();
    return r;
  }

  /// Loads [filter] into output [ch] and reads it back (spec 5.4). With
  /// [mute] the output is muted for the transfer and its mute restored
  /// afterwards. Does not change the FIR bypass. A filter the core refuses
  /// is reported as a failed result; nothing is sent.
  /// One undo step, or part of the step gathered in [into].
  Future<FirWriteResult?> loadFir(
    String host,
    int ch,
    FirFilter filter, {
    bool mute = true,
    UndoCollector? into,
  }) => _firWrite(host, ch, FirActivity.loading, filter, mute, into: into);

  /// Resets output [ch] to pass-through (unit impulse, name "---"),
  /// verified like [loadFir].
  Future<FirWriteResult?> removeFir(String host, int ch, {bool mute = true}) =>
      _firWrite(host, ch, FirActivity.removing, FirFilter.unitImpulse(), mute);

  Future<FirWriteResult?> _firWrite(
    String host,
    int ch,
    FirActivity activity,
    FirFilter filter,
    bool mute, {
    bool record = true,
    UndoCollector? into,
  }) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable || d.firActivity.containsKey(ch)) return null;
    // Undo needs the FIR that is replaced: read it when it is not known yet
    // (a speaker preset is applied without its page open).
    if (record && d.firs[ch]?.filter == null) {
      await _readFir(d, p, ch);
      if (_disposed || !d.controllable || d.firActivity.containsKey(ch)) return null;
    }
    final op = activity == FirActivity.loading ? 'load' : 'remove';
    final previous = d.firs[ch]?.filter;
    d.firActivity[ch] = activity;
    d.firResults.remove(ch);
    notifyListeners();
    FirWriteResult r;
    try {
      r = activity == FirActivity.loading
          ? await p.adapter.loadFir(ch, filter, muteDuringTransfer: mute)
          : await p.adapter.removeFir(ch, muteDuringTransfer: mute);
    } on ValidationException catch (e) {
      r = FirWriteResult(
        operation: op,
        channel: ch,
        attempts: 0,
        error: e.message,
        problem: e.problem,
      );
    } on DeviceCommException catch (e) {
      r = FirWriteResult(
        operation: op,
        channel: ch,
        attempts: 0,
        error: e.message,
        problem: e.problem.copyWith(facts: {ProblemFact.channel: ch}),
      );
    }
    if (_disposed) return r;
    d.firActivity.remove(ch);
    d.firResults[ch] = r;
    if (r.attempts > 0 && previous != null) d.firBefore[ch] = previous;
    if (r.verified) {
      // The read-back matched what was sent (within tolerance): that is the
      // device's FIR now. The bypass did not change.
      d.firs[ch] = FirReadResult(
        channel: ch,
        filter: filter,
        bypassed: d.value(DeviceParameter.firBypass(ch)) as bool? ?? d.firs[ch]?.bypassed,
      );
      d.firReadProblems.remove(ch);
      if (record && previous != null && !previous.sameAs(filter)) {
        _recordChange(
          d,
          const {},
          const [],
          into,
          firBefore: {ch: previous},
          firAfter: {ch: filter},
        );
      }
    } else {
      d.firs.remove(ch);
    }
    onFirWrite?.call(d, r);
    notifyListeners();
    // The transfer muted and unmuted the output: read the state again so the
    // mute shows the device's value.
    if (r.mutedForTransfer) unawaited(refresh(host));
    // Without a verified read-back the app does not know the FIR: read it.
    // (The device still shows as locked by the transfer that just ended.)
    if (!r.verified && r.attempts > 0 && d.health != FleetHealth.offline) {
      unawaited(_readFir(d, p, ch));
    }
    return r;
  }

  Future<ParameterWriteResult?> _write(
    String host,
    FleetWriteKind kind,
    Map<DeviceParameter, Object> values, {
    bool record = true,
    Map<DeviceParameter, Object>? undoBefore,
    UndoCollector? into,
  }) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable) return null;
    final technical = values.entries.map((e) => '${e.key.name}=${e.value}').join(', ');
    // Confirmed values before the write, for undo (standby is not undone:
    // it has its own confirmation, spec 9).
    final before = <DeviceParameter, Object>{};
    if (record && kind != FleetWriteKind.standby) {
      for (final k in values.keys) {
        final v = undoBefore?[k] ?? d.value(k);
        if (v != null) before[k] = v;
      }
    }
    final Future<ParameterWriteResult> future;
    try {
      future = p.setAll(values);
    } on ValidationException catch (e) {
      final r = ParameterWriteResult(
        ok: false,
        verified: false,
        path: p.writePathOf(values.keys.first),
        error: e.message,
        problem: e.problem,
      );
      onWrite?.call(d, kind, LogSubject.ofValues(values), technical, r);
      return r;
    }
    notifyListeners();
    final r = await future;
    if (_disposed) return r;
    _trackComm(d, r);
    if (r.ok && before.length == values.length) {
      final after = <DeviceParameter, Object>{
        for (final k in values.keys) k: d.value(k) ?? values[k]!,
      };
      // A write that changed nothing is no step.
      if (UndoStep.changedSince(before, (k) => after[k]).isNotEmpty) {
        final step = UndoStep(host: host, deviceName: d.displayName, before: before, after: after);
        into == null ? history.record(step) : into.add(step);
      }
    }
    onWrite?.call(d, kind, LogSubject.ofValues(values, deviating: r.deviating), technical, r);
    notifyListeners();
    return r;
  }

  /// Writes back the values before the last own change (addendum 8),
  /// verified like any write. If a value was changed outside the app since,
  /// nothing is sent and [UndoOutcome.conflict] asks the caller to confirm
  /// with [force].
  Future<UndoOutcome> undo({bool force = false}) => _travel(undo: true, force: force);

  /// Writes the undone change again.
  Future<UndoOutcome> redo({bool force = false}) => _travel(undo: false, force: force);

  /// Parameters of the next undo (or redo) step changed outside the app. A
  /// value that already is where the step wants it is no conflict. A FIR is
  /// named by its bypass parameter.
  List<DeviceParameter> conflictsOf({required bool undo}) {
    final step = undo ? history.nextUndo : history.nextRedo;
    if (step == null) return const [];
    final out = <DeviceParameter>[];
    for (final part in step.writes) {
      final d = _devices[part.host];
      if (d == null) continue;
      final target = undo ? part.before : part.after;
      out.addAll(
        UndoStep.changedSince(
          undo ? part.after : part.before,
          d.value,
        ).where((p) => UndoStep.changedSince({p: ?target[p]}, d.value).isNotEmpty),
      );
      for (final e in (undo ? part.firAfter : part.firBefore).entries) {
        final now = d.firs[e.key]?.filter;
        if (now == null) continue;
        if (now.sameAs(e.value)) continue;
        final target = (undo ? part.firBefore : part.firAfter)[e.key];
        if (target != null && now.sameAs(target)) continue;
        out.add(DeviceParameter.firBypass(e.key));
      }
    }
    return out;
  }

  Future<UndoOutcome> _travel({required bool undo, required bool force}) async {
    final step = undo ? history.nextUndo : history.nextRedo;
    if (step == null) return UndoOutcome.empty;
    if (step.showOnly) {
      // Show alone (a deleted group …): nothing to send.
      undo ? history.undone() : history.redone();
      step.onTravel?.call(undo);
      notifyListeners();
      return UndoOutcome.done;
    }
    final parts = step.writes;
    for (final part in parts) {
      final d = _devices[part.host];
      if (d == null || !d.controllable) return UndoOutcome.unavailable;
    }
    // A value set outside the app can lie outside the ranges the app sends.
    // The step can never be written, so it goes; else it would block all
    // steps below it. Checked for all amps first: no step is half written.
    if (parts.any(
      (x) => _devices[x.host]?.parameters?.accepts(undo ? x.before : x.after) == false,
    )) {
      undo ? history.dropUndo() : history.dropRedo();
      notifyListeners();
      return UndoOutcome.refused;
    }
    if (!force) {
      // The heartbeat does not carry the FIR: read it, or a FIR loaded from
      // outside would be overwritten without asking.
      final reads = await Future.wait([
        for (final part in parts)
          for (final ch in part.firBefore.keys) readFir(part.host, ch),
      ]);
      if (_disposed || reads.any((r) => r?.filter == null)) return UndoOutcome.unavailable;
      if (conflictsOf(undo: undo).isNotEmpty) return UndoOutcome.conflict;
    }
    final results = await Future.wait([for (final part in parts) _travelPart(part, undo)]);
    if (results.any((r) => r == null)) return UndoOutcome.unavailable;
    if (results.any((r) => !r!)) return UndoOutcome.failed;
    undo ? history.undone() : history.redone();
    step.onTravel?.call(undo);
    notifyListeners();
    return UndoOutcome.done;
  }

  /// Waits until [host] takes writes and no FIR transfer runs there: an amp
  /// is locked for a moment after a transfer. False after [timeout].
  Future<bool> whenReady(String host, {Duration timeout = const Duration(seconds: 10)}) async {
    const step = Duration(milliseconds: 50);
    for (var waited = Duration.zero; !_disposed && waited <= timeout; waited += step) {
      final d = _devices[host];
      if (d == null) return false;
      if (d.controllable && d.firActivity.isEmpty) return true;
      await Future<void>.delayed(step);
    }
    return false;
  }

  /// Writes the values before the changes gathered in [c] back, without
  /// touching the undo history: an action that needs all its parts failed
  /// half way. True when every amp confirmed.
  Future<bool> revert(UndoCollector c) async {
    final ok = await Future.wait([
      for (final part in c.parts)
        (() async => await whenReady(part.host) && (await _travelPart(part, true) ?? false))(),
    ]);
    return !ok.contains(false);
  }

  /// Writes one amp's part of a step, each value through its own engine and
  /// verified; stops at the first part that is not confirmed. The output
  /// mode goes first, because it can move other values. True = confirmed,
  /// null = nothing could be sent.
  Future<bool?> _travelPart(UndoStep part, bool undo) async {
    final kind = undo ? FleetWriteKind.undo : FleetWriteKind.redo;
    final host = part.host;
    final values = undo ? part.before : part.after;
    final plain = <DeviceParameter, Object>{};
    final limiters = <int, Map<ParameterKind, Object>>{};
    final modes = <int, OutputMode>{};
    for (final MapEntry(key: p, :value) in values.entries) {
      if (DeviceParameter.limiterKinds.contains(p.kind)) {
        (limiters[p.channel!] ??= {})[p.kind] = value;
      } else if (p.kind == ParameterKind.outputMode) {
        final mode = OutputMode.values.where((m) => m.code == value).firstOrNull;
        if (mode == null) return false;
        modes[p.channel!] = mode;
      } else {
        plain[p] = value;
      }
    }
    for (final e in modes.entries) {
      final r = await _setOutputMode(host, e.key, e.value, kind, record: false);
      if (r == null) return null;
      if (_devices[host]?.value(DeviceParameter.outputMode(e.key)) != e.value.code) return false;
    }
    if (plain.isNotEmpty) {
      final r = await _write(host, kind, plain, record: false);
      if (r == null || !r.ok) return r?.ok;
    }
    for (final e in limiters.entries) {
      final auto =
          e.value[ParameterKind.rmsAuto] ??
          _devices[host]?.value(DeviceParameter.limiter(ParameterKind.rmsAuto, e.key));
      final target = LimiterTarget.fromValues(e.value, autoOn: auto == true);
      if (target.isEmpty) continue;
      final r = await _setLimiter(host, e.key, target, kind, record: false);
      if (r == null || !r.ok) return r?.ok;
    }
    for (final e in (undo ? part.firBefore : part.firAfter).entries) {
      // The transfer before this one locks the amp for a moment.
      if (!await whenReady(host)) return null;
      final r = await _firWrite(
        host,
        e.key,
        e.value.isUnitImpulse ? FirActivity.removing : FirActivity.loading,
        e.value,
        true,
        record: false,
      );
      if (r == null || !r.ok) return r?.ok;
    }
    return true;
  }

  /// Writes the values of a group change (U6) to several amps: one
  /// verified transaction per amp, all amps in parallel. Amps that are not
  /// controllable get no write (null result). With [record] the confirmed
  /// changes of all amps become ONE undo step named [name] · [what];
  /// [undoBefore] replaces the values before (fader drags: the values at
  /// the start of the drag).
  Future<Map<String, ParameterWriteResult?>> setGroupValues(
    Map<String, Map<DeviceParameter, Object>> byHost, {
    required String name,
    required String what,
    bool record = true,
    Map<String, Map<DeviceParameter, Object>>? undoBefore,
    void Function(bool undo)? onTravel,
  }) async {
    final before = <String, Map<DeviceParameter, Object>>{};
    if (record) {
      for (final e in byHost.entries) {
        final d = _devices[e.key];
        if (d == null) continue;
        before[e.key] = {for (final k in e.value.keys) k: ?(undoBefore?[e.key]?[k] ?? d.value(k))};
      }
    }
    final hosts = byHost.keys.toList();
    final results = await Future.wait([
      for (final h in hosts) _write(h, FleetWriteKind.group, byHost[h]!, record: false),
    ]);
    final out = {for (var i = 0; i < hosts.length; i++) hosts[i]: results[i]};
    if (record && !_disposed) {
      final parts = <UndoStep>[];
      for (final h in hosts) {
        final r = out[h];
        final d = _devices[h];
        final b = before[h];
        if (r == null || !r.ok || d == null || b == null || b.length != byHost[h]!.length) {
          continue;
        }
        final after = {for (final k in byHost[h]!.keys) k: d.value(k) ?? byHost[h]![k]!};
        if (UndoStep.changedSince(b, (k) => after[k]).isEmpty) continue;
        parts.add(UndoStep(host: h, deviceName: d.displayName, before: b, after: after));
      }
      if (parts.isNotEmpty) {
        history.record(UndoStep.compound(name: name, what: what, parts: parts, onTravel: onTravel));
        notifyListeners();
      }
    }
    return out;
  }

  /// Devices mute all / unmute all acts on: online, state known, not
  /// locked.
  List<FleetDevice> get controllableDevices => [
    for (final d in _devices.values)
      if (d.controllable) d,
  ];

  /// Every output of every controllable amp is muted (read-back).
  bool get allOutputsMuted {
    final ds = controllableDevices;
    if (ds.isEmpty) return false;
    return ds.every((d) => List.generate(4, d.outputMuted).every((m) => m == true));
  }

  /// Mute all was used and the previous mute states can be restored.
  bool get canRestoreMutes => _muteAllActive && _muteSnapshot.isNotEmpty;

  /// "Mute all" is active (DECISIONS 17: red bar, restore by 2 s hold).
  bool get muteAllActive => _muteAllActive;

  /// Hosts that did not confirm the last "mute all".
  Set<String> get muteUnconfirmed => Set.unmodifiable(_muteUnconfirmed);

  /// Output mutes from before "mute all", per host (restore preview, show).
  Map<String, List<bool>> get muteSnapshot => Map.unmodifiable(_muteSnapshot);

  /// Takes over an active "mute all" saved with the show (crash, restart):
  /// [before] are the output mutes from before, per host. Amps that come
  /// online are muted at once ([muteJoining]).
  void loadMuteAll(Map<String, List<bool>> before) {
    _muteAllActive = true;
    _muteSnapshot
      ..clear()
      ..addAll({for (final e in before.entries) e.key: List.of(e.value)});
    notifyListeners();
  }

  /// Mutes (or unmutes) every output of every controllable amp, one
  /// verified transaction per amp, all amps in parallel. Result per amp.
  ///
  /// Muting first keeps each amp's current output mutes, so
  /// [restoreMutes] can bring them back (addendum 8). An amp already in the
  /// snapshot keeps its first entry (mute all pressed again before
  /// restoring, or "Erneut versuchen"). Unmuting all ("Alle wieder laut",
  /// no snapshot known) ends the state when every amp confirmed.
  Future<List<FleetMuteResult>> muteAll({bool muted = true}) async {
    final targets = controllableDevices;
    if (muted) {
      _muteAllActive = true;
      for (final d in targets) {
        final now = List.generate(4, d.outputMuted);
        if (!_muteSnapshot.containsKey(d.host) && now.every((m) => m != null)) {
          _muteSnapshot[d.host] = [for (final m in now) m!];
        }
      }
    }
    if (!muted) _unmuting = true;
    final List<FleetMuteResult> results;
    try {
      results = await _sendMutes(
        targets,
        (d) => {for (var ch = 0; ch < 4; ch++) DeviceParameter.mute(ch, ChannelIo.output): muted},
        muted ? FleetWriteKind.muteAll : FleetWriteKind.unmuteAll,
      );
    } finally {
      if (!muted) _unmuting = false;
    }
    if (muted) {
      _muteUnconfirmed
        ..clear()
        ..addAll([
          for (final r in results)
            if (!r.ok) r.device.host,
        ]);
    } else if (results.isNotEmpty && results.every((r) => r.ok)) {
      _endMuteAll();
    }
    notifyListeners();
    return results;
  }

  /// An amp that comes back (or is first reached) while "mute all" is
  /// active is muted at once (DECISIONS 17: safer, no question; logged as
  /// a mute all write). Its mutes from before are kept for restoring.
  /// Null when nothing had to be done.
  Future<FleetMuteResult?> muteJoining(String host) async {
    final d = _devices[host];
    if (!_muteAllActive || _unmuting || d == null || !d.controllable || !_joining.add(host)) {
      return null;
    }
    try {
      final now = List.generate(4, d.outputMuted);
      if (now.every((m) => m == true)) {
        _muteUnconfirmed.remove(host);
        _muteSnapshot.putIfAbsent(host, () => [true, true, true, true]);
        notifyListeners();
        return null;
      }
      if (!_muteSnapshot.containsKey(host) && now.every((m) => m != null)) {
        _muteSnapshot[host] = [for (final m in now) m!];
      }
      final r = (await _sendMutes(
        [d],
        (d) => {for (var ch = 0; ch < 4; ch++) DeviceParameter.mute(ch, ChannelIo.output): true},
        FleetWriteKind.muteAll,
      )).single;
      if (r.ok) {
        _muteUnconfirmed.remove(host);
      } else {
        _muteUnconfirmed.add(host);
      }
      notifyListeners();
      return r;
    } finally {
      _joining.remove(host);
    }
  }

  /// Unmutes after "mute all" by restoring each amp's output mutes from
  /// before (channels muted on purpose stay muted). Ends the state when
  /// every reachable amp confirmed; an amp that is offline now stays as
  /// it is (nothing is sent to it later without asking).
  Future<List<FleetMuteResult>> restoreMutes() async {
    final targets = [
      for (final d in controllableDevices)
        if (_muteSnapshot.containsKey(d.host)) d,
    ];
    final snapshot = {for (final d in targets) d.host: _muteSnapshot[d.host]!};
    _unmuting = true;
    final List<FleetMuteResult> results;
    try {
      results = await _sendMutes(
        targets,
        (d) => {
          for (var ch = 0; ch < 4; ch++)
            DeviceParameter.mute(ch, ChannelIo.output): snapshot[d.host]![ch],
        },
        FleetWriteKind.unmuteAll,
      );
    } finally {
      _unmuting = false;
    }
    for (final r in results) {
      if (r.ok) _muteSnapshot.remove(r.device.host);
    }
    // No amp answered: nothing was restored, so the way back stays.
    if (results.isNotEmpty && results.every((r) => r.ok)) _endMuteAll();
    notifyListeners();
    return results;
  }

  void _endMuteAll() {
    _muteAllActive = false;
    _muteSnapshot.clear();
    _muteUnconfirmed.clear();
  }

  Future<List<FleetMuteResult>> _sendMutes(
    List<FleetDevice> targets,
    Map<DeviceParameter, Object> Function(FleetDevice d) values,
    FleetWriteKind kind,
  ) async {
    notifyListeners();
    final results = await Future.wait([
      for (final d in targets)
        d.parameters!
            .setAll(values(d))
            .then<FleetMuteResult>(
              (r) => FleetMuteResult(d, r),
              onError: (Object e) => FleetMuteResult(
                d,
                null,
                error: e.toString(),
                problem: e is ProblemException
                    ? e.problem
                    : AppProblem(ProblemCode.muteAllPartial, technical: e.toString(), cause: e),
              ),
            ),
    ]);
    if (_disposed) return results;
    for (final r in results) {
      final res = r.result;
      if (res != null) _trackComm(r.device, res);
    }
    for (final r in results) {
      final res = r.result;
      if (res != null) onWrite?.call(r.device, kind, const LogSubject(count: 0), '', res);
    }
    notifyListeners();
    return results;
  }

  /// Counts failed transactions in a row. After [commFailuresBeforeError]
  /// the amp shows as [FleetHealth.error] with [ProblemCode.devCommError],
  /// so the user sees that the connection, not the value, is the problem;
  /// the next confirmed write clears it.
  void _trackComm(FleetDevice d, ParameterWriteResult r) {
    final m = d.monitor;
    if (r.ok) {
      d._commFailuresInRow = 0;
      if (m != null && m.state.problem?.code == ProblemCode.devCommError) m.clearError();
      return;
    }
    final code = r.problem?.code;
    if (code == null || !commFailureCodes.contains(code)) return;
    d._commFailuresInRow++;
    if (d._commFailuresInRow == commFailuresBeforeError && m != null) {
      m.reportProblem(
        AppProblem(
          ProblemCode.devCommError,
          facts: {ProblemFact.host: d.host, ProblemFact.count: d._commFailuresInRow},
          technical:
              '${d._commFailuresInRow} writes in a row without an answer; last: '
              '${r.problem?.technical ?? code.id}',
        ),
      );
    }
  }

  void _closeDevice(FleetDevice d) {
    d._identify?.dispose();
    d._identify = null;
    for (final s in d._subs) {
      s.cancel();
    }
    d._subs.clear();
    final m = d.monitor;
    if (m != null) unawaited(m.close());
    final p = d.parameters;
    if (p != null) unawaited(p.close());
  }

  /// Stops every timer and closes the transport (a UDP socket closes at
  /// once, so a new fleet can bind the port right away). The streams finish
  /// closing in the background. Safe to call twice.
  Future<void> shutdown() async {
    if (_disposed) return;
    _disposed = true;
    _ticker?.cancel();
    _ticker = null;
    for (final d in _devices.values) {
      _closeDevice(d);
    }
    unawaited(_discoverySub.cancel());
    for (final s in _problemSubs) {
      unawaited(s.cancel());
    }
    unawaited(discovery.close());
    unawaited(router.close());
    unawaited(transport.close());
  }

  @override
  void dispose() {
    unawaited(shutdown());
    super.dispose();
  }
}
