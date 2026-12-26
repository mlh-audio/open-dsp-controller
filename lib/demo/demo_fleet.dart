import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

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
  DemoFleet._(this.network, {super.now, this.animate = true, int seed = 7, this.offline = false})
    : _rng = Random(seed),
      super(transport: network);

  /// Offline mode (U7): stand-ins for the amps of a show, built from the
  /// show's states, so the same screens edit the show file. No signal, no
  /// meters; nothing goes to a real network.
  factory DemoFleet.offline(
    List<({String host, Uint8List state, bool newerPlatform, List<int>? mac})> amps, {
    Duration Function()? now,
  }) {
    final net = SimNetwork(
      seed: 1,
      loss: 0,
      duplicate: 0,
      minLatency: const Duration(milliseconds: 1),
      maxLatency: const Duration(milliseconds: 2),
    );
    final fleet = DemoFleet._(net, now: now, animate: false, seed: 1, offline: true);
    for (final (i, a) in amps.indexed) {
      final amp = net.addAmp(a.host, ampSeed: 100 + i, newerPlatform: a.newerPlatform);
      amp.image.setRange(0, a.state.length, a.state);
      amp.discoveryMac = a.mac ?? [0x02, 0x0F, 0, 0, 0, i + 1];
      fleet.addHost(a.host);
    }
    return fleet;
  }

  /// Stand-ins of offline mode: no signal on any output.
  final bool offline;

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
      // The newer-platform amp follows a network setup (U8 demo).
      final amp = net.addAmp(
        hosts[i],
        ampSeed: seed * 10 + i,
        newerPlatform: i == 3,
        followNetworkSetup: i == 3,
      );
      amp.discoveryMac = [0x02, 0, 0, 0, 0, i + 1];
      _prepare(amp, i);
      fleet.addHost(hosts[i]).label = 'Demo Amp ${i + 1}';
    }
    return fleet;
  }

  static const List<String> hosts = ['192.0.2.11', '192.0.2.12', '192.0.2.13', '192.0.2.14'];

  /// Neutral names in the documented scheme (gain class, 4 in / 4 out,
  /// flow B, vendor code 00, platform), so the cards show a class.
  static const List<String> names = [
    '39404B00-005000',
    '39404B00-005000',
    '42404B00-005000',
    // Firmware digits 119: the newer platform refuses imports of states
    // that name an older version (V119Adapter).
    // Interface digit 4: an AES card.
    '44444B00-106119',
  ];

  static const List<List<String>> speakerNames = [
    ['Sub L', 'Sub R', 'Top L', 'Top R'],
    ['Front fill', 'Delay L', 'Delay R', 'Spare'],
    ['Monitor 1', 'Monitor 2', 'Monitor 3', 'Monitor 4'],
    ['Zone A', 'Zone B', 'Zone C', 'Zone D'],
  ];

  /// Start state of a demo amp: a name, speaker names, unmuted outputs
  /// with a few volumes, the last output of each amp muted. Only the
  /// simulated amp's memory is set; the app reads it like any device.
  static void _prepare(SimulatedAmp amp, int index) {
    amp.setName(names[index]);
    // Newer platform: a neutral serial number for the device page.
    if (index == 3) {
      amp.serial = 'DEMO-0004';
      // Static setup in the documentation range (U8 network page).
      amp
        ..networkMode = NetworkMode.staticIp.code
        ..networkMask = const [255, 255, 255, 0]
        ..networkGateway = const [192, 0, 2, 1];
    }
    void put(DeviceParameter p, Object v) =>
        amp.image.setRange(p.offset, p.offset + p.length, p.encode(v));
    for (var ch = 0; ch < 4; ch++) {
      put(DeviceParameter.speakerName(ch), speakerNames[index][ch]);
      put(DeviceParameter.mute(ch, ChannelIo.output), ch == 3);
      put(DeviceParameter.volume(ch, ChannelIo.output), const [-3.0, -3.0, 0.0, -6.0][ch]);
    }
    put(DeviceParameter.sceneName, index == 3 ? 'Hall' : 'Main');
    // Inputs: names, unmuted, a source and a priority chain each (newer
    // platform: the plug-in card is AES, code 2).
    for (var ch = 0; ch < 4; ch++) {
      put(DeviceParameter.sourceName(ch), sourceNames[ch]);
      put(DeviceParameter.mute(ch, ChannelIo.input), false);
      put(DeviceParameter.source(ch), ch == 2 ? 2 : 0);
      put(DeviceParameter.priorityFirst(ch), ch == 2 ? 2 : 0);
      put(DeviceParameter.prioritySecond(ch), ch == 2 ? 0 : 2);
      put(DeviceParameter.priorityBackup(ch), 0);
      put(DeviceParameter.priorityThreshold(ch), -40);
      put(DeviceParameter.gainMatchingLevel(ch, 2), -2.0);
    }
    // Filters (U4): outputs with a plausible tuning so the EQ editor has
    // something to show. Subs and tops on the first amp. Inputs flat,
    // except the first amp's mix inputs (R6b): a 25 Hz high-pass and two
    // gentle bands, as on the input pages of the mockups.
    FilterBand band(int type, double f, {double g = 0, double q = 0.707, bool on = true}) =>
        FilterBand(type: type, enabled: on, gainDb: g, freqHz: f, q: q);
    for (var ch = 0; ch < 4; ch++) {
      final mix = index == 0 && ch < 2;
      put(
        DeviceParameter.filterBand(ch, ChannelIo.input, highPassSlot),
        mix ? band(PassType.bw24.code, 25) : band(4, 20, on: false),
      );
      if (mix) {
        put(
          DeviceParameter.filterBand(ch, ChannelIo.input, 1),
          band(PeqType.peaking.code, 120, g: -2, q: 1),
        );
        put(
          DeviceParameter.filterBand(ch, ChannelIo.input, 2),
          band(PeqType.highShelf.code, 8000, g: 1.5, q: 0.7),
        );
      }
      put(DeviceParameter.filterBand(ch, ChannelIo.input, lowPassSlot), band(6, 20000, on: false));
      final sub = index == 0 && ch < 2;
      final top = index == 0 && ch >= 2;
      final out = <int, FilterBand>{
        highPassSlot: sub
            ? band(PassType.bw24.code, 30)
            : band(top ? PassType.lr24.code : PassType.bw24.code, top ? 100 : 60),
        lowPassSlot: sub
            ? band(PassType.lr24.code, 100)
            : band(PassType.lr24.code, 20000, on: false),
        if (sub) 1: band(PeqType.peaking.code, 55, g: 3, q: 2),
        if (top) 1: band(PeqType.peaking.code, 250, g: -2.5, q: 1.4),
        if (top) 2: band(PeqType.peaking.code, 3150, g: -3, q: 2),
        if (top) 3: band(PeqType.highShelf.code, 10000, g: 2.5, q: 0.8),
      };
      for (final e in out.entries) {
        put(DeviceParameter.filterBand(ch, ChannelIo.output, e.key), e.value);
      }
    }
    // FIR (U4): the tops of the first amp carry a linear-phase correction,
    // active; every other output has the factory state (pass-through,
    // bypassed).
    for (var ch = 0; ch < 4; ch++) {
      final withFir = index == 0 && ch >= 2;
      if (withFir) amp.firs[ch] = demoTopFir;
      put(DeviceParameter.firBypass(ch), !withFir);
      // Dynamic EQ: factory state off (bypass byte 1, E1 analysis).
      put(DeviceParameter.deq(ParameterKind.deqBypass, ch), true);
    }
    // Limiters and noise gate (U5): plausible values; the first amp's
    // Sub L limits a little (see the heartbeat). Gate off on the subs.
    for (var ch = 0; ch < 4; ch++) {
      DeviceParameter l(ParameterKind k) => DeviceParameter.limiter(k, ch);
      final sub = index == 0 && ch < 2;
      put(l(ParameterKind.rmsThreshold), index == 0 && ch == 0 ? 7.0 : (sub ? 40.0 : 28.0));
      put(l(ParameterKind.rmsAttack), sub ? 40 : 20);
      put(l(ParameterKind.rmsRelease), 8);
      put(l(ParameterKind.rmsBypass), false);
      put(l(ParameterKind.rmsAuto), index == 3 && ch == 0);
      put(l(ParameterKind.peakThreshold), sub ? 80.0 : 56.0);
      put(l(ParameterKind.peakHold), 10);
      put(l(ParameterKind.peakDecay), 200);
      put(l(ParameterKind.peakBypass), false);
      put(DeviceParameter.noiseGate(ch), !sub);
      put(DeviceParameter.load(ch), sub ? 4.0 : 8.0);
    }
    // Matrix: each output fed by its own input; on the first amp the subs
    // also get the other side 6 dB down. Unused cells muted at -80 dB.
    for (var out = 0; out < 4; out++) {
      for (var inp = 0; inp < 4; inp++) {
        final own = inp == out;
        final sum = index == 0 && out < 2 && inp == 1 - out;
        put(DeviceParameter.matrixGain(out, inp), own ? 0.0 : (sum ? -6.0 : -80.0));
        put(DeviceParameter.matrixMute(out, inp), !own && !sum);
      }
    }
  }

  /// A plausible linear-phase correction for the demo tops: a broad dip
  /// around 1.2 kHz and a lift above 8 kHz (frequency sampling, 512 taps,
  /// Hann window). Demo data only.
  static final FirFilter demoTopFir = () {
    const n = FirFilter.tapCount;
    const fs = 48000.0;
    double db(double f) {
      if (f <= 0) return 0;
      final o = log(f) / ln2;
      final dip = -1.5 * exp(-pow((o - log(1200) / ln2) / 0.7, 2));
      final lift = 2.0 / (1 + exp(-(o - log(8000) / ln2) * 3));
      return dip + lift;
    }

    const d = (n - 1) / 2;
    final taps = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      var acc = pow(10, db(0) / 20).toDouble();
      for (var k = 1; k < n ~/ 2; k++) {
        final mag = pow(10, db(k * fs / n) / 20).toDouble();
        acc += 2 * mag * cos(2 * pi * k * (i - d) / n);
      }
      final w = 0.5 - 0.5 * cos(2 * pi * (i + 0.5) / n);
      taps[i] = acc / n * w;
    }
    return FirFilter(name: 'Top LinPhase v2', taps: taps);
  }();

  static const List<String> sourceNames = ['Mix L', 'Mix R', 'Playback', 'Spare'];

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
        _writeHeartbeat(h);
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
    final d = device(host);
    // Unverified peak: the real model marks output 2's peak limiter, so the
    // limiter panel shows `Write again` (U5).
    final peak = DeviceParameter.limiter(ParameterKind.peakThreshold, 1);
    if (s.kind == DemoScenarioKind.unverifiedPeak) {
      d?.parameters?.markPeakUnverified([1], 'demo: peak limiter after a scene recall');
    } else {
      d?.parameters?.store.clearUnverified(peak);
    }
    if (d != null && d.monitor != null) {
      final m = d.monitor!;
      if (d.parameters != null) {
        reportCounts(d);
      } else {
        final extra = extraParameterCounts(d);
        m.reportParameters(deviating: extra.deviating, unverified: extra.unverified);
      }
    }
    if (s.kind == DemoScenarioKind.foreignLock) _sendImportNotice(host);
  }

  @override
  ({int deviating, int unverified}) extraParameterCounts(FleetDevice device) {
    final s = scenario(device.host);
    return (
      deviating: s.kind == DemoScenarioKind.deviating ? 2 : 0,
      unverified: s.kind == DemoScenarioKind.unverifiedPeak && device.parameters == null ? 1 : 0,
    );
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

    final a = amp(host);
    final standby = DeviceParameter.standby.decode(a.image) as bool;
    bool muted(int ch) => DeviceParameter.mute(ch, ChannelIo.output).decode(a.image) as bool;
    // A muted output idles (code 8); standby shows on every channel.
    final status = [for (var ch = 0; ch < 4; ch++) standby ? 1 : (offline || muted(ch) ? 8 : 0)];
    if (s.kind == DemoScenarioKind.channelStatus) status[1] = s.statusCode!;
    bool quiet(int ch) => offline || status[ch] == 8 || status[ch] == 1;
    a.heartbeatBody = HeartbeatParser.encode(
      temperature: const [38, 39, 37, 36],
      supplyTemperature: 41,
      outputVoltage: [for (var ch = 0; ch < 4; ch++) quiet(ch) ? 0 : 40 * level(ch)],
      outputCurrent: [for (var ch = 0; ch < 4; ch++) quiet(ch) ? 0 : 2 * level(ch)],
      status: status,
      signalLevel: [for (var ch = 0; ch < 4; ch++) quiet(ch) ? 0 : level(ch)],
      limiter: [for (var ch = 0; ch < 4; ch++) quiet(ch) ? 0 : _reduction(a, ch, 40 * level(ch))],
    );
  }

  /// Gain reduction a simple RMS limiter would show for [vpk] (sine):
  /// 0 below the threshold or when bypassed. A demo model, not the DSP's.
  static double _reduction(SimulatedAmp a, int ch, double vpk) {
    final thr = DeviceParameter.limiter(ParameterKind.rmsThreshold, ch).decode(a.image) as double;
    final off = DeviceParameter.limiter(ParameterKind.rmsBypass, ch).decode(a.image) as bool;
    final vrms = vpk / sqrt2;
    if (off || thr <= 0 || vrms <= thr) return 0;
    return 20 * log(thr / vrms) / ln10;
  }

  @override
  Future<void> shutdown() async {
    _animation?.cancel();
    _animation = null;
    await super.shutdown();
  }
}
