// Integration tests of the core engine against an EMULATED v118 amplifier.
//
// The emulator executes the amplifier firmware on a CPU emulator with
// software models of the network chip, EEPROM and DSP. It is not part of
// this repository (the firmware and snapshots must never be committed) and
// it is not real hardware. What these tests show: our framing, ACK handling,
// sync read, verified writes, group EQ and preset import work against the
// emulated firmware's protocol handling over real UDP sockets. What they do
// not show: DSP audio behaviour, analog output, timing of a real network or
// the peak-threshold race (invisible to any read-back, see M4).
//
// Skipped unless OPEN_DSP_EMULATOR_DIR is set. Run with:
//   OPEN_DSP_EMULATOR_DIR=/tmp/emu flutter test --tags emulator
@Tags(['emulator'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'emulator_bridge.dart';

/// The emulator runs slower than a real amp and shares one CPU between all
/// emulated amps, so timeouts are wider than the app defaults.
const SessionConfig emulatorConfig = SessionConfig(
  ackTimeout: Duration(milliseconds: 400),
  replyTimeout: Duration(milliseconds: 2500),
  maxSendAttempts: 10,
  maxReadAttempts: 20,
  maxVerifyRounds: 6,
);

const int groupAmps = 4;
const Timeout slow = Timeout(Duration(minutes: 5));

class Rig {
  Rig._(this.bridge, this.transport, this.router);

  final EmulatorBridge bridge;
  final UdpDatagramTransport transport;
  final DeviceRouter router;

  static Future<Rig> start({required int amps, required String firstIp, double loss = 0}) async {
    final bridge = await EmulatorBridge.start(amps: amps, firstIp: firstIp, loss: loss);
    final transport = await UdpDatagramTransport.bind();
    return Rig._(bridge, transport, DeviceRouter(transport));
  }

  List<DeviceSession> get sessions => [
    for (final h in bridge.hosts) router.session(DeviceAddress(h), config: emulatorConfig),
  ];

  Future<void> close() async {
    await router.close();
    await transport.close();
    await bridge.stop();
  }
}

/// Sends a discovery request and returns the device name the amp answers
/// with (the answer is a data frame, not an ACK).
Future<String> discoverName(Rig rig, DeviceSession s) async {
  final reply = s.unsolicited.firstWhere((f) => f.header.function == FunctionCode.discovery);
  for (final d in Command(function: FunctionCode.discovery, status: 2).encodeDatagrams()) {
    rig.transport.send(s.address, d);
  }
  final f = await reply.timeout(const Duration(seconds: 5));
  final end = f.body.indexOf(0);
  return String.fromCharCodes(
    f.body.sublist(0, end < 0 ? (f.body.length < 32 ? f.body.length : 32) : end),
  );
}

FilterBand applyTarget(FilterBand b, BandTarget t) => FilterBand(
  type: t.type ?? b.type,
  enabled: t.enabled ?? b.enabled,
  gainDb: t.gainDb ?? b.gainDb,
  freqHz: t.freqHz ?? b.freqHz,
  q: t.q ?? b.q,
);

/// Runs the same concurrent scenario as the simulated sync harness (group EQ
/// on channels 1+2, per-channel HP changes in parallel, a second group, a
/// second change of the same slot) and checks every band of every amp.
Future<void> groupScenario(Rig rig) async {
  final sessions = rig.sessions;
  final before = await Future.wait(sessions.map((s) => s.read()));
  const engine = FilterEngine();

  final groupA = [
    for (final s in sessions)
      for (final ch in [0, 1]) ChannelRef(s, ch),
  ];
  final groupB = [
    for (final s in sessions.take(2))
      for (final ch in [2, 3]) ChannelRef(s, ch),
  ];
  final eqA1 = {
    1: const BandTarget(type: 1, enabled: true, gainDb: 6, freqHz: 80, q: 0.7),
    3: const BandTarget(type: 0, enabled: true, gainDb: -3, freqHz: 250, q: 2),
  };
  final eqB = {2: const BandTarget(type: 0, enabled: true, gainDb: 4.5, freqHz: 1000, q: 1.2)};
  final eqA2 = {1: const BandTarget(gainDb: 4)};

  final expected = <(int, int, int), BandTarget>{};
  void expectBands(Iterable<(int, int)> members, Map<int, BandTarget> bands) {
    for (final (amp, ch) in members) {
      bands.forEach((slot, t) {
        final prev = expected[(amp, ch, slot)];
        expected[(amp, ch, slot)] = prev == null
            ? t
            : BandTarget(
                type: t.type ?? prev.type,
                enabled: t.enabled ?? prev.enabled,
                gainDb: t.gainDb ?? prev.gainDb,
                freqHz: t.freqHz ?? prev.freqHz,
                q: t.q ?? prev.q,
              );
      });
    }
  }

  final ops = <Future<Object>>[];
  ops.add(engine.applyGroupEq(groupA, eqA1));
  expectBands([
    for (var i = 0; i < sessions.length; i++)
      for (final c in [0, 1]) (i, c),
  ], eqA1);
  for (var i = 0; i < sessions.length; i++) {
    final hp = {0: BandTarget(freqHz: 30.0 + i)};
    ops.add(engine.setChannelBands(ChannelRef(sessions[i], 0), hp));
    expectBands([(i, 0)], hp);
  }
  ops.add(engine.applyGroupEq(groupB, eqB));
  expectBands([
    for (var i = 0; i < 2; i++)
      for (final c in [2, 3]) (i, c),
  ], eqB);
  ops.add(engine.applyGroupEq(groupA, eqA2));
  expectBands([
    for (var i = 0; i < sessions.length; i++)
      for (final c in [0, 1]) (i, c),
  ], eqA2);

  final results = <MemberResult>[];
  for (final r in await Future.wait(ops)) {
    if (r is GroupResult) results.addAll(r.members);
    if (r is MemberResult) results.add(r);
  }
  final failed = results.where((r) => !r.ok).toList();
  expect(failed, isEmpty, reason: '$failed');

  // Independent read of every amp after all jobs: every band is either the
  // expectation or unchanged from before (HP/LP of group members included).
  final after = await Future.wait(sessions.map((s) => s.read()));
  final diff = <String>[];
  for (var i = 0; i < sessions.length; i++) {
    for (var ch = 0; ch < SdImageV118.channelCount; ch++) {
      for (final io in ChannelIo.values) {
        for (var slot = 0; slot < filterSlotCount; slot++) {
          final was = before[i].band(ch, io, slot);
          final got = after[i].band(ch, io, slot);
          final t = io == ChannelIo.input ? expected[(i, ch, slot)] : null;
          if (t == null) {
            if (got != was) {
              diff.add('amp${i + 1} ch${ch + 1} ${io.name} slot $slot changed: $was -> $got');
            }
          } else if (!t.isSatisfiedBy(got)) {
            diff.add('amp${i + 1} ch${ch + 1} ${io.name} slot $slot: $got, wanted $t');
          }
        }
      }
    }
  }
  expect(diff, isEmpty, reason: diff.join('\n'));
}

void main() {
  final skip = EmulatorEnv.skipReason;

  group('v118 emulator, no loss', skip: skip, () {
    late Rig rig;
    setUpAll(() async => rig = await Rig.start(amps: groupAmps, firstIp: '127.0.0.2'));
    tearDownAll(() => rig.close());

    test('discovery answers with a v118 device name', () async {
      final name = await discoverName(rig, rig.sessions.first);
      final id = DeviceIdentity.parse(name);
      expect(id.generation, PlatformGeneration.v118, reason: name);
      expect(id.hasBlockingIssue, isFalse, reason: '${id.issues}');
    });

    test('discovery by manual IP finds every emulated amp', () async {
      final disc = DeviceDiscovery(rig.transport, broadcastAddresses: const []);
      for (final h in rig.bridge.hosts) {
        disc.addManualHost(h);
      }
      final found = await disc.scan(window: const Duration(seconds: 4));
      await disc.close();
      expect(found.map((d) => d.host).toSet(), rig.bridge.hosts.toSet());
      for (final d in found) {
        expect(d.identity!.generation, PlatformGeneration.v118, reason: d.info!.name);
        expect(d.info!.raw, hasLength(DiscoveryInfo.length));
      }
    }, timeout: slow);

    test('heartbeat monitor: online with fresh, parsed telemetry', () async {
      final s = rig.sessions[2];
      final monitor = DeviceMonitor(
        s,
        PlatformGeneration.v118,
        config: const MonitorConfig(
          heartbeatInterval: Duration(milliseconds: 300),
          heartbeatTimeout: Duration(milliseconds: 2500),
          telemetryStaleAfter: Duration(seconds: 5),
          offlineAfter: Duration(seconds: 15),
        ),
      );
      final first = monitor.telemetry.first;
      monitor.start();
      final t = await first.timeout(const Duration(seconds: 20));
      // The emulated amp has no signal: every channel idle, nothing measured.
      for (final c in t.channels) {
        expect(c.status.condition, ChannelCondition.idle);
        expect(c.outputVoltage, 0);
        expect(c.overThreshold, isFalse);
      }
      monitor.refresh();
      expect(monitor.state.connection, ConnectionState.online);
      expect(monitor.state.telemetry, TelemetryFreshness.fresh);
      await monitor.close();
    }, timeout: slow);

    test('sync read returns an image the v118 codec roundtrips byte for byte', () async {
      final img = await rig.sessions.first.read();
      expect(img.bytes, hasLength(SdImageV118.length));
      expect(PresetV118Codec.encode(PresetV118Codec.decode(img.bytes)), img.bytes);
    });

    test('group EQ with parallel HP changes converges without filter overwrite', () async {
      await groupScenario(rig);
      // The emulated firmware's ACK never echoes our datagram (isDeviceAck);
      // the engine must still have accepted its ACKs.
      final sessions = rig.sessions;
      expect(sessions.fold(0, (n, s) => n + s.stats.acksMatched), greaterThan(0));
      expect(sessions.fold(0, (n, s) => n + s.stats.acksEchoed), 0);
    }, timeout: slow);

    test('limiter write is stored and confirmed by read-back', () async {
      final s = rig.sessions[1];
      final adapter = V118Adapter(s, DeviceIdentity.parse(await discoverName(rig, s)));
      final before = PresetV118Codec.decode((await s.read()).bytes);
      final rms = before.channels[2].rmsLimiter.thresholdVrms;
      final target = LimiterTarget(rmsThresholdVrms: rms > 20 ? rms - 10 : rms + 10);
      final r = await adapter.setLimiter(2, target);
      expect(r.ok, isTrue, reason: '$r');
      final check = await adapter.checkLimiters(
        expected: [null, null, target, null],
        correct: false,
      );
      expect(check.storedOk, isTrue, reason: '$check');
    }, timeout: slow);

    // Milestone 5 finding: the emulated device's own state has Q = 0 on its
    // disabled high-pass / low-pass slots. The preset validator accepts that
    // (and only that), so the device's unmodified state can be imported back.
    test('device state with Q = 0 on disabled HP/LP slots passes validation', () async {
      final p = PresetV118Codec.decode((await rig.sessions[3].read()).bytes);
      var zeroQ = 0;
      for (final ch in p.channels) {
        for (final block in [ch.inputEq, ch.outputEq]) {
          for (final slot in [highPassSlot, lowPassSlot]) {
            final b = block.slots[slot].band;
            if (b.q == 0) {
              zeroQ++;
              expect(b.enabled, isFalse, reason: 'Q = 0 on an enabled slot');
            }
          }
        }
      }
      expect(zeroQ, greaterThan(0), reason: 'emulator state changed; finding no longer applies');
      expect(const PresetValidator().issues(p), isEmpty);
    });

    test('preset import is verified by sync read', () async {
      final s = rig.sessions[2];
      final adapter = V118Adapter(s, DeviceIdentity.parse(await discoverName(rig, s)));
      final p = PresetV118Codec.decode((await s.read()).bytes);
      p.channels[0].inputEq.slots[4].band = const FilterBand(
        type: 0,
        enabled: true,
        gainDb: -4,
        freqHz: 2000,
        q: 1.5,
      );
      p.channels[1].volumeOutDb = -6;
      final file = PresetV118Codec.encode(p);
      final r = await adapter.importPreset(file);
      expect(r.ok, isTrue, reason: '$r');
      final after = await s.read();
      expect(after.band(0, ChannelIo.input, 4).gainDb, -4);
      expect(PresetV118Codec.decode(after.bytes).channels[1].volumeOutDb, -6);
      // Peak thresholds are reported as unverified by design (M4).
      expect(r.limiters?.peakUnverifiedChannels, isNotEmpty);
    }, timeout: slow);
    test('FIR load is read back within tolerance, bypass and remove work', () async {
      final s = rig.sessions[3];
      final adapter = V118Adapter(
        s,
        DeviceIdentity.parse(await discoverName(rig, s)),
        config: const V118AdapterConfig(firSettle: Duration(seconds: 2)),
      );
      final before = await adapter.readFir(1);
      expect(before.ok, isTrue, reason: '$before');
      expect(before.filter!.isUnitImpulse, isTrue, reason: 'factory state');
      expect(before.bypassed, isTrue, reason: 'factory state: bypassed');
      final taps = [
        for (var i = 0; i < 512; i++) i == 0 ? 0.9 : 0.4 / (i + 1) * (i.isEven ? 1 : -1),
      ];
      final r = await adapter.loadFir(1, FirFilter(name: 'IT', taps: taps));
      expect(r.ok, isTrue, reason: '$r');
      expect(r.comparison!.maxError, lessThan(1e-6));

      final ctl = ParameterController(adapter);
      final w = await ctl.set(DeviceParameter.firBypass(1), false);
      expect(w.ok, isTrue, reason: '$w');
      expect((await adapter.readFir(1)).bypassed, isFalse);
      await ctl.close();

      final rm = await adapter.removeFir(1);
      expect(rm.ok, isTrue, reason: '$rm');
      expect((await adapter.readFir(1)).filter!.isUnitImpulse, isTrue);
    }, timeout: slow);

    test('scene directory: save shows the name, clearing removes all names', () async {
      final s = rig.sessions[3];
      final adapter = V118Adapter(s, DeviceIdentity.parse(await discoverName(rig, s)));
      final d = await adapter.readSceneDirectory();
      expect(d.slotCount, 24);
      final a = await adapter.savePreset(2, 'IT-A');
      expect(a.ok, isTrue, reason: '$a');
      final b = await adapter.savePreset(9, 'IT-B');
      expect(b.ok, isTrue, reason: '$b');
      expect(b.directory!.used.map((x) => x.name), containsAll(['IT-A', 'IT-B']));
      final c = await adapter.clearPresetNames();
      expect(c.ok, isTrue, reason: '$c');
      final refused = await adapter.recallPreset(2);
      expect(refused.recallSent, isFalse);
      expect(refused.error, contains('empty'));
    }, timeout: slow);
  });

  group('v118 emulator, 15 % loss in the bridge', skip: skip, () {
    late Rig rig;
    setUpAll(() async => rig = await Rig.start(amps: groupAmps, firstIp: '127.0.0.20', loss: 0.15));
    tearDownAll(() => rig.close());

    test('group EQ with parallel HP changes converges under loss', () async {
      await groupScenario(rig);
      final retrans = rig.sessions.fold(0, (n, s) => n + s.stats.retransmissions);
      // Guards against a vacuous pass: the loss really hit the engine.
      expect(retrans, greaterThan(0));
    }, timeout: slow);
  });
}
