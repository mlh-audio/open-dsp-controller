import 'dart:async';
import 'dart:math';

import '../app/fleet.dart';
import '../core/core.dart';
import 'sim_network.dart';
import 'simulated_amp.dart';

/// What a demo amp shows (UI spec 3.1): every device state of section 7.
enum DemoScenarioKind {
  normal,
  deviating,
  unverifiedPeak,

  /// Import notice of another controller (newer platform only).
  foreignLock,
  telemetryStale,
  offline,

  /// Channel 2 reports [DemoScenario.statusCode].
  channelStatus,
}

/// A scenario; for [DemoScenarioKind.channelStatus] with the status code.
class DemoScenario {
  const DemoScenario(this.kind, [this.statusCode]);

  final DemoScenarioKind kind;
  final int? statusCode;

  static const normal = DemoScenario(DemoScenarioKind.normal);

  /// Every scenario the platform can show. Status codes are those the
  /// platform is documented to send (section 7.3); 0 and 8 are normal.
  static List<DemoScenario> available(PlatformGeneration generation) {
    final newer = generation == PlatformGeneration.v119;
    return [
      normal,
      const DemoScenario(DemoScenarioKind.deviating),
      const DemoScenario(DemoScenarioKind.unverifiedPeak),
      if (newer) const DemoScenario(DemoScenarioKind.foreignLock),
      const DemoScenario(DemoScenarioKind.telemetryStale),
      const DemoScenario(DemoScenarioKind.offline),
      for (final code in newer ? const [1, 2, 3, 4, 5, 6, 7, 9, 10, 11] : const [1, 2, 3, 4, 5, 6])
        DemoScenario(DemoScenarioKind.channelStatus, code),
    ];
  }

  /// Stable id, used in widget keys.
  String get id => statusCode == null ? kind.name : '${kind.name}_$statusCode';

  @override
  bool operator ==(Object other) =>
      other is DemoScenario && other.kind == kind && other.statusCode == statusCode;

  @override
  int get hashCode => Object.hash(kind, statusCode);
}

/// Demo mode: simulated amps built into the app, on a loss-free simulated
/// network. Nothing goes to a real network. Runs the same [Fleet] code as
/// live mode, so discovery, heartbeat and state handling are the real ones.
///
/// The simulated amp is a model written from the protocol documentation,
/// not the firmware (see [SimulatedAmp]).
class DemoFleet extends Fleet {
  DemoFleet._(this.network, {super.now, this.animate = true, int seed = 7})
    : _rng = Random(seed),
      super(transport: network);

  /// Four amps: three on the older platform, one on the newer one, with
  /// documentation-range IPs (RFC 5737) and neutral labels.
  factory DemoFleet.create({Duration Function()? now, bool animate = true, int seed = 7}) {
    final net = SimNetwork(
      seed: seed,
      loss: 0,
      duplicate: 0,
      minLatency: const Duration(milliseconds: 1),
      maxLatency: const Duration(milliseconds: 3),
    );
    final fleet = DemoFleet._(net, now: now, animate: animate, seed: seed);
    for (var i = 0; i < hosts.length; i++) {
      final amp = net.addAmp(hosts[i], ampSeed: seed * 10 + i, newerPlatform: i == 3);
      amp.discoveryMac = [0x02, 0, 0, 0, 0, i + 1];
      fleet.addHost(hosts[i]).label = 'Demo Amp ${i + 1}';
    }
    return fleet;
  }

  static const List<String> hosts = ['192.0.2.11', '192.0.2.12', '192.0.2.13', '192.0.2.14'];

  final SimNetwork network;

  /// Moving meters. Off for golden tests (deterministic pictures).
  final bool animate;
  final Random _rng;
  final Map<String, DemoScenario> _scenarios = {};
  Timer? _animation;
  int _frame = 0;

  SimulatedAmp amp(String host) => network.amps[host]!;

  DemoScenario scenario(String host) => _scenarios[host] ?? DemoScenario.normal;

  void setScenario(String host, DemoScenario s) {
    _scenarios[host] = s;
    _apply(host);
    notifyListeners();
  }

  @override
  void start() {
    super.start();
    for (final h in network.amps.keys) {
      _writeHeartbeat(h);
    }
    _animation ??= Timer.periodic(const Duration(milliseconds: 200), (_) {
      _frame++;
      for (final h in network.amps.keys) {
        if (animate) _writeHeartbeat(h);
        if (scenario(h).kind == DemoScenarioKind.foreignLock && _frame % 10 == 0) {
          _sendImportNotice(h);
        }
      }
    });
  }

  @override
  void onMonitorCreated(FleetDevice device) => _apply(device.host);

  void _apply(String host) {
    final s = scenario(host);
    final a = amp(host);
    a.online = s.kind != DemoScenarioKind.offline;
    a.answerHeartbeats = s.kind != DemoScenarioKind.telemetryStale;
    _writeHeartbeat(host);
    final monitor = device(host)?.monitor;
    if (monitor != null) {
      monitor.reportParameters(
        deviating: s.kind == DemoScenarioKind.deviating ? 2 : 0,
        unverified: s.kind == DemoScenarioKind.unverifiedPeak ? 1 : 0,
      );
    }
    if (s.kind == DemoScenarioKind.foreignLock) _sendImportNotice(host);
  }

  void _sendImportNotice(String host) =>
      amp(host).sendUnsolicited(Command(function: FunctionCode.promptMessage, status: 1));

  void _writeHeartbeat(String host) {
    final s = scenario(host);
    final index = hosts.indexOf(host);
    double level(int ch) {
      if (!animate) return 0.3 + 0.15 * ch;
      final base = 0.35 + 0.1 * sin((_frame + index * 7 + ch * 3) / 6);
      return (base + _rng.nextDouble() * 0.08).clamp(0.0, 1.0);
    }

    final status = [0, 0, 0, 8];
    if (s.kind == DemoScenarioKind.channelStatus) status[1] = s.statusCode!;
    amp(host).heartbeatBody = HeartbeatParser.encode(
      temperature: const [38, 39, 37, 36],
      supplyTemperature: 41,
      outputVoltage: [for (var ch = 0; ch < 4; ch++) status[ch] == 8 ? 0 : 40 * level(ch)],
      outputCurrent: [for (var ch = 0; ch < 4; ch++) status[ch] == 8 ? 0 : 2 * level(ch)],
      status: status,
      signalLevel: [for (var ch = 0; ch < 4; ch++) status[ch] == 8 ? 0 : level(ch)],
    );
  }

  @override
  Future<void> shutdown() async {
    _animation?.cancel();
    _animation = null;
    await super.shutdown();
  }
}
