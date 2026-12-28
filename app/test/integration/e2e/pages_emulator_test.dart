// The page scenarios of test/ui/e2e against EMULATED amps over real UDP:
// one older-platform (v118) and one newer-platform (v119) amp. The real
// pages are tapped and dragged; the memory is read back from the emulated
// firmware after every step.
//
// Emulated firmware, not hardware (doc/emulator_integration.md). Undo is not
// repeated here: test/ui/e2e checks it for every step on simulated amps.
//
// Skipped unless both emulator directories are set, see
// app_emulator_test.dart. Run it alone (it needs the app's UDP port).
@Tags(['emulator'])
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart' show AppMode;
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../../support/preset_fixture.dart';
import '../../ui/e2e/channel_pages.dart';
import '../../ui/e2e/show_pages.dart';
import '../../ui/e2e/stage.dart';
import '../../ui/support/app_fonts.dart';
import '../../ui/support/app_harness.dart';
import '../emulator_bridge.dart';
import 'app_rig.dart';
import 'app_scenarios.dart' show loadPreset;

const String _newerHost = '127.0.0.30';
const String _newerName = '39404B06-106119-SIM';

/// The memory of the newer-platform emulator starts erased: a valid state.
Uint8List _newerState() =>
    PresetV119.fromV118(PresetV118Codec.encode(buildTestPreset(name: _newerName)));

void main() {
  final skip = EmulatorEnv.skipReason ?? EmulatorEnv.v119SkipReason;
  // Real time and real sockets instead of the fake clock.
  if (skip == null) LiveTestWidgetsFlutterBinding();

  group('pages on emulated amps', skip: skip, () {
    late EmulatorBridge olderAmp;
    late EmulatorBridge newerAmp;
    late String older;
    var loaded = false;

    setUpAll(() async {
      await loadAppFonts();
      olderAmp = await EmulatorBridge.start(amps: 1, firstIp: '127.0.0.2');
      newerAmp = await EmulatorBridge.startV119(firstIp: _newerHost, name: _newerName);
      older = olderAmp.hosts.first;
    });

    tearDownAll(() async {
      await olderAmp.stop();
      await newerAmp.stop();
    });

    void page(String name, Future<void> Function(Stage s) body) {
      testWidgets(name, (tester) async {
        await tester.binding.setSurfaceSize(TestSizes.desktop);
        final h = await AppHarness.pump(
          tester,
          mode: AppMode.live,
          liveFleet: RigFleetFactory(UdpDatagramTransport.bind),
          settings: const AppSettings(
            language: AppLanguage.english,
            showUnconfirmedFunctions: true,
          ),
        );
        try {
          final rig = AppRig(h.controller, [older, _newerHost]);
          for (final host in rig.hosts) {
            expect(h.controller.addManualHost(host), isTrue);
          }
          for (var i = 0; i < 600 && !rig.hosts.every(rig.ready); i++) {
            await h.settle(const Duration(milliseconds: 100));
          }
          await rig.waitAllInSync(timeout: Duration.zero);
          if (!loaded) {
            await loadPreset(rig, _newerHost, _newerState());
            loaded = true;
          }
          final stage = Stage(h, rig.hosts, (host) async {
            await rig.fleet.refresh(host);
            return Uint8List.fromList(rig.device(host).parameters!.store.image!);
          }, checkUndo: false);
          await body(stage);
        } finally {
          await h.dispose();
        }
      }, timeout: const Timeout(Duration(minutes: 8)));
    }

    for (final (platform, host) in [('older', () => older), ('newer', () => _newerHost)]) {
      page('source page, $platform platform', (s) => sourcePage(s, host(), 1));
      page('channel bars, $platform platform', (s) async {
        await channelBar(s, host(), input(1));
        await channelBar(s, host(), output(2));
      });
      page('crossover, $platform platform', (s) => crossoverPage(s, host(), output(2)));
      page('PEQ, $platform platform', (s) => peqPage(s, host(), output(1)));
      page('matrix, $platform platform', (s) => matrixPage(s, host()));
      page('gate, $platform platform', (s) => gatePage(s, host(), 0));
      page('limiter, $platform platform', (s) => limiterPage(s, host(), 1));
      page('output, $platform platform', (s) => outputPage(s, host(), 2));
      // Finding E2E-9: the newer platform acknowledges standby without
      // storing it.
      page(
        'amp page, $platform platform',
        (s) => devicePage(s, host(), standbyStored: platform == 'older'),
      );
    }
    page('dynamic EQ, newer platform', (s) => deqPage(s, _newerHost, 3));
    page('overview', (s) => overviewPage(s, [(older, 1), (_newerHost, 3)]));
    // Levels away from the ends of the range, so that a group can move them.
    Future<void> levels(Stage s, List<Out> outs) async {
      for (final (host, ch) in outs) {
        await s.type(AppKeys.volume(host, ch), '-10');
        await s.h.settle(const Duration(seconds: 1));
      }
    }

    page('group over both platforms', (s) async {
      final outs = [(older, 0), (_newerHost, 2)];
      await levels(s, outs);
      await groupPage(s, outs);
    });
    page('live page', (s) async {
      final outs = [(older, 2), (_newerHost, 0)];
      await levels(s, outs);
      await livePage(s, outs);
    });
    page('mute all and restore', muteAll);
  });
}
