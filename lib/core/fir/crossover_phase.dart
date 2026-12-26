import 'dart:math' as math;
import 'dart:typed_data';

import '../model/filter_band.dart';
import '../model/filter_response.dart';
import 'eq_to_fir.dart' show kaiser;
import 'fir_filter.dart';

/// Where the main tap of a phase correction sits: the taps before it take
/// the phase back, so more of them reach lower, and all of them are latency.
enum PhaseLatency {
  /// 5.33 ms; good from about 150 Hz (24 dB/oct).
  short(256),

  /// 9.33 ms; good from about 80 Hz (24 dB/oct).
  long(448);

  const PhaseLatency(this.tap);

  final int tap;
  double get ms => tap / assumedSampleRate * 1000;
}

/// The phase correction of one way, with how well it works.
class PhaseCorrection {
  const PhaseCorrection._({
    required this.taps,
    required this.latency,
    required this.before,
    required this.after,
    required this.worstDeg,
    required this.worstHz,
    required this.worstDb,
  });

  final Float64List taps;
  final PhaseLatency latency;

  /// The crossover alone, and with the FIR. [latency] is left out of the
  /// phase of [after].
  final FrequencyResponse before;
  final FrequencyResponse after;

  /// Largest phase left over and where it is, and the largest change of
  /// level, both between 20 Hz and 20 kHz where the way plays
  /// ([CrossoverPhase.floorDb]).
  final double worstDeg;
  final double worstHz;
  final double worstDb;

  double get latencyMs => latency.ms;

  bool get accurate => worstDeg <= CrossoverPhase.goodDeg && worstDb <= CrossoverPhase.goodDb;
}

/// A FIR that takes the phase shift of a way's high-pass and low-pass back
/// and leaves their level alone: the crossover keeps its slopes and becomes
/// linear phase. The filters themselves stay in the EQ, so the way keeps its
/// protection. Own design on the app's computed band model ([FilterDesign]).
///
/// The FIR depends on the phase alone, never on how loud the way is at a
/// frequency. The two ways of an even Linkwitz-Riley crossover shift alike,
/// so both get the same FIR and stay matched even where 512 taps are too
/// short to straighten the phase.
abstract final class CrossoverPhase {
  /// Up to here a correction counts as working.
  static const double goodDeg = 10;
  static const double goodDb = 1;

  /// Level below which a way does not count as playing.
  static const double floorDb = -20;

  static const int _grid = 16384;

  static final Float64List _cos = Float64List.fromList([
    for (var i = 0; i < _grid; i++) math.cos(2 * math.pi * i / _grid),
  ]);

  /// Designs the FIR for [passes] (slot → band, [highPassSlot] and
  /// [lowPassSlot]; disabled ones are skipped).
  static PhaseCorrection design(Map<int, FilterBand> passes, PhaseLatency latency) {
    assert(passes.keys.every((s) => s == highPassSlot || s == lowPassSlot));
    final sections = [for (final e in passes.entries) ...FilterDesign.biquads(e.value, e.key)];
    final h = _reversedPhase(sections, latency.tap);
    // A high-pass of odd order turns by an odd number of quarter circles
    // down to 0 Hz; that step rings and needs a window. All others are best
    // cut off plainly.
    final hp = passes[highPassSlot];
    final odd = hp != null && hp.enabled && (PassType.fromCode(hp.type)?.order.isOdd ?? false);
    final taps = odd ? _windowed(h, latency.tap) : h;

    final before = FrequencyResponse.of(sections);
    final after = FrequencyResponse.of(sections, firTaps: taps, delayMs: -latency.ms);
    var deg = 0.0, hz = before.freqs.first, db = 0.0;
    for (var i = 0; i < before.freqs.length; i++) {
      if (before.magnitudeDb[i] < floorDb) continue;
      if (after.phaseDeg[i].abs() > deg) {
        deg = after.phaseDeg[i].abs();
        hz = before.freqs[i];
      }
      db = math.max(db, (after.magnitudeDb[i] - before.magnitudeDb[i]).abs());
    }
    return PhaseCorrection._(
      taps: taps,
      latency: latency,
      before: before,
      after: after,
      worstDeg: deg,
      worstHz: hz,
      worstDb: db,
    );
  }

  /// Impulse response with level 1 and the negative phase of [sections],
  /// its time zero at tap [centre] (inverse Fourier sum on [_grid] points).
  static Float64List _reversedPhase(List<Biquad> sections, int centre) {
    const half = _grid ~/ 2;
    final re = Float64List(half + 1), im = Float64List(half + 1);
    for (var k = 0; k <= half; k++) {
      final w = 2 * math.pi * k / _grid;
      var a = 1.0, b = 0.0;
      for (final s in sections) {
        final (x, y) = s.at(w);
        final m = math.sqrt(x * x + y * y);
        if (m < 1e-150) {
          a = b = 0;
          break;
        }
        // Normalised per section: steep slopes would underflow.
        final t = (a * x + b * y) / m;
        b = (b * x - a * y) / m;
        a = t;
      }
      re[k] = a;
      im[k] = b;
    }
    // A zero of the filter has no phase: take the neighbour's.
    if (re[0] == 0 && im[0] == 0) re[0] = re[1];
    if (re[half] == 0 && im[half] == 0) re[half] = re[half - 1];
    final out = Float64List(FirFilter.tapCount);
    for (var i = 0; i < out.length; i++) {
      final n = i - centre;
      final step = n & (_grid - 1);
      var sum = re[0] + (n.isEven ? re[half] : -re[half]);
      for (var k = 1, at = step; k < half; k++, at = (at + step) & (_grid - 1)) {
        // sin(x) = cos(x − 90°)
        sum += 2 * (re[k] * _cos[at] - im[k] * _cos[(at - _grid ~/ 4) & (_grid - 1)]);
      }
      out[i] = sum / _grid;
    }
    return out;
  }

  /// Raised-cosine-like window with its top at [centre]: each side falls to
  /// its own end.
  static Float64List _windowed(Float64List h, int centre) => Float64List.fromList([
    for (var i = 0; i < h.length; i++)
      h[i] *
          kaiser(i < centre ? (i - centre) / (centre + 1) : (i - centre) / (h.length - centre), 2),
  ]);

  /// Electrical sum of two ways at [hz]: its level, and how much of it the
  /// phase between them costs (0 dB: in phase).
  static ({double levelDb, double lossDb}) sumAt(double hz, SumPart a, SumPart b) {
    (double, double) at(SumPart p) => (
      math.pow(10, (p.response.magnitudeAt(hz) + p.levelDb) / 20).toDouble(),
      p.response.phaseAt(hz) * math.pi / 180 - 2 * math.pi * hz * p.extraDelayMs / 1000,
    );
    final (ma, pa) = at(a);
    final (mb, pb) = at(b);
    final sum = math.sqrt(math.max(0, ma * ma + mb * mb + 2 * ma * mb * math.cos(pa - pb)));
    double db(double v) => 20 * math.log(math.max(v, 1e-6)) / math.ln10;
    return (levelDb: db(sum), lossDb: db(sum / (ma + mb)));
  }
}
