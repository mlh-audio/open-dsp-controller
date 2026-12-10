// User flows shared by the headless flow tests (test/ui/flows/) and the
// on-device run (integration_test/). They drive the app only through
// AppKeys and check the result in the controller, so they run in every
// language and on every platform.

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

/// The device state each demo scenario must produce (UI spec 7.2).
FleetHealth expectedHealth(DemoScenario s, PlatformGeneration g) => switch (s.kind) {
  DemoScenarioKind.normal => FleetHealth.inSync,
  DemoScenarioKind.deviating || DemoScenarioKind.unverifiedPeak => FleetHealth.deviating,
  DemoScenarioKind.foreignLock => FleetHealth.locked,
  DemoScenarioKind.telemetryStale => FleetHealth.telemetryStale,
  DemoScenarioKind.offline => FleetHealth.offline,
  DemoScenarioKind.channelStatus =>
    ChannelStatus.decode(g, s.statusCode!).isError ? FleetHealth.error : FleetHealth.inSync,
};

/// Picks every scenario of [hosts] in the demo picker and checks the
/// device state, the channel status chip, then returns to normal.
Future<void> demoScenariosFlow(AppHarness h, {List<String> hosts = DemoFleet.hosts}) async {
  expect(h.controller.mode, AppMode.demo);
  for (final host in hosts) {
    final g = h.controller.fleet!.device(host)!.generation!;
    for (final s in DemoScenario.available(g)) {
      await h.choose(find.byKey(AppKeys.scenario(host)), AppKeys.scenarioItem(host, s.id));
      expect(h.demo.scenario(host), s);
      // Offline needs 3.5 s without any datagram.
      await h.settle(const Duration(milliseconds: 4500));
      expect(h.health(host), expectedHealth(s, g), reason: '$host ${s.id}');
      if (s.kind == DemoScenarioKind.foreignLock) {
        // The lock outlives the last notice by MonitorConfig.foreignLockTimeout.
        await h.choose(
          find.byKey(AppKeys.scenario(host)),
          AppKeys.scenarioItem(host, DemoScenario.normal.id),
        );
        await h.settle(const MonitorConfig().foreignLockTimeout);
        expect(h.health(host), FleetHealth.inSync, reason: '$host lock released');
      }
      if (s.kind == DemoScenarioKind.channelStatus) {
        final status = h.controller.fleet!.device(host)!.telemetry!.channels[1].status;
        expect(status.code, s.statusCode, reason: '$host ${s.id}');
        expect(find.byKey(AppKeys.channelStatus(host, 1)), findsOneWidget);
      }
    }
    await h.choose(
      find.byKey(AppKeys.scenario(host)),
      AppKeys.scenarioItem(host, DemoScenario.normal.id),
    );
    await h.settle(const Duration(seconds: 2));
    expect(h.health(host), FleetHealth.inSync, reason: '$host back to normal');
  }
}

/// Live mode with a manual IP (loopback allowed): invalid input is refused,
/// a valid IP is probed (read only), shows "connecting", then "no answer",
/// and can be removed.
Future<void> manualIpFlow(AppHarness h) async {
  if (h.controller.mode != AppMode.live) {
    await h.tap(find.byKey(AppKeys.modeLive));
  }
  await h.tester.enterText(find.byKey(AppKeys.manualIpField), '127.0.0');
  await h.tap(find.byKey(AppKeys.addHost));
  expect(h.controller.settings.manualHosts, isEmpty);

  const host = '127.0.0.2';
  await h.tester.enterText(find.byKey(AppKeys.manualIpField), host);
  await h.tap(find.byKey(AppKeys.addHost));
  expect(h.controller.settings.manualHosts, [host]);
  expect(find.byKey(AppKeys.device(host)), findsOneWidget);
  expect(h.health(host), FleetHealth.connecting);

  // Only discovery reads went out.
  final sent = h.factory.liveTransport!.sent.where((e) => e.$1.host == host).toList();
  expect(sent, isNotEmpty);
  expect(sent.every((e) => e.$2[11] == FunctionCode.discovery), isTrue);

  // "No answer" after 3.5 s, checked on the fleet's 1 s tick (in real time
  // on a device the tick can land up to 1 s later).
  await h.settle(const Duration(seconds: 5));
  expect(h.health(host), FleetHealth.noAnswer);

  await h.tap(find.byKey(AppKeys.removeHost(host)));
  expect(find.byKey(AppKeys.device(host)), findsNothing);
  expect(h.controller.settings.manualHosts, isEmpty);
}

/// Lock, try a control, navigate, unlock by holding.
Future<void> uiLockFlow(AppHarness h) async {
  await h.tap(find.byKey(AppKeys.uiLock));
  expect(h.controller.uiLocked, isTrue);
  await h.tap(find.byKey(AppKeys.navSettings));
  expect(find.byKey(AppKeys.screenSettings), findsOneWidget);
  final g = await h.tester.startGesture(h.tester.getCenter(find.byKey(AppKeys.uiUnlock)));
  await h.settle(const Duration(milliseconds: 1200));
  await g.up();
  await h.settle();
  expect(h.controller.uiLocked, isFalse);
}
