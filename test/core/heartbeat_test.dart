import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

Uint8List hex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16),
]);

void main() {
  group('heartbeat parser', () {
    test('idle body as returned by the v118 emulator', () {
      // Heartbeat reply body captured from the emulated v118 firmware right
      // after boot: all values 0, every channel state 8, every flag 1.
      final body = Uint8List(92)
        ..fillRange(52, 56, 8)
        ..fillRange(88, 92, 1);
      final t = HeartbeatParser.tryParse(body, PlatformGeneration.v118)!;
      expect(t.channels, hasLength(4));
      for (final c in t.channels) {
        expect(c.status.condition, ChannelCondition.idle);
        expect(c.status.label, 'Idle');
        expect(c.outputVoltage, 0);
        expect(c.outputCurrent, 0);
        expect(c.overThreshold, isFalse);
        expect(c.limiterReductionDb, 0);
        expect(c.loadEstimateOhm, isNull);
      }
      expect(t.worstSeverity, StatusSeverity.none);
    });

    test('field offsets', () {
      final body = HeartbeatParser.encode(
        temperature: [31, 32, 33, 34],
        supplyTemperature: 45,
        outputVoltage: [10, 20, 30, 40],
        outputCurrent: [1, 2, 0.05, 4],
        status: [0, 5, 3, 8],
        signalLevel: [0.5, 1.5, 0.25, 0],
        limiter: [0, -3, -0.5, 0],
        signalFlag: [1, 0, 1, 1],
      );
      final t = HeartbeatParser.tryParse(body, PlatformGeneration.v118)!;
      expect(t.supplyTemperature, 45);
      expect([for (final c in t.channels) c.temperature], [31, 32, 33, 34]);
      expect([for (final c in t.channels) c.outputVoltage], [10, 20, 30, 40]);
      expect(t.channels[2].outputCurrent, closeTo(0.05, 1e-6));
      expect([for (final c in t.channels) c.status.code], [0, 5, 3, 8]);
      expect(t.channels[1].signalLevel, 1.5);
      expect(t.channels[1].limiterReductionDb, -3);
      expect(t.channels[1].overThreshold, isTrue);
      expect(t.channels[0].overThreshold, isFalse);
      // Load estimate only above 0.1 A.
      expect(t.channels[0].loadEstimateOhm, 10);
      expect(t.channels[1].loadEstimateOhm, 10);
      expect(t.channels[2].loadEstimateOhm, isNull);
      expect(t.worstSeverity, StatusSeverity.warning);
    });

    test('NaN and infinity become null', () {
      final body = HeartbeatParser.encode(
        outputVoltage: [double.nan, double.infinity, 1, 1],
        outputCurrent: [1, 1, 1, double.negativeInfinity],
      );
      final t = HeartbeatParser.tryParse(body, PlatformGeneration.v118)!;
      expect(t.channels[0].outputVoltage, isNull);
      expect(t.channels[1].outputVoltage, isNull);
      expect(t.channels[0].loadEstimateOhm, isNull);
      expect(t.channels[3].outputCurrent, isNull);
    });

    test('88-byte variant is padded with 0xFF, other lengths are refused', () {
      final full = HeartbeatParser.encode(outputVoltage: [1, 2, 3, 4]);
      final t = HeartbeatParser.tryParse(full.sublist(0, 88), PlatformGeneration.v119)!;
      expect(t.channels[3].outputVoltage, 4);
      expect([for (final c in t.channels) c.signalFlagRaw], [255, 255, 255, 255]);
      expect(HeartbeatParser.tryParse(Uint8List(96), PlatformGeneration.v118), isNull);
      expect(HeartbeatParser.tryParse(Uint8List(0), PlatformGeneration.v118), isNull);
    });

    test('newer platform: negative limiter = reduction, flag 0 = input clip (observed)', () {
      final body = HeartbeatParser.encode(limiter: [3, -3, 0, 0], signalFlag: [0, 1, 0xFF, 2]);
      final t = HeartbeatParser.tryParse(body, PlatformGeneration.v119)!;
      expect(t.channels[0].limiterReductionDb, 0, reason: 'positive = no reduction');
      expect(t.channels[1].limiterReductionDb, -3);
      expect(t.channels[0].limiterRaw, 3);
      expect(t.channels[0].overThreshold, isNull);
      expect(t.channels[2].signalFlagRaw, 255);
      expect([for (final c in t.channels) c.inputClip], [true, false, false, false]);
    });

    test('older platform: no input clip meaning', () {
      final t = HeartbeatParser.tryParse(HeartbeatParser.encode(), PlatformGeneration.v118)!;
      expect(t.channels[0].inputClip, isNull);
    });
  });

  group('unconfirmed fields', () {
    for (final g in [PlatformGeneration.v118, PlatformGeneration.v119]) {
      test('${g.name}: temperature, V, A and level tap point are marked unconfirmed', () {
        for (final f in [
          TelemetryField.temperature,
          TelemetryField.supplyTemperature,
          TelemetryField.outputVoltage,
          TelemetryField.outputCurrent,
          TelemetryField.signalLevel,
        ]) {
          final info = TelemetryFields.of(g, f);
          expect(info.isConfirmed, isFalse, reason: '$f');
          expect(info.evidence, TelemetryEvidence.unconfirmed, reason: '$f');
        }
        final snap = HeartbeatParser.tryParse(HeartbeatParser.encode(), g)!;
        expect(snap.unconfirmedFields, contains(TelemetryField.temperature));
        expect(TelemetryFields.of(g, TelemetryField.temperature).unit, '°C');
      });
    }

    test('v118 state codes are emulator evidence, v119 names are not', () {
      expect(
        TelemetryFields.of(PlatformGeneration.v118, TelemetryField.status).isConfirmed,
        isTrue,
      );
      expect(
        TelemetryFields.of(PlatformGeneration.v119, TelemetryField.status).isConfirmed,
        isFalse,
      );
      expect(
        TelemetryFields.of(PlatformGeneration.v119, TelemetryField.limiterReduction).evidence,
        TelemetryEvidence.unconfirmed,
      );
    });
  });

  group('status codes (UI spec 7.3)', () {
    ChannelStatus v118(int c) => ChannelStatus.decode(PlatformGeneration.v118, c);
    ChannelStatus v119(int c) => ChannelStatus.decode(PlatformGeneration.v119, c);

    test('shared codes', () {
      for (final g in [v118, v119]) {
        expect(g(0).condition, ChannelCondition.active);
        expect(g(1).condition, ChannelCondition.standby);
        expect(g(1).severity, StatusSeverity.neutral);
        expect(g(2).severity, StatusSeverity.error);
        expect(g(5).condition, ChannelCondition.clip);
        expect(g(5).severity, StatusSeverity.warning);
        expect(g(6).condition, ChannelCondition.dcProtect);
        expect(g(6).isError, isTrue);
        expect(g(8).condition, ChannelCondition.idle);
        expect(g(8).severity, StatusSeverity.none);
      }
    });

    test('code 3: open load is only a hint on the older platform', () {
      expect(v118(3).condition, ChannelCondition.openLoad);
      expect(v118(3).severity, StatusSeverity.info);
      expect(v119(3).condition, ChannelCondition.warning);
      expect(v119(3).severity, StatusSeverity.warning);
    });

    test('code 4: short vs overload, both errors', () {
      expect(v118(4).condition, ChannelCondition.shortCircuit);
      expect(v119(4).condition, ChannelCondition.overload);
      expect(v118(4).isError && v119(4).isError, isTrue);
    });

    test('codes 7, 9, 10, 11 exist only on the newer platform', () {
      expect(v119(7).condition, ChannelCondition.powerError);
      expect(v119(9).condition, ChannelCondition.overTemperature);
      expect(v119(9).isError, isTrue);
      expect(v119(10).condition, ChannelCondition.limiting);
      expect(v119(10).severity, StatusSeverity.info);
      expect(v119(11).condition, ChannelCondition.sleep);
      for (final c in [7, 9, 10, 11]) {
        expect(v118(c).condition, ChannelCondition.unknown, reason: '$c');
        expect(v118(c).label, 'Status $c');
        expect(v118(c).severity, StatusSeverity.neutral);
      }
    });

    test('undocumented codes are unknown and neutral', () {
      for (final c in [12, 99, 255]) {
        expect(v119(c).condition, ChannelCondition.unknown);
        expect(v119(c).label, 'Status $c');
      }
    });
  });

  group('discovery reply', () {
    test('body captured from the v118 emulator', () {
      // 32-byte name, 32-byte model text, 15 undocumented bytes.
      final body = hex(
        '33393430344230362d3030353131380000000000000000000000000000000000'
        '4469676974616c20506f77657220416d706c6966696572000000000000000000'
        '000000000000270400040006000000',
      );
      expect(body, hasLength(DiscoveryInfo.length));
      final info = DiscoveryInfo.tryParse(body)!;
      expect(info.name, '39404B06-005118');
      expect(info.identity.generation, PlatformGeneration.v118);
      expect(info.modelText, isNotEmpty);
      expect(info.extra, hasLength(15));
      expect((info.maxGainDb, info.identity.maxGainDb), (39, 39));
      expect((info.analogInputs, info.digitalInputs, info.outputs), (4, 0, 4));
      expect((info.vendorCode, info.identity.vendorCode), ('06', '06'));
      expect(info.ipProblem, isFalse);
      expect(info.staticIp, isNull, reason: 'only the newer platform reports it');
      expect(info.customerName, isEmpty, reason: 'fixed text on the older platform');
    });

    test('roundtrip and refusal of short or nameless bodies', () {
      final b = DiscoveryInfo.encode('SIM00B00-106119', modelText: 'X', extra: List.filled(15, 0));
      final info = DiscoveryInfo.tryParse(b)!;
      expect(info.name, 'SIM00B00-106119');
      expect(info.identity.generation, PlatformGeneration.v119);
      expect(info.modelText, 'X');
      expect(DiscoveryInfo.tryParse(Uint8List(20)), isNull);
      expect(DiscoveryInfo.tryParse(Uint8List(79)), isNull);
    });

    test('IPv4 validation for manual hosts', () {
      expect(DeviceDiscovery.isValidIpv4('192.168.1.20'), isTrue);
      for (final bad in [
        '',
        '1.2.3',
        '1.2.3.256',
        'a.b.c.d',
        '1.2.3.4.5',
        '1..2.3',
        '01234.1.1.1',
      ]) {
        expect(DeviceDiscovery.isValidIpv4(bad), isFalse, reason: bad);
      }
    });
  });
}
