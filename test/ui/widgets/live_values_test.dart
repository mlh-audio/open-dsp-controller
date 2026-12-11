// Live values (heartbeats) repaint only their own cells: a heartbeat must
// not notify the fleet, which would rebuild the whole app (perf audit,
// 2026-12). Runs on the demo fleet (simulated amps).

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/widgets/level_meter.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('heartbeats update the meters without notifying the app', (tester) async {
    final h = await AppHarness.pump(tester, animate: true);
    addTearDown(h.dispose);
    await h.settle(const Duration(seconds: 2));
    final host = DemoFleet.hosts.first;
    final fleet = h.controller.fleet!;
    final device = fleet.device(host)!;

    var appNotifies = 0;
    void onApp() => appNotifies++;
    h.controller.addListener(onApp);
    var heartbeats = 0;
    void onBeat() => heartbeats++;
    device.telemetryListenable.addListener(onBeat);

    double? level() => tester.widget<LevelMeter>(find.byKey(AppKeys.meter(host, 0))).level;
    final before = level();
    var rebuilds = 0;
    debugOnRebuildDirtyWidget = (_, _) => rebuilds++;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
    debugOnRebuildDirtyWidget = null;
    h.controller.removeListener(onApp);
    device.telemetryListenable.removeListener(onBeat);

    expect(heartbeats, greaterThanOrEqualTo(4), reason: '5 Hz heartbeat');
    expect(appNotifies, 0, reason: 'a heartbeat must not rebuild the whole app');
    expect(level(), isNot(before), reason: 'the meter follows the heartbeats');
    // 4 demo amps: about 13,000 element rebuilds per second before, about
    // 1,100 now. The bound leaves room for layout changes.
    expect(rebuilds, lessThan(3000));
  });
}
