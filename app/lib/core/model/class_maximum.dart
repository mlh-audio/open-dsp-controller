import 'dart:typed_data';

import '../platform/platform_adapter.dart';
import '../problem/problem.dart';
import 'validation.dart';

/// The highest limiter voltages of one output as the amp itself stores
/// them next to the thresholds (`RMS_Limiter_max` at +68 and the peak
/// maximum at +81 of the channel block).
///
/// The firmware writes these from the gain class in the device name
/// (emulator runs of the real firmware: class 42 gives 127.4 Vrms /
/// 179.9 Vp, class 39 gives 92.3 Vrms / 130.3 Vp; not seen on hardware).
/// The class is the only calibration the amp has: a name with a lower
/// class than the hardware makes every limiter act later than set (see
/// [estimateReal]).
class ClassMaximum {
  const ClassMaximum({required this.rmsVolts, required this.peakVolts});

  /// Plausible range of a stored maximum. Erased memory (NaN) or values
  /// outside are treated as unknown.
  static const double minPlausible = 10;
  static const double maxPlausible = 400;

  /// More than this relative difference between the rated output voltage
  /// the user enters and [rmsVolts] counts as a class mismatch.
  static const double mismatchTolerance = 0.05;

  final double rmsVolts;
  final double peakVolts;

  /// The stored maxima of output [channel] in a state [image] (v118 layout;
  /// the newer platform keeps the same first 2232 bytes), or null when
  /// either value is not plausible.
  static ClassMaximum? fromImage(Uint8List image, int channel) {
    if (image.length < 2232) return null;
    final s = LimiterState.read(image, channel);
    bool ok(double v) => v.isFinite && v >= minPlausible && v <= maxPlausible;
    if (!ok(s.rmsMax) || !ok(s.peakMax)) return null;
    return ClassMaximum(rmsVolts: s.rmsMax, peakVolts: s.peakMax);
  }

  /// True when [ratedVrms] (the amp's rated output voltage from its data
  /// sheet, entered by the user) does not fit the class the amp works
  /// with.
  bool mismatches(double ratedVrms) => (ratedVrms / rmsVolts - 1).abs() > mismatchTolerance;

  /// Rough real output voltage for a threshold [setVolts] on an amp whose
  /// rated output voltage is [ratedVrms]: the firmware scales thresholds to
  /// the class it believes in, so the real limit moves with the ratio.
  /// An estimate (the emulator found about 106 V for 80 V on a class-42
  /// amp named 39, this ratio gives about 110 V): to be measured.
  double estimateReal(double setVolts, double ratedVrms) => setVolts * ratedVrms / rmsVolts;

  /// Throws [ValidationException] (`LIM_ABOVE_CLASS_MAX`) when a threshold
  /// of [target] is above the maximum.
  void check(LimiterTarget target) {
    void over(String name, double v, double max) {
      if (v <= max) return;
      throw ValidationException(
        '$name $v V above the class maximum $max V',
        code: ProblemCode.limAboveClassMax,
        facts: {
          ProblemFact.parameter: name,
          ProblemFact.requested: v,
          ProblemFact.max: max,
          ProblemFact.unit: 'V',
        },
      );
    }

    final rms = target.rmsThresholdVrms;
    if (rms != null) over('rms threshold', rms, rmsVolts);
    final peak = target.peakThresholdVp;
    if (peak != null) over('peak threshold', peak, peakVolts);
  }

  @override
  bool operator ==(Object other) =>
      other is ClassMaximum && other.rmsVolts == rmsVolts && other.peakVolts == peakVolts;

  @override
  int get hashCode => Object.hash(rmsVolts, peakVolts);
}
