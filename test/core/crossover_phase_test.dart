// FIR that takes the phase of a crossover back ("Phasenkorrektur"). Computed
// on the app's own band model; nothing here was checked on a device.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

FilterBand _pass(PassType t, double f, {bool on = true}) =>
    FilterBand(type: t.code, enabled: on, gainDb: 0, freqHz: f, q: 0.7);

Map<int, FilterBand> _hp(PassType t, double f) => {highPassSlot: _pass(t, f)};
Map<int, FilterBand> _lp(PassType t, double f) => {lowPassSlot: _pass(t, f)};

void main() {
  test('LR 24 at 100 Hz: phase within 10°, level within 1 dB (long)', () {
    for (final way in [_hp(PassType.lr24, 100), _lp(PassType.lr24, 100)]) {
      final d = CrossoverPhase.design(way, PhaseLatency.long);
      expect(d.accurate, isTrue, reason: '${d.worstDeg}° at ${d.worstHz} Hz, ${d.worstDb} dB');
      expect(d.worstDeg, lessThan(6));
      expect(d.latencyMs, closeTo(9.333, 0.001));
      // The uncorrected way is 180° off at the corner.
      expect(d.before.phaseAt(100).abs(), closeTo(180, 1));
      expect(d.after.phaseAt(100).abs(), lessThan(6));
      expect(d.after.magnitudeAt(100), closeTo(-6, 0.6));
    }
  });

  test('both ways of a Linkwitz-Riley crossover get the same FIR: they stay matched', () {
    // Even where 512 taps are too short (50 Hz), the ways must not drift apart.
    for (final f in [50.0, 100.0, 1800.0]) {
      for (final latency in PhaseLatency.values) {
        final a = CrossoverPhase.design(_lp(PassType.lr24, f), latency).taps;
        final b = CrossoverPhase.design(_hp(PassType.lr24, f), latency).taps;
        for (var i = 0; i < a.length; i++) {
          expect(a[i], closeTo(b[i], 1e-6), reason: '$f Hz, tap $i');
        }
      }
    }
  });

  test('corrected Linkwitz-Riley ways add up flat', () {
    const f = 500.0;
    final lp = CrossoverPhase.design(_lp(PassType.lr24, f), PhaseLatency.short);
    final hp = CrossoverPhase.design(_hp(PassType.lr24, f), PhaseLatency.short);
    final sum = FrequencyResponse.sum([
      (response: lp.after, levelDb: 0, extraDelayMs: 0),
      (response: hp.after, levelDb: 0, extraDelayMs: 0),
    ]);
    for (var i = 0; i < sum.freqs.length; i++) {
      expect(sum.magnitudeDb[i], closeTo(0, 0.1), reason: '${sum.freqs[i]} Hz');
      expect(sum.phaseDeg[i].abs(), lessThan(2), reason: '${sum.freqs[i]} Hz');
    }
  });

  test('every crossover type from 300 Hz up is corrected', () {
    for (final t in PassType.values) {
      for (final f in [300.0, 2000.0]) {
        for (final way in [_hp(t, f), _lp(t, f)]) {
          final d = CrossoverPhase.design(way, PhaseLatency.long);
          expect(d.accurate, isTrue, reason: '$t $f ${way.keys}: ${d.worstDeg}° ${d.worstDb} dB');
        }
      }
    }
  });

  test('a band-pass way: high-pass and low-pass together', () {
    final d = CrossoverPhase.design({
      ..._hp(PassType.lr24, 150),
      ..._lp(PassType.lr24, 2500),
    }, PhaseLatency.long);
    expect(d.accurate, isTrue, reason: '${d.worstDeg}° ${d.worstDb} dB');
  });

  test('too low for 512 taps: the design says so', () {
    final d = CrossoverPhase.design(_hp(PassType.bw24, 30), PhaseLatency.long);
    expect(d.accurate, isFalse);
    expect(d.worstHz, lessThan(100));
  });

  test('the app finds the latency in the taps; the FIR does not boost', () {
    for (final f in [100.0, 2000.0]) {
      for (final latency in PhaseLatency.values) {
        for (final way in [_hp(PassType.lr24, f), _lp(PassType.lr24, f)]) {
          final d = CrossoverPhase.design(way, latency);
          expect(ChannelEqResponse.firLatencyOf(d.taps), closeTo(latency.ms, 1e-9));
          expect(FrequencyResponse.fir(d.taps).magnitudeDb.reduce(math.max), lessThan(3));
        }
      }
    }
  });

  test('no filter on: pass-through at the chosen latency', () {
    final d = CrossoverPhase.design({
      highPassSlot: _pass(PassType.lr24, 100, on: false),
    }, PhaseLatency.short);
    expect(d.taps[256], closeTo(1, 1e-9));
    expect(d.worstDeg, lessThan(1e-3));
  });

  test('phase loss of two ways: 0 dB in phase, a cancellation when opposed', () {
    final way = FrequencyResponse.of(const []);
    final turned = FrequencyResponse.of(const [], inverted: true);
    expect(
      CrossoverPhase.sumAt(
        1000,
        (response: way, levelDb: 0, extraDelayMs: 0),
        (response: way, levelDb: 0, extraDelayMs: 0),
      ).lossDb,
      closeTo(0, 1e-9),
    );
    final off = CrossoverPhase.sumAt(
      1000,
      (response: way, levelDb: 0, extraDelayMs: 0),
      (response: turned, levelDb: 0, extraDelayMs: 0),
    );
    expect(off.lossDb, lessThan(-40));
    // Half a period of delay turns it back.
    expect(
      CrossoverPhase.sumAt(
        1000,
        (response: way, levelDb: 0, extraDelayMs: 0),
        (response: turned, levelDb: 0, extraDelayMs: 0.5),
      ).levelDb,
      closeTo(6.02, 0.01),
    );
  });
}
