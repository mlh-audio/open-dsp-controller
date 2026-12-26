// Discovery against SIMULATED amps on a lossy virtual network (see
// test/support). Proves the discovery logic against our model of the
// documented behaviour only (reply without ACK, broadcast to all amps), not
// against real hardware or a real network.

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/sim_network.dart';

String hostOf(int i) => '10.0.6.${11 + i}';

void main() {
  test('broadcast finds every amp with its identity', () {
    fakeAsync((async) {
      final net = SimNetwork(seed: 1, loss: 0);
      for (var i = 0; i < 8; i++) {
        net.addAmp(hostOf(i));
      }
      net.amps[hostOf(3)]!.setName('SIM00B00-106119');
      final disc = DeviceDiscovery(net, now: () => async.elapsed);
      List<DiscoveredDevice>? found;
      disc.scan(repeats: 1).then((r) => found = r);
      async.elapse(const Duration(seconds: 2));
      expect(found, hasLength(8));
      expect(disc[hostOf(0)]!.identity!.generation, PlatformGeneration.v118);
      expect(disc[hostOf(3)]!.identity!.generation, PlatformGeneration.v119);
      expect(disc[hostOf(0)]!.manual, isFalse);
      // Only broadcasts were sent, and no amp ACKed a discovery request.
      expect(net.clientLog.keys, ['255.255.255.255']);
      for (final a in net.amps.values) {
        expect(a.discoveriesAnswered, 1);
      }
      disc.close();
      async.flushMicrotasks();
    });
  });

  test('repeated probes find all amps despite 15 % loss (10 seeds)', () {
    for (var seed = 1; seed <= 10; seed++) {
      fakeAsync((async) {
        final net = SimNetwork(seed: seed, loss: 0.15);
        for (var i = 0; i < 8; i++) {
          net.addAmp(hostOf(i));
        }
        final disc = DeviceDiscovery(net, now: () => async.elapsed);
        List<DiscoveredDevice>? found;
        disc.scan(repeats: 6).then((r) => found = r);
        async.elapse(const Duration(seconds: 3));
        expect(found, hasLength(8), reason: 'seed $seed');
        disc.close();
        async.flushMicrotasks();
      });
    }
  });

  test('manual IPs are probed by unicast and kept when silent', () {
    fakeAsync((async) {
      final net = SimNetwork(seed: 2, loss: 0);
      net.addAmp(hostOf(0));
      net.addAmp(hostOf(1));
      final disc = DeviceDiscovery(net, broadcastAddresses: const [], now: () => async.elapsed);
      final changes = <DiscoveredDevice>[];
      disc.changes.listen(changes.add);
      disc.addManualHost(hostOf(1));
      disc.addManualHost('10.0.6.99'); // nothing there
      expect(() => disc.addManualHost('10.0.6'), throwsFormatException);
      List<DiscoveredDevice>? found;
      disc.scan().then((r) => found = r);
      async.elapse(const Duration(seconds: 2));

      expect(found!.map((d) => d.host), [hostOf(1)]);
      expect(disc[hostOf(0)], isNull, reason: 'no broadcast, so amp 0 is unknown');
      expect(disc[hostOf(1)]!.manual, isTrue);
      expect(disc[hostOf(1)]!.answered, isTrue);
      expect(disc['10.0.6.99']!.answered, isFalse);
      expect(disc.manualHosts.toSet(), {hostOf(1), '10.0.6.99'});
      expect(changes.where((c) => c.host == hostOf(1) && c.answered), isNotEmpty);

      disc.removeManualHost('10.0.6.99');
      expect(disc['10.0.6.99'], isNull);
      disc.removeManualHost(hostOf(1));
      expect(disc[hostOf(1)], isNull);
      disc.close();
      async.flushMicrotasks();
    });
  });

  test('a removed manual host comes back as discovered when it answers a broadcast', () {
    fakeAsync((async) {
      final net = SimNetwork(seed: 3, loss: 0);
      net.addAmp(hostOf(0));
      final disc = DeviceDiscovery(net, now: () => async.elapsed);
      disc.addManualHost(hostOf(0));
      disc.scan(repeats: 1);
      async.elapse(const Duration(seconds: 2));
      expect(disc[hostOf(0)]!.manual, isTrue);
      disc.removeManualHost(hostOf(0));
      expect(disc[hostOf(0)], isNull);
      disc.scan(repeats: 1);
      async.elapse(const Duration(seconds: 2));
      expect(disc[hostOf(0)]!.manual, isFalse);
      expect(disc[hostOf(0)]!.answered, isTrue);
      disc.close();
      async.flushMicrotasks();
    });
  });

  test('replies are seen alongside sessions on the same transport', () {
    fakeAsync((async) {
      final net = SimNetwork(seed: 4, loss: 0);
      net.addAmp(hostOf(0));
      final router = DeviceRouter(net);
      final session = router.session(DeviceAddress(hostOf(0)));
      final disc = DeviceDiscovery(net, now: () => async.elapsed);
      disc.scan(repeats: 1);
      async.elapse(const Duration(seconds: 2));
      expect(disc[hostOf(0)]!.answered, isTrue);
      expect(session.stats.datagramsReceived, greaterThan(0));
      disc.close();
      router.close();
      async.flushMicrotasks();
    });
  });

  group('reply info bytes (observed from another controller program vs emulator)', () {
    test('MAC, status and IP problem flag are decoded', () {
      final body = DiscoveryInfo.encode(
        '39404B06-005118-XYZ',
        modelText: 'M',
        extra: DiscoveryInfo.encodeInfo(
          mac: [0x02, 0x11, 0x22, 0x33, 0x44, 0x55],
          status: 9,
          ipProblem: true,
        ),
      );
      expect(body.length, DiscoveryInfo.length);
      final info = DiscoveryInfo.tryParse(body)!;
      expect(info.hasMac, isTrue);
      expect(info.macText, '02:11:22:33:44:55');
      expect(info.deviceKey, '02:11:22:33:44:55');
      expect(info.statusCode, 9);
      expect(info.status, DiscoveryStatus.temperature);
      expect(info.ipProblem, isTrue);
    });

    test('all-zero MAC and unknown codes', () {
      final extra = DiscoveryInfo.encodeInfo(status: 3);
      final info = DiscoveryInfo.tryParse(DiscoveryInfo.encode('A-B-C', extra: extra))!;
      expect(info.hasMac, isFalse);
      expect(info.macText, isNull);
      expect(info.deviceKey, isNull);
      expect(info.status, DiscoveryStatus.normal, reason: 'code 3 is shown as normal');
      expect(DiscoveryStatus.fromCode(7), DiscoveryStatus.unknown);
    });

    test('byte 76 is a set of flags, byte 75 the vendor code', () {
      DiscoveryInfo info({bool ip = false, bool wink = false, bool fixed = false}) =>
          DiscoveryInfo.tryParse(
            DiscoveryInfo.encode(
              '42504B11-106119',
              modelText: 'Rack A',
              extra: DiscoveryInfo.encodeInfo(
                maxGainDb: 42,
                vendorCode: 0x11,
                ipProblem: ip,
                identifying: wink,
                staticIp: fixed,
              ),
            ),
          )!;
      // Seen on the emulator: 0x09 while an amp with an IP problem blinks.
      final blinking = info(ip: true, wink: true);
      expect(blinking.raw[DiscoveryInfo.networkFlagsOffset], 0x09);
      expect((blinking.ipProblem, blinking.identifying, blinking.staticIp), (true, true, false));
      final fixed = info(fixed: true);
      expect(fixed.raw[DiscoveryInfo.networkFlagsOffset], 0x10);
      expect((fixed.ipProblem, fixed.identifying, fixed.staticIp), (false, false, true));
      expect((fixed.vendorCode, fixed.identity.vendorCode), ('11', '11'));
      expect((fixed.maxGainDb, fixed.identity.maxGainDb), (42, 42));
      expect(fixed.customerName, 'Rack A');
    });

    test('short body: info getters are null', () {
      final info = DiscoveryInfo.tryParse(DiscoveryInfo.encode('A-B-C'))!;
      expect(info.mac, isNull);
      expect(info.statusCode, isNull);
      expect(info.vendorCode, isNull);
      expect(info.maxGainDb, isNull);
      expect(info.ipProblem, isNull);
    });

    test('registry finds an amp by its MAC', () {
      fakeAsync((async) {
        final net = SimNetwork(seed: 2, loss: 0);
        net.addAmp(hostOf(0));
        net.addAmp(hostOf(1));
        net.amps[hostOf(1)]!.discoveryMac = const [0x02, 0, 0, 0, 0, 0x42];
        final disc = DeviceDiscovery(net, now: () => async.elapsed);
        disc.scan(repeats: 1);
        async.elapse(const Duration(seconds: 2));
        expect(disc.byMac('02:00:00:00:00:42')!.host, hostOf(1));
        expect(disc.byMac('02:00:00:00:00:99'), isNull);
        disc.close();
        async.flushMicrotasks();
      });
    });
  });
}
