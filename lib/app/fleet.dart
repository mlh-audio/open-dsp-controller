import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core.dart';

/// One amp the app knows (manual IP or, from U2 on, found by a scan), with
/// its monitor once the discovery reply told the platform.
class FleetDevice {
  FleetDevice(this.host, {required this.addedAt});

  final String host;
  final Duration addedAt;

  /// Optional user label (demo amps have one; editing comes with U2).
  String? label;
  DiscoveryInfo? info;
  DeviceMonitor? monitor;
  DeviceState? state;
  TelemetrySnapshot? telemetry;

  /// No discovery reply within [MonitorConfig.offlineAfter] after adding.
  bool noAnswer = false;

  final List<StreamSubscription<Object?>> _subs = [];

  String get displayName => label ?? info?.name ?? host;

  PlatformGeneration? get generation => info?.identity.generation;

  /// Overall state as the UI shows it (section 7.2).
  FleetHealth get health {
    final s = state;
    if (s != null) return FleetHealth.fromDevice(s.health);
    return noAnswer ? FleetHealth.noAnswer : FleetHealth.connecting;
  }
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

  /// Probe period in ticks: 4 x 1 s = the observed 4 s rescan interval.
  final int probeEveryTicks;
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
    if (_ticks % probeEveryTicks == 0 && _devices.values.any((d) => d.info == null)) {
      discovery.probe();
    }
    var changed = false;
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
    if (d == null || info == null || d.monitor != null) return;
    final from = d.health;
    d.info = info;
    d.noAnswer = false;
    final monitor = DeviceMonitor(
      router.session(DeviceAddress(d.host)),
      info.identity.generation,
      config: config,
      now: _now,
    );
    d.monitor = monitor;
    d.state = monitor.state;
    d._subs
      ..add(
        monitor.states.listen((s) {
          final before = d.health;
          d.state = s;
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
    if (from != d.health) onHealthChanged?.call(d, from, d.health);
    notifyListeners();
  }

  /// Hook for [DemoFleet].
  @protected
  void onMonitorCreated(FleetDevice device) {}

  void _closeDevice(FleetDevice d) {
    for (final s in d._subs) {
      s.cancel();
    }
    d._subs.clear();
    final m = d.monitor;
    if (m != null) unawaited(m.close());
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
