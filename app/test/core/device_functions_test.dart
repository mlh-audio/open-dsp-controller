// M11: newer-platform device functions (E1 analysis) against SIMULATED amps
// and as bytes. Command bodies are compared with what the newer-platform
// emulator stored for the same bytes (lab probe, Dec 2026). The emulator
// runs themselves are in test/integration/emulator_v119_test.dart. Nothing
// here ran on hardware.

import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

const String host = '10.0.7.11';
final DeviceIdentity newer = DeviceIdentity.parse(SimulatedAmp.simNameNewer);
final DeviceIdentity older = DeviceIdentity.parse(SimulatedAmp.simName);

String hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

class Rig {
  Rig(this.async, {double loss = 0, bool follow = false, int seed = 1})
    : net = SimNetwork(seed: seed, loss: loss) {
    net.addAmp(host, newerPlatform: true, followNetworkSetup: follow);
    router = DeviceRouter(net);
    adapter = V119Adapter(router.session(const DeviceAddress(host)), newer);
  }

  final FakeAsync async;
  final SimNetwork net;
  late final DeviceRouter router;
  late final V119Adapter adapter;

  SimulatedAmp get amp => net.amps.values.single;

  T run<T>(Future<T> f, {Duration time = const Duration(seconds: 10)}) {
    T? out;
    Object? error;
    f.then(
      (v) => out = v,
      onError: (Object e) {
        error = e;
      },
    );
    async.elapse(time);
    if (error != null) throw error!;
    return out as T;
  }

  void close() {
    router.close();
    async.flushMicrotasks();
  }
}

void main() {
  group('command bytes (exact sizes, as the emulator stored them)', () {
    const c = ParameterCommands();

    test('newer single commands', () {
      final lock = c.rotaryLock(locked: true);
      expect((lock.function, lock.channel, hex(lock.body)), (17, 0, '01'));
      final pr = c.priorities(1, first: 1, second: 2, backup: 0, threshold: -10);
      expect((pr.function, pr.channel, pr.io, hex(pr.body)), (80, 1, 0, '010200f6'));
      final gm = c.gainMatching(0, 1, levelDb: -3.5, delayMs: 1.25);
      expect((gm.function, gm.segment, hex(gm.body)), (62, 1, '000060c00000a03f'));
      final src = c.source(0, 3);
      expect((src.function, src.io, hex(src.body)), (11, 0, '03'));
      final sn = c.sourceName(0, 'Mic');
      expect((sn.function, sn.io, sn.body.length), (77, 0, 16));
      expect(hex(sn.body), '4d6963${'00' * 13}');
      final spk = c.speakerName(0, 'Top L');
      expect((spk.function, spk.io, spk.body.length), (77, 1, 16));
      final ai = c.analogInput(0, 2);
      expect((ai.function, hex(ai.body)), (79, '02'));
      final cn = c.customerName('Kunde A');
      expect((cn.function, cn.body.length), (60, 32));
      expect(hex(cn.body.sublist(0, 8)), '4b756e6465204100');
    });

    test('dynamic EQ: ranges, exact sizes, band 0..3 only (workaround)', () {
      final a = c.deqAttack(1, 2, 70);
      expect((a.function, a.channel, a.segment, hex(a.body)), (19, 1, 2, '4600'));
      expect(hex(c.deqRelease(0, 0, 300).body), '2c01');
      expect(hex(c.deqHold(0, 3, 100).body), '6400');
      expect(hex(c.deqKnee(0, 0, 5).body), '05');
      final pts = c.deqPoints(0, 1, [-40, -30, -20, -10]);
      expect((pts.function, hex(pts.body)), (22, '000020c20000f0c10000a0c1000020c1'));
      expect(hex(c.deqBypass(0, bypassed: true).body), '01');
      // The firmware writes band 4 into the next channel: refused here.
      for (final f in [
        () => c.deqAttack(0, 4, 10),
        () => c.deqHold(0, -1, 10),
        () => c.deqKnee(0, 4, 10),
        () => c.deqPoints(0, 4, [0, 0, 0, 0]),
      ]) {
        expect(f, throwsA(isA<ValidationException>()));
      }
      expect(() => c.deqAttack(0, 0, 0), throwsA(isA<ValidationException>()));
      expect(() => c.deqHold(0, 0, 501), throwsA(isA<ValidationException>()));
      expect(() => c.deqRelease(0, 0, 2001), throwsA(isA<ValidationException>()));
      expect(() => c.deqKnee(0, 0, 101), throwsA(isA<ValidationException>()));
      expect(() => c.deqPoints(0, 0, [0, double.nan, 0, 0]), throwsA(isA<ValidationException>()));
      expect(() => c.deqPoints(0, 0, [0, 0, 0]), throwsA(isA<ValidationException>()));
      expect(
        () => c.deqPoints(0, 0, [-60, -70, 0, 21]),
        throwsA(isA<ValidationException>()),
        reason: 'must rise',
      );
      expect(() => c.deqPoints(0, 0, [-136, -60, 0, 21]), throwsA(isA<ValidationException>()));
      final block = Uint8List(105);
      final b = ByteData.sublistView(block);
      for (var band = 0; band < 4; band++) {
        b
          ..setUint16(band * 2, 10, Endian.little)
          ..setUint16(8 + band * 2, 10, Endian.little)
          ..setUint16(16 + band * 2, 10, Endian.little);
        block[24 + band] = 10;
      }
      expect(c.deqBlock(2, block).body.length, 105);
      expect(() => c.deqBlock(2, Uint8List(104)), throwsA(isA<ValidationException>()));
      block[24] = 0;
      expect(() => c.deqBlock(2, block), throwsA(isA<ValidationException>()));
    });

    test('values outside what the firmware stores are refused before sending', () {
      expect(() => c.source(0, 4), throwsA(isA<ValidationException>()));
      expect(() => c.analogInput(0, 255), throwsA(isA<ValidationException>()));
      expect(
        () => c.gainMatching(0, 3, levelDb: 0, delayMs: 0),
        throwsA(isA<ValidationException>()),
      );
      expect(() => c.sourceName(0, 'x' * 17), throwsA(isA<ValidationException>()));
      expect(() => c.customerName('ä'), throwsA(isA<ValidationException>()));
      expect(
        () => c.priorities(0, first: 0, second: 0, backup: 0, threshold: 5),
        throwsA(isA<ValidationException>()),
      );
    });

    test('rms auto and limiter release semantics', () {
      const l = LimiterCommands();
      final a = l.rmsAuto(2, true);
      expect((a.function, a.channel, a.io, hex(a.body)), (48, 2, 1, '01'));
      const t = LimiterTarget(rmsAuto: true);
      final w = t.withAutoValues();
      expect((w.rmsAttackMs, w.rmsRelease), (16, 16));
      expect(const LimiterTarget(rmsAuto: false).withAutoValues().rmsAttackMs, isNull);
    });
  });

  group('decoders', () {
    test('device info (function 71) as the emulator answered', () {
      // Reply of the newer-platform emulator (lab probe): IP 169.254.0.10,
      // MAC, serial unset, device name, run time unset.
      final body = Uint8List.fromList([
        0xa9, 0xfe, 0x00, 0x0a, 0x6a, 0x20, 0xdc, 0x11, 0x11, 0x11, //
        ...List.filled(32, 0xFF),
        ...'39404B06-106119-SIM'.codeUnits, ...List.filled(32 - 19, 0),
        0xFF, 0xFF, 0xFF, 0xFF, 0, 0, 0,
        ...List.filled(12, 0),
      ]);
      final i = DeviceInfo.decode(body);
      expect(i.ip, '169.254.0.10');
      expect(i.macText, '6a:20:dc:11:11:11');
      expect(i.serial, isNull);
      expect(i.name, '39404B06-106119-SIM');
      expect(i.runTimeMinutes, isNull);
      final j = DeviceInfo.decode(
        DeviceInfo.encode(serial: 'SN123', runTimeMinutes: 125, name: 'Amp'),
      );
      expect((j.serial, j.runTimeMinutes, j.runTimeText), ('SN123', 125, '2 h 5 min'));
      expect(j.identifierText, '01-02-03-04-05-06-07-08-09-0A-0B-0C');
      expect(() => DeviceInfo.decode(Uint8List(92)), throwsFormatException);
    });

    test('network setup (function 4): read reply and the vendor software form', () {
      final read = NetworkConfig.decode(
        Uint8List.fromList([
          0x6a, 0x20, 0xdc, 0x11, 0x11, 0x11, 1, 169, 254, 0, 10, 255, 255, 0, 0, //
          0, 0, 0, 0, 3, 0, 0, 0,
        ]),
      );
      expect(
        (read.mode, read.ipText, read.maskText),
        (NetworkMode.dhcp, '169.254.0.10', '255.255.0.0'),
      );
      // Packet the vendor software sent for a static setup (E1).
      final s = NetworkConfig.staticIp(
        const [0x6a, 0x20, 0xdc, 0x11, 0x11, 0x11],
        ip: '192.168.77.60',
        mask: '255.255.0.0',
        gateway: '192.168.77.254',
      );
      expect(hex(s.encode()), '6a20dc11111102c0a84d3cffff0000c0a84dfe00000000');
      expect(s.encode().length, 23);
      expect(
        hex(NetworkConfig.dhcp(const [1, 2, 3, 4, 5, 6]).encode()),
        '01020304050601${'00' * 16}',
      );
      for (final (ip, mask, gw) in [
        ('192.168.1.0', '255.255.255.0', '0.0.0.0'),
        ('192.168.1.255', '255.255.255.0', '0.0.0.0'),
        ('192.168.1.10', '255.0.255.0', '0.0.0.0'),
        ('192.168.1.10', '255.255.255.0', '192.168.2.1'),
        ('127.0.0.5', '255.0.0.0', '0.0.0.0'),
        ('192.168.1.10', '255.255.255.0', '192.168.1.10'),
        ('192.168.1', '255.255.255.0', '0.0.0.0'),
      ]) {
        expect(
          () => NetworkConfig.staticIp(const [1, 2, 3, 4, 5, 6], ip: ip, mask: mask, gateway: gw),
          throwsFormatException,
          reason: '$ip/$mask gw $gw',
        );
      }
    });
  });

  group('adapter against the simulated newer amp', () {
    test('RMS auto: flag first, then attack 16 / release 16; locks attack and release', () {
      fakeAsync((async) {
        final rig = Rig(async, loss: 0.1);
        final r = rig.run(rig.adapter.setLimiter(1, const LimiterTarget(rmsAuto: true)));
        expect(r.ok, isTrue, reason: '$r');
        expect(r.sentFields.first, 'rms.auto');
        expect(r.stored!.rmsAuto, isTrue);
        expect((r.stored!.rmsAttackMs, r.stored!.rmsRelease), (16, 16));
        // Locked while auto is on.
        final locked = rig.run(rig.adapter.setLimiter(1, const LimiterTarget(rmsAttackMs: 30)));
        expect(locked.ok, isFalse);
        expect(locked.problem!.code, ProblemCode.writeInvalid);
        expect(locked.sentFields, isEmpty);
        // Auto off in the same write frees them.
        final free = rig.run(
          rig.adapter.setLimiter(
            1,
            const LimiterTarget(rmsAuto: false, rmsAttackMs: 30, rmsRelease: 8),
          ),
        );
        expect(free.ok, isTrue, reason: '$free');
        expect(
          (free.stored!.rmsAuto, free.stored!.rmsAttackMs, free.stored!.rmsRelease),
          (false, 30, 8),
        );
        expect(
          () => rig.adapter.setLimiter(0, const LimiterTarget(rmsAuto: true, rmsAttackMs: 20)),
          throwsA(isA<ValidationException>()),
        );
        rig.close();
      });
    });

    test('older platform: RMS auto and device functions are not offered', () {
      fakeAsync((async) {
        final net = SimNetwork(seed: 1, loss: 0);
        net.addAmp(host);
        final router = DeviceRouter(net);
        final a = V118Adapter(router.session(const DeviceAddress(host)), older);
        expect(() => a.setLimiter(0, const LimiterTarget(rmsAuto: true)), throwsUnsupportedError);
        expect(a.readDeviceInfo, throwsUnsupportedError);
        expect(() => a.setIdentify(true), throwsUnsupportedError);
        expect(a.readNetworkConfig, throwsUnsupportedError);
        expect(net.sent, 0);
        router.close();
        async.flushMicrotasks();
      });
    });

    test('identify: explicit set (status 0), read back, auto-off after 30 s', () {
      fakeAsync((async) {
        final rig = Rig(async, loss: 0.15);
        final ctl = IdentifyControl(rig.adapter);
        final on = rig.run(ctl.start());
        expect(on.verified, isTrue, reason: '$on');
        expect(rig.amp.identify, isTrue);
        expect(ctl.active, isTrue);
        // Idempotent: already on, nothing more is sent.
        final again = rig.run(rig.adapter.setIdentify(true));
        expect((again.verified, again.attempts), (true, 0));
        final writes = rig.amp.applied.where((a) => a.header.function == FunctionCode.identify);
        expect(writes.every((a) => a.header.status == CommandStatus.assign), isTrue);
        async.elapse(const Duration(seconds: 31));
        expect(rig.amp.identify, isFalse);
        expect(ctl.active, isFalse);
        expect(rig.run(rig.adapter.readIdentify()).value, isFalse);
        ctl.dispose();
        rig.close();
      });
    });

    test('device info, customer name, network setup read', () {
      fakeAsync((async) {
        final rig = Rig(async, loss: 0.15);
        rig.amp
          ..serial = 'SN-42'
          ..runTimeMinutes = 61;
        final info = rig.run(rig.adapter.readDeviceInfo());
        expect(info.ok, isTrue, reason: '$info');
        expect(
          (info.value!.serial, info.value!.runTimeText, info.value!.ip),
          ('SN-42', '1 h 1 min', host),
        );
        expect(
          rig.amp.applied.where((a) => a.header.function == FunctionCode.deviceInfo),
          isEmpty,
          reason: 'function 71 is never written',
        );
        final empty = rig.run(rig.adapter.readCustomerName());
        expect(empty.value, '', reason: 'erased memory reads as no name');
        final set = rig.run(rig.adapter.setCustomerName('Halle 3'));
        expect(set.verified, isTrue, reason: '$set');
        expect(rig.run(rig.adapter.readCustomerName()).value, 'Halle 3');
        expect(() => rig.adapter.setCustomerName('x' * 33), throwsA(isA<ValidationException>()));
        final net = rig.run(rig.adapter.readNetworkConfig());
        expect((net.value!.mode, net.value!.ipText), (NetworkMode.dhcp, host));
        rig.close();
      });
    });

    test('no read-back means not verified, never ok', () {
      fakeAsync((async) {
        final rig = Rig(async);
        // The amp goes silent right after the request starts.
        final f = rig.adapter.setCustomerName('A');
        async.elapse(const Duration(milliseconds: 5));
        rig.amp.online = false;
        DeviceValueResult<String>? r;
        f.then((x) => r = x);
        async.elapse(const Duration(seconds: 120));
        expect(r!.verified, isFalse);
        expect(r!.ok, isFalse);
        expect(r!.problem, isNotNull);
        rig.close();
      });
    });
  });

  group('network setup', () {
    test('static setup: write with the MAC, device found at the new address', () {
      fakeAsync((async) {
        final rig = Rig(async, follow: true, loss: 0.1);
        final disc = DeviceDiscovery(rig.net, broadcastAddresses: const ['10.0.7.255']);
        final mac = rig.amp.discoveryMac;
        final cfgr = NetworkConfigurator(disc, targets: const ['10.0.7.255']);
        final r = rig.run(
          cfgr.apply(
            NetworkConfig.staticIp(
              mac,
              ip: '10.0.7.50',
              mask: '255.255.255.0',
              gateway: '10.0.7.1',
            ),
          ),
          time: const Duration(seconds: 20),
        );
        expect(r.ok, isTrue, reason: '$r');
        expect(r.found!.host, '10.0.7.50');
        expect(rig.amp.networkWrites, greaterThanOrEqualTo(1));
        expect(rig.amp.networkMode, 2);
        // Exact 23-byte body (no length check in the firmware).
        final w = rig.amp.applied.lastWhere((a) => a.header.function == FunctionCode.networkConfig);
        expect(w.body.length, 23);
        unawaitedClose(disc);
        rig.close();
      });
    });

    test('another MAC is ignored by the device; the configurator times out', () {
      fakeAsync((async) {
        final rig = Rig(async, follow: true);
        final disc = DeviceDiscovery(rig.net, broadcastAddresses: const ['10.0.7.255']);
        final cfgr = NetworkConfigurator(
          disc,
          targets: const ['10.0.7.255'],
          timeout: const Duration(seconds: 5),
        );
        final r = rig.run(
          cfgr.apply(
            NetworkConfig.staticIp(
              const [2, 9, 9, 9, 9, 9],
              ip: '10.0.7.50',
              mask: '255.255.255.0',
              gateway: '0.0.0.0',
            ),
          ),
          time: const Duration(seconds: 10),
        );
        expect(r.ok, isFalse);
        expect(r.problem!.code, ProblemCode.devNoAnswer);
        expect(rig.amp.networkWritesIgnored, greaterThanOrEqualTo(1));
        expect(rig.amp.address.host, host);
        expect(
          () => cfgr.apply(
            NetworkConfig(
              mac: const [1, 2, 3, 4, 5, 6],
              mode: NetworkMode.staticIp,
              ip: const [10, 0, 7, 0],
            ),
          ),
          throwsA(isA<ValidationException>()),
        );
        unawaitedClose(disc);
        rig.close();
      });
    });
  });
}

void unawaitedClose(DeviceDiscovery d) {
  d.close();
}
