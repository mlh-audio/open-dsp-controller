// v118 platform adapter against SIMULATED amps (see test/support). The
// simulation models documented device behaviour (limiter clamping, erased
// preset slots, the import interruption and a hidden "live" peak threshold
// that the state image does not show). These tests prove the adapter's
// logic against that model only, not against real hardware.

import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

import 'support/preset_fixture.dart';

const int ampCount = 8;
const int seeds = 10;
String hostOf(int i) => '10.0.4.${11 + i}';

T runFake<T>(T Function(FakeAsync async) body) {
  late T result;
  fakeAsync((async) => result = body(async));
  return result;
}

final DeviceIdentity simIdentity = DeviceIdentity.parse(SimulatedAmp.simName);

class Rig {
  Rig({int seed = 1, double loss = 0, int amps = 1}) : net = SimNetwork(seed: seed, loss: loss) {
    for (var i = 0; i < amps; i++) {
      net.addAmp(hostOf(i), ampSeed: seed * 100 + i);
    }
    router = DeviceRouter(net);
    adapters = [
      for (var i = 0; i < amps; i++)
        V118Adapter(router.session(DeviceAddress(hostOf(i))), simIdentity),
    ];
  }

  final SimNetwork net;
  late final DeviceRouter router;
  late final List<V118Adapter> adapters;

  SimulatedAmp amp(int i) => net.amps[hostOf(i)]!;
  V118Adapter get adapter => adapters.first;

  void close(FakeAsync async) {
    router.close();
    async.flushMicrotasks();
  }
}

/// Test preset whose limiter values differ from the simulated amp's start
/// state on every channel.
PresetV118 limiterPreset() {
  final p = buildTestPreset();
  for (var ch = 0; ch < 4; ch++) {
    p.channels[ch].rmsLimiter
      ..thresholdVrms = 50.0 + ch
      ..attackMs = 20;
    p.channels[ch].peakLimiter
      ..thresholdVp = 80.0 + ch
      ..holdMs = 20
      ..decayMs = 200;
  }
  p.channels[3].peakLimiter.bypass = 1;
  return p;
}

LimiterState stateOf(SimulatedAmp amp, int ch) => LimiterState.read(amp.image, ch);

void main() {
  test('limiter writes converge on 8 amps with 15 % loss and jitter', () {
    for (var seed = 1; seed <= seeds; seed++) {
      runFake((async) {
        final rig = Rig(seed: seed, loss: 0.15, amps: ampCount);
        final results = <LimiterWriteResult>[];
        final members = <MemberResult>[];
        for (var i = 0; i < ampCount; i++) {
          for (var ch = 0; ch < 4; ch++) {
            rig.adapters[i]
                .setLimiter(
                  ch,
                  LimiterTarget(
                    rmsThresholdVrms: 30.0 + i + ch / 2,
                    rmsAttackMs: 5 + ch,
                    peakHoldMs: 15,
                    peakThresholdVp: 60.0 + i,
                    peakBypass: ch == 2,
                  ),
                )
                .then(results.add);
          }
        }
        // EQ changes queued behind the limiter writes on the same devices.
        const engine = FilterEngine();
        engine
            .applyGroupEq(
              [for (final a in rig.adapters) ChannelRef(a.session, 0)],
              const {3: BandTarget(type: 0, enabled: true, gainDb: -2, freqHz: 400, q: 1)},
            )
            .then((g) => members.addAll(g.members));

        async.elapse(const Duration(minutes: 5));
        expect(results, hasLength(ampCount * 4), reason: 'seed $seed');
        for (final r in results) {
          expect(r.ok, isTrue, reason: 'seed $seed: $r');
          expect(r.readBackVerified, isTrue);
          expect(r.caveats, contains(KnownIssue.peakThresholdSafeloadRace));
        }
        expect(members.where((m) => !m.ok), isEmpty, reason: 'seed $seed');
        for (var i = 0; i < ampCount; i++) {
          for (var ch = 0; ch < 4; ch++) {
            final s = stateOf(rig.amp(i), ch);
            expect(s.rmsThresholdVrms, toFloat32(30.0 + i + ch / 2));
            expect(s.rmsAttackMs, 5 + ch);
            expect(s.peakHoldMs, 15);
            expect(s.peakThresholdVp, 60.0 + i);
            expect(s.peakBypass, ch == 2);
          }
          // HP/LP of the EQ channel untouched by the limiter work.
          expect(
            rig.amp(i).state.band(0, ChannelIo.input, highPassSlot),
            SimulatedAmp.initialBand(highPassSlot),
          );
        }
        rig.close(async);
      });
    }
  });

  test('only changed fields are sent; the threshold goes last', () {
    runFake((async) {
      final rig = Rig();
      LimiterWriteResult? r;
      rig.adapter
          .setLimiter(1, const LimiterTarget(peakThresholdVp: 70, peakHoldMs: 30, rmsAttackMs: 10))
          .then((x) => r = x);
      async.elapse(const Duration(seconds: 10));
      // rms attack is already 10 in the start state.
      expect(r!.sentFields, ['peak.hold', 'peak.threshold']);
      expect(r!.rounds, 2);
      rig.close(async);
    });
  });

  test('a threshold the device clamps is reported, not resent forever', () {
    runFake((async) {
      final rig = Rig();
      LimiterWriteResult? r;
      rig.adapter.setLimiter(0, const LimiterTarget(peakThresholdVp: 150)).then((x) => r = x);
      async.elapse(const Duration(seconds: 10));
      expect(r!.ok, isFalse);
      expect(r!.readBackVerified, isTrue);
      expect(r!.deviceAdjusted, {'peak.threshold': SimulatedAmp.peakMax});
      expect(r!.mismatches, ['peak.threshold']);
      // Sent at most once per round (unchanged 3 times after the first).
      expect(r!.sentFields.where((f) => f == 'peak.threshold').length, lessThanOrEqualTo(4));
      rig.close(async);
    });
  });

  test('invalid limiter values are refused before anything is queued', () {
    runFake((async) {
      final rig = Rig();
      expect(
        () => rig.adapter.setLimiter(0, const LimiterTarget(peakThresholdVp: double.nan)),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => rig.adapter.setLimiter(4, const LimiterTarget(peakHoldMs: 10)),
        throwsA(isA<ValidationException>()),
      );
      expect(rig.net.clientLog, isEmpty);
      rig.close(async);
    });
  });

  test('import on 8 amps with 15 % loss: limiters checked, peak state honestly unverified', () {
    for (var seed = 1; seed <= 5; seed++) {
      runFake((async) {
        final rig = Rig(seed: seed, loss: 0.15, amps: ampCount);
        final file = PresetV118Codec.encode(limiterPreset());
        final reports = <DeviceApplyReport>[];
        for (final a in rig.adapters) {
          a.importPreset(file).then(reports.add);
        }
        async.elapse(const Duration(minutes: 5));
        expect(reports, hasLength(ampCount));
        for (final r in reports) {
          expect(r.ok, isTrue, reason: 'seed $seed: $r');
          expect(r.limiters!.storedOk, isTrue);
          // Channel 3 has the peak limiter bypassed.
          expect(r.limiters!.peakUnverifiedChannels, [0, 1, 2]);
          expect(r.caveats, contains(KnownIssue.peakThresholdSafeloadRace));
        }
        rig.close(async);
      });
    }
  });

  test('failed import: limiters are still brought to the preset values', () {
    runFake((async) {
      final rig = Rig();
      final amp = rig.amp(0);
      amp.interruptNextImports = 3;
      final preset = limiterPreset();
      DeviceApplyReport? r;
      rig.adapter.importPreset(PresetV118Codec.encode(preset)).then((x) => r = x);
      async.elapse(const Duration(seconds: 60));
      expect(r!.importResult!.ok, isFalse);
      expect(r!.ok, isFalse);
      final lim = r!.limiters!;
      expect(lim.storedOk, isTrue, reason: '$lim');
      for (var ch = 0; ch < 4; ch++) {
        expect(lim.channels[ch].mismatches, isNotEmpty);
        expect(lim.channels[ch].correction!.ok, isTrue);
        final s = stateOf(amp, ch);
        final want = preset.channels[ch];
        expect(s.rmsThresholdVrms, want.rmsLimiter.thresholdVrms);
        expect(s.peakThresholdVp, want.peakLimiter.thresholdVp);
        expect(s.peakHoldMs, want.peakLimiter.holdMs);
        expect(s.peakBypass, want.peakLimiter.bypass != 0);
      }
      rig.close(async);
    });
  });

  test('recall of a stored slot checks and enforces the expected limiters', () {
    runFake((async) {
      final rig = Rig();
      final amp = rig.amp(0);
      final expected = limiterPreset();
      final expectedFile = PresetV118Codec.encode(expected);
      // The slot on the device holds the same preset except one threshold.
      final slot = Uint8List.fromList(expectedFile);
      ByteData.sublistView(slot).setFloat32(36 + 515 + 76, 99, Endian.little);
      amp.presetSlots[2] = slot;
      amp.presetNames[2] = 'Two';

      DeviceApplyReport? r;
      rig.adapter.recallPreset(2, expectedFile: expectedFile).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(amp.recalls, 1);
      expect(r!.recallSent, isTrue);
      expect(r!.erasedSlotLoaded, isFalse);
      expect(r!.ok, isTrue, reason: '$r');
      expect(r!.limiters!.channels[1].mismatches, ['peak.threshold']);
      expect(r!.limiters!.channels[1].correction!.ok, isTrue);
      expect(stateOf(amp, 1).peakThresholdVp, 81);
      rig.close(async);
    });
  });

  test('recall of an erased slot is detected and the previous state restored', () {
    runFake((async) {
      final rig = Rig();
      final amp = rig.amp(0);
      final before = Uint8List.fromList(amp.image);
      DeviceApplyReport? r;
      rig.adapter.recallPreset(7, allowEmptySlot: true).then((x) => r = x);
      async.elapse(const Duration(seconds: 60));
      expect(amp.recalls, 1);
      expect(r!.erasedSlotLoaded, isTrue);
      expect(r!.ok, isFalse, reason: 'an erased slot is never reported as success');
      expect(r!.error, contains('erased'));
      expect(r!.restoredPrevious!.ok, isTrue);
      expect(r!.limiters!.storedOk, isTrue);
      expect(amp.image, before);
      rig.close(async);
    });
  });

  test('erased slot without restore: reported, nothing else written', () {
    runFake((async) {
      final net = SimNetwork(seed: 1, loss: 0);
      final amp = net.addAmp(hostOf(0));
      final router = DeviceRouter(net);
      final adapter = V118Adapter(
        router.session(DeviceAddress(hostOf(0))),
        simIdentity,
        config: const V118AdapterConfig(restoreAfterErasedSlot: false),
      );
      DeviceApplyReport? r;
      adapter.recallPreset(3, allowEmptySlot: true).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.erasedSlotLoaded, isTrue);
      expect(r!.restoredPrevious, isNull);
      expect(r!.limiters!.storedOk, isFalse);
      expect(amp.importsApplied, 0);
      router.close();
      async.flushMicrotasks();
    });
  });

  test('70 V / 100 V goes through a full import, never the single command', () {
    runFake((async) {
      final rig = Rig(loss: 0.15, seed: 3);
      final amp = rig.amp(0);
      DeviceApplyReport? r;
      rig.adapter.setOutputMode(2, OutputMode.line70V).then((x) => r = x);
      async.elapse(const Duration(seconds: 60));
      expect(r!.ok, isTrue, reason: '$r');
      expect(amp.outputModeCommands, 0);
      expect(amp.importsApplied, greaterThanOrEqualTo(1));
      expect(amp.image[36 + 2 * 515 + 367], OutputMode.line70V.code);
      expect(r!.caveats, contains(KnownIssue.outputModeSingleCommand));

      // Same mode again: nothing is imported.
      final imports = amp.importsApplied;
      r = null;
      rig.adapter.setOutputMode(2, OutputMode.line70V).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue);
      expect(r!.importResult, isNull);
      expect(amp.importsApplied, imports);
      rig.close(async);
    });
  });

  test('output mode is not changed when the device state is invalid', () {
    runFake((async) {
      final rig = Rig();
      final amp = rig.amp(0);
      // NaN in a filter of the device state: re-importing it could hang a
      // real device, so the adapter must not send it.
      ByteData.sublistView(amp.image).setFloat32(36 + 85 + 5, double.nan, Endian.little);
      DeviceApplyReport? r;
      rig.adapter.setOutputMode(0, OutputMode.line100V).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isFalse);
      expect(r!.error, contains('not valid'));
      expect(amp.importsApplied, 0);
      expect(amp.outputModeCommands, 0);
      rig.close(async);
    });
  });

  test('the read-back cannot see the peak race; the adapter does not claim it can', () {
    runFake((async) {
      final rig = Rig();
      final amp = rig.amp(0)..peakRaceProbability = 1.0;
      DeviceApplyReport? r;
      rig.adapter.importPreset(PresetV118Codec.encode(limiterPreset())).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      // Every live threshold is wrong in the simulation ...
      expect(amp.livePeakOk, [false, false, false, false]);
      // ... the stored state is right, and the report flags every active
      // peak limiter as unverified instead of calling it fine.
      expect(r!.limiters!.storedOk, isTrue);
      expect(r!.limiters!.peakUnverifiedChannels, [0, 1, 2]);
      rig.close(async);
    });
  });

  test('refresh re-writes one channel with a changed value first', () {
    runFake((async) {
      final rig = Rig();
      final amp = rig.amp(0)..peakRaceProbability = 1.0;
      rig.adapter.importPreset(PresetV118Codec.encode(limiterPreset()));
      async.elapse(const Duration(seconds: 30));
      expect(amp.livePeakOk[1], isFalse);

      // Sending the stored value again reaches the image but not the live
      // state in our model (the documented firmware skips unchanged values).
      final writes = List.of(amp.livePeakWrites);
      rig.adapter.session.sendUnverified(const LimiterCommands().peakThreshold(1, 81));
      async.elapse(const Duration(seconds: 5));
      expect(amp.livePeakWrites, writes);

      amp.peakRaceProbability = 0;
      PeakRefreshResult? r;
      rig.adapter.refreshPeakThreshold(1).then((x) => r = x);
      async.elapse(const Duration(seconds: 10));
      expect(r!.ok, isTrue, reason: '$r');
      expect(r!.thresholdVp, 81);
      expect(r!.sentValues, [toFloat32(81 * 0.95), 81]);
      expect(r!.caveats, [KnownIssue.peakThresholdSafeloadRace]);
      expect(amp.livePeakOk, [false, true, false, false], reason: 'only channel 1 re-written');
      expect(stateOf(amp, 1).peakThresholdVp, 81);
      rig.close(async);
    });
  });

  test('check after power-up: plausibility only, every active peak unverified', () {
    runFake((async) {
      final rig = Rig();
      LimiterCheckReport? r;
      rig.adapter.checkLimiters().then((x) => r = x);
      async.elapse(const Duration(seconds: 10));
      expect(r!.storedOk, isTrue);
      expect(r!.peakUnverifiedChannels, [0, 1, 2, 3]);
      rig.close(async);
    });
  });

  test('adapter selection follows the platform digits', () {
    runFake((async) {
      final rig = Rig();
      final s = rig.adapter.session;
      expect(
        PlatformAdapters.forDevice(s, DeviceIdentity.parse('42404B06-005118')),
        isA<V118Adapter>(),
      );
      expect(
        PlatformAdapters.forDevice(s, DeviceIdentity.parse('39404B06-106119')),
        isA<V119Adapter>(),
      );
      expect(
        () => PlatformAdapters.forDevice(s, DeviceIdentity.parse('39404B06-007118')),
        throwsUnsupportedError,
      );
      rig.close(async);
    });
  });
}
