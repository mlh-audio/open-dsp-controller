// Integration tests of the newer-platform (v119) adapter against an
// EMULATED platform-106 amplifier.
//
// The emulator executes the amplifier firmware on a CPU emulator with
// software models of the network chip, EEPROM and DSP; its EEPROM starts
// erased (0xFF). It is not part of this repository (firmware and emulator
// files must never be committed) and it is not real hardware. What these
// tests show: packetisation, ACK handling, the 2687-byte sync read, verified
// imports with the fields the firmware does not take, limiter writes and
// ranges, the noise gate threshold, the output mode command and the scene
// directory work against the emulated firmware's protocol handling over real
// UDP sockets. What they do not show: DSP audio, safeload timing on a real
// SPI bus, scene save/recall (not reproduced by the emulator), FIR tap
// read-back (the emulator answers zero taps), change notices to other
// controllers (not observed in the emulator).
//
// Skipped unless OPEN_DSP_V119_EMULATOR_DIR is set. Run with:
//   OPEN_DSP_V119_EMULATOR_DIR=/tmp/emu119 \
//   OPEN_DSP_EMULATOR_PYTHON=/tmp/emuvenv/bin/python3 \
//   flutter test --tags emulator test/integration/emulator_v119_test.dart
@Tags(['emulator'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import '../support/preset_fixture.dart';
import 'emulator_bridge.dart';

/// Name injected into the emulated amp at boot: gain class 39 (the class
/// the emulator's limiter maxima belong to), platform 106, version 119, our
/// own suffix.
const String ampName = '39404B06-106119-SIM';

const SessionConfig emulatorConfig = SessionConfig(
  ackTimeout: Duration(milliseconds: 1500),
  replyTimeout: Duration(milliseconds: 3000),
  maxSendAttempts: 6,
  maxReadAttempts: 10,
  maxVerifyRounds: 6,
);

const Timeout slow = Timeout(Duration(minutes: 5));

/// The test preset as a 2687-byte state with the amp's name and noise gate
/// thresholds -40, -45, -50, -55 dB.
Uint8List v119State() {
  final s = PresetV119.fromV118(PresetV118Codec.encode(buildTestPreset(name: ampName)));
  for (var ch = 0; ch < 4; ch++) {
    s[PresetV119.noiseGateOffset + ch] = (-40 - 5 * ch) & 0xFF;
  }
  return s;
}

void main() {
  final skip = EmulatorEnv.v119SkipReason;

  group('v119 emulator', skip: skip, () {
    late EmulatorBridge bridge;
    late UdpDatagramTransport transport;
    late DeviceRouter router;
    late DeviceSession session;
    late V119Adapter adapter;

    setUpAll(() async {
      bridge = await EmulatorBridge.startV119(firstIp: '127.0.0.30', name: ampName);
      transport = await UdpDatagramTransport.bind();
      router = DeviceRouter(transport);
      session = router.session(DeviceAddress(bridge.hosts.single), config: emulatorConfig);
      adapter = V119Adapter(
        session,
        DeviceIdentity.parse(ampName),
        config: const AdapterConfig(
          limits: ChannelLimits.newerPlatform,
          firSettle: Duration(seconds: 1),
          presetSaveSettle: Duration(seconds: 1),
        ),
      );
    });

    tearDownAll(() async {
      await router.close();
      await transport.close();
      await bridge.stop();
    });

    test('identity is the newer platform without blocking issues', () {
      final id = DeviceIdentity.parse(ampName);
      expect(id.generation, PlatformGeneration.v119);
      expect(id.hasBlockingIssue, isFalse);
    });

    test('sync read: 2687 bytes, v118 part decodes', () async {
      final img = await session.enqueue((ctx) => ctx.readSyncImage());
      expect(img, hasLength(PresetV119.length));
      expect(String.fromCharCodes(img.sublist(0, ampName.length)), ampName);
      expect(PresetV118Codec.decode(Uint8List.sublistView(img, 0, 2232)), isNotNull);
    }, timeout: slow);

    test('import of a 2687-byte file is verified, ignored fields reported', () async {
      final r = await adapter.importPreset(PresetFile(state: v119State()).encode());
      expect(r.ok, isTrue, reason: '$r');
      expect(r.importResult!.attempts, 1);
      expect(r.notes.join(), contains('rotary lock'));
      final img = await session.enqueue((ctx) => ctx.readSyncImage());
      for (var ch = 0; ch < 4; ch++) {
        expect(PresetV119.noiseGateDb(img, ch), -40 - 5 * ch);
      }
      // Fields the firmware keeps or writes itself.
      expect(String.fromCharCodes(img.sublist(2160, 2169)), 'PC Recall');
      expect(r.limiters!.peakUnverifiedChannels, isNotEmpty);
    }, timeout: slow);

    test('limiter write in range is stored and confirmed by read-back', () async {
      final r = await adapter.setLimiter(
        1,
        // The test preset has RMS auto on for this channel, which locks
        // release (M11): auto goes off in the same write.
        const LimiterTarget(rmsAuto: false, rmsRelease: 20, peakDecayMs: 300, peakThresholdVp: 60),
      );
      expect(r.ok, isTrue, reason: '$r');
      expect(r.readBackVerified, isTrue);
    }, timeout: slow);

    test('out-of-range release is ACKed but ignored by the firmware (why we refuse it)', () async {
      final before = await session.enqueue((ctx) => ctx.readSyncImage());
      await session.sendUnverified(
        Command(
          function: FunctionCode.rmsRelease,
          status: CommandStatus.write,
          channel: 0,
          io: ChannelIo.output.code,
          body: Uint8List.fromList([50]),
        ),
      );
      final after = await session.enqueue((ctx) => ctx.readSyncImage());
      expect(LimiterState.read(after, 0).rmsRelease, LimiterState.read(before, 0).rmsRelease);
      expect(
        () => adapter.setLimiter(0, const LimiterTarget(rmsRelease: 50)),
        throwsA(isA<ValidationException>()),
      );
    }, timeout: slow);

    test('noise gate threshold through the parameter controller', () async {
      final c = ParameterController(adapter);
      final r = await c.set(DeviceParameter.noiseGateThreshold(2), -62);
      expect(r.ok, isTrue, reason: '$r');
      await c.close();
    }, timeout: slow);

    test('output mode 70 V by single command, extra device changes reported', () async {
      final r = await adapter.setOutputMode(0, OutputMode.line70V);
      expect(r.error, isNull, reason: '$r');
      expect(r.importResult, isNull);
      final img = await session.enqueue((ctx) => ctx.readSyncImage());
      expect(DeviceParameter.outputMode(0).decode(img), OutputMode.line70V.code);
      expect(r.notes.join(), contains('channel[0].outputEq'));
      final back = await adapter.setOutputMode(0, OutputMode.lowZ);
      expect(back.error, isNull, reason: '$back');
    }, timeout: slow);

    test('v118 file: converted; the firmware converts the input volumes itself', () async {
      final file = PresetV118Codec.encode(buildTestPreset());
      final r = await adapter.importPreset(file);
      expect(r.importResult!.ok, isTrue, reason: '$r');
      expect(r.notes.join(' '), contains('input volumes'));
      final img = await session.enqueue((ctx) => ctx.readSyncImage());
      // What the emulated firmware did with input volumes of 0 dB.
      expect(DeviceParameter.volume(0, ChannelIo.input).decode(img), isNot(0.0));
    }, timeout: slow);

    test('FIR read gives 2080 bytes and the factory bypass', () async {
      final r = await adapter.readFir(1);
      expect(r.filter, isNotNull, reason: '$r');
      expect(r.bypassed, isTrue);
    }, timeout: slow);

    test('scene directory: 40 slots; clearing writes "Null" to every slot', () async {
      final dir = await adapter.readSceneDirectory();
      expect(dir.slotCount, 40);
      final r = await adapter.clearPresetNames();
      expect(r.ok, isTrue, reason: '$r');
      expect(r.directory!.used, isEmpty);
    }, timeout: slow);

    test('heartbeat answers 92 bytes', () async {
      final f = await session.enqueue(
        (ctx) => ctx.readFrame(
          Command(function: FunctionCode.heartbeat, status: CommandStatus.read),
          accept: (f) => f.header.function == FunctionCode.heartbeat,
          attempts: 5,
        ),
      );
      expect(f!.body, hasLength(HeartbeatParser.length));
    }, timeout: slow);

    // -- M11: device functions of the E1 analysis --------------------------

    test('M11 single commands through the parameter controller, verified', () async {
      final c = ParameterController(adapter);
      final values = <Map<DeviceParameter, Object>>[
        {DeviceParameter.rotaryLock: true},
        {DeviceParameter.source(0): 3},
        {DeviceParameter.analogInput(1): 2},
        {DeviceParameter.sourceName(0): 'Mic'},
        {DeviceParameter.speakerName(0): 'Top L'},
        {
          DeviceParameter.priorityFirst(1): 1,
          DeviceParameter.prioritySecond(1): 2,
          DeviceParameter.priorityBackup(1): 0,
          DeviceParameter.priorityThreshold(1): -10,
        },
        {
          DeviceParameter.gainMatchingLevel(0, 1): -3.5,
          DeviceParameter.gainMatchingDelay(0, 1): 1.25,
        },
      ];
      for (final v in values) {
        final r = await c.setAll(v);
        expect(r.ok, isTrue, reason: '$v: $r');
        expect(r.path, WritePath.singleCommand);
      }
      final back = await c.set(DeviceParameter.rotaryLock, false);
      expect(back.ok, isTrue, reason: '$back');
      await c.close();
    }, timeout: slow);

    test('M11 dynamic EQ: single commands per band, band 4 never sent', () async {
      final c = ParameterController(adapter);
      final writes = <Map<DeviceParameter, Object>>[
        {DeviceParameter.deq(ParameterKind.deqAttack, 0, 0): 50},
        {DeviceParameter.deq(ParameterKind.deqHold, 0, 3): 100},
        {DeviceParameter.deq(ParameterKind.deqRelease, 1, 2): 300},
        {DeviceParameter.deq(ParameterKind.deqKnee, 1, 1): 5},
        {
          DeviceParameter.deq(ParameterKind.deqPoints, 2, 1): [-10.0, -20.0, -30.0, -40.0],
        },
        {DeviceParameter.deq(ParameterKind.deqBypass, 3): false},
      ];
      for (final v in writes) {
        final r = await c.setAll(v);
        expect(r.ok, isTrue, reason: '$v: $r');
      }
      final img = await session.enqueue((ctx) => ctx.readSyncImage());
      expect(DeviceParameter.deq(ParameterKind.deqAttack, 0, 0).decode(img), 50);
      expect(DeviceParameter.deq(ParameterKind.deqPoints, 2, 1).decode(img), [-10, -20, -30, -40]);
      expect(
        () => const ParameterCommands().deqAttack(0, 4, 10),
        throwsA(isA<ValidationException>()),
      );
      // A value outside the firmware range is refused before sending.
      expect(
        () => c.set(DeviceParameter.deq(ParameterKind.deqHold, 0, 0), 501),
        throwsA(isA<ValidationException>()),
      );
      await c.close();
    }, timeout: slow);

    test('M11 RMS auto: flag, attack 16, release 16, stored', () async {
      final r = await adapter.setLimiter(2, const LimiterTarget(rmsAuto: true));
      expect(r.ok, isTrue, reason: '$r');
      expect(r.stored!.rmsAuto, isTrue);
      expect((r.stored!.rmsAttackMs, r.stored!.rmsRelease), (16, 16));
      final off = await adapter.setLimiter(2, const LimiterTarget(rmsAuto: false));
      expect(off.ok, isTrue, reason: '$off');
      expect(off.stored!.rmsAuto, isFalse);
    }, timeout: slow);

    test('M11 identify: set on and off with status 0, read back', () async {
      final on = await adapter.setIdentify(true);
      expect(on.verified, isTrue, reason: '$on');
      final read = await adapter.readIdentify();
      expect(read.value, isTrue);
      final off = await adapter.setIdentify(false);
      expect(off.verified, isTrue, reason: '$off');
    }, timeout: slow);

    test('M11 device info (71) and customer name (60)', () async {
      final info = await adapter.readDeviceInfo();
      expect(info.ok, isTrue, reason: '$info');
      expect(info.value!.name, ampName);
      expect(info.value!.mac, hasLength(6));
      final set = await adapter.setCustomerName('Halle 3');
      expect(set.verified, isTrue, reason: '$set');
      expect((await adapter.readCustomerName()).value, 'Halle 3');
      // Not part of the state image.
      final img = await session.enqueue((ctx) => ctx.readSyncImage());
      expect(String.fromCharCodes(img).contains('Halle 3'), isFalse);
    }, timeout: slow);

    test('M11 network setup: own MAC switches the mode, another MAC is ignored', () async {
      final before = await adapter.readNetworkConfig();
      expect(before.ok, isTrue, reason: '$before');
      final mac = before.value!.mac;
      Command cfg(List<int> m) => NetworkConfigurator.command(
        NetworkConfig.staticIp(
          m,
          ip: '192.168.77.51',
          mask: '255.255.255.0',
          gateway: '192.168.77.1',
        ),
      );
      await session.sendUnverified(cfg(const [2, 9, 9, 9, 9, 9]));
      expect((await adapter.readNetworkConfig()).value!.rawMode, before.value!.rawMode);
      await session.sendUnverified(cfg(mac));
      final after = await adapter.readNetworkConfig();
      // Only the mode is switched at once; IP, mask and gateway are applied
      // by the main loop, which the emulator does not run (not verified).
      expect(after.value!.mode, NetworkMode.staticIp);
    }, timeout: slow);
  });
}
