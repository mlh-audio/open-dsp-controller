import 'dart:math' as math;
import 'dart:typed_data';

import '../model/filter_band.dart';
import '../model/filter_response.dart';
import 'fir_filter.dart';

/// Phase of a FIR made from EQ bands.
enum FirPhase {
  /// The level curve only, no phase shift; the filter's centre is a fixed
  /// latency of [EqToFir.linearLatencyMs].
  linear,

  /// Level and phase like the EQ bands themselves, no added latency.
  asEq,
}

/// A FIR computed from EQ bands, with how well it follows them.
class EqFirDesign {
  const EqFirDesign._({
    required this.taps,
    required this.phase,
    required this.target,
    required this.response,
    required this.worstDb,
    required this.worstHz,
  });

  final Float64List taps;
  final FirPhase phase;

  /// The level curve of the bands, and what the FIR makes of it.
  final FrequencyResponse target;
  final FrequencyResponse response;

  /// Largest deviation between 20 Hz and 20 kHz (always positive) and
  /// where it is. Below [EqToFir.floorDb] both curves count as silent.
  final double worstDb;
  final double worstHz;

  double get latencyMs => phase == FirPhase.linear ? EqToFir.linearLatencyMs : 0;

  /// The bands are followed closely enough to leave them to the FIR.
  bool get accurate => worstDb <= EqToFir.goodDb;
}

/// Turns EQ bands into a FIR of [FirFilter.tapCount] taps ("EQ as FIR").
/// Own design on the app's computed band model ([FilterDesign]); 512 taps
/// at 48 kHz resolve about 100 Hz, so low and narrow bands cannot be
/// followed. The caller shows [EqFirDesign.worstDb] before sending.
abstract final class EqToFir {
  /// Deviation up to which a FIR counts as following the bands.
  static const double goodDb = 1;

  /// Level below which a deviation does not count.
  static const double floorDb = -40;

  static const int _centre = FirFilter.tapCount ~/ 2;

  /// Centre of a linear-phase design: 256 samples.
  static const double linearLatencyMs = _centre / assumedSampleRate * 1000;

  /// Designs the FIR for [bands] (slot → band; disabled ones are skipped).
  /// Of several window shapes the one with the smallest deviation is taken.
  static EqFirDesign design(Map<int, FilterBand> bands, FirPhase phase) {
    final sections = [for (final e in bands.entries) ...FilterDesign.biquads(e.value, e.key)];
    final target = FrequencyResponse.of(sections);
    final Float64List Function(double shape) make;
    if (phase == FirPhase.linear) {
      final h = _zeroPhase(sections);
      make = (shape) => Float64List.fromList([
        for (var i = 0; i < FirFilter.tapCount; i++)
          h[(i - _centre).abs()] * _kaiser((i - _centre) / _centre, shape),
      ]);
    } else {
      final h = _impulse(sections);
      make = (shape) => Float64List.fromList([
        for (var i = 0; i < FirFilter.tapCount; i++) h[i] * _kaiser(i / FirFilter.tapCount, shape),
      ]);
    }
    EqFirDesign? best;
    for (final shape in const [0.0, 1.0, 2.0, 3.0, 4.0, 6.0]) {
      final taps = make(shape);
      final r = FrequencyResponse.fir(taps);
      var worst = 0.0, at = target.freqs.first;
      for (var i = 0; i < target.freqs.length; i++) {
        final a = math.max(target.magnitudeDb[i], floorDb);
        final b = math.max(r.magnitudeDb[i], floorDb);
        if ((a - b).abs() > worst) {
          worst = (a - b).abs();
          at = target.freqs[i];
        }
      }
      if (best == null || worst < best.worstDb) {
        best = EqFirDesign._(
          taps: taps,
          phase: phase,
          target: target,
          response: r,
          worstDb: worst,
          worstHz: at,
        );
      }
    }
    return best!;
  }

  /// One side (lag 0 … [_centre]) of the symmetric impulse response with
  /// the level of [sections] and no phase: the inverse Fourier sum of the
  /// magnitude on [_grid] points.
  static Float64List _zeroPhase(List<Biquad> sections) {
    const half = _grid ~/ 2;
    final mag = Float64List(half + 1);
    for (var k = 0; k <= half; k++) {
      final w = 2 * math.pi * k / _grid;
      var m = 1.0;
      for (final s in sections) {
        final (re, im) = s.at(w);
        m *= math.sqrt(re * re + im * im);
      }
      mag[k] = m;
    }
    final cos = Float64List.fromList([
      for (var i = 0; i < _grid; i++) math.cos(2 * math.pi * i / _grid),
    ]);
    final h = Float64List(_centre + 1);
    for (var n = 0; n <= _centre; n++) {
      var sum = mag[0] + (n.isEven ? mag[half] : -mag[half]);
      for (var k = 1, at = n; k < half; k++, at = (at + n) & (_grid - 1)) {
        sum += 2 * mag[k] * cos[at];
      }
      h[n] = sum / _grid;
    }
    return h;
  }

  static const int _grid = 8192;

  /// The first taps of the bands' own impulse response.
  static Float64List _impulse(List<Biquad> sections) {
    final x = Float64List(FirFilter.tapCount)..[0] = 1;
    for (final s in sections) {
      var z1 = 0.0, z2 = 0.0;
      for (var i = 0; i < x.length; i++) {
        final v = x[i];
        final y = s.b0 * v + z1;
        z1 = s.b1 * v - s.a1 * y + z2;
        z2 = s.b2 * v - s.a2 * y;
        x[i] = y;
      }
    }
    return x;
  }

  /// Kaiser window at [x] (−1 … 1); [shape] 0 is a rectangle.
  static double _kaiser(double x, double shape) =>
      _bessel0(shape * math.sqrt(math.max(0, 1 - x * x))) / _bessel0(shape);

  static double _bessel0(double x) {
    var sum = 1.0, term = 1.0;
    for (var k = 1; k < 30; k++) {
      term *= (x / (2 * k)) * (x / (2 * k));
      sum += term;
    }
    return sum;
  }
}
