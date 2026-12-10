import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

void main() {
  testApp('UI lock: controls blocked, navigation works, hold 1 s unlocks', (h) async {
    await h.tap(find.byKey(AppKeys.uiLock));
    expect(h.controller.uiLocked, isTrue);
    expect(find.byKey(AppKeys.uiLockedBanner), findsOneWidget);

    // A control on the screen does nothing.
    final host = DemoFleet.hosts.first;
    await h.tester.tap(find.byKey(AppKeys.scenario(host)), warnIfMissed: false);
    await h.settle();
    expect(find.byKey(AppKeys.scenarioItem(host, 'offline')), findsNothing);

    // Navigation still works.
    await h.tap(find.byKey(AppKeys.navSettings));
    expect(find.byKey(AppKeys.screenSettings), findsOneWidget);

    // A short press does not unlock.
    final unlock = find.byKey(AppKeys.uiUnlock);
    var g = await h.tester.startGesture(h.tester.getCenter(unlock));
    await h.settle(const Duration(milliseconds: 400));
    await g.up();
    await h.settle(const Duration(milliseconds: 600));
    expect(h.controller.uiLocked, isTrue);

    // Holding for a second does.
    g = await h.tester.startGesture(h.tester.getCenter(unlock));
    await h.settle(const Duration(milliseconds: 1100));
    await g.up();
    await h.settle();
    expect(h.controller.uiLocked, isFalse);
    expect(find.byKey(AppKeys.uiLock), findsOneWidget);
  });

  testApp('event log is collapsed and opens by itself on an error', (h) async {
    expect(find.byKey(AppKeys.eventLogClear), findsNothing);
    h.demo.setScenario(DemoFleet.hosts[1], const DemoScenario(DemoScenarioKind.channelStatus, 2));
    await h.settle(const Duration(seconds: 1));
    expect(
      h.controller.eventLog.events.any(
        (e) => e.kind == EventKind.deviceError && e.device == 'Demo Amp 2',
      ),
      isTrue,
    );
    expect(find.byKey(AppKeys.eventLogClear), findsOneWidget);
    await h.tap(find.byKey(AppKeys.eventLogOnlyProblems));
    await h.tap(find.byKey(AppKeys.eventLogClear));
    expect(h.controller.eventLog.events, isEmpty);
    await h.tap(find.byKey(AppKeys.eventLogToggle));
    expect(find.byKey(AppKeys.eventLogClear), findsNothing);
  });
}
