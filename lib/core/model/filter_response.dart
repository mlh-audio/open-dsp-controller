import 'dart:math' as math;
import 'dart:typed_data';

import 'filter_band.dart';

/// Sample rate the app assumes for every computed curve. The protocol does
/// not carry it; the reports name 48 kHz for the DSP (safeload once per
/// sample, 20.8 µs) [derived].
const double assumedSampleRate = 48000;

/// Family of a high-/low-pass slope.
enum PassFamily { butterworth, bessel, linkwitzRiley }

/// High-/low-pass types of slots 0 and 9, by type code (documented order,
/// project report section 6: 0 BW12, 1 BE12, 2 LR12, 3 BW18, 4 BW24, 5 BE24,
/// 6 LR24, 7 BW36, 8 BW48, 9 BE48, 10 LR48).
enum PassType {
  bw12(0, PassFamily.butterworth, 12),
  be12(1, PassFamily.bessel, 12),
  lr12(2, PassFamily.linkwitzRiley, 12),
  bw18(3, PassFamily.butterworth, 18),
  bw24(4, PassFamily.butterworth, 24),
  be24(5, PassFamily.bessel, 24),
  lr24(6, PassFamily.linkwitzRiley, 24),
  bw36(7, PassFamily.butterworth, 36),
  bw48(8, PassFamily.butterworth, 48),
  be48(9, PassFamily.bessel, 48),
  lr48(10, PassFamily.linkwitzRiley, 48);

  const PassType(this.code, this.family, this.dbPerOctave);

  final int code;
  final PassFamily family;
  final int dbPerOctave;

  int get order => dbPerOctave ~/ 6;

  static PassType? fromCode(int code) => values.where((t) => t.code == code).firstOrNull;

  /// Picker order: grouped by family, then slope (UI spec 5.3).
  static const List<PassType> byFamily = [
    bw12,
    bw18,
    bw24,
    bw36,
    bw48,
    be12,
    be24,
    be48,
    lr12,
    lr24,
    lr48,
  ];
}

/// Parametric types of slots 1–8, by type code (documented order: 0
/// peaking, 1 low shelf, 2 high shelf, 3 allpass 1st order, 4 allpass 2nd
/// order, 5 generic low, 6 generic high, 7 Butterworth low, 8 Butterworth
/// high, 9 Bessel low, 10 Bessel high).
enum PeqType {
  peaking(0),
  lowShelf(1),
  highShelf(2),
  allpass1(3),
  allpass2(4),
  genericLow(5),
  genericHigh(6),
  butterworthLow(7),
  butterworthHigh(8),
  besselLow(9),
  besselHigh(10);

  const PeqType(this.code);
  final int code;

  static PeqType? fromCode(int code) => values.where((t) => t.code == code).firstOrNull;

  /// Gain changes the response of this type (in the app's computed model).
  /// The emulated firmwares ignore the other fields as well (not checked on
  /// hardware).
  bool get usesGain => this == peaking || isShelf;

  bool get isShelf => this == lowShelf || this == highShelf;

  /// Q changes the response of this type (computed model, see [usesGain]).
  bool get usesQ =>
      this == peaking || isShelf || this == allpass2 || this == genericLow || this == genericHigh;
}

/// One second-order section, normalised (a0 = 1):
/// `H(z) = (b0 + b1 z⁻¹ + b2 z⁻²) / (1 + a1 z⁻¹ + a2 z⁻²)`.
class Biquad {
  const Biquad(this.b0, this.b1, this.b2, this.a1, this.a2);

  final double b0, b1, b2, a1, a2;

  /// Bilinear transform of an analog section
  /// `(B2 s² + B1 s + B0) / (A2 s² + A1 s + A0)` whose `s` is normalised to
  /// the prewarped corner: `s = (1/k)(1 − z⁻¹)/(1 + z⁻¹)`, `k = tan(π f / fs)`.
  factory Biquad.bilinear(double k, List<double> b, List<double> a) {
    final c = 1 / k;
    final c2 = c * c;
    final nb0 = b[2] * c2 + b[1] * c + b[0];
    final nb1 = 2 * (b[0] - b[2] * c2);
    final nb2 = b[2] * c2 - b[1] * c + b[0];
    final na0 = a[2] * c2 + a[1] * c + a[0];
    final na1 = 2 * (a[0] - a[2] * c2);
    final na2 = a[2] * c2 - a[1] * c + a[0];
    return Biquad(nb0 / na0, nb1 / na0, nb2 / na0, na1 / na0, na2 / na0);
  }

  /// Complex response at normalised angular frequency [w] (radians per
  /// sample) as (re, im).
  (double, double) at(double w) {
    final c1 = math.cos(w), s1 = math.sin(w);
    final c2 = math.cos(2 * w), s2 = math.sin(2 * w);
    final nr = b0 + b1 * c1 + b2 * c2;
    final ni = -(b1 * s1 + b2 * s2);
    final dr = 1 + a1 * c1 + a2 * c2;
    final di = -(a1 * s1 + a2 * s2);
    final d = dr * dr + di * di;
    return ((nr * dr + ni * di) / d, (ni * dr - nr * di) / d);
  }

  @override
  String toString() => 'Biquad($b0, $b1, $b2 | 1, $a1, $a2)';
}

/// The app's model of a band: the biquads it computes from type, frequency,
/// gain and Q. **Computed, not read from the device** (design addendum 10):
/// RBJ cookbook designs for the parametric types and analog prototypes
/// through the bilinear transform for the slopes, at [assumedSampleRate].
/// Compared with the filters both firmware emulators set (Dec 2026, every
/// type, several frequencies, gains and Q values): within 0.2 dB from
/// 40 Hz up. Three of them are not the obvious textbook choice: the Q of a
/// shelf ([shelfQ]), Bessel slopes above 12 dB ([pass]) and the
/// first-order allpass ([peq]). Not measured on hardware.
abstract final class FilterDesign {
  /// Biquads of [band] in [slot]; empty for a disabled band (pass-through)
  /// or values the model cannot draw (frequency outside 0 < f < fs/2,
  /// Q <= 0 where Q is used).
  static List<Biquad> biquads(FilterBand band, int slot, {double fs = assumedSampleRate}) {
    if (!band.enabled) return const [];
    final f = band.freqHz;
    if (!f.isFinite || f <= 0 || f >= fs / 2) return const [];
    if (slot == highPassSlot || slot == lowPassSlot) {
      final t = PassType.fromCode(band.type);
      if (t == null) return const [];
      return pass(t, f, highPass: slot == highPassSlot, fs: fs);
    }
    final t = PeqType.fromCode(band.type);
    if (t == null) return const [];
    if (t.usesQ && !(band.q > 0 && band.q.isFinite)) return const [];
    if (!band.gainDb.isFinite) return const [];
    return [peq(t, f, band.gainDb, band.q, fs: fs)];
  }

  /// Resonance (cookbook Q) of a shelf whose Q field holds [slope].
  ///
  /// The amp takes the Q field of a shelf as the cookbook's *shelf slope*:
  /// `1/Q² = (A + 1/A)(1/S − 1) + 2` with `A = 10^(gain/40)`. Up to
  /// [FilterLimits.maxShelfQ] the result stays below 1. Far above it the
  /// right side crosses zero, where the shelf rings without limit; beyond
  /// that the emulated firmwares go on with the absolute value.
  static double shelfQ(double gainDb, double slope) =>
      1 / math.sqrt(_shelfInverseQ2(gainDb, slope));

  static double _shelfInverseQ2(double gainDb, double slope) {
    final a = math.pow(10, gainDb / 40).toDouble();
    return ((a + 1 / a) * (1 / slope - 1) + 2).abs();
  }

  /// One parametric band (RBJ audio EQ cookbook). For shelves [q] is the
  /// value of the Q field, see [shelfQ]. The first-order allpass places its
  /// pole at `exp(−2π f / fs)` instead of using the bilinear transform, so
  /// its phase passes −90° slightly beside [f] in the treble.
  static Biquad peq(PeqType t, double f, double gainDb, double q, {double fs = assumedSampleRate}) {
    final w0 = 2 * math.pi * f / fs;
    final cw = math.cos(w0);
    final sw = math.sin(w0);
    final a = math.pow(10, gainDb / 40).toDouble();
    final alpha = t.isShelf ? sw / 2 * math.sqrt(_shelfInverseQ2(gainDb, q)) : sw / (2 * q);
    Biquad norm(double b0, double b1, double b2, double a0, double a1, double a2) =>
        Biquad(b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0);
    switch (t) {
      case PeqType.peaking:
        return norm(1 + alpha * a, -2 * cw, 1 - alpha * a, 1 + alpha / a, -2 * cw, 1 - alpha / a);
      case PeqType.lowShelf:
        final s = 2 * math.sqrt(a) * alpha;
        return norm(
          a * ((a + 1) - (a - 1) * cw + s),
          2 * a * ((a - 1) - (a + 1) * cw),
          a * ((a + 1) - (a - 1) * cw - s),
          (a + 1) + (a - 1) * cw + s,
          -2 * ((a - 1) + (a + 1) * cw),
          (a + 1) + (a - 1) * cw - s,
        );
      case PeqType.highShelf:
        final s = 2 * math.sqrt(a) * alpha;
        return norm(
          a * ((a + 1) + (a - 1) * cw + s),
          -2 * a * ((a - 1) + (a + 1) * cw),
          a * ((a + 1) + (a - 1) * cw - s),
          (a + 1) - (a - 1) * cw + s,
          2 * ((a - 1) - (a + 1) * cw),
          (a + 1) - (a - 1) * cw - s,
        );
      case PeqType.allpass1:
        final c = math.exp(-w0);
        return Biquad(-c, 1, 0, -c, 0);
      case PeqType.allpass2:
        return norm(1 - alpha, -2 * cw, 1 + alpha, 1 + alpha, -2 * cw, 1 - alpha);
      case PeqType.genericLow:
        return norm((1 - cw) / 2, 1 - cw, (1 - cw) / 2, 1 + alpha, -2 * cw, 1 - alpha);
      case PeqType.genericHigh:
        return norm((1 + cw) / 2, -(1 + cw), (1 + cw) / 2, 1 + alpha, -2 * cw, 1 - alpha);
      case PeqType.butterworthLow:
        return pass(PassType.bw12, f, highPass: false, fs: fs).single;
      case PeqType.butterworthHigh:
        return pass(PassType.bw12, f, highPass: true, fs: fs).single;
      case PeqType.besselLow:
        return pass(PassType.be12, f, highPass: false, fs: fs).single;
      case PeqType.besselHigh:
        return pass(PassType.be12, f, highPass: true, fs: fs).single;
    }
  }

  /// Sections of a high- or low-pass slope at corner [f].
  ///
  /// Butterworth of order n comes from its analog prototype poles;
  /// Linkwitz-Riley of order 2m is a Butterworth of order m twice (−6 dB at
  /// the corner). Bessel 24 and 48 dB are the 12 dB Bessel section two and
  /// four times, as both emulated firmwares do it, not a true Bessel of
  /// order 4 and 8 (up to 7 dB apart around the corner).
  static List<Biquad> pass(
    PassType t,
    double f, {
    required bool highPass,
    double fs = assumedSampleRate,
  }) {
    final k = math.tan(math.pi * f / fs);
    final List<(double, double)> poles;
    switch (t.family) {
      case PassFamily.butterworth:
        poles = butterworthPoles(t.order);
      case PassFamily.bessel:
        poles = List.filled(t.order ~/ 2, besselPole);
      case PassFamily.linkwitzRiley:
        final half = butterworthPoles(t.order ~/ 2);
        poles = [...half, ...half];
    }
    return [for (final p in _sections(poles)) _section(k, p, highPass)];
  }

  /// One analog section: a conjugate pair (re, im > 0) or a real pole
  /// (re, 0), unity gain in the pass band.
  static Biquad _section(double k, (double, double) p, bool highPass) {
    final (re, im) = p;
    if (im == 0) {
      // First order: LP −p/(s − p); HP (s → 1/s) −p s / (1 − p s).
      return highPass
          ? Biquad.bilinear(k, [0, -re, 0], [1, -re, 0])
          : Biquad.bilinear(k, [-re, 0, 0], [-re, 1, 0]);
    }
    final m2 = re * re + im * im;
    // LP: |p|² / (s² − 2 re s + |p|²); HP: |p|² s² / (|p|² s² − 2 re s + 1).
    return highPass
        ? Biquad.bilinear(k, [0, 0, m2], [1, -2 * re, m2])
        : Biquad.bilinear(k, [m2, 0, 0], [m2, -2 * re, 1]);
  }

  /// Keeps one pole of each conjugate pair (im > 0) and the real poles.
  static List<(double, double)> _sections(List<(double, double)> poles) => [
    for (final p in poles)
      if (p.$2 > 1e-12 || p.$2.abs() <= 1e-12) (p.$1, p.$2.abs() <= 1e-12 ? 0.0 : p.$2),
  ];

  /// Left-half-plane poles of the normalised Butterworth prototype of
  /// [order], one per conjugate pair plus the real pole of odd orders.
  static List<(double, double)> butterworthPoles(int order) => [
    for (var i = 0; i < order ~/ 2; i++)
      (
        -math.sin(math.pi * (2 * i + 1) / (2 * order)),
        math.cos(math.pi * (2 * i + 1) / (2 * order)),
      ),
    if (order.isOdd) (-1.0, 0.0),
  ];

  /// Pole of the second-order Bessel prototype, phase-matched (same
  /// asymptotes as Butterworth), one per conjugate pair.
  static final (double, double) besselPole = (-math.sqrt(3) / 2, 0.5);
}

/// One part of an electrical sum: see [FrequencyResponse.sum].
typedef SumPart = ({FrequencyResponse response, double levelDb, double extraDelayMs});

/// Magnitude, phase and group delay of a chain of biquads on a fixed
/// logarithmic frequency grid. Computed once per change of the bands and
/// kept by the caller (never in a widget's build).
class FrequencyResponse {
  FrequencyResponse._(this.freqs, this.magnitudeDb, this.phaseDeg, this.groupDelayMs);

  /// Response of [sections] at [freqs], plus a pure delay of [delayMs] and
  /// an optional polarity inversion (both only change phase and group
  /// delay).
  factory FrequencyResponse.of(
    List<Biquad> sections, {
    Float64List? freqs,
    double delayMs = 0,
    bool inverted = false,
    double fs = assumedSampleRate,
    List<double>? firTaps,
  }) {
    final f = freqs ?? defaultGrid;
    return FrequencyResponse._build(f, delayMs: delayMs, inverted: inverted, (i) {
      final w = 2 * math.pi * f[i] / fs;
      var re = 1.0, im = 0.0;
      for (final s in sections) {
        final (br, bi) = s.at(w);
        final tr = re * br - im * bi;
        im = re * bi + im * br;
        re = tr;
      }
      if (firTaps != null) {
        final (fr, fi) = _firAt(firTaps, w);
        final tr = re * fr - im * fi;
        im = re * fi + im * fr;
        re = tr;
      }
      return (re, im);
    });
  }

  /// Response of an FIR filter ([taps], tap 0 first) at [freqs]
  /// (H(w) = sum h[n]·e^(−jwn)); the sample rate is assumed ([fs]).
  factory FrequencyResponse.fir(
    List<double> taps, {
    Float64List? freqs,
    double fs = assumedSampleRate,
  }) => FrequencyResponse.of(const [], freqs: freqs, fs: fs, firTaps: taps);

  /// Electrical sum of [parts] computed on the same grid (crossover view:
  /// top + sub of a pair). Each part is taken as magnitude and phase, its
  /// magnitude raised by `levelDb` and its phase moved by `extraDelayMs`
  /// (for example an FIR latency the part's phase leaves out). The sum is
  /// electrical only: no speaker, no room.
  factory FrequencyResponse.sum(List<SumPart> parts) {
    if (parts.isEmpty) throw ArgumentError('nothing to sum');
    final f = parts.first.response.freqs;
    for (final p in parts) {
      if (p.response.freqs.length != f.length) throw ArgumentError('different grids');
    }
    return FrequencyResponse._build(f, delayMs: 0, inverted: false, (i) {
      var re = 0.0, im = 0.0;
      for (final p in parts) {
        final r = p.response;
        final m = r.magnitudeDb[i] <= -239
            ? 0.0
            : math.pow(10, (r.magnitudeDb[i] + p.levelDb) / 20);
        final ph = r.phaseDeg[i] * math.pi / 180 - 2 * math.pi * f[i] * p.extraDelayMs / 1000;
        re += m * math.cos(ph);
        im += m * math.sin(ph);
      }
      return (re, im);
    });
  }

  /// Response of [parts] in series on the same grid (whole signal path:
  /// input filters, then the output's filters): magnitudes in dB and phases
  /// add, group delays add exactly (no unwrapping of the product needed).
  factory FrequencyResponse.series(List<FrequencyResponse> parts) {
    if (parts.isEmpty) throw ArgumentError('nothing in series');
    final f = parts.first.freqs;
    for (final p in parts) {
      if (p.freqs.length != f.length) throw ArgumentError('different grids');
    }
    final n = f.length;
    final mag = Float64List(n), phase = Float64List(n), gd = Float64List(n);
    for (var i = 0; i < n; i++) {
      var m = 0.0, ph = 0.0, d = 0.0;
      for (final p in parts) {
        m += p.magnitudeDb[i];
        ph += p.phaseDeg[i];
        d += p.groupDelayMs[i];
      }
      mag[i] = math.max(m, -240);
      phase[i] = _wrapDeg(ph);
      gd[i] = d;
    }
    return FrequencyResponse._(f, mag, phase, gd);
  }

  static (double, double) _firAt(List<double> taps, double w) {
    // Recurrence for cos/sin(wn): exact enough for 512 taps in doubles.
    final c1 = math.cos(w), s1 = math.sin(w);
    var c = 1.0, s = 0.0, re = 0.0, im = 0.0;
    for (var n = 0; n < taps.length; n++) {
      final h = taps[n];
      if (h != 0) {
        re += h * c;
        im -= h * s;
      }
      final nc = c * c1 - s * s1;
      s = s * c1 + c * s1;
      c = nc;
    }
    return (re, im);
  }

  factory FrequencyResponse._build(
    Float64List f,
    (double, double) Function(int i) response, {
    required double delayMs,
    required bool inverted,
  }) {
    final n = f.length;
    final mag = Float64List(n);
    final phase = Float64List(n);
    final unwrapped = Float64List(n);
    var prev = 0.0;
    var offset = 0.0;
    for (var i = 0; i < n; i++) {
      final (re, im) = response(i);
      final m = math.sqrt(re * re + im * im);
      mag[i] = m <= 1e-12 ? -240 : 20 * math.log(m) / math.ln10;
      var ph = math.atan2(im, re);
      if (inverted) ph += math.pi;
      ph -= 2 * math.pi * f[i] * delayMs / 1000;
      // Unwrap for the group delay, then wrap to ±180° for display.
      if (i > 0) {
        var d = ph + offset - prev;
        while (d > math.pi) {
          offset -= 2 * math.pi;
          d -= 2 * math.pi;
        }
        while (d < -math.pi) {
          offset += 2 * math.pi;
          d += 2 * math.pi;
        }
      }
      unwrapped[i] = ph + offset;
      prev = unwrapped[i];
      phase[i] = _wrapDeg(ph * 180 / math.pi);
    }
    final gd = Float64List(n);
    for (var i = 0; i < n; i++) {
      final a = i == 0 ? 0 : i - 1;
      final b = i == n - 1 ? n - 1 : i + 1;
      final dw = 2 * math.pi * (f[b] - f[a]);
      gd[i] = dw == 0 ? 0 : -(unwrapped[b] - unwrapped[a]) / dw * 1000;
    }
    return FrequencyResponse._(f, mag, phase, gd);
  }

  /// 20 Hz–20 kHz, 384 points, logarithmic.
  static final Float64List defaultGrid = logGrid(20, 20000, 384);

  static Float64List logGrid(double from, double to, int points) {
    final out = Float64List(points);
    final a = math.log(from), b = math.log(to);
    for (var i = 0; i < points; i++) {
      out[i] = math.exp(a + (b - a) * i / (points - 1));
    }
    return out;
  }

  static double _wrapDeg(double d) {
    var x = (d + 180) % 360;
    if (x < 0) x += 360;
    return x - 180;
  }

  final Float64List freqs;
  final Float64List magnitudeDb;

  /// Wrapped to −180..180°.
  final Float64List phaseDeg;
  final Float64List groupDelayMs;

  /// Magnitude at [hz], interpolated on the log grid.
  double magnitudeAt(double hz) => _interp(magnitudeDb, hz);
  double groupDelayAt(double hz) => _interp(groupDelayMs, hz);

  /// Phase at [hz], −180..180°; between two grid points the short way
  /// around, also across the wrap.
  double phaseAt(double hz) => _wrapDeg(_interp(phaseDeg, hz, wrapped: true));

  double _interp(Float64List v, double hz, {bool wrapped = false}) {
    final f = freqs;
    if (hz <= f.first) return v.first;
    if (hz >= f.last) return v.last;
    var lo = 0, hi = f.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (f[mid] <= hz) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final t = (math.log(hz) - math.log(f[lo])) / (math.log(f[hi]) - math.log(f[lo]));
    final step = v[hi] - v[lo];
    return v[lo] + (wrapped ? _wrapDeg(step) : step) * t;
  }
}

/// The crossover between two path responses: the frequency where their
/// magnitudes cross ([rel]: level of [b] relative to [a]). Of several
/// crossings the loudest one counts; quieter than −40 dB does not.
double? crossoverHz(FrequencyResponse a, FrequencyResponse b, double rel) {
  double? best;
  var bestLevel = double.negativeInfinity;
  for (var i = 1; i < a.freqs.length; i++) {
    final d0 = a.magnitudeDb[i - 1] - (b.magnitudeDb[i - 1] + rel);
    final d1 = a.magnitudeDb[i] - (b.magnitudeDb[i] + rel);
    if (d0 == 0 || (d0 < 0) == (d1 < 0)) continue;
    final t = d0 / (d0 - d1);
    final level = a.magnitudeDb[i - 1] + t * (a.magnitudeDb[i] - a.magnitudeDb[i - 1]);
    if (level < -40 || level <= bestLevel) continue;
    bestLevel = level;
    best = math.exp(
      math.log(a.freqs[i - 1]) + t * (math.log(a.freqs[i]) - math.log(a.freqs[i - 1])),
    );
  }
  return best;
}

/// The computed response of one channel EQ (10 slots) and of each band on
/// its own, for drawing. Build it once per change of the bands
/// ([ChannelEqResponse.of] is cheap but not free: ~4k complex products).
class ChannelEqResponse {
  ChannelEqResponse._(
    this.bands,
    this.total,
    this.perSlot, {
    required this.bypassed,
    required this.delayMs,
    required this.inverted,
    this.fir,
    this.firActive = false,
    this.firLatencyMs = 0,
  });

  factory ChannelEqResponse.of(
    List<FilterBand?> bands, {
    bool bypassed = false,
    double delayMs = 0,
    bool inverted = false,
    double fs = assumedSampleRate,
    List<double>? firTaps,
    bool firActive = false,
  }) {
    final per = <FrequencyResponse?>[];
    final all = <Biquad>[];
    for (var s = 0; s < bands.length; s++) {
      final b = bands[s];
      if (b == null) {
        per.add(null);
        continue;
      }
      final q = FilterDesign.biquads(b, s, fs: fs);
      per.add(q.isEmpty ? null : FrequencyResponse.of(q, fs: fs));
      all.addAll(q);
    }
    return ChannelEqResponse._(
      List.unmodifiable(bands),
      FrequencyResponse.of(
        bypassed ? const [] : all,
        delayMs: delayMs - (firActive && firTaps != null ? firLatencyOf(firTaps, fs) : 0),
        inverted: inverted,
        fs: fs,
        firTaps: firActive ? firTaps : null,
      ),
      List.unmodifiable(per),
      bypassed: bypassed,
      delayMs: delayMs,
      inverted: inverted,
      fir: firTaps == null ? null : FrequencyResponse.fir(firTaps, fs: fs),
      firActive: firActive && firTaps != null,
      firLatencyMs: firActive && firTaps != null ? firLatencyOf(firTaps, fs) : 0,
    );
  }

  /// Latency of an FIR: the position of its largest tap (the centre of a
  /// linear-phase filter), in ms at [fs]. The total phase and group delay
  /// leave it out, like measurement software does, or a 512-tap
  /// linear-phase FIR would wrap the phase every ~190 Hz.
  static double firLatencyOf(List<double> taps, [double fs = assumedSampleRate]) {
    var at = 0;
    for (var i = 1; i < taps.length; i++) {
      if (taps[i].abs() > taps[at].abs()) at = i;
    }
    return at / fs * 1000;
  }

  /// FIR latency left out of [total]'s phase and group delay (0 when no
  /// FIR is active).
  final double firLatencyMs;

  /// The output's FIR on its own (outputs with a FIR read from the
  /// device), null otherwise. Part of [total] only when [firActive]; the
  /// channel EQ bypass does not bypass it (it has its own switch).
  final FrequencyResponse? fir;
  final bool firActive;

  final bool bypassed;
  final double delayMs;
  final bool inverted;

  /// The bands this was computed from (slot order).
  final List<FilterBand?> bands;
  final FrequencyResponse total;

  /// Per slot: the band alone, null for disabled or unknown bands.
  final List<FrequencyResponse?> perSlot;
}
