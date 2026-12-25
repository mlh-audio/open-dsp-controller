// Newer-platform (platform 106) adapter against SIMULATED amps. The
// simulation models what the platform's emulator showed (see
// lib/demo/simulated_amp.dart); these tests prove the adapter's logic
// against that model only, not against real hardware. Runs against the
// emulator itself are in test/integration/emulator_v119_test.dart.

import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

import '../support/preset_fixture.dart';

const String host = '10.0.6.11';
final DeviceIdentity identity = DeviceIdentity.parse(SimulatedAmp.simNameNewer);

T runFake<T>(T Function(FakeAsync async) body) {
  late T result;
  fakeAsync((async) => result = body(async));
  return result;
}

class Rig {
  Rig({int seed = 1, double loss = 0, AdapterConfig config = V119Adapter.defaultConfig})
    : net = SimNetwork(seed: seed, loss: loss) {
    net.addAmp(host, ampSeed: seed, newerPlatform: true);
    router = DeviceRouter(net);
    adapter = V119Adapter(router.session(const DeviceAddress(host)), identity, config: config);
  }

  final SimNetwork net;
  late final DeviceRouter router;
  late final V119Adapter adapter;

  SimulatedAmp get amp => net.amps[host]!;

  void close(FakeAsync async) {
    router.close();
    async.flushMicrotasks();
  }
}

/// A 2687-byte state: the test preset with limiter values that differ from
/// the simulated amp, and noise gate thresholds -40, -45, -50, -55 dB.
Uint8List newerState({String name = SimulatedAmp.simNameNewer}) {
  final p = buildTestPreset(name: name);
  for (var ch = 0; ch < 4; ch++) {
    p.channels[ch].rmsLimiter.thresholdVrms = 50.0 + ch;
    p.channels[ch].peakLimiter
      ..thresholdVp = 80.0 + ch
      ..holdMs = 20
      ..decayMs = 200;
  }
  final s = PresetV119.fromV118(PresetV118Codec.encode(p));
  for (var ch = 0; ch < 4; ch++) {
    s[PresetV119.noiseGateOffset + ch] = (-40 - 5 * ch) & 0xFF;
  }
  return s;
}

int sentWithFunction(SimNetwork net, int function) => net.clientLog[host]!.where((d) {
  final nd = NetworkData.tryParse(d);
  return nd != null && !nd.isAck && nd.step == 1 && d[networkDataSize + 1] == function;
}).length;

void main() {
  group('packetisation', () {
    final frameOf2700 = Command(
      function: FunctionCode.sync,
      status: CommandStatus.write,
      body: Uint8List(PresetV119.length),
    );

    test('2700-byte frame: v119 announces 6 datagrams with lastLen 450', () {
      final d = frameOf2700.encodeDatagrams(Packetisation.v119);
      expect(d, hasLength(6));
      for (final x in d) {
        final nd = NetworkData.tryParse(x)!;
        expect(nd.packetCount, 6);
        expect(nd.lastLen, 450);
      }
    });

    test('v118 rule keeps its quirk: 7 datagrams, the last one empty, lastLen 0', () {
      final d = frameOf2700.encodeDatagrams();
      expect(d, hasLength(7));
      expect(d.last, hasLength(networkDataSize));
      expect(NetworkData.tryParse(d.first)!.packetCount, 7);
      expect(NetworkData.tryParse(d.first)!.lastLen, 0);
    });

    test('rules agree when the length is not a multiple of 450', () {
      final c = Command(function: 9, status: 1, body: Uint8List(4));
      expect(c.encodeDatagrams(Packetisation.v119), c.encodeDatagrams());
    });

    test('a v119 reply of 6 x 450 reassembles', () {
      final a = FrameReassembler();
      ReceivedFrame? f;
      for (final d in frameOf2700.encodeDatagrams(Packetisation.v119)) {
        f = a.add(d) ?? f;
      }
      expect(f!.body, hasLength(PresetV119.length));
    });
  });

  group('state layout', () {
    test('v118 conversion appends -70 dB thresholds and 451 zeros', () {
      final v118 = PresetV118Codec.encode(buildTestPreset());
      final s = PresetV119.fromV118(v118);
      expect(s, hasLength(2687));
      expect(s.sublist(0, 2232), v118);
      for (var ch = 0; ch < 4; ch++) {
        expect(PresetV119.noiseGateDb(s, ch), -70);
      }
      expect(s.sublist(2236).every((b) => b == 0), isTrue);
    });

    test('import ignores exactly the fields the emulator did not take', () {
      expect(PresetV119.importIgnores(33), isTrue);
      expect(PresetV119.importIgnores(32), isFalse); // standby
      expect(PresetV119.importIgnores(2160), isTrue);
      expect(PresetV119.importIgnores(2231), isTrue);
      expect(PresetV119.importIgnores(2232), isFalse); // noise gate threshold
      expect(PresetV119.importIgnores(36 + 68), isTrue); // RMS max ch 1
      expect(PresetV119.importIgnores(36 + 515 + 84), isTrue); // peak max ch 2
      expect(PresetV119.importIgnores(36 + 76), isFalse); // peak threshold
      expect(PresetV119.fieldAt(2233), 'noiseGateThreshold[1]');
    });

    test('validation refuses thresholds outside -100..0 dB', () {
      final s = newerState();
      s[PresetV119.noiseGateOffset + 2] = 5;
      expect(
        () => PresetV119.validate(s, limits: ChannelLimits.newerPlatform),
        throwsA(isA<ValidationException>()),
      );
    });

    test('noise gate threshold is a newer-platform parameter', () {
      final p = DeviceParameter.noiseGateThreshold(2);
      expect(p.offset, 2234);
      expect(p.newerPlatformOnly, isTrue);
      expect(p.writePath, WritePath.singleCommand);
      final img = newerState();
      expect(p.decode(img), -50);
      expect(DeviceParameter.all, isNot(contains(p)));
      expect(DeviceParameter.allNewerPlatform, contains(p));
      final cmd = const ParameterCommands().forParameter(p, -30, img);
      expect(cmd.function, FunctionCode.noiseGateThreshold);
      expect(cmd.body, [(-30) & 0xFF]);
    });

    test('change notice for code 87 decodes to the threshold', () {
      final decoded = ParameterController.decodeNotice(
        const CommandHeader(function: 87, status: 1, channel: 3, io: 1),
        Uint8List.fromList([(-60) & 0xFF]),
      );
      expect(decoded.single.$1, DeviceParameter.noiseGateThreshold(3));
      expect(decoded.single.$2, -60);
    });
  });

  test('adapter switches the session to v119 packetisation', () {
    runFake((async) {
      final rig = Rig();
      expect(rig.adapter.session.packetisation, Packetisation.v119);
      expect(rig.adapter.generation, PlatformGeneration.v119);
      expect(rig.adapter.knownIssues, contains(KnownIssue.peakSafeloadTimingOpen));
      expect(rig.adapter.knownIssues, isNot(contains(KnownIssue.peakThresholdSafeloadRace)));
      rig.close(async);
    });
  });

  test('2687-byte import is verified with the ignored fields left out', () {
    for (var seed = 1; seed <= 5; seed++) {
      runFake((async) {
        final rig = Rig(seed: seed, loss: 0.15);
        final file = PresetFile(state: newerState()).encode();
        DeviceApplyReport? r;
        rig.adapter.importPreset(file).then((x) => r = x);
        async.elapse(const Duration(seconds: 60));
        expect(r!.ok, isTrue, reason: 'seed $seed: $r');
        expect(r!.importResult!.ok, isTrue);
        expect(r!.notes.join(), contains('rotary lock'));
        expect(r!.caveats, contains(KnownIssue.peakSafeloadTimingOpen));
        // Active peak limiters cannot be confirmed by read-back.
        expect(r!.limiters!.peakUnverifiedChannels, [0, 1, 2, 3]);
        for (var ch = 0; ch < 4; ch++) {
          expect(PresetV119.noiseGateDb(rig.amp.image, ch), -40 - 5 * ch);
          expect(LimiterState.read(rig.amp.image, ch).peakThresholdVp, 80.0 + ch);
        }
        // The device kept its own scene name text: not a mismatch.
        expect(String.fromCharCodes(rig.amp.image.sublist(2160, 2169)), 'PC Recall');
        rig.close(async);
      });
    }
  });

  test('v118 file: converted, the device converts input volumes (default)', () {
    runFake((async) {
      final rig = Rig();
      final file = PresetV118Codec.encode(buildTestPreset());
      DeviceApplyReport? r;
      rig.adapter.importPreset(file).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue, reason: '$r');
      expect(r!.notes.join(' '), contains('input volumes'));
      final sent = rig.amp.applied.lastWhere((a) => a.header.function == FunctionCode.sync);
      expect(sent.body, hasLength(2687));
      expect(String.fromCharCodes(sent.body.sublist(9, 15)), '005000');
      expect(DeviceParameter.volume(0, ChannelIo.input).decode(rig.amp.image), -18.0);
      for (var ch = 0; ch < 4; ch++) {
        expect(PresetV119.noiseGateDb(rig.amp.image, ch), -70);
      }
      rig.close(async);
    });
  });

  test('v118 file, literal conversion: device name in front, values as in the file', () {
    runFake((async) {
      final rig = Rig(
        config: const AdapterConfig(
          limits: ChannelLimits.newerPlatform,
          v118Conversion: V118Conversion.literal,
        ),
      );
      final preset = buildTestPreset();
      DeviceApplyReport? r;
      rig.adapter.importPreset(PresetV118Codec.encode(preset)).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue, reason: '$r');
      final sent = rig.amp.applied.lastWhere((a) => a.header.function == FunctionCode.sync);
      expect(String.fromCharCodes(sent.body.sublist(0, 15)), SimulatedAmp.simNameNewer);
      expect(
        DeviceParameter.volume(0, ChannelIo.input).decode(rig.amp.image),
        DeviceParameter.volume(0, ChannelIo.input).decode(PresetV118Codec.encode(preset)),
      );
      rig.close(async);
    });
  });

  test('a 2687-byte file of another platform is refused before sending', () {
    runFake((async) {
      final rig = Rig();
      expect(
        () => rig.adapter.importPreset(newerState(name: SimulatedAmp.simName)),
        throwsA(isA<ValidationException>()),
      );
      async.elapse(const Duration(seconds: 1));
      expect(rig.net.clientLog[host], isNull);
      rig.close(async);
    });
  });

  test('limiter values outside the emulator ranges are refused before sending', () {
    runFake((async) {
      final rig = Rig();
      for (final t in const [
        LimiterTarget(rmsRelease: 50),
        LimiterTarget(rmsRelease: 1),
        LimiterTarget(peakDecayMs: 10),
        LimiterTarget(peakDecayMs: 5000),
        LimiterTarget(peakHoldMs: 0),
        LimiterTarget(peakHoldMs: 2500),
      ]) {
        expect(() => rig.adapter.setLimiter(0, t), throwsA(isA<ValidationException>()));
      }
      expect(rig.net.clientLog[host], isNull);
      rig.close(async);
    });
  });

  test('limiter write in range is verified by read-back', () {
    runFake((async) {
      final rig = Rig(loss: 0.15);
      LimiterWriteResult? r;
      rig.adapter
          .setLimiter(
            1,
            const LimiterTarget(rmsRelease: 32, peakDecayMs: 1000, peakThresholdVp: 70),
          )
          .then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue, reason: '$r');
      expect(r!.readBackVerified, isTrue);
      expect(r!.caveats, contains(KnownIssue.peakSafeloadTimingOpen));
      rig.close(async);
    });
  });

  test('threshold above the device maximum: ACKed, ignored, reported', () {
    runFake((async) {
      final rig = Rig();
      LimiterWriteResult? r;
      rig.adapter.setLimiter(0, const LimiterTarget(peakThresholdVp: 190)).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isFalse);
      expect(r!.deviceAdjusted.keys, contains('peak.threshold'));
      rig.close(async);
    });
  });

  test('output mode by single command, other changed fields reported', () {
    runFake((async) {
      final rig = Rig();
      DeviceApplyReport? r;
      rig.adapter.setOutputMode(2, OutputMode.line70V).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue, reason: '$r');
      expect(r!.importResult, isNull);
      expect(sentWithFunction(rig.net, FunctionCode.outputMode), 1);
      expect(sentWithFunction(rig.net, FunctionCode.sync), greaterThan(0));
      expect(DeviceParameter.outputMode(2).decode(rig.amp.image), 1);
      expect(r!.notes.single, contains('channel[2]'));
      rig.close(async);
    });
  });

  test('state edit of a field the import ignores is refused, nothing sent', () {
    runFake((async) {
      final rig = Rig();
      DeviceApplyReport? r;
      rig.adapter
          .editState('rotary lock', (img) => DeviceParameter.rotaryLock.writeInto(img, true))
          .then((x) => r = x);
      async.elapse(const Duration(seconds: 10));
      expect(r!.ok, isFalse);
      expect(r!.error, contains('rotaryLock'));
      expect(rig.amp.importsApplied, 0);
      rig.close(async);
    });
  });

  test('noise gate threshold through the parameter controller', () {
    runFake((async) {
      final rig = Rig(loss: 0.1);
      final c = ParameterController(rig.adapter);
      ParameterWriteResult? r;
      c.set(DeviceParameter.noiseGateThreshold(1), -55).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue, reason: '$r');
      expect(PresetV119.noiseGateDb(rig.amp.image, 1), -55);
      expect(
        () => c.set(DeviceParameter.noiseGateThreshold(1), -101),
        throwsA(isA<ValidationException>()),
      );
      c.close();
      rig.close(async);
    });
  });

  test('the v118 controller refuses newer-platform parameters', () {
    runFake((async) {
      final net = SimNetwork(seed: 1, loss: 0)..addAmp(host);
      final router = DeviceRouter(net);
      final c = ParameterController(
        V118Adapter(
          router.session(const DeviceAddress(host)),
          DeviceIdentity.parse(SimulatedAmp.simName),
        ),
      );
      expect(() => c.set(DeviceParameter.noiseGateThreshold(0), -50), throwsArgumentError);
      c.close();
      router.close();
      async.flushMicrotasks();
    });
  });

  test('FIR remove uses the reset request and is verified', () {
    runFake((async) {
      final rig = Rig();
      rig.amp.firs[0] = FirFilter(name: 'x', taps: List.filled(FirFilter.tapCount, 0.01));
      FirWriteResult? r;
      rig.adapter.removeFir(0).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue, reason: '$r');
      expect(r!.workaround, isNull);
      expect(rig.amp.firRemoveRequests, 1);
      expect(rig.amp.firLoads, 0);
      rig.close(async);
    });
  });

  test('scene directory has 40 slots; slot 39 can be saved', () {
    runFake((async) {
      final rig = Rig();
      PresetSlotResult? r;
      rig.adapter.savePreset(39, 'Last').then((x) => r = x);
      async.elapse(const Duration(seconds: 10));
      expect(r!.ok, isTrue, reason: '$r');
      expect(r!.directory!.slotCount, 40);
      expect(() => rig.adapter.savePreset(40, 'x'), throwsA(isA<ValidationException>()));
      rig.close(async);
    });
  });

  test('export gives the 2687-byte state with FIR blocks', () {
    runFake((async) {
      final rig = Rig();
      PresetFile? f;
      rig.adapter.exportPresetFile().then((x) => f = x);
      async.elapse(const Duration(seconds: 10));
      expect(f!.isV119State, isTrue);
      expect(f!.encode(), hasLength(11023));
      rig.close(async);
    });
  });
}
