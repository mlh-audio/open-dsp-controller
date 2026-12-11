// Class check (tools package): limiter maxima as the amp stores them, the
// rated-voltage comparison and the refusal of thresholds above the maximum.
// Proves the app's logic against its own model, not the device.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

Uint8List imageWith({required double rmsMax, required double peakMax}) {
  final img = Uint8List(SdImageV118.length);
  for (var ch = 0; ch < 4; ch++) {
    final c = SdImageV118.channelBase + ch * SdImageV118.channelStride;
    ByteData.sublistView(img)
      ..setFloat32(c + 68, rmsMax, Endian.little)
      ..setFloat32(c + 81, peakMax, Endian.little);
  }
  return img;
}

void main() {
  test('reads the stored maxima; erased or implausible values are unknown', () {
    final m = ClassMaximum.fromImage(imageWith(rmsMax: 92.3, peakMax: 130.3), 2)!;
    expect(m.rmsVolts, closeTo(92.3, 1e-4));
    expect(m.peakVolts, closeTo(130.3, 1e-4));
    expect(ClassMaximum.fromImage(imageWith(rmsMax: double.nan, peakMax: 130), 0), isNull);
    expect(ClassMaximum.fromImage(imageWith(rmsMax: 0, peakMax: 130), 0), isNull);
    expect(ClassMaximum.fromImage(imageWith(rmsMax: 90, peakMax: 5000), 0), isNull);
    // Erased memory (0xFF bytes) is NaN.
    final erased = Uint8List(SdImageV118.length)..fillRange(0, SdImageV118.length, 0xFF);
    expect(ClassMaximum.fromImage(erased, 0), isNull);
  });

  test('rated voltage: mismatch beyond 5 %, real voltage estimate by the ratio', () {
    const m = ClassMaximum(rmsVolts: 90, peakVolts: 130);
    expect(m.mismatches(92), isFalse);
    expect(m.mismatches(126.5), isTrue);
    expect(m.mismatches(80), isTrue);
    expect(m.estimateReal(80, 126.5), closeTo(112.44, 0.01));
  });

  test('thresholds above the maximum are refused with LIM_ABOVE_CLASS_MAX', () {
    const m = ClassMaximum(rmsVolts: 90, peakVolts: 130);
    m.check(const LimiterTarget(rmsThresholdVrms: 90, peakThresholdVp: 130));
    expect(
      () => m.check(const LimiterTarget(rmsThresholdVrms: 90.5)),
      throwsA(
        isA<ValidationException>().having(
          (e) => e.problem.code,
          'code',
          ProblemCode.limAboveClassMax,
        ),
      ),
    );
    expect(
      () => m.check(const LimiterTarget(peakThresholdVp: 131)),
      throwsA(isA<ValidationException>()),
    );
  });
}
