import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';

void main() {
  test('demo fleet: four amps discovered and in sync', () {
    fakeAsync((async) {
      final fleet = DemoFleet.create(now: () => async.elapsed, animate: false);
      fleet.start();
      async.elapse(const Duration(seconds: 1));
      for (final h in DemoFleet.hosts) {
        expect(fleet.device(h)!.health, FleetHealth.inSync, reason: h);
      }
      fleet.shutdown();
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 1));
      expect(async.pendingTimers, isEmpty);
    });
  });
}
