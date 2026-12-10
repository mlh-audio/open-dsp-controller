import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core.dart';

/// One amp the app opened (manual IP, or picked from the discovery list),
/// with its monitor and parameter model once the discovery reply told the
/// platform.
class FleetDevice {
  FleetDevice(this.host, {required this.addedAt});

  final String host;
  Duration addedAt;

  /// Optional user label (demo amps have one; editing comes later).
  String? label;
  DiscoveryInfo? info;
  DeviceMonitor? monitor;
  DeviceState? state;
  TelemetrySnapshot? telemetry;

  /// Verified writes and the parameter model (read-back values). Null
  /// before the discovery reply and for unsupported devices.
  ParameterController? parameters;

  /// No discovery reply within [MonitorConfig.offlineAfter] after adding.
  bool noAnswer = false;

  final List<StreamSubscription<Object?>> _subs = [];
  bool _wasOffline = false;

  String get displayName => label ?? info?.name ?? host;

  PlatformGeneration? get generation => info?.identity.generation;
  DeviceIdentity? get identity => info?.identity;

  /// Overall state as the UI shows it (section 7.2).
  FleetHealth get health {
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
    if (p.writePath == WritePath.readOnly) return WriteBlock.ownEditor;
    final g = generation;
    if (p.newerPlatformOnly && g != PlatformGeneration.v119) return WriteBlock.notOnPlatform;
    // The newer platform does not take these fields from an import (emulator,
    // KnownIssue.importIgnoresFields) and has no known single command.
    if (g == PlatformGeneration.v119 &&
        p.writePath == WritePath.stateImport &&
        PresetV119.importIgnores(p.offset)) {
      return WriteBlock.notTakenByImport;
    }
    return null;
  }

  /// Value ranges of this amp's encoders (app-side placeholders).
  ChannelLimits get limits => parameters?.commands.limits ?? const ChannelLimits();

  /// Input source codes (0 analog, 1 network audio, 2 AES; order
  /// [derived]) this amp offers (UI spec 10). Older platform: analog and
  /// AES; its Dante block has no hardware. Newer platform: analog plus the
  /// plug-in card: network audio when the interface digit of the name is
  /// 2, AES otherwise [derived].
  List<int> get offeredSources => switch (generation) {
    PlatformGeneration.v119 => identity?.link == 2 ? const [0, 1] : const [0, 2],
    _ => const [0, 2],
  };

  /// [p] can be written right now.
  bool canWrite(DeviceParameter p) => controllable && writeBlock(p) == null;

  /// True if any output shows voltage or signal in the latest telemetry.
  bool get carriesSignal =>
      telemetry?.channels.any((c) => (c.outputVoltage ?? 0) > 0.5 || (c.signalLevel ?? 0) > 0.01) ??
      false;
}

/// Why a parameter cannot be written on an amp (see [FleetDevice.writeBlock]).
enum WriteBlock {
  /// Written by its own editor (filters, limiters, output mode).
  ownEditor,

  /// Only the other platform has this parameter.
  notOnPlatform,

  /// This platform does not take the field from an import and no single
  /// command is known for it (newer platform: priorities, rotary lock,
  /// scene name).
  notTakenByImport,
}

/// What a control did, for the event log.
enum FleetWriteKind { volume, mute, standby, muteAll, unmuteAll, channel }

/// Result of mute all / unmute all for one amp.
class FleetMuteResult {
  FleetMuteResult(this.device, this.result, {this.error});
  final FleetDevice device;
  final ParameterWriteResult? result;
  final String? error;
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
    this.broadcastAddresses = const [],
    this.config = const MonitorConfig(),
    Duration Function()? now,
    this.tickInterval = const Duration(seconds: 1),
    this.probeEveryTicks = 4,
    this.parameterConfig = const ParameterControllerConfig(),
  }) : _now = now ?? _stopwatchClock() {
    router = DeviceRouter(transport);
    discovery = DeviceDiscovery(transport, broadcastAddresses: broadcastAddresses, now: _now);
    _discoverySub = discovery.changes.listen(_onDiscovered);
  }

  static Duration Function() _stopwatchClock() {
    final sw = Stopwatch()..start();
    return () => sw.elapsed;
  }

  final DatagramTransport transport;
  final List<String> broadcastAddresses;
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

  /// Called after every quick-control write (event log).
  void Function(FleetDevice device, FleetWriteKind kind, String what, ParameterWriteResult result)?
  onWrite;

  /// Called when an amp came back online and was read again (event log).
  void Function(FleetDevice device, List<ExternalChange> changes)? onReconnected;

  /// Called with the changes made outside this app that a [refresh] found.
  void Function(FleetDevice device, List<ExternalChange> changes)? onExternalChanges;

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
    } on UnsupportedError {
      d.parameters = null;
    }
    final monitor = DeviceMonitor(session, info.identity.generation, config: config, now: _now);
    d.monitor = monitor;
    d.state = monitor.state;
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
        monitor.telemetry.listen((t) {
          d.telemetry = t;
          notifyListeners();
        }),
      );
    onMonitorCreated(d);
    monitor.start();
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

  Future<ParameterWriteResult?> _write(
    String host,
    FleetWriteKind kind,
    Map<DeviceParameter, Object> values,
  ) async {
    final d = _devices[host];
    final p = d?.parameters;
    if (d == null || p == null || !d.controllable) return null;
    final what = values.entries.map((e) => '${e.key.name}=${e.value}').join(', ');
    final Future<ParameterWriteResult> future;
    try {
      future = p.setAll(values);
    } on ValidationException catch (e) {
      final r = ParameterWriteResult(
        ok: false,
        verified: false,
        path: values.keys.first.writePath,
        error: e.message,
      );
      onWrite?.call(d, kind, what, r);
      return r;
    }
    notifyListeners();
    final r = await future;
    if (_disposed) return r;
    onWrite?.call(d, kind, what, r);
    notifyListeners();
    return r;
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

  /// Mutes (or unmutes) every output of every controllable amp, one
  /// verified transaction per amp, all amps in parallel. Result per amp.
  Future<List<FleetMuteResult>> muteAll({bool muted = true}) async {
    final targets = controllableDevices;
    notifyListeners();
    final results = await Future.wait([
      for (final d in targets)
        d.parameters!
            .setAll({
              for (var ch = 0; ch < 4; ch++) DeviceParameter.mute(ch, ChannelIo.output): muted,
            })
            .then<FleetMuteResult>(
              (r) => FleetMuteResult(d, r),
              onError: (Object e) => FleetMuteResult(d, null, error: e.toString()),
            ),
    ]);
    if (_disposed) return results;
    for (final r in results) {
      final res = r.result;
      if (res != null) {
        onWrite?.call(r.device, muted ? FleetWriteKind.muteAll : FleetWriteKind.unmuteAll, '', res);
      }
    }
    notifyListeners();
    return results;
  }

  void _closeDevice(FleetDevice d) {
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
