// App-level end-to-end run against EMULATED amps over real UDP: two
// older-platform (v118) amps and one newer-platform (v119) amp in one show,
// driven through the app's controllers (no widgets). The same scenarios
// run on the built-in simulated amps in every CI run (app_sim_test.dart).
//
// Emulated firmware, not hardware (doc/emulator_integration.md). Where an
// emulator does not model a function, the scenario checks the app's
// workaround instead (see [Backend]).
//
// Skipped unless both OPEN_DSP_EMULATOR_DIR and OPEN_DSP_V119_EMULATOR_DIR
// are set. Run with:
//   OPEN_DSP_EMULATOR_DIR=/tmp/emu OPEN_DSP_V119_EMULATOR_DIR=/tmp/emu119 \
//   OPEN_DSP_EMULATOR_PYTHON=/tmp/emuvenv/bin/python3 \
//   flutter test --tags emulator test/integration/e2e/app_emulator_test.dart
@Tags(['emulator'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import '../../support/preset_fixture.dart';
import '../emulator_bridge.dart';
import 'app_rig.dart';
import 'app_scenarios.dart';

/// Older platform: everything modelled except the network setup move.
const Backend v118 = Backend(name: 'v118 emulator');

/// Address of the newer-platform emulator.
const String v119Host = '127.0.0.30';

/// Newer platform: no scene slot storage, FIR taps read back as zero, no
/// power stage (every channel reports fault).
const Backend v119 = Backend(
  name: 'v119 emulator',
  sceneSlotStored: false,
  firTapReadBack: false,
  channelFaultHosts: {v119Host},
);

/// Same name as the v119 core tests: gain class 39, platform 106.
const String v119Name = '39404B06-106119-SIM';

/// A valid newer-platform state named like the emulated amp (the test
/// preset of the core tests, noise gates -40..-55 dB).
Uint8List v119State() {
  final s = PresetV119.fromV118(PresetV118Codec.encode(buildTestPreset(name: v119Name)));
  for (var ch = 0; ch < 4; ch++) {
    s[PresetV119.noiseGateOffset + ch] = (-40 - 5 * ch) & 0xFF;
  }
  return s;
}

const Timeout slow = Timeout(Duration(minutes: 6));

void main() {
  final skip = EmulatorEnv.skipReason ?? EmulatorEnv.v119SkipReason;

  group('app end to end, emulated amps', skip: skip, () {
    late EmulatorBridge older;
    late EmulatorBridge newer;
    late AppRig rig;
    late String a, b, n;

    setUpAll(() async {
      older = await EmulatorBridge.start(amps: 2, firstIp: '127.0.0.2');
      newer = await EmulatorBridge.startV119(firstIp: v119Host, name: v119Name);
      a = older.hosts[0];
      b = older.hosts[1];
      n = newer.hosts.single;
      rig = await AppRig.open(RigFleetFactory(UdpDatagramTransport.bind), [a, b, n]);
    });

    tearDownAll(() async {
      await rig.close();
      await older.stop();
      await newer.stop();
    });

    test(
      'connect',
      () => connect(rig, {
        a: PlatformGeneration.v118,
        b: PlatformGeneration.v118,
        n: PlatformGeneration.v119,
      }, v119),
    );
    test(
      'erased memory (newer platform): one EQ field can be changed',
      () => erasedBandEdit(rig, n),
    );
    test(
      'preset file on the erased amp (newer platform)',
      () => loadPreset(rig, n, v119State()),
      timeout: slow,
    );
    test('every writable parameter, older platform', () async {
      // E2 analysis: the v118 firmware takes these single commands like an
      // import of the same value; the rotary lock (E2E-3) included. The
      // priorities are not offered (the firmware never reads them).
      expect(rig.device(a).canWrite(DeviceParameter.rotaryLock), isTrue);
      expect(rig.device(a).canWrite(DeviceParameter.priorityFirst(0)), isFalse);
      expectNoFailures(await parameterSweep(rig, a), a);
    }, timeout: slow);
    test('every writable parameter, newer platform', () async {
      expectNoFailures(await parameterSweep(rig, n), n);
    }, timeout: slow);
    test('quick controls, mute all, restore', () => quickControls(rig, v119), timeout: slow);
    test('undo and redo', () => undoRedo(rig));
    test('EQ bands', () => eqBands(rig));
    test('limiters, older platform', () => limiters(rig, a));
    test('limiters, newer platform', () => limiters(rig, n));
    test('output mode, older platform', () => outputMode(rig, a));
    test('output mode, newer platform', () => outputMode(rig, n));
    test('FIR, older platform', () => fir(rig, a, v118), timeout: slow);
    test('FIR, newer platform', () => fir(rig, n, v119), timeout: slow);
    test('device slots, older platform', () => deviceSlots(rig, a, v118), timeout: slow);
    test('device slots, newer platform', () => deviceSlots(rig, n, v119), timeout: slow);
    test('preset files, older platform', () => presetFiles(rig, a), timeout: slow);
    test('preset files, newer platform', () => presetFiles(rig, n), timeout: slow);
    test('channel copy and paste', () => copyPaste(rig, a, b));
    test('speaker preset, same and other platform', () async {
      await speakerPresets(rig, a, b);
      await speakerPresets(rig, a, n);
    }, timeout: slow);
    test('undo of limiter and output mode', () async {
      await engineUndo(rig, a);
      await engineUndo(rig, n);
    }, timeout: slow);
    test('EQ as FIR, older platform', () => eqAsFir(rig, a), timeout: slow);
    // The newer platform only takes the delay here: its emulator reads FIR
    // taps back as zero, so the app rightly never confirms one.
    test('crossover phase, older platform', () => crossoverPhase(rig, a, b), timeout: slow);
    test('groups over both platforms', () => groups(rig), timeout: slow);
    test('show scenes over both platforms', () => showScenes(rig, v119), timeout: slow);
    test('device functions (newer platform)', () => deviceFunctions(rig, n));
    test('network setup (newer platform)', () => networkSetup(rig, n, v119), timeout: slow);
    test('error codes', () => errors(rig));
    test('offline work and send', () => offlineAndSend(rig), timeout: slow);
    // Last: leaves an enabled HP in slot 0. Finding E2E-1 on both
    // platforms: a single Q command to slot 0 or 9 is acknowledged but not
    // stored (Q stays 0; an import does store it). Workaround: the app keeps
    // the stored Q there and accepts Q = 0 in these slots, so the
    // import-based functions keep working after an HP is set.
    for (final (label, host) in [('older', () => b), ('newer', () => n)]) {
      test(
        'HP in slot 0, then import-based functions ($label platform)',
        () => highPassThenImport(rig, host()),
        timeout: slow,
      );
    }
  });
}
