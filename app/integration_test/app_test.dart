// On-device run of the shared user flows (test/ui/flows/flows.dart) on the
// real platform (macOS, Windows, iPad), e.g. on the self-hosted Mac:
//   flutter test integration_test -d macos
// The same flows run headless in CI via test/ui/flows/flows_test.dart.
// Nothing goes to a real network: demo amps and a null transport.

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';

import '../test/ui/flows/flows.dart';
import '../test/ui/support/app_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> run(
    WidgetTester tester,
    AppMode mode,
    Future<void> Function(AppHarness) flow,
  ) async {
    final h = await AppHarness.pump(tester, mode: mode, size: null);
    try {
      await flow(h);
    } finally {
      await h.dispose();
    }
  }

  testWidgets('demo scenarios (newer-platform amp)', (tester) async {
    await run(tester, AppMode.demo, (h) => demoScenariosFlow(h, hosts: const ['192.0.2.14']));
  });

  testWidgets('manual IP', (tester) async {
    await run(tester, AppMode.live, manualIpFlow);
  });

  testWidgets('UI lock', (tester) async {
    await run(tester, AppMode.demo, uiLockFlow);
  });

  testWidgets('quick controls: mute, volume, standby', (tester) async {
    await run(tester, AppMode.demo, quickControlsFlow);
  });

  testWidgets('mute all and unmute all', (tester) async {
    await run(tester, AppMode.demo, muteAllFlow);
  });

  testWidgets('channel workspace: levels, names, routing, polarity', (tester) async {
    await run(tester, AppMode.demo, channelWorkspaceFlow);
  });

  testWidgets('matrix cell: type, step, mute', (tester) async {
    await run(tester, AppMode.demo, matrixFlow);
  });

  testWidgets('EQ: band on, gain, drag, slope, undo', (tester) async {
    await run(tester, AppMode.demo, eqFlow);
  });

  testWidgets('FIR: load, activate, remove', (tester) async {
    await run(tester, AppMode.demo, firFlow);
  });

  testWidgets('dynamics, output and device page (U5)', (tester) async {
    await run(tester, AppMode.demo, (h) => dynamicsFlow(h, host: '192.0.2.14'));
  });

  testWidgets('groups (U6)', (tester) async {
    await run(tester, AppMode.demo, groupsFlow);
  });

  testWidgets('live page (U6)', (tester) async {
    await run(tester, AppMode.demo, livePageFlow);
  });

  testWidgets('network setup: static address and back (U8)', (tester) async {
    await run(tester, AppMode.demo, networkFlow);
  });

  testWidgets('discovery list on a simulated network', (tester) async {
    final net = discoveryNetwork();
    final h = await AppHarness.pump(tester, mode: AppMode.live, size: null, liveNetwork: net);
    try {
      await discoveryFlow(h, net);
    } finally {
      await h.dispose();
    }
  });
}
