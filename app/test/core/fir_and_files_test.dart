// FIR model, coefficient file parser, preset file container and scene
// directory: pure codec tests, no device involved.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import '../support/preset_fixture.dart';

List<double> decayingTaps(int seed) {
  final r = Random(seed);
  return [for (var i = 0; i < 512; i++) (r.nextDouble() - 0.5) * exp(-i / 60)];
}

void main() {
  group('FirFilter', () {
    test('2080-byte block: 32-byte name first, then 512 little-endian floats', () {
      final taps = decayingTaps(1);
      final f = FirFilter(name: 'Sub 80', taps: taps);
      final b = f.encode();
      expect(b.length, 2080);
      expect(latin1.decode(b.sublist(0, 6)), 'Sub 80');
      expect(b.sublist(6, 32).every((x) => x == 0), isTrue);
      expect(
        ByteData.sublistView(b).getFloat32(32 + 4 * 7, Endian.little),
        Float32List.fromList(taps)[7],
      );
      final back = FirFilter.decode(b);
      expect(back.name, 'Sub 80');
      expect(back.compareTo(f).matches, isTrue);
      expect(back.compareTo(f).maxError, 0);
    });

    test('unit impulse is the factory state', () {
      final u = FirFilter.unitImpulse();
      expect((u.name, u.isUnitImpulse), ('---', true));
      expect(FirFilter(name: 'x', taps: decayingTaps(2)).isUnitImpulse, isFalse);
    });

    test('2048-byte block (older files) decodes with an empty name', () {
      final b = FirFilter(name: 'n', taps: decayingTaps(3)).encode().sublist(32);
      final f = FirFilter.decode(Uint8List.fromList(b));
      expect(f.name, '');
      expect(() => FirFilter.decode(Uint8List(100)), throwsFormatException);
    });

    test('refuses taps the firmware would wrap or hang on', () {
      List<double> withTap(double v) => [v, ...List.filled(511, 0.0)];
      for (final bad in [double.nan, double.infinity, 128.0, 200.0, -128.5]) {
        expect(
          () => FirFilter(name: 'x', taps: withTap(bad)).encode(),
          throwsA(isA<ValidationException>()),
          reason: '$bad',
        );
      }
      // Rounds to 128.0 in float32, so it is refused too.
      expect(
        () => FirFilter(name: 'x', taps: withTap(127.999999999)).encode(),
        throwsA(isA<ValidationException>()),
      );
      expect(FirFilter(name: 'x', taps: withTap(-128)).encode().length, 2080);
      expect(() => FirFilter(name: 'x', taps: [1.0]), throwsA(isA<ValidationException>()));
      expect(
        () => FirFilter(name: 'Ü', taps: withTap(1)).encode(),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => FirFilter(name: 'x' * 33, taps: withTap(1)).encode(),
        throwsA(isA<ValidationException>()),
      );
    });

    test('comparison uses the tolerance per tap and the exact name', () {
      final a = FirFilter(name: 'a', taps: decayingTaps(4));
      final near = FirFilter(name: 'a', taps: [for (final t in a.taps) t + 3e-8]);
      expect(a.compareTo(near).matches, isTrue);
      final far = [...a.taps];
      far[100] += 1e-4;
      final c = a.compareTo(FirFilter(name: 'a', taps: far));
      expect(c.matches, isFalse);
      expect(c.differingTaps, [100]);
      expect(a.compareTo(FirFilter(name: 'b', taps: a.taps)).nameMatches, isFalse);
    });
  });

  group('FirCoefficientParser', () {
    test('one value per line, comments and blank lines ignored, zero padded', () {
      final r = FirCoefficientParser.parse('# exported\n\n0.5\n-0.25\n1e-3\n');
      expect(r.valuesInFile, 3);
      expect(r.padded, isTrue);
      expect(r.taps.length, 512);
      expect(r.taps.sublist(0, 4), [0.5, -0.25, 0.001, 0]);
      expect(r.toFilter('file').name, 'file');
    });

    test('commas, semicolons, tabs, CRLF and a BOM', () {
      final r = FirCoefficientParser.parse('﻿0.1, 0.2;0.3\t0.4\r\n0.5\r\n');
      expect(r.taps.sublist(0, 5), [0.1, 0.2, 0.3, 0.4, 0.5]);
    });

    test('exactly 512 values are not padded, 513 are refused', () {
      final ok = FirCoefficientParser.parse(List.filled(512, '0.001').join('\n'));
      expect(ok.padded, isFalse);
      expect(
        () => FirCoefficientParser.parse(List.filled(513, '0').join(',')),
        throwsA(isA<ValidationException>()),
      );
    });

    test('bad values refuse the whole file with the line number', () {
      for (final text in ['0.1\nabc', '0.1\nNaN', '1\ninfinity', '0\n128', '0\n-1e9']) {
        expect(
          () => FirCoefficientParser.parse(text),
          throwsA(isA<ValidationException>()),
          reason: text,
        );
      }
      expect(
        () => FirCoefficientParser.parse('0.1\nabc'),
        throwsA(predicate((e) => '$e'.contains('line 2'))),
      );
      expect(() => FirCoefficientParser.parse('# nothing\n'), throwsA(isA<ValidationException>()));
    });
  });

  group('PresetFile', () {
    final state = PresetV118Codec.encode(buildTestPreset());
    final firs = [for (var ch = 0; ch < 4; ch++) FirFilter(name: 'F$ch', taps: decayingTaps(ch))];

    test('state only: 2232 bytes in, same bytes out', () {
      final f = PresetFile.parse(state);
      expect((f.form, f.hasFir, f.isV119State), (PresetFileForm.stateOnly, false, false));
      expect(f.encode(), state);
      expect(f.deviceName, startsWith('SIM00B00-005'));
    });

    test('vendor form: state + 4 x 2080 + "FIR==2080" trailer', () {
      final bytes = PresetFile(state: state, firs: firs).encode();
      expect(bytes.length, 2232 + 4 * 2080 + 16);
      expect(ascii.decode(bytes.sublist(bytes.length - 16, bytes.length - 7)), 'FIR==2080');
      expect(bytes.sublist(bytes.length - 7).every((b) => b == 0), isTrue);
      final back = PresetFile.parse(bytes);
      expect(back.form, PresetFileForm.stateWithFir);
      expect(back.state, state);
      for (var ch = 0; ch < 4; ch++) {
        expect(back.firs![ch].compareTo(firs[ch]).matches, isTrue);
      }
      expect(back.encode(), bytes);
      expect(back.encode(includeFir: false), state);
    });

    test('newer platform state: 2687 + FIR = 11023 bytes', () {
      final v119 = Uint8List(2687)..setRange(0, 2232, state);
      final bytes = PresetFile(state: v119, firs: firs).encode();
      expect(bytes.length, 11023);
      final back = PresetFile.parse(bytes);
      expect((back.isV119State, back.hasFir), (true, true));
      expect(PresetFile.parse(v119).form, PresetFileForm.stateOnly);
    });

    test('older unnamed form (4 x 2048, no trailer)', () {
      final b = BytesBuilder()..add(state);
      for (final f in firs) {
        b.add(f.encode().sublist(32));
      }
      final back = PresetFile.parse(b.takeBytes());
      expect(back.form, PresetFileForm.stateWithUnnamedFir);
      expect(back.firs!.map((f) => f.name), ['', '', '', '']);
      expect(back.firs![2].taps, firs[2].taps);
    });

    test('unknown sizes and trailers are refused', () {
      expect(() => PresetFile.parse(Uint8List(2000)), throwsFormatException);
      final good = PresetFile(state: state, firs: firs).encode();
      expect(() => PresetFile.parse(good.sublist(1)), throwsFormatException);
      final odd = Uint8List.fromList(good);
      odd.setRange(odd.length - 16, odd.length - 12, ascii.encode('FIR=='));
      odd.setRange(odd.length - 11, odd.length - 7, ascii.encode('1024'));
      expect(() => PresetFile.parse(odd), throwsFormatException);
      expect(() => PresetFile(state: state, firs: firs.sublist(1)), throwsFormatException);
    });
  });

  group('SceneDirectory', () {
    test('24 x 32-byte names, "Null" means empty (v118 emulator reply)', () {
      final names = List<String?>.filled(24, null)
        ..[0] = 'Alpha'
        ..[7] = 'Seven';
      final bytes = SceneDirectory.encode(names);
      expect(bytes.length, SceneDirectory.v118Length);
      expect(latin1.decode(bytes.sublist(32, 36)), 'Null');
      final d = SceneDirectory.parse(bytes);
      expect(d.slotCount, 24);
      expect(d.used.map((s) => (s.index, s.name)), [(0, 'Alpha'), (7, 'Seven')]);
      expect(d[1].isEmpty, isTrue);
    });

    test('erased (0xFF) and zero entries are empty; 1280 bytes give 40 slots', () {
      final b = Uint8List(1280)..fillRange(0, 32, 0xFF);
      final d = SceneDirectory.parse(b);
      expect((d.slotCount, d.used.length), (40, 0));
      expect(() => SceneDirectory.parse(Uint8List(33)), throwsFormatException);
    });
  });
}
