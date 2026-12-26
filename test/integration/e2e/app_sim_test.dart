// App-level end-to-end run on the built-in simulated amps (two older, one
// newer platform) on a simulated network without loss. Runs in every CI
// run; the same scenarios run against the emulators on the Mac runner
// (app_emulator_test.dart).

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';

import 'app_rig.dart';
import 'app_scenarios.dart';

const Backend sim = Backend(name: 'sim', networkMoves: true);
const Timeout slow = Timeout(Duration(minutes: 3));

void main() {
  group('app end to end, simulated amps', () {
    late AppRig rig;
    late SimNetwork net;
    const a = '10.9.0.11', b = '10.9.0.12', n = '10.9.0.21';

    setUpAll(() async {
      net = simNetwork();
      rig = await AppRig.open(
        RigFleetFactory(() async => SimSocket(net), broadcast: const ['10.9.0.255']),
        const [a, b, n],
      );
    });
    tearDownAll(() => rig.close());

    test(
      'connect',
      () => connect(rig, {
        a: PlatformGeneration.v118,
        b: PlatformGeneration.v118,
        n: PlatformGeneration.v119,
      }, sim),
    );
    test('every writable parameter, older platform', () async {
      expectNoFailures(await parameterSweep(rig, a), a);
    }, timeout: slow);
    test('every writable parameter, newer platform', () async {
      expectNoFailures(await parameterSweep(rig, n), n);
    }, timeout: slow);
    test('quick controls, mute all, restore', () => quickControls(rig, sim));
    test('undo and redo', () => undoRedo(rig));
    test('EQ bands', () => eqBands(rig));
    test('limiters, older platform', () => limiters(rig, a));
    test('limiters, newer platform', () => limiters(rig, n));
    test('output mode', () => outputMode(rig, a));
    test('FIR', () => fir(rig, a, sim));
    test('device slots', () => deviceSlots(rig, a, sim));
    test('preset files', () => presetFiles(rig, a));
    test('preset files, newer platform', () => presetFiles(rig, n));
    test('channel copy and paste', () => copyPaste(rig, a, b));
    test('speaker preset, same and other platform', () async {
      await speakerPresets(rig, a, b);
      await speakerPresets(rig, a, n);
    });
    test('undo of limiter and output mode', () async {
      await engineUndo(rig, a);
      await engineUndo(rig, n);
    });
    test('EQ as FIR', () => eqAsFir(rig, a));
    test('crossover phase', () => crossoverPhase(rig, a, n), timeout: slow);
    test('a second controller', () async {
      final other = await AppRig.open(RigFleetFactory(() async => net.client()), const [a]);
      await secondController(rig, other, a);
      await other.close();
    });
    test('groups', () => groups(rig));
    test('show scenes', () => showScenes(rig, sim));
    test('device functions (newer platform)', () => deviceFunctions(rig, n));
    test('network setup', () => networkSetup(rig, n, sim));
    test('error codes', () => errors(rig));
    test('offline work and send', () => offlineAndSend(rig), timeout: slow);
    test(
      'HP in slot 0, then import-based functions',
      () => highPassThenImport(rig, b),
      timeout: slow,
    );
  });

  // The app over a bad network: every tenth datagram is lost, some come
  // twice, all come out of order.
  group('app end to end, 10 % packet loss', () {
    late AppRig rig;
    const a = '10.9.0.11', b = '10.9.0.12', n = '10.9.0.21';

    setUpAll(() async {
      final net = simNetwork(loss: 0.1, duplicate: 0.05, maxLatencyMs: 20);
      rig = await AppRig.open(RigFleetFactory(() async => SimSocket(net)), const [a, b, n]);
    });
    tearDownAll(() => rig.close());

    test('undo and redo', () => undoRedo(rig), timeout: slow);
    test('EQ bands', () => eqBands(rig), timeout: slow);
    test('limiters', () => limiters(rig, a), timeout: slow);
    test('channel copy and paste', () => copyPaste(rig, a, b), timeout: slow);
    test('speaker preset', () => speakerPresets(rig, a, n), timeout: slow);
    test('undo of limiter and output mode', () => engineUndo(rig, n), timeout: slow);
    test('FIR', () => fir(rig, b, sim), timeout: slow);
    test('EQ as FIR', () => eqAsFir(rig, b), timeout: slow);
    test('crossover phase', () => crossoverPhase(rig, b, n), timeout: slow);
    test('groups', () => groups(rig), timeout: slow);
    test('show scenes', () => showScenes(rig, sim), timeout: slow);
    test('offline work and send', () => offlineAndSend(rig), timeout: slow);
  });
}
