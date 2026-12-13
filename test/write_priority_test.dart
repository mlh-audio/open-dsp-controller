// Write coalescing ("latest value wins") and urgent mute/standby against
// SIMULATED amps on a virtual network (see test/support). Proves the
// engine's queueing only; real-device timing is not known.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

const String host = '10.0.9.11';
final DeviceIdentity simIdentity = DeviceIdentity.parse(SimulatedAmp.simName);

class DragRig {
  DragRig(
    this.async, {
    int seed = 3,
    double loss = 0,
    Duration maxLatency = const Duration(milliseconds: 40),
    bool heartbeat = true,
  }) : net = SimNetwork(
         seed: seed,
         loss: loss,
         duplicate: 0,
         minLatency: const Duration(milliseconds: 1),
         maxLatency: maxLatency,
       ) {
    net.addAmp(host, ampSeed: seed);
    router = DeviceRouter(net);
    session = router.session(const DeviceAddress(host));
    ctl = ParameterController(
      V118Adapter(session, simIdentity),
      store: ParameterStore(now: () => async.elapsed),
    );
    if (heartbeat) {
      monitor = DeviceMonitor(session, PlatformGeneration.v118, now: () => async.elapsed)..start();
    }
    unawaited(ctl.refresh());
    async.elapse(const Duration(seconds: 2));
  }

  final FakeAsync async;
  final SimNetwork net;
  late final DeviceRouter router;
  late final DeviceSession session;
  late final ParameterController ctl;
  DeviceMonitor? monitor;

  SimulatedAmp get amp => net.amps[host]!;

  void close() {
    monitor?.close();
    ctl.close();
    router.close();
    async.flushMicrotasks();
  }
}

final DeviceParameter vol = DeviceParameter.volume(0, ChannelIo.output);
final DeviceParameter mute1 = DeviceParameter.mute(1, ChannelIo.output);

/// A fader drag: [events] values at 60 Hz, the last one is [lastValue].
/// Returns the futures of all calls.
List<Future<ParameterWriteResult>> drag(
  DragRig rig, {
  int events = 60,
  void Function(int i)? during,
}) {
  final out = <Future<ParameterWriteResult>>[];
  for (var i = 0; i < events; i++) {
    rig.async.elapse(const Duration(microseconds: 16667));
    out.add(rig.ctl.set(vol, -20.0 + i * 0.25));
    during?.call(i);
  }
  return out;
}

double lastValue(int events) => -20.0 + (events - 1) * 0.25;

void main() {
  group('session queue', () {
    late DeviceSession s;
    setUp(() => s = DeviceSession(const DeviceAddress(host), (_, _) {}));

    Future<void> job(List<String> log, String name, [Completer<void>? gate]) async {
      log.add(name);
      if (gate != null) await gate.future;
    }

    test('urgent jobs run after the running job, ahead of queued normal jobs, in order', () {
      fakeAsync((async) {
        final log = <String>[];
        final gate = Completer<void>();
        s.enqueue((_) => job(log, 'running', gate));
        async.flushMicrotasks();
        s.enqueue((_) => job(log, 'n1'));
        s.enqueue((_) => job(log, 'n2'));
        s.enqueue((_) => job(log, 'u1'), urgent: true);
        s.enqueue((_) => job(log, 'u2'), urgent: true);
        async.flushMicrotasks();
        expect(log, ['running']);
        expect(s.pendingJobs, 5);
        gate.complete();
        async.flushMicrotasks();
        expect(log, ['running', 'u1', 'u2', 'n1', 'n2']);
        expect(s.pendingJobs, 0);
        expect(s.stats.urgentJobs, 2);
        expect(s.stats.urgentJobsAdvanced, 2);
      });
    });

    test('urgent jobs never pass a queued exclusive job (import may set the same value)', () {
      fakeAsync((async) {
        final log = <String>[];
        final gate = Completer<void>();
        s.enqueue((_) => job(log, 'running', gate));
        async.flushMicrotasks();
        s.enqueue((_) => job(log, 'n1'));
        s.enqueueExclusive('preset import', (_) {
          log.add('import:${s.lockedBy}');
          return Future.value();
        });
        s.enqueue((_) => job(log, 'n2'));
        s.enqueue((_) => job(log, 'u1'), urgent: true);
        gate.complete();
        async.flushMicrotasks();
        expect(log, ['running', 'n1', 'import:preset import', 'u1', 'n2']);
        expect(s.lockedBy, isNull);
      });
    });

    test('a failing job does not stop the queue', () {
      fakeAsync((async) {
        final log = <String>[];
        Object? error;
        s.enqueue<void>((_) => Future.error(StateError('x'))).catchError((Object e) => error = e);
        s.enqueue((_) => job(log, 'next'), urgent: true);
        async.flushMicrotasks();
        expect(error, isA<StateError>());
        expect(log, ['next']);
      });
    });
  });

  group('latest value wins', () {
    test('a 60 Hz drag sends far fewer transactions, last value verified, every call ok', () {
      fakeAsync((async) {
        final rig = DragRig(async);
        final before = rig.session.stats.transactions;
        final futures = drag(rig);
        final results = <ParameterWriteResult>[];
        for (final f in futures) {
          f.then(results.add);
        }
        async.elapse(const Duration(seconds: 5));
        expect(results, hasLength(60));
        expect(results.every((r) => r.ok && r.verified), isTrue);
        final tx = rig.session.stats.transactions - before;
        expect(tx, lessThan(20), reason: 'was one transaction per event before');
        expect(rig.ctl.coalescedWrites, 60 - tx);
        expect(vol.decode(rig.amp.image), lastValue(60));
        expect(rig.ctl.store.entry(vol).deviceValue, lastValue(60));
        rig.close();
      });
    });

    test('calls before the write has planned its commands share one result (latest value)', () {
      fakeAsync((async) {
        final rig = DragRig(async, heartbeat: false);
        final before = rig.session.stats.transactions;
        // The first call's transaction is still reading the state; nothing
        // has been sent, so the next two calls replace its value.
        final a = rig.ctl.set(vol, -10.0);
        async.elapse(const Duration(milliseconds: 1));
        final b = rig.ctl.set(vol, -9.0);
        final c = rig.ctl.set(vol, -8.0);
        expect(identical(a, b) && identical(b, c), isTrue);
        ParameterWriteResult? ra;
        a.then((r) => ra = r);
        async.elapse(const Duration(seconds: 3));
        expect(ra!.ok, isTrue);
        expect(ra!.deviating, isEmpty);
        expect(vol.decode(rig.amp.image), -8.0);
        expect(rig.session.stats.transactions - before, 1);
        expect(rig.ctl.coalescedWrites, 2);
        // Once planned, a new call queues its own transaction.
        final d = rig.ctl.set(vol, -7.0);
        expect(identical(d, a), isFalse);
        async.elapse(const Duration(seconds: 3));
        expect(vol.decode(rig.amp.image), -7.0);
        rig.close();
      });
    });

    test('fast network: at most about 20 transactions per second for one drag', () {
      fakeAsync((async) {
        final rig = DragRig(async, maxLatency: const Duration(milliseconds: 5));
        final before = rig.session.stats.transactions;
        drag(rig);
        async.elapse(const Duration(seconds: 2));
        final tx = rig.session.stats.transactions - before;
        // One drag second (~20 per second plus the tail); before this
        // change: 60.
        expect(tx, lessThanOrEqualTo(25));
        expect(vol.decode(rig.amp.image), lastValue(60));
        rig.close();
      });
    });

    test('different parameters are not merged', () {
      fakeAsync((async) {
        final rig = DragRig(async, heartbeat: false);
        final other = DeviceParameter.volume(1, ChannelIo.output);
        rig.ctl.set(vol, -10.0);
        rig.ctl.set(vol, -11.0);
        rig.ctl.set(other, -12.0);
        async.elapse(const Duration(seconds: 3));
        expect(vol.decode(rig.amp.image), -11.0);
        expect(other.decode(rig.amp.image), -12.0);
        rig.close();
      });
    });

    test('a write whose reads all failed is not joined by a later call', () {
      fakeAsync((async) {
        final rig = DragRig(async, heartbeat: false);
        rig.amp.online = false;
        ParameterWriteResult? first;
        rig.ctl.set(vol, -10.0).then((r) => first = r);
        async.elapse(const Duration(minutes: 3));
        expect(first!.ok, isFalse);
        rig.amp.online = true;
        ParameterWriteResult? second;
        rig.ctl.set(vol, -7.0).then((r) => second = r);
        async.elapse(const Duration(seconds: 3));
        expect(second!.ok, isTrue);
        expect(vol.decode(rig.amp.image), -7.0);
        rig.close();
      });
    });

    test('15 % loss, 10 seeds: the device always ends on the last drag value', () {
      for (var seed = 1; seed <= 10; seed++) {
        fakeAsync((async) {
          final rig = DragRig(async, seed: seed, loss: 0.15);
          drag(rig, events: 40);
          async.elapse(const Duration(seconds: 30));
          expect(vol.decode(rig.amp.image), lastValue(40), reason: 'seed $seed');
          rig.close();
        });
      }
    });
  });

  group('urgent mute', () {
    for (final maxMs in [5, 40]) {
      test('mute during a drag is verified quickly (latency 1-$maxMs ms)', () {
        fakeAsync((async) {
          final rig = DragRig(async, maxLatency: Duration(milliseconds: maxMs));
          Duration? asked;
          Duration? verified;
          drag(
            rig,
            during: (i) {
              if (i != 30) return;
              asked = async.elapsed;
              rig.ctl.set(mute1, true).then((r) {
                expect(r.ok, isTrue);
                verified = async.elapsed;
              });
            },
          );
          async.elapse(const Duration(seconds: 5));
          // Before: 167 ms (1-5 ms) and 4.5 s (1-40 ms) behind the drag.
          // Now at most the running transaction plus its own.
          final waited = verified! - asked!;
          expect(waited, lessThan(Duration(milliseconds: maxMs == 5 ? 100 : 1000)));
          expect(mute1.decode(rig.amp.image), isTrue);
          expect(rig.session.stats.urgentJobs, greaterThanOrEqualTo(1));
          rig.close();
        });
      });
    }

    test('mute then unmute stay in order (both urgent)', () {
      fakeAsync((async) {
        final rig = DragRig(async, heartbeat: false);
        drag(rig, events: 10);
        rig.ctl.set(mute1, true);
        rig.ctl.set(mute1, false);
        async.elapse(const Duration(seconds: 5));
        expect(mute1.decode(rig.amp.image), isFalse);
        rig.close();
      });
    });

    test('standby is urgent too', () {
      fakeAsync((async) {
        final rig = DragRig(async, heartbeat: false);
        drag(rig, events: 10);
        final advancedBefore = rig.session.stats.urgentJobsAdvanced;
        rig.ctl.set(DeviceParameter.standby, true);
        async.elapse(const Duration(seconds: 5));
        expect(rig.session.stats.urgentJobsAdvanced, advancedBefore + 1);
        expect(DeviceParameter.standby.decode(rig.amp.image), isTrue);
        rig.close();
      });
    });
  });
}
