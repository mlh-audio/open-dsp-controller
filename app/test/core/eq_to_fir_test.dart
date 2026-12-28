// "EQ as FIR": the computed FIR follows the app's own band model where 512
// taps can, and says where they cannot. Computed only; nothing here was
// checked on a device.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

FilterBand _bell(double f, double g, [double q = 1.4]) =>
    FilterBand(type: 0, enabled: true, gainDb: g, freqHz: f, q: q);

void main() {
  final mids = {3: _bell(800, 4), 4: _bell(2500, -5, 2), 6: _bell(9000, 3)};

  test('linear phase: symmetric, 5.33 ms, follows mid and high bands', () {
    final d = EqToFir.design(mids, FirPhase.linear);
    expect(d.accurate, isTrue, reason: '${d.worstDb} dB at ${d.worstHz} Hz');
    expect(d.worstDb, lessThan(0.5));
    expect(d.latencyMs, closeTo(5.333, 0.001));
    for (var i = 1; i < 256; i++) {
      expect(d.taps[256 + i], closeTo(d.taps[256 - i], 1e-12));
    }
    expect(ChannelEqResponse.firLatencyOf(d.taps), closeTo(d.latencyMs, 1e-9));
    // No phase of its own: constant delay.
    for (final f in [300.0, 1000.0, 5000.0]) {
      expect(d.response.groupDelayAt(f), closeTo(5.333, 0.01));
    }
  });

  test('like the EQ: same level and phase, no latency', () {
    final d = EqToFir.design(mids, FirPhase.asEq);
    expect(d.worstDb, lessThan(0.3));
    expect(d.latencyMs, 0);
    for (final f in [200.0, 900.0, 2500.0, 9000.0]) {
      expect(d.response.phaseAt(f), closeTo(d.target.phaseAt(f), 2));
    }
  });

  test('a low band is too much for 512 taps, and the design says so', () {
    for (final phase in FirPhase.values) {
      final d = EqToFir.design({1: _bell(50, 6, 2)}, phase);
      expect(d.accurate, isFalse);
      expect(d.worstHz, lessThan(150));
    }
  });

  test('disabled bands do not count; no band is pass-through', () {
    const off = FilterBand(type: 0, enabled: false, gainDb: 9, freqHz: 1000, q: 1);
    final lin = EqToFir.design({2: off}, FirPhase.linear);
    expect(lin.worstDb, lessThan(1e-6));
    expect(lin.taps[256], closeTo(1, 1e-9));
    final like = EqToFir.design({}, FirPhase.asEq);
    expect(like.taps.first, 1);
    expect(like.taps.skip(1).map((x) => x.abs()).reduce(math.max), 0);
  });

  test('the text of a FIR reads back as the same taps', () {
    final f = FirFilter(name: 'EQ', taps: EqToFir.design(mids, FirPhase.linear).taps);
    expect(FirCoefficientParser.parse(f.toText()).toFilter('EQ').sameAs(f), isTrue);
  });
}
