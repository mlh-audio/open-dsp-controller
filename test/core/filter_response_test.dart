// Computed EQ response (design addendum 10): textbook designs, checked
// against their analytic properties. Not a proof of the device's filters.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

double magDb(List<Biquad> s, double hz) =>
    FrequencyResponse.of(s, freqs: FrequencyResponse.logGrid(hz, hz * 1.0001, 2)).magnitudeDb[0];

double phaseDeg(List<Biquad> s, double hz) =>
    FrequencyResponse.of(s, freqs: FrequencyResponse.logGrid(hz, hz * 1.0001, 2)).phaseDeg[0];

FilterBand band(int type, double f, {double gain = 0, double q = 0.707, bool on = true}) =>
    FilterBand(type: type, enabled: on, gainDb: gain, freqHz: f, q: q);

void main() {
  test('phase between two grid points does not run through zero at the ±180° wrap', () {
    // 1 ms of delay passes 180° at 500 Hz.
    final r = FrequencyResponse.of(const [], delayMs: 1);
    for (var f = 490.0; f <= 510; f += 0.5) {
      expect(r.phaseAt(f).abs(), greaterThan(175), reason: '$f Hz');
    }
  });

  test('type tables follow the documented codes', () {
    expect(PassType.values.map((t) => t.code), List.generate(11, (i) => i));
    expect(PeqType.values.map((t) => t.code), List.generate(11, (i) => i));
    expect(PassType.fromCode(4), PassType.bw24);
    expect(PassType.fromCode(10)!.family, PassFamily.linkwitzRiley);
    expect(PassType.byFamily.toSet(), PassType.values.toSet());
    // 18 and 36 dB/oct only for Butterworth (spec 5.3).
    for (final t in PassType.values.where((t) => t.dbPerOctave % 12 != 0 && t.dbPerOctave != 18)) {
      fail('unexpected slope $t');
    }
    expect(
      PassType.values.where((t) => t.dbPerOctave == 18 || t.dbPerOctave == 36).map((t) => t.family),
      everyElement(PassFamily.butterworth),
    );
  });

  test('Butterworth slopes: −3 dB at the corner and n × 6 dB per octave far away', () {
    for (final t in PassType.values.where((t) => t.family == PassFamily.butterworth)) {
      final lp = FilterDesign.pass(t, 500, highPass: false);
      final hp = FilterDesign.pass(t, 500, highPass: true);
      expect(magDb(lp, 500), closeTo(-3.01, 0.02), reason: '$t LP');
      expect(magDb(hp, 500), closeTo(-3.01, 0.02), reason: '$t HP');
      expect(magDb(lp, 20), closeTo(0, 0.01));
      expect(magDb(hp, 20000), closeTo(0, 0.05));
      // Two octaves above the LP corner (bilinear warping is small at 2 kHz).
      expect(magDb(lp, 2000), closeTo(-t.dbPerOctave * 2.0, 1.5), reason: '$t slope');
    }
  });

  test('Linkwitz-Riley: −6 dB at the corner, LP + HP sum is flat', () {
    for (final t in [PassType.lr12, PassType.lr24, PassType.lr48]) {
      final lp = FilterDesign.pass(t, 1000, highPass: false);
      final hp = FilterDesign.pass(t, 1000, highPass: true);
      expect(magDb(lp, 1000), closeTo(-6.02, 0.02), reason: '$t');
      expect(magDb(hp, 1000), closeTo(-6.02, 0.02), reason: '$t');
      for (final hz in [100.0, 700.0, 1000.0, 1400.0, 8000.0]) {
        final w = 2 * math.pi * hz / assumedSampleRate;
        (double, double) chain(List<Biquad> s) {
          var re = 1.0, im = 0.0;
          for (final b in s) {
            final (br, bi) = b.at(w);
            final r = re * br - im * bi;
            im = re * bi + im * br;
            re = r;
          }
          return (re, im);
        }

        final (a, b) = chain(lp);
        final (c, d) = chain(hp);
        // LR12 needs the HP inverted to sum flat; LR24/48 sum in phase.
        final sign = t == PassType.lr12 ? -1 : 1;
        final m = math.sqrt(math.pow(a + sign * c, 2) + math.pow(b + sign * d, 2));
        expect(20 * math.log(m) / math.ln10, closeTo(0, 0.01), reason: '$t at $hz Hz');
      }
    }
  });

  test('Bessel: 24 and 48 dB are the 12 dB section two and four times', () {
    expect(FilterDesign.besselPole.$1, closeTo(-math.sqrt(3) / 2, 1e-9));
    expect(FilterDesign.besselPole.$2, closeTo(0.5, 1e-9));
    for (final hp in [false, true]) {
      List<Biquad> pass(PassType t) => FilterDesign.pass(t, 1000, highPass: hp);
      expect(phaseDeg(pass(PassType.be12), 1000), closeTo(hp ? 90 : -90, 0.1));
      // One section: 1/√3 at the corner.
      expect(magDb(pass(PassType.be12), 1000), closeTo(-4.77, 0.01));
      for (final hz in [300.0, 1000.0, 2500.0]) {
        final one = magDb(pass(PassType.be12), hz);
        expect(magDb(pass(PassType.be24), hz), closeTo(2 * one, 1e-6));
        expect(magDb(pass(PassType.be48), hz), closeTo(4 * one, 1e-6));
      }
    }
    for (final t in [PassType.be12, PassType.be24, PassType.be48]) {
      expect(magDb(FilterDesign.pass(t, 1000, highPass: false), 20), closeTo(0, 0.01));
    }
  });

  test('shelf: the Q field is the shelf slope', () {
    // S = 1 is Q 0.707 whatever the gain.
    for (final g in [-24.0, -6.0, 3.0, 24.0]) {
      expect(FilterDesign.shelfQ(g, 1), closeTo(math.sqrt1_2, 1e-12));
    }
    // 1/Q² = (A + 1/A)(1/S − 1) + 2, worked out by hand for +12 dB
    // (A = 1.99526, A + 1/A = 2.49645).
    expect(FilterDesign.shelfQ(12, 0.5), closeTo(0.47155, 1e-4));
    expect(FilterDesign.shelfQ(12, 1.25), closeTo(0.81624, 1e-4));
    // At 0 dB, Q² = S / 2.
    expect(FilterDesign.shelfQ(0, 0.7), closeTo(math.sqrt(0.35), 1e-12));
    // Within the app's range a shelf never rings, whatever the gain.
    const lim = FilterLimits();
    for (var g = lim.minGainDb; g <= lim.maxGainDb; g += 1) {
      expect(FilterDesign.shelfQ(g, lim.maxShelfQ), lessThan(1));
    }
    // Far above it the resonance has no limit; the firmwares go on with
    // the absolute value beyond that point.
    expect(FilterDesign.shelfQ(24, 1.896), greaterThan(10));
    expect(FilterDesign.shelfQ(24, 4), closeTo(0.92, 0.01));
    expect(FilterDesign.biquads(band(PeqType.lowShelf.code, 1000, gain: 6, q: 0), 2), isEmpty);
  });

  test('first-order allpass: pole at exp(−w0), phase slightly off −90° in the treble', () {
    double at(double f) => phaseDeg([FilterDesign.peq(PeqType.allpass1, f, 0, 1)], f);
    expect(at(100), closeTo(-90, 0.1));
    expect(at(1000), closeTo(-90.1, 0.1));
    expect(at(8000), closeTo(-100.5, 0.5));
  });

  test('parametric types', () {
    List<Biquad> peq(PeqType t, double f, {double g = 0, double q = 1}) =>
        FilterDesign.biquads(band(t.code, f, gain: g, q: q), 3);
    expect(magDb(peq(PeqType.peaking, 1000, g: 6, q: 2), 1000), closeTo(6, 0.01));
    expect(magDb(peq(PeqType.peaking, 1000, g: -9, q: 4), 1000), closeTo(-9, 0.01));
    expect(magDb(peq(PeqType.peaking, 1000, g: 6, q: 2), 20), closeTo(0, 0.05));
    expect(magDb(peq(PeqType.lowShelf, 1000, g: 6, q: 0.707), 20), closeTo(6, 0.05));
    expect(magDb(peq(PeqType.lowShelf, 1000, g: 6, q: 0.707), 18000), closeTo(0, 0.05));
    expect(magDb(peq(PeqType.highShelf, 1000, g: -4, q: 0.707), 18000), closeTo(-4, 0.1));
    for (final t in [PeqType.allpass1, PeqType.allpass2]) {
      for (final hz in [30.0, 1000.0, 9000.0]) {
        expect(magDb(peq(t, 1000, q: 0.7), hz), closeTo(0, 1e-6), reason: '$t');
      }
    }
    expect(phaseDeg(peq(PeqType.allpass1, 1000), 1000), closeTo(-90, 0.2));
    expect(phaseDeg(peq(PeqType.allpass2, 1000, q: 0.7), 1000).abs(), closeTo(180, 0.1));
    expect(magDb(peq(PeqType.genericLow, 1000, q: 0.707), 1000), closeTo(-3.01, 0.05));
    expect(
      magDb(peq(PeqType.genericHigh, 1000, q: 2), 1000),
      closeTo(20 * math.log(2) / math.ln10, 0.05),
    );
    expect(magDb(peq(PeqType.butterworthHigh, 1000), 1000), closeTo(-3.01, 0.02));
    expect(magDb(peq(PeqType.besselLow, 1000), 20), closeTo(0, 0.01));
    expect(PeqType.peaking.usesGain && PeqType.peaking.usesQ, isTrue);
    expect(PeqType.allpass1.usesGain || PeqType.allpass1.usesQ, isFalse);
  });

  test('disabled or undrawable bands are pass-through', () {
    expect(FilterDesign.biquads(band(0, 1000, gain: 6, on: false), 2), isEmpty);
    expect(FilterDesign.biquads(band(0, 0, gain: 6), 2), isEmpty);
    expect(FilterDesign.biquads(band(0, 30000, gain: 6), 2), isEmpty);
    expect(FilterDesign.biquads(band(0, 1000, gain: 6, q: 0), 2), isEmpty);
    // HP/LP with Q = 0 (device state of disabled slots) still draw: Q unused.
    expect(FilterDesign.biquads(band(4, 80, q: 0), highPassSlot), hasLength(2));
  });

  test('channel response: sum of the bands, bypass, delay and polarity', () {
    final bands = <FilterBand?>[
      band(PassType.bw24.code, 40),
      band(0, 100, gain: 4, q: 1.4),
      band(0, 3150, gain: -3, q: 2),
      for (var i = 3; i < 9; i++) band(0, 1000, on: false),
      band(PassType.lr24.code, 18000, on: false),
    ];
    final r = ChannelEqResponse.of(bands);
    expect(r.perSlot.where((p) => p != null), hasLength(3));
    expect(r.total.magnitudeAt(3150), closeTo(-3, 0.1));
    expect(r.total.magnitudeAt(100), closeTo(4, 0.3));
    final bypassed = ChannelEqResponse.of(bands, bypassed: true);
    expect(bypassed.total.magnitudeAt(3150), closeTo(0, 1e-9));
    final flat = List<FilterBand?>.filled(10, null);
    final delayed = ChannelEqResponse.of(flat, delayMs: 1);
    expect(delayed.total.groupDelayAt(1000), closeTo(1, 1e-6));
    expect(delayed.total.phaseAt(250), closeTo(-90, 0.5));
    final inverted = ChannelEqResponse.of(flat, inverted: true);
    expect(inverted.total.phaseAt(1000).abs(), closeTo(180, 1e-6));
    expect(inverted.total.magnitudeAt(1000), closeTo(0, 1e-9));
  });

  test('FIR response: unit impulse is flat, a delayed half tap is −6 dB with its delay', () {
    final unit = FirFilter.unitImpulse().taps;
    final flat = FrequencyResponse.fir(unit);
    for (final f in [20.0, 1000.0, 19000.0]) {
      expect(flat.magnitudeAt(f), closeTo(0, 1e-9));
      expect(flat.groupDelayAt(f), closeTo(0, 1e-6));
    }
    // h[48] = 0.5: −6.02 dB and 48 samples = 1 ms at the assumed 48 kHz.
    final taps = List<double>.filled(FirFilter.tapCount, 0)..[48] = 0.5;
    final r = FrequencyResponse.fir(taps);
    expect(r.magnitudeAt(1000), closeTo(-6.0206, 1e-3));
    expect(r.groupDelayAt(1000), closeTo(1.0, 1e-3));
    // Two taps: a comb with a null at fs / (2 · 24) = 1 kHz.
    final comb = List<double>.filled(FirFilter.tapCount, 0)
      ..[0] = 0.5
      ..[24] = 0.5;
    final c = FrequencyResponse.fir(comb, freqs: FrequencyResponse.logGrid(1000, 1000.01, 2));
    expect(c.magnitudeDb[0], lessThan(-60));
  });

  test('channel response includes the FIR only while it is active', () {
    final taps = List<double>.filled(FirFilter.tapCount, 0)..[0] = 0.5;
    final peq = [null, band(PeqType.peaking.code, 1000, gain: 6, q: 1), null];
    final active = ChannelEqResponse.of(peq, firTaps: taps, firActive: true);
    final bypassed = ChannelEqResponse.of(peq, firTaps: taps);
    final none = ChannelEqResponse.of(peq);
    expect(none.fir, isNull);
    expect(active.fir!.magnitudeAt(1000), closeTo(-6.0206, 1e-3));
    expect(active.total.magnitudeAt(1000), closeTo(6 - 6.0206, 1e-2));
    expect(bypassed.total.magnitudeAt(1000), closeTo(6, 1e-2));
    expect(bypassed.firActive, isFalse);
    // Latency (largest tap) is left out of the total's group delay.
    final delayed = List<double>.filled(FirFilter.tapCount, 0)..[240] = 1;
    final lat = ChannelEqResponse.of(peq, firTaps: delayed, firActive: true);
    expect(lat.firLatencyMs, closeTo(5, 1e-9));
    expect(lat.total.groupDelayAt(1000), closeTo(none.total.groupDelayAt(1000), 1e-3));
    expect(lat.fir!.groupDelayAt(1000), closeTo(5, 1e-3));
    // The EQ bypass does not bypass the FIR (own switch).
    final eqOff = ChannelEqResponse.of(peq, bypassed: true, firTaps: taps, firActive: true);
    expect(eqOff.total.magnitudeAt(1000), closeTo(-6.0206, 1e-3));
  });

  group('sum (crossover view)', () {
    ChannelEqResponse side(
      int slot, {
      double delayMs = 0,
      bool inverted = false,
    }) => ChannelEqResponse.of(
      [for (var s = 0; s < filterSlotCount; s++) s == slot ? band(PassType.lr24.code, 1000) : null],
      delayMs: delayMs,
      inverted: inverted,
    );

    test('LR24 high-pass + low-pass at the same frequency sum flat', () {
      final hp = side(highPassSlot), lp = side(lowPassSlot);
      final sum = FrequencyResponse.sum([
        (response: hp.total, levelDb: 0, extraDelayMs: 0),
        (response: lp.total, levelDb: 0, extraDelayMs: 0),
      ]);
      for (final f in [100.0, 500.0, 1000.0, 2000.0, 10000.0]) {
        expect(sum.magnitudeAt(f), closeTo(0, 0.1), reason: '$f Hz');
      }
    });

    test('inverted polarity cancels at the crossover; level and delay count', () {
      final hp = side(highPassSlot), lp = side(lowPassSlot, inverted: true);
      final sum = FrequencyResponse.sum([
        (response: hp.total, levelDb: 0, extraDelayMs: 0),
        (response: lp.total, levelDb: 0, extraDelayMs: 0),
      ]);
      expect(sum.magnitudeAt(1000), lessThan(-30));
      // Same signal twice: +6 dB; with −6 dB on one part: +3.5 dB.
      final flat = ChannelEqResponse.of(const []).total;
      final twice = FrequencyResponse.sum([
        (response: flat, levelDb: 0, extraDelayMs: 0),
        (response: flat, levelDb: 0, extraDelayMs: 0),
      ]);
      expect(twice.magnitudeAt(1000), closeTo(6.02, 0.01));
      final lower = FrequencyResponse.sum([
        (response: flat, levelDb: 0, extraDelayMs: 0),
        (response: flat, levelDb: -6, extraDelayMs: 0),
      ]);
      expect(lower.magnitudeAt(1000), closeTo(3.5, 0.05));
      // 0.5 ms extra delay on one part: a notch at 1 kHz.
      final comb = FrequencyResponse.sum([
        (response: flat, levelDb: 0, extraDelayMs: 0),
        (response: flat, levelDb: 0, extraDelayMs: 0.5),
      ]);
      expect(comb.magnitudeAt(1000), lessThan(-20));
    });
  });
}
