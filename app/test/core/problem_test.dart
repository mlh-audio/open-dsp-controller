// Error codes (F1a): every failure the engine detects carries a stable
// ProblemCode with typed facts. Proves the engine against our own model and
// fakes only.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

void main() {
  group('ProblemCode catalogue', () {
    test('ids are unique, upper snake case and round-trip', () {
      final ids = ProblemCode.values.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final c in ProblemCode.values) {
        expect(c.id, matches(RegExp(r'^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$')), reason: c.name);
        expect(ProblemCode.fromId(c.id), c);
      }
      expect(ProblemCode.fromId('NOPE'), isNull);
    });

    test('device states are never sent to error reporting', () {
      for (final c in [
        ProblemCode.devOffline,
        ProblemCode.devNoAnswer,
        ProblemCode.chShortOverload,
        ProblemCode.chFault,
        ProblemCode.chOpenLoad,
        ProblemCode.writeOutOfRange,
      ]) {
        expect(c.report, isFalse, reason: c.id);
      }
      expect(ProblemCode.appUnexpected.report, isTrue);
    });

    test('AppProblem: equality, copyWith, one log line', () {
      const a = AppProblem(
        ProblemCode.writeNoAck,
        facts: {ProblemFact.host: '192.0.2.1'},
        technical: 'no ACK',
      );
      final b = a.copyWith(facts: {ProblemFact.attempts: 8});
      expect(b.facts, {ProblemFact.host: '192.0.2.1', ProblemFact.attempts: 8});
      expect(b == a, isFalse);
      expect(a.copyWith(), a);
      expect(a.toString(), 'WRITE_NO_ACK host=192.0.2.1 — no ACK');
      expect(a.effectiveSeverity, ProblemSeverity.warning);
      expect(a.copyWith(severity: ProblemSeverity.error).effectiveSeverity, ProblemSeverity.error);
    });
  });

  group('validation carries codes and facts', () {
    test('out of range: WRITE_OUT_OF_RANGE with the range', () {
      const limits = ChannelLimits();
      try {
        limits.checkVolume(500);
        fail('no exception');
      } on ValidationException catch (e) {
        expect(e.code, ProblemCode.writeOutOfRange);
        expect(e.problem.facts[ProblemFact.requested], 500);
        expect(e.problem.facts[ProblemFact.min], limits.volumeDb.min);
        expect(e.problem.facts[ProblemFact.max], limits.volumeDb.max);
        expect(e.problem.technical, e.message);
      }
    });

    test('not finite: WRITE_INVALID', () {
      expect(
        () => const ChannelLimits().checkDelay(double.nan, input: true),
        throwsA(isA<ValidationException>().having((e) => e.code, 'code', ProblemCode.writeInvalid)),
      );
    });

    test('names: WRITE_NAME_INVALID with the maximum length', () {
      expect(
        () => ChannelLimits.checkText('name', 'Bühne', 16),
        throwsA(
          isA<ValidationException>()
              .having((e) => e.code, 'code', ProblemCode.writeNameInvalid)
              .having((e) => e.facts[ProblemFact.max], 'max', 16),
        ),
      );
      expect(
        () => ChannelLimits.checkText('name', 'x' * 17, 16),
        throwsA(
          isA<ValidationException>().having((e) => e.code, 'code', ProblemCode.writeNameInvalid),
        ),
      );
    });

    test('limiter above the class maximum: LIM_ABOVE_CLASS_MAX', () {
      expect(
        () => const ChannelLimits().checkPeakLimiter(thresholdVp: 120, classMaxVolts: 100),
        throwsA(
          isA<ValidationException>()
              .having((e) => e.code, 'code', ProblemCode.limAboveClassMax)
              .having((e) => e.facts[ProblemFact.max], 'max', 100),
        ),
      );
    });

    test('invalid preset: IMPORT_PRESET_INVALID lists field paths, not values', () {
      final preset = PresetV118Codec.decode(SimulatedAmp.initialImage());
      preset.gains[0] = double.nan;
      try {
        const PresetValidator().validate(preset);
        fail('no exception');
      } on ValidationException catch (e) {
        expect(e.code, ProblemCode.importPresetInvalid);
        expect(e.facts[ProblemFact.fields], ['gains[0]']);
      }
    });
  });

  group('device identity', () {
    test('a supported device has no support problem', () {
      expect(DeviceIdentity.parse('39404B06-005118').supportProblem, isNull);
      expect(DeviceIdentity.parse('39404B06-106119').supportProblem, isNull);
    });

    test('unknown platform: DEV_UNSUPPORTED_FIRMWARE with name and digits', () {
      final p = DeviceIdentity.parse('39404B06-999120').supportProblem!;
      expect(p.code, ProblemCode.devUnsupportedFirmware);
      expect(p.facts[ProblemFact.firmware], '120');
      expect(p.facts[ProblemFact.deviceName], '39404B06-999120');
      expect(p.facts[ProblemFact.issues], contains('unknownPlatform'));
    });

    test('another flow or a malformed name: DEV_UNSUPPORTED_LAYOUT', () {
      expect(
        DeviceIdentity.parse('39404C06-005118').supportProblem!.code,
        ProblemCode.devUnsupportedLayout,
      );
      expect(DeviceIdentity.parse('xyz').supportProblem!.code, ProblemCode.devUnsupportedLayout);
    });
  });

  group('UDP transport', () {
    test('address in use maps to NET_PORT_IN_USE on every desktop OS', () {
      for (final errno in [48, 98, 10048]) {
        final e = UdpDatagramTransport.bindException(
          SocketException('bind failed', osError: OSError('in use', errno)),
          45454,
        );
        expect(e.code, ProblemCode.netPortInUse, reason: '$errno');
        expect(e.problem.facts[ProblemFact.errno], errno);
      }
      final other = UdpDatagramTransport.bindException(
        const SocketException('bind failed', osError: OSError('denied', 13)),
        45454,
      );
      expect(other.code, ProblemCode.netBindFailed);
    });

    test('a second bind on the same port fails with NET_PORT_IN_USE', () async {
      // Port 0 picks a free port; the holder keeps it, so no other test
      // running in parallel can take it between probing and binding.
      final holder = await RawDatagramSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
        reuseAddress: false,
      );
      final port = holder.port;
      await expectLater(
        UdpDatagramTransport.bind(address: InternetAddress.loopbackIPv4, port: port),
        throwsA(isA<TransportException>().having((e) => e.code, 'code', ProblemCode.netPortInUse)),
      );
      holder.close();
    });
  });
}
