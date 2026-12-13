// Heartbeat loop and observable device state against SIMULATED amps on a
// lossy virtual network (see test/support). Proves the monitor's logic
// against our model only; poll rate, thresholds and timeouts are app-side
// placeholders until checked on a real amplifier.

import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

String hostOf(int i) => '10.0.7.${11 + i}';

class Rig {
  Rig(this.async, {int seed = 1, double loss = 0, int amps = 1, String? name})
    : net = SimNetwork(seed: seed, loss: loss) {
    for (var i = 0; i < amps; i++) {
      final a = net.addAmp(hostOf(i), ampSeed: seed * 100 + i);
      if (name != null) a.setName(name);
    }
    router = DeviceRouter(net);
    final generation = name == null
        ? PlatformGeneration.v118
        : DeviceIdentity.parse(name).generation;
    monitors = [
      for (var i = 0; i < amps; i++)
        DeviceMonitor(
          router.session(DeviceAddress(hostOf(i))),
          generation,
          now: () => async.elapsed,
        ),
    ];
  }

  final FakeAsync async;
  final SimNetwork net;
  late final DeviceRouter router;
  late final List<DeviceMonitor> monitors;

  SimulatedAmp amp([int i = 0]) => net.amps[hostOf(i)]!;
  DeviceMonitor get monitor => monitors.first;

  int heartbeatRequests([int i = 0]) => (net.clientLog[hostOf(i)] ?? const [])
      .where((d) => d.length > 11 && d[11] == FunctionCode.heartbeat)
      .length;

  void close() {
    for (final m in monitors) {
      m.close();
    }
    router.close();
    async.flushMicrotasks();
  }
}

void main() {
  test('online, fresh telemetry, in sync; about 5 heartbeats per second', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final telemetry = <TelemetrySnapshot>[];
      rig.monitor.telemetry.listen(telemetry.add);
      expect(rig.monitor.state.health, DeviceHealth.connecting);
      rig.amp().heartbeatBody = HeartbeatParser.encode(
        outputVoltage: [12, 0, 0, 0],
        status: [0, 8, 8, 8],
      );
      rig.monitor.start();
      async.elapse(const Duration(seconds: 10));
      final s = rig.monitor.state;
      expect(s.connection, ConnectionState.online);
      expect(s.telemetry, TelemetryFreshness.fresh);
      expect(s.health, DeviceHealth.inSync);
      expect(rig.amp().heartbeatsAnswered, inInclusiveRange(48, 52));
      expect(telemetry.length, rig.amp().heartbeatsAnswered);
      final last = rig.monitor.latestTelemetry!;
      expect(last.channels[0].outputVoltage, 12);
      expect(last.channels[0].status.condition, ChannelCondition.active);
      expect(last.receivedAt, isNotNull);
      rig.close();
    });
  });

  test('channel fault turns the device state to error', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.monitor.start();
      async.elapse(const Duration(seconds: 1));
      expect(rig.monitor.state.health, DeviceHealth.inSync);
      rig.amp().heartbeatBody = HeartbeatParser.encode(status: [8, 6, 8, 8]);
      async.elapse(const Duration(seconds: 1));
      expect(rig.monitor.state.worstChannelSeverity, StatusSeverity.error);
      expect(rig.monitor.state.health, DeviceHealth.error);
      // Open load on the older platform is only a hint.
      rig.amp().heartbeatBody = HeartbeatParser.encode(status: [3, 8, 8, 8]);
      async.elapse(const Duration(seconds: 1));
      expect(rig.monitor.state.worstChannelSeverity, StatusSeverity.info);
      expect(rig.monitor.state.health, DeviceHealth.inSync);
      rig.close();
    });
  });

  test('silent amp: telemetry stale after 1 s, offline after 3.5 s, back online', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final states = <DeviceState>[];
      rig.monitor.states.listen(states.add);
      rig.monitor.start();
      async.elapse(const Duration(seconds: 2));
      expect(rig.monitor.state.health, DeviceHealth.inSync);

      rig.amp().online = false;
      final off = async.elapsed;
      async.elapse(const Duration(milliseconds: 1500));
      expect(rig.monitor.state.connection, ConnectionState.online);
      expect(rig.monitor.state.telemetry, TelemetryFreshness.stale);
      expect(rig.monitor.state.health, DeviceHealth.telemetryStale);
      // The last values stay available with their age.
      expect(rig.monitor.latestTelemetry!.receivedAt, lessThanOrEqualTo(off));

      async.elapse(const Duration(seconds: 5));
      final s = rig.monitor.state;
      expect(s.health, DeviceHealth.offline);
      expect(s.offlineSince, isNotNull);
      expect(s.offlineSince!, lessThanOrEqualTo(off));

      // While offline the monitor polls once per second, not at 5 Hz.
      final before = rig.heartbeatRequests();
      async.elapse(const Duration(seconds: 10));
      expect(rig.heartbeatRequests() - before, inInclusiveRange(9, 11));

      rig.amp().online = true;
      async.elapse(const Duration(seconds: 2));
      expect(rig.monitor.state.health, DeviceHealth.inSync);
      expect(rig.monitor.state.offlineSince, isNull);

      final seen = states.map((e) => e.health).toList();
      expect(
        seen,
        containsAllInOrder([
          DeviceHealth.inSync,
          DeviceHealth.telemetryStale,
          DeviceHealth.offline,
          DeviceHealth.inSync,
        ]),
      );
      rig.close();
    });
  });

  test('never offline and mostly fresh under 15 % loss (8 amps, 5 seeds)', () {
    for (var seed = 1; seed <= 5; seed++) {
      fakeAsync((async) {
        final rig = Rig(async, seed: seed, loss: 0.15, amps: 8);
        for (final m in rig.monitors) {
          m.start();
        }
        async.elapse(const Duration(seconds: 1));
        var samples = 0;
        var fresh = 0;
        for (var t = 0; t < 600; t++) {
          async.elapse(const Duration(milliseconds: 100));
          for (final m in rig.monitors) {
            samples++;
            expect(m.state.connection, ConnectionState.online, reason: 'seed $seed');
            if (m.state.telemetry == TelemetryFreshness.fresh) fresh++;
          }
        }
        expect(fresh / samples, greaterThan(0.97), reason: 'seed $seed');
        rig.close();
      });
    }
  });

  test('own import lock pauses heartbeats and shows locked, then sending', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final session = rig.monitor.session;
      rig.monitor.start();
      async.elapse(const Duration(seconds: 1));

      session.enqueueExclusive('import', (ctx) => Future<void>.delayed(const Duration(seconds: 3)));
      async.elapse(const Duration(milliseconds: 500));
      expect(rig.monitor.state.lockedBy, 'import');
      expect(rig.monitor.state.health, DeviceHealth.locked);
      final during = rig.heartbeatRequests();
      async.elapse(const Duration(seconds: 2));
      // At most one heartbeat waits behind the lock; none is sent.
      expect(rig.heartbeatRequests(), during);
      expect(session.pendingJobs, 2);
      expect(rig.monitor.state.telemetry, TelemetryFreshness.stale);
      async.elapse(const Duration(seconds: 1));
      expect(rig.monitor.state.health, DeviceHealth.inSync);

      session.enqueue((ctx) => Future<void>.delayed(const Duration(seconds: 1)));
      async.elapse(const Duration(milliseconds: 400));
      expect(rig.monitor.state.activeJobs, 1);
      expect(rig.monitor.state.health, DeviceHealth.sending);
      async.elapse(const Duration(seconds: 2));
      expect(rig.monitor.state.health, DeviceHealth.inSync);
      rig.close();
    });
  });

  test('verified writes still converge with the heartbeat running (15 % loss)', () {
    for (var seed = 1; seed <= 5; seed++) {
      fakeAsync((async) {
        final rig = Rig(async, seed: seed, loss: 0.15, amps: 4);
        for (final m in rig.monitors) {
          m.start();
        }
        final results = <TransactionResult>[];
        for (var i = 0; i < 4; i++) {
          final session = rig.monitors[i].session;
          for (var k = 0; k < 5; k++) {
            final hz = 1000.0 + 100 * k + i;
            session
                .transact(
                  label: 'freq $hz',
                  plan: (img) => img.band(1, ChannelIo.output, 4).freqHz == hz
                      ? const []
                      : [
                          FilterCommands.freq(
                            channel: 1,
                            io: ChannelIo.output,
                            slot: 4,
                            freqHz: hz,
                          ),
                        ],
                  verify: (_, after) =>
                      after.band(1, ChannelIo.output, 4).freqHz == hz ? null : 'freq differs',
                )
                .then(results.add);
          }
        }
        async.elapse(const Duration(seconds: 60));
        expect(results, hasLength(20));
        expect(results.where((r) => !r.ok), isEmpty, reason: 'seed $seed');
        for (var i = 0; i < 4; i++) {
          expect(rig.amp(i).state.band(1, ChannelIo.output, 4).freqHz, 1400.0 + i);
          expect(rig.amp(i).heartbeatsAnswered, greaterThan(0));
        }
        rig.close();
      });
    }
  });

  test('errors and parameter counts reported by jobs drive the state', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.monitor.start();
      async.elapse(const Duration(seconds: 1));
      rig.monitor.reportParameters(deviating: 1, unverified: 2);
      expect(rig.monitor.state.health, DeviceHealth.deviating);
      rig.monitor.reportError('no ACK');
      expect(rig.monitor.state.health, DeviceHealth.error);
      rig.monitor.clearError();
      rig.monitor.reportParameters(deviating: 0, unverified: 0);
      expect(rig.monitor.state.health, DeviceHealth.inSync);
      rig.close();
    });
  });

  test('newer platform: import notice from another controller locks, then expires', () {
    fakeAsync((async) {
      final rig = Rig(async, name: 'SIM00B00-106119');
      final notices = <DeviceNotice>[];
      rig.monitor.notices.listen(notices.add);
      rig.monitor.start();
      async.elapse(const Duration(seconds: 1));
      rig.amp().sendUnsolicited(
        Command(function: FunctionCode.promptMessage, status: 1, body: Uint8List(1)),
      );
      async.elapse(const Duration(milliseconds: 300));
      expect(rig.monitor.state.foreignLock, isTrue);
      expect(rig.monitor.state.health, DeviceHealth.locked);
      // A change notice (volume) is passed on, it does not lock.
      rig.amp().sendUnsolicited(
        Command(function: FunctionCode.volume, status: 1, channel: 2, body: Uint8List(4)),
      );
      async.elapse(const Duration(seconds: 11));
      expect(rig.monitor.state.foreignLock, isFalse);
      expect(rig.monitor.state.health, DeviceHealth.inSync);
      expect(notices.map((n) => n.function), [FunctionCode.promptMessage, FunctionCode.volume]);
      rig.close();
    });
  });

  test('older platform: the same notice does not lock', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.monitor.start();
      async.elapse(const Duration(seconds: 1));
      rig.amp().sendUnsolicited(
        Command(function: FunctionCode.promptMessage, status: 1, body: Uint8List(1)),
      );
      async.elapse(const Duration(milliseconds: 300));
      expect(rig.monitor.state.foreignLock, isFalse);
      rig.close();
    });
  });

  test('unsupported platform: nothing is sent', () {
    fakeAsync((async) {
      final rig = Rig(async, name: 'SIM00B00-999999');
      rig.monitor.start();
      async.elapse(const Duration(seconds: 3));
      expect(rig.monitor.running, isFalse);
      expect(rig.net.clientLog, isEmpty);
      expect(rig.monitor.state.health, DeviceHealth.unsupported);
      rig.close();
    });
  });
}
