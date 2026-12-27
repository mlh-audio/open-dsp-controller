import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

void main() {
  testApp('Gesperrt: controls blocked, navigation works, hold 2 s unlocks', (h) async {
    await h.choose(find.byKey(AppKeys.uiLock), AppKeys.lockLevel('locked'));
    expect(h.controller.uiLocked, isTrue);
    expect(find.byKey(AppKeys.uiLockedBanner), findsOneWidget);
    expect(find.textContaining('Locked'), findsWidgets);

    // A control on the screen does nothing.
    final host = DemoFleet.hosts.first;
    await h.centre(find.byKey(AppKeys.ampMenu(host)));
    await h.tester.tap(find.byKey(AppKeys.ampMenu(host)), warnIfMissed: false);
    await h.settle();
    expect(find.byKey(AppKeys.scenario(host)), findsNothing);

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

    // Neither does one second.
    g = await h.tester.startGesture(h.tester.getCenter(unlock));
    await h.settle(const Duration(milliseconds: 1100));
    await g.up();
    await h.settle(const Duration(milliseconds: 600));
    expect(h.controller.uiLocked, isTrue);

    // Holding for two seconds does.
    g = await h.tester.startGesture(h.tester.getCenter(unlock));
    await h.settle(const Duration(milliseconds: 2100));
    await g.up();
    await h.settle();
    expect(h.controller.uiLocked, isFalse);
    expect(find.byKey(AppKeys.uiLock), findsOneWidget);
  });

  testApp('event log stays collapsed on an error; the counter list opens it', (h) async {
    expect(find.byKey(AppKeys.eventLogClear), findsNothing);
    h.demo.setScenario(DemoFleet.hosts[1], const DemoScenario(DemoScenarioKind.channelStatus, 2));
    await h.settle(const Duration(seconds: 1));
    expect(
      h.controller.eventLog.events.any(
        (e) => e.kind == EventKind.deviceError && e.device == 'Demo Amp 2',
      ),
      isTrue,
    );
    // Decision 2026-12-11: no auto-open; the counter shows the problem.
    expect(find.byKey(AppKeys.eventLogClear), findsNothing);
    expect(find.byKey(AppKeys.problemCount), findsOneWidget);
    await h.tap(find.byKey(AppKeys.problemCounter));
    await h.tap(find.byKey(AppKeys.problemFullLog));
    expect(find.byKey(AppKeys.eventLogClear), findsOneWidget);
    await h.tap(find.byKey(AppKeys.eventLogOnlyProblems));
    await h.tap(find.byKey(AppKeys.eventLogClear));
    expect(h.controller.eventLog.events, isEmpty);
    // The header's centre holds the filter and buttons; tap its left end.
    await h.tester.tapAt(
      h.tester.getTopLeft(find.byKey(AppKeys.eventLogToggle)) + const Offset(20, 20),
    );
    await h.settle();
    expect(find.byKey(AppKeys.eventLogClear), findsNothing);
  });
}
