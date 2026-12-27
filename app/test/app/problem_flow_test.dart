// Error codes end to end (F1a) against SIMULATED amps and fake transports:
// a refused send, a silent amp, an unreadable heartbeat, an unsupported
// device and repeated failed writes each end in a coded problem instead of
// a raw exception or silence. Proves the engine against our model only.

import 'dart:async';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/sim_network.dart';

/// Passes everything to [inner] until [refuse] is set; then every send
/// throws like a socket without a route.
class RefusingTransport implements DatagramTransport, TransportHealth {
  RefusingTransport(this.inner);
  final DatagramTransport inner;
  bool refuse = false;
  final StreamController<AppProblem> _problems = StreamController.broadcast(sync: true);

  void loseSocket() => _problems.add(
    const AppProblem(ProblemCode.netSocketLost, technical: 'socket closed by the system'),
  );

  @override
  Stream<AppProblem> get problems => _problems.stream;

  @override
  void send(DeviceAddress to, Uint8List data) {
    if (refuse) {
      throw TransportException(
        'send to $to failed: No route to host',
        code: ProblemCode.netSendFailed,
        errno: 65,
        host: to.host,
      );
    }
    inner.send(to, data);
  }

  @override
  Stream<Datagram> get incoming => inner.incoming;

  @override
  Future<void> close() async {
    await _problems.close();
    await inner.close();
  }
}

/// Swallows everything (an amp that never answers).
class SilentTransport implements DatagramTransport {
  final StreamController<Datagram> _in = StreamController.broadcast();
  @override
  void send(DeviceAddress to, Uint8List data) {}
  @override
  Stream<Datagram> get incoming => _in.stream;
  @override
  Future<void> close() => _in.close();
}

const fast = SessionConfig(
  ackTimeout: Duration(milliseconds: 10),
  ackTimeoutMax: Duration(milliseconds: 10),
  maxSendAttempts: 2,
  replyTimeout: Duration(milliseconds: 10),
  maxReadAttempts: 2,
  maxVerifyRounds: 2,
);

Command volumeCmd() => const ParameterCommands().volume(0, ChannelIo.output, -3);

void main() {
  group('session', () {
    test('a refused send fails the transaction at once with NET_SEND_FAILED', () {
      fakeAsync((async) {
        final t = RefusingTransport(SilentTransport())..refuse = true;
        final s = DeviceSession(const DeviceAddress('192.0.2.9'), t.send, config: fast);
        TransactionResult? r;
        s
            .transact(label: 'set', plan: (_) => [volumeCmd()], verify: (_, _) => null)
            .then((v) => r = v);
        async.flushMicrotasks();
        expect(r, isNotNull);
        expect(r!.ok, isFalse);
        expect(r!.rounds, 1, reason: 'more rounds cannot help');
        expect(r!.problem!.code, ProblemCode.netSendFailed);
        expect(r!.problem!.facts[ProblemFact.host], '192.0.2.9');
        expect(s.stats.sendErrors, greaterThan(0));
        expect(s.stats.transactionsFailed, 1);
      });
    });

    test('an amp that never answers: WRITE_NO_READBACK, then WRITE_NO_ACK', () {
      fakeAsync((async) {
        final s = DeviceSession(
          const DeviceAddress('192.0.2.9'),
          SilentTransport().send,
          config: fast,
        );
        TransactionResult? r;
        s
            .transact(label: 'set', plan: (_) => [volumeCmd()], verify: (_, _) => null)
            .then((v) => r = v);
        async.elapse(const Duration(seconds: 1));
        expect(r!.problem!.code, ProblemCode.writeNoReadback);
        expect(r!.problem!.facts[ProblemFact.attempts], fast.maxVerifyRounds);

        Object? error;
        s.enqueue((ctx) => ctx.send(volumeCmd())).catchError((Object e) {
          error = e;
          return 0;
        });
        async.elapse(const Duration(seconds: 1));
        expect(error, isA<SessionTimeoutException>());
        expect((error! as SessionTimeoutException).problem.code, ProblemCode.writeNoAck);
      });
    });
  });

  group('monitor', () {
    test('three unreadable heartbeats in a row: DEV_HEARTBEAT_MALFORMED, once', () {
      fakeAsync((async) {
        final net = SimNetwork(seed: 3, loss: 0);
        final amp = net.addAmp('10.0.9.11');
        final router = DeviceRouter(net);
        final m = DeviceMonitor(
          router.session(const DeviceAddress('10.0.9.11')),
          PlatformGeneration.v118,
          now: () => async.elapsed,
        );
        final problems = <AppProblem>[];
        m.problems.listen(problems.add);
        amp.heartbeatBody = Uint8List(50);
        m.start();
        async.elapse(const Duration(seconds: 2));
        expect(problems.map((p) => p.code), [ProblemCode.devHeartbeatMalformed]);
        expect(problems.single.facts[ProblemFact.length], 50);
        expect(m.stats.heartbeatsMalformed, greaterThanOrEqualTo(3));
        expect(m.stats.heartbeatsParsed, 0);
        // A reply that cannot be read still proves the amp is there.
        expect(m.state.connection, ConnectionState.online);

        amp.heartbeatBody = HeartbeatParser.encode();
        async.elapse(const Duration(seconds: 1));
        expect(m.stats.heartbeatsParsed, greaterThan(0));
        m.close();
        router.close();
        async.flushMicrotasks();
      });
    });

    test('reportProblem drives the error state; clearError ends it', () {
      fakeAsync((async) {
        final router = DeviceRouter(SilentTransport());
        final m = DeviceMonitor(
          router.session(const DeviceAddress('192.0.2.9')),
          PlatformGeneration.v118,
          now: () => async.elapsed,
        );
        m.reportError('boom');
        expect(m.state.problem!.code, ProblemCode.devCommError);
        expect(m.state.error, 'boom');
        m.clearError();
        expect(m.state.problem, isNull);
        m.close();
        router.close();
        async.flushMicrotasks();
      });
    });
  });

  group('fleet', () {
    const host = '10.0.9.21';

    (Fleet, RefusingTransport, SimNetwork) rig(FakeAsync async) {
      final net = SimNetwork(seed: 5, loss: 0);
      net.addAmp(host);
      final t = RefusingTransport(net);
      final fleet = Fleet(transport: t, now: () => async.elapsed);
      fleet.start();
      fleet.addHost(host);
      async.elapse(const Duration(seconds: 2));
      return (fleet, t, net);
    }

    void close(Fleet fleet, FakeAsync async) {
      fleet.shutdown();
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 1));
    }

    test('three failed writes in a row show DEV_COMM_ERROR; a good write clears it', () {
      fakeAsync((async) {
        final (fleet, t, _) = rig(async);
        final d = fleet.device(host)!;
        expect(d.health, FleetHealth.inSync);
        final logged = <AppProblem>[];
        fleet.onProblem = (_, p) => logged.add(p);

        t.refuse = true;
        final results = <ParameterWriteResult?>[];
        for (var i = 0; i < Fleet.commFailuresBeforeError; i++) {
          fleet.setOutputVolume(host, 0, -1.0 - i).then(results.add);
          // Past the write cooldown, so the writes are not coalesced into
          // one (merged writes share one result).
          async.elapse(const Duration(milliseconds: 100));
        }
        expect(results, hasLength(Fleet.commFailuresBeforeError));
        expect(results.every((r) => r!.problem?.code == ProblemCode.netSendFailed), isTrue);
        expect(d.state!.problem!.code, ProblemCode.devCommError);
        expect(d.health, FleetHealth.error);

        t.refuse = false;
        ParameterWriteResult? ok;
        fleet.setOutputVolume(host, 0, -6).then((r) => ok = r);
        async.elapse(const Duration(seconds: 1));
        expect(ok!.ok, isTrue);
        expect(d.state!.problem, isNull);
        expect(d.health, isNot(FleetHealth.error));
        close(fleet, async);
      });
    });

    test('a lost socket reaches onProblem and networkProblem', () {
      fakeAsync((async) {
        final (fleet, t, _) = rig(async);
        final logged = <AppProblem>[];
        fleet.onProblem = (d, p) => logged.add(p);
        t.loseSocket();
        expect(logged.single.code, ProblemCode.netSocketLost);
        expect(fleet.networkProblem!.code, ProblemCode.netSocketLost);
        close(fleet, async);
      });
    });

    test('an unsupported device keeps its reason and gets nothing sent', () {
      fakeAsync((async) {
        final net = SimNetwork(seed: 5, loss: 0);
        net.addAmp(host).setName('39404C06-005118');
        final fleet = Fleet(transport: net, now: () => async.elapsed);
        fleet.start();
        fleet.addHost(host);
        async.elapse(const Duration(seconds: 3));
        final d = fleet.device(host)!;
        expect(d.health, FleetHealth.unsupported);
        expect(d.supportProblem!.code, ProblemCode.devUnsupportedLayout);
        expect(d.parameters, isNull);
        final sent = net.clientLog[host] ?? const <Uint8List>[];
        expect(
          sent.where((b) => b.length > 11 && b[11] != FunctionCode.discovery),
          isEmpty,
          reason: 'only discovery probes, no heartbeat poll',
        );
        close(fleet, async);
      });
    });
  });
}
