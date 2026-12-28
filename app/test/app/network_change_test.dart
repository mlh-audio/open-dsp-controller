import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/app/network_change.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

/// U8: the network setup flow against simulated amps. A simulated amp that
/// "follows" moves to a static IP at once; one that does not follow stores
/// the setup but keeps answering at its old address (like an amp that only
/// applies it after a restart).
void main() {
  const newer = '192.0.2.14';

  NetworkChange change(
    Fleet fleet,
    String host,
    NetworkConfig target, {
    NetworkConfig? previous,
    bool opened = true,
    List<(String, String)>? moves,
  }) => NetworkChange(
    fleet: fleet,
    host: host,
    target: target,
    previous: previous,
    opened: opened,
    onMoved: (from, to) {
      moves?.add((from, to));
      final label = fleet.device(from)?.label;
      fleet.removeHost(from);
      fleet.addHost(to).label = label;
    },
  );

  T run<T>(FakeAsync async, Future<T> f, {Duration time = const Duration(seconds: 40)}) {
    T? out;
    f.then((v) => out = v);
    async.elapse(time);
    return out as T;
  }

  void close(FakeAsync async, Fleet fleet) {
    fleet.shutdown();
    async.flushMicrotasks();
    async.elapse(const Duration(seconds: 1));
  }

  test('static: found at the new IP, amp moved, setup read back', () {
    fakeAsync((async) {
      final fleet = DemoFleet.create(now: () => async.elapsed, animate: false)..start();
      async.elapse(const Duration(seconds: 2));
      final before = run(async, fleet.readNetworkConfig(newer), time: const Duration(seconds: 1))!;
      expect(before.mode, NetworkMode.staticIp);
      expect(before.ipText, newer);
      final moves = <(String, String)>[];
      final c = change(
        fleet,
        newer,
        NetworkConfig.staticIp(
          before.mac,
          ip: '192.0.2.40',
          mask: '255.255.255.0',
          gateway: '192.0.2.1',
        ),
        previous: before,
        moves: moves,
      );
      run(async, c.run());
      expect(c.outcome, NetworkChangeOutcome.applied, reason: '${c.error}');
      expect(moves, [(newer, '192.0.2.40')]);
      expect(c.currentHost, '192.0.2.40');
      expect(c.readBack!.ipText, '192.0.2.40');
      expect(fleet.device(newer), isNull);
      expect(fleet.device('192.0.2.40')!.label, 'Demo Amp 4');
      expect(fleet.device('192.0.2.40')!.controllable, isTrue);
      // Exactly the 23-byte body, sent as broadcast.
      final amp = fleet.amp('192.0.2.40');
      expect(amp.networkWrites, greaterThanOrEqualTo(1));
      final w = amp.applied.lastWhere((a) => a.header.function == FunctionCode.networkConfig);
      expect(w.body.length, NetworkConfig.length);
      expect(fleet.network.clientLog['255.255.255.255'], isNotEmpty);
      // Other amps saw the broadcast and ignored it (other MAC).
      expect(fleet.amp(DemoFleet.hosts[0]).networkWrites, 0);
      close(async, fleet);
    });
  });

  test('DHCP: the amp keeps answering, read-back shows DHCP', () {
    fakeAsync((async) {
      final fleet = DemoFleet.create(now: () => async.elapsed, animate: false)..start();
      async.elapse(const Duration(seconds: 2));
      final before = run(async, fleet.readNetworkConfig(newer), time: const Duration(seconds: 1))!;
      final c = change(fleet, newer, NetworkConfig.dhcp(before.mac), previous: before);
      run(async, c.run());
      expect(c.outcome, NetworkChangeOutcome.applied);
      expect(c.currentHost, newer);
      expect(c.readBack!.mode, NetworkMode.dhcp);
      expect(fleet.amp(newer).networkMode, NetworkMode.dhcp.code);
      close(async, fleet);
    });
  });

  group('amp does not show up at the new address', () {
    late SimNetwork net;
    late SimulatedAmp amp;
    late Fleet fleet;
    const host = '10.0.9.20';

    void setUpFleet(FakeAsync async) {
      net = SimNetwork(
        seed: 5,
        loss: 0,
        duplicate: 0,
        minLatency: const Duration(milliseconds: 1),
        maxLatency: const Duration(milliseconds: 3),
      );
      // Does not follow: keeps its address.
      amp = net.addAmp(host, ampSeed: 9, newerPlatform: true)
        ..discoveryMac = [0x02, 0, 0, 0, 0, 0x90]
        ..networkMode = NetworkMode.staticIp.code
        ..networkMask = const [255, 255, 255, 0]
        ..setName('44404B00-106119');
      fleet = Fleet(transport: net, now: () => async.elapsed)
        ..networkChangeTimeout = const Duration(seconds: 6)
        ..start();
      fleet.addHost(host);
      async.elapse(const Duration(seconds: 2));
    }

    test('the previous setup is sent back and the amp answers with it', () {
      fakeAsync((async) {
        setUpFleet(async);
        final before = run(async, fleet.readNetworkConfig(host), time: const Duration(seconds: 1))!;
        final c = change(
          fleet,
          host,
          NetworkConfig.staticIp(
            before.mac,
            ip: '10.0.9.77',
            mask: '255.255.255.0',
            gateway: '0.0.0.0',
          ),
          previous: before,
        );
        final phases = <NetworkChangePhase>[];
        c.addListener(() => phases.add(c.phase));
        run(async, c.run());
        expect(c.outcome, NetworkChangeOutcome.reverted);
        expect(phases, contains(NetworkChangePhase.reverting));
        expect(c.currentHost, host);
        expect(fleet.device(host), isNotNull, reason: 'not moved');
        // Two setups taken: the new one, then the old one again.
        final writes = amp.applied.where((a) => a.header.function == FunctionCode.networkConfig);
        expect(writes.length, greaterThanOrEqualTo(2));
        expect(NetworkConfig.decode(writes.last.body).ipText, host);
        close(async, fleet);
      });
    });

    test('amp gone: not found; "search again" finds it after it is back', () {
      fakeAsync((async) {
        setUpFleet(async);
        final before = run(async, fleet.readNetworkConfig(host), time: const Duration(seconds: 1))!;
        amp.online = false;
        final c = change(
          fleet,
          host,
          NetworkConfig.staticIp(
            before.mac,
            ip: '10.0.9.77',
            mask: '255.255.255.0',
            gateway: '0.0.0.0',
          ),
          previous: before,
        );
        run(async, c.run());
        expect(c.outcome, NetworkChangeOutcome.notFound);
        expect(c.problem!.code, ProblemCode.devNoAnswer);
        amp.online = true;
        run(async, c.searchAgain(), time: const Duration(seconds: 10));
        expect(c.outcome, NetworkChangeOutcome.reverted, reason: 'found at the old address');
        expect(c.currentHost, host);
        close(async, fleet);
      });
    });

    test('unknown previous setup (discovery list): no way back, not found', () {
      fakeAsync((async) {
        setUpFleet(async);
        final c = change(
          fleet,
          host,
          NetworkConfig.staticIp(
            amp.discoveryMac,
            ip: '10.0.9.77',
            mask: '255.255.255.0',
            gateway: '0.0.0.0',
          ),
          opened: false,
        );
        run(async, c.run());
        expect(c.outcome, NetworkChangeOutcome.notFound);
        final writes = amp.applied.where((a) => a.header.function == FunctionCode.networkConfig);
        expect(
          writes.every((w) => NetworkConfig.decode(w.body).ipText == '10.0.9.77'),
          isTrue,
          reason: 'nothing else sent',
        );
        close(async, fleet);
      });
    });
  });

  test('an invalid setup is refused before anything is sent', () {
    fakeAsync((async) {
      final fleet = DemoFleet.create(now: () => async.elapsed, animate: false)..start();
      async.elapse(const Duration(seconds: 1));
      final sent = fleet.network.clientLog['255.255.255.255']?.length ?? 0;
      final c = change(
        fleet,
        newer,
        NetworkConfig(
          mac: const [2, 0, 0, 0, 0, 4],
          mode: NetworkMode.staticIp,
          ip: const [192, 0, 2, 255],
          mask: const [255, 255, 255, 0],
        ),
      );
      run(async, c.run(), time: const Duration(seconds: 1));
      expect(c.outcome, NetworkChangeOutcome.failed);
      expect(c.problem!.code, ProblemCode.discInvalidIp);
      expect(fleet.network.clientLog['255.255.255.255']?.length ?? 0, sent);
      close(async, fleet);
    });
  });

  test('matches: mode, and for static IP, mask and gateway', () {
    final mac = const [2, 0, 0, 0, 0, 1];
    final a = NetworkConfig.staticIp(
      mac,
      ip: '10.0.0.5',
      mask: '255.255.255.0',
      gateway: '10.0.0.1',
    );
    final b = NetworkConfig.staticIp(mac, ip: '10.0.0.5', mask: '255.255.0.0', gateway: '10.0.0.1');
    expect(NetworkChange.matches(a, a), isTrue);
    expect(NetworkChange.matches(a, b), isFalse);
    expect(NetworkChange.matches(NetworkConfig.dhcp(mac), a), isFalse);
    expect(NetworkChange.matches(a, NetworkConfig.dhcp(mac)), isFalse);
    expect(NetworkChange.matches(NetworkConfig.dhcp(mac), NetworkConfig.dhcp(mac)), isTrue);
  });
}
