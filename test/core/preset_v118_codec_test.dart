import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import '../support/preset_fixture.dart';

/// Random 2232-byte image whose float fields hold no NaN (see the codec's
/// roundtrip note).
Uint8List randomImage(int seed) {
  final rng = Random(seed);
  final b = Uint8List.fromList(List.generate(PresetV118Codec.length, (_) => rng.nextInt(256)));
  // Re-encoding may change NaN payloads; zero the bytes that changed until
  // the image is stable (only bytes of NaN floats can differ).
  for (var changed = true; changed;) {
    changed = false;
    final again = PresetV118Codec.encode(PresetV118Codec.decode(b));
    for (var i = 0; i < b.length; i++) {
      if (again[i] != b[i]) {
        b[i] = 0;
        changed = true;
      }
    }
  }
  return b;
}

void main() {
  group('layout', () {
    test('constants match the documented layout', () {
      expect(PresetV118Codec.length, 2232);
      expect(PresetV118Codec.channelBase, 36);
      expect(PresetV118Codec.channelStride, 515);
      expect(PresetV118Codec.tailOffset, 2096);
      expect(SdImageV118.inputFiltersOffset, ChannelLayout.inputEq);
      expect(SdImageV118.outputFiltersOffset, ChannelLayout.outputEq);
    });

    test('fieldAt names documented offsets', () {
      expect(PresetV118Codec.fieldAt(0), 'deviceName');
      expect(PresetV118Codec.fieldAt(34), 'bridge');
      expect(PresetV118Codec.fieldAt(36 + 44), 'channel[0].volumeOut');
      expect(PresetV118Codec.fieldAt(36 + 515 + 85 + 14 * 9), 'channel[1].inputEq.slot[9]');
      expect(PresetV118Codec.fieldAt(36 + 2 * 515 + 225), 'channel[2].inputEq.bypass');
      expect(PresetV118Codec.fieldAt(36 + 3 * 515 + 374), 'channel[3].load');
      expect(PresetV118Codec.fieldAt(36 + 3 * 515 + 514), 'channel[3].dynamicEq');
      expect(PresetV118Codec.fieldAt(2160), 'sceneName');
      expect(PresetV118Codec.fieldAt(2231), 'gains');
    });
  });

  group('roundtrip', () {
    test('encode -> decode -> encode is byte-identical for the test preset', () {
      final bytes = PresetV118Codec.encode(buildTestPreset());
      expect(bytes, hasLength(2232));
      expect(PresetV118Codec.encode(PresetV118Codec.decode(bytes)), bytes);
    });

    test('decode -> encode is byte-identical for random images', () {
      for (var seed = 1; seed <= 200; seed++) {
        final b = randomImage(seed);
        expect(PresetV118Codec.encode(PresetV118Codec.decode(b)), b, reason: 'seed $seed');
      }
    });

    test('every byte is covered: flipping any byte changes the decoded model', () {
      final base = PresetV118Codec.encode(buildTestPreset());
      for (var i = 0; i < base.length; i++) {
        final b = Uint8List.fromList(base)..[i] ^= 0x01;
        expect(PresetV118Codec.encode(PresetV118Codec.decode(b))[i], b[i], reason: 'offset $i');
      }
    });

    test('rejects wrong length', () {
      expect(() => PresetV118Codec.decode(Uint8List(2231)), throwsFormatException);
      expect(() => PresetV118Codec.decode(Uint8List(2233)), throwsFormatException);
    });

    // Optional: a real or generated .sd file outside the repository. Files
    // with device data must not be committed (see .gitignore).
    final external = Platform.environment['OPEN_DSP_SD_FIXTURE'];
    test('external .sd file roundtrips byte-identically', () {
      final b = File(external!).readAsBytesSync();
      expect(PresetV118Codec.encode(PresetV118Codec.decode(b)), b);
    }, skip: external == null ? 'set OPEN_DSP_SD_FIXTURE to run' : false);
  });

  group('fields', () {
    test('decodes values at their documented offsets', () {
      final p = buildTestPreset();
      final b = PresetV118Codec.encode(p);
      final d = ByteData.sublistView(b);
      const c1 = 36 + 515;
      expect(d.getFloat32(c1 + 44, Endian.little), -3.5);
      expect(d.getInt16(c1 + 59, Endian.little), 10);
      expect(b[c1 + 61], 16);
      expect(d.getFloat32(c1 + 62, Endian.little), 40);
      expect(d.getInt16(c1 + 74, Endian.little), 100);
      expect(d.getFloat32(c1 + 76, Endian.little), 56);
      expect(d.getFloat32(c1 + 374, Endian.little), 8);
      expect(d.getFloat32(36 + 3 * 515 + 54, Endian.little), 0.75);
      expect(b[36 + 3 * 515 + 58], 1);
      expect(String.fromCharCodes(b.sublist(2160, 2170)), 'Test scene');
      expect(d.getInt8(2203), -40);
      // Same bands as the read-back view used by the engine.
      final img = SdImageV118(b);
      expect(img.band(0, ChannelIo.input, 0), p.channels[0].inputEq.slots[0].band);
      expect(img.band(1, ChannelIo.input, lowPassSlot).freqHz, 125);
    });

    test('disabled filter is stored as -type - 1', () {
      final p = buildTestPreset();
      p.channels[2].outputEq.slots[highPassSlot].band = const FilterBand(
        type: 6,
        enabled: false,
        gainDb: 0,
        freqHz: 80,
        q: 0.707,
      );
      final b = PresetV118Codec.encode(p);
      const o = 36 + 2 * 515 + 226;
      expect(ByteData.sublistView(b).getInt8(o), -7);
      final back = PresetV118Codec.decode(b).channels[2].outputEq.slots[0].band;
      expect(back.type, 6);
      expect(back.enabled, isFalse);
      // Type 0 disabled is -1, the lowest disabled value.
      expect(ByteData.sublistView(b).getInt8(36 + 2 * 515 + 85), -1);
    });

    test('text fields', () {
      final p = buildTestPreset();
      expect(p.deviceNameText, 'SIM00B00-005000');
      expect(p.platformId, PlatformId.v118);
      p.channels[0].speakerNameText = 'Left';
      expect(p.channels[0].speakerName.sublist(4), everyElement(0));
      expect(() => p.channels[0].speakerNameText = 'x' * 17, throwsArgumentError);
    });

    test('values that do not fit their storage type are refused, not truncated', () {
      final p = buildTestPreset();
      p.channels[0].rmsLimiter.attackMs = 40000;
      expect(() => PresetV118Codec.encode(p), throwsArgumentError);
      final q = buildTestPreset();
      q.priorities[0].threshold = 200;
      expect(() => PresetV118Codec.encode(q), throwsArgumentError);
    });
  });

  group('validation', () {
    const v = PresetValidator();

    test('test preset is valid', () {
      expect(v.issues(buildTestPreset()), isEmpty);
    });

    test('NaN in a disabled filter is rejected', () {
      final p = buildTestPreset();
      p.channels[1].outputEq.slots[3].band = const FilterBand(
        type: 0,
        enabled: false,
        gainDb: double.nan,
        freqHz: 1000,
        q: 1,
      );
      expect(v.issues(p), [contains('channel[1].outputEq.slot[3]')]);
      expect(() => v.validate(p), throwsA(isA<ValidationException>()));
    });

    test('collects every problem with its field path', () {
      final p = buildTestPreset();
      p.channels[0].inputEq.slots[2].band = const FilterBand(
        type: 0,
        enabled: true,
        gainDb: 0,
        freqHz: 30000,
        q: 1,
      );
      p.channels[0].inputEq.slots[4].band = const FilterBand(
        type: 0,
        enabled: true,
        gainDb: 0,
        freqHz: 100,
        q: 0,
      );
      p.channels[3].volumeOutDb = double.infinity;
      p.channels[2].loadOhms = 0;
      p.channels[1].dynamicEq.bandPoints[5] = double.nan;
      p.gains[2] = double.nan;
      final found = v.issues(p);
      expect(found, hasLength(6));
      expect(found.join('\n'), contains('channel[0].inputEq.slot[2]'));
      expect(found.join('\n'), contains('channel[0].inputEq.slot[4]'));
      expect(found.join('\n'), contains('channel[3].volumeOutDb'));
      expect(found.join('\n'), contains('channel[2].loadOhms'));
      expect(found.join('\n'), contains('channel[1].dynamicEq.bandPoints[5]'));
      expect(found.join('\n'), contains('gains[2]'));
    });

    test('limiter threshold above the gain class maximum is rejected', () {
      final p = buildTestPreset();
      expect(const PresetValidator(classMaxVolts: 50).issues(p), [
        contains('channel[0].peakLimiter'),
        contains('channel[1].peakLimiter'),
        contains('channel[2].peakLimiter'),
        contains('channel[3].peakLimiter'),
      ]);
    });
  });
}
