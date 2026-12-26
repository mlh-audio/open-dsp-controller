import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

Matcher get rejects => throwsA(isA<ValidationException>());

void main() {
  group('FilterLimits', () {
    const limits = FilterLimits();

    test('accepts values inside the limits', () {
      for (final slot in [0, 1, 8, 9]) {
        limits.validate(
          const BandTarget(type: 10, enabled: true, freqHz: 1000, gainDb: -3, q: 0.707),
          slot: slot,
        );
      }
      limits.validate(const BandTarget(freqHz: 20, gainDb: -24, q: 0.1, type: 0), slot: 1);
      limits.validate(const BandTarget(freqHz: 20000, gainDb: 24, q: 20), slot: 1);
    });

    final nonFinite = [double.nan, double.infinity, double.negativeInfinity];
    for (final v in nonFinite) {
      test('rejects $v in every float field', () {
        expect(() => limits.validate(BandTarget(freqHz: v), slot: 1), rejects);
        expect(() => limits.validate(BandTarget(gainDb: v), slot: 1), rejects);
        expect(() => limits.validate(BandTarget(q: v), slot: 1), rejects);
      });
    }

    test('rejects out-of-range values', () {
      for (final t in const [
        BandTarget(freqHz: 19.99),
        BandTarget(freqHz: 20000.1),
        BandTarget(gainDb: -24.1),
        BandTarget(gainDb: 24.1),
        BandTarget(q: 0.09),
        BandTarget(q: 20.1),
        BandTarget(type: -1),
        BandTarget(type: 11),
      ]) {
        expect(() => limits.validate(t, slot: 1), rejects, reason: '$t');
      }
    });

    test('rejects slots outside 0..9', () {
      expect(() => limits.validate(const BandTarget(q: 1), slot: -1), rejects);
      expect(() => limits.validate(const BandTarget(q: 1), slot: 10), rejects);
    });

    test('hard limits hold even with custom, wider limits', () {
      const wide = FilterLimits(minFreqHz: -1e9, maxFreqHz: 1e9, minQ: -10, maxQ: 1e9);
      for (final t in const [
        BandTarget(q: 0),
        BandTarget(q: -1),
        BandTarget(freqHz: 0),
        BandTarget(freqHz: -100),
        BandTarget(freqHz: 30000),
      ]) {
        expect(() => wide.validate(t, slot: 1), rejects, reason: '$t');
      }
      expect(() => wide.validate(const BandTarget(q: double.nan), slot: 1), rejects);
    });

    test('validateBand checks disabled bands too', () {
      const bad = FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 0, q: 1);
      expect(() => limits.validateBand(bad, slot: 3), rejects);
      const good = FilterBand(type: 4, enabled: false, gainDb: 0, freqHz: 38, q: 0.707);
      limits.validateBand(good, slot: 0);
    });

    test('stored Q = 0 is accepted on HP/LP slots only (enabled or not, E2E-1)', () {
      const offHp = FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 20, q: 0);
      const offLp = FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 19900, q: 0);
      limits.validateBand(offHp, slot: highPassSlot);
      limits.validateBand(offLp, slot: lowPassSlot);
      const onHp = FilterBand(type: 0, enabled: true, gainDb: 0, freqHz: 20, q: 0);
      limits.validateBand(onHp, slot: highPassSlot);
      limits.validateBand(onHp, slot: lowPassSlot);
      expect(() => limits.validateBand(offHp, slot: 3), rejects, reason: 'PEQ slot');
      expect(() => limits.validateBand(onHp, slot: 3), rejects, reason: 'PEQ slot');
      const negative = FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 20, q: -1);
      expect(() => limits.validateBand(negative, slot: highPassSlot), rejects);
      const nan = FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 20, q: double.nan);
      expect(() => limits.validateBand(nan, slot: highPassSlot), rejects);
      // Single-band writes still require Q > 0 everywhere.
      expect(() => limits.validate(const BandTarget(q: 0), slot: highPassSlot), rejects);
    });
  });

  group('shelf Q', () {
    const limits = FilterLimits();
    const peak = FilterBand(type: 0, enabled: true, gainDb: 12, freqHz: 1000, q: 5);
    const ringing = FilterBand(type: 1, enabled: true, gainDb: 12, freqHz: 1000, q: 5);

    test('edits keep the Q of a shelf in the range where it does not ring', () {
      expect(limits.edit(peak, 3, type: 2).q, 1.25);
      expect(limits.edit(peak, 3, type: 5).q, 5);
      expect(limits.edit(ringing, 3, gainDb: 6).q, 1.25);
      expect(limits.edit(ringing, 3, enabled: true).q, 1.25);
      expect(limits.edit(ringing, 3, freqHz: 900), isNot(limits.edit(ringing, 3)));
      expect(limits.edit(ringing, 3, freqHz: 900).q, 5, reason: 'frequency only');
      // Type 1 in a pass slot is a slope, not a shelf.
      expect(limits.edit(ringing, highPassSlot, enabled: true).q, 5);
      expect(limits.maxQFor(3, 1), 1.25);
      expect(limits.maxQFor(lowPassSlot, 1), 20);
    });

    test('an active shelf that rings is refused, stored moderate values are not', () {
      expect(() => limits.checkShelf(ringing, slot: 3), rejects);
      limits
        ..checkShelf(peak, slot: 3)
        ..checkShelf(ringing, slot: highPassSlot)
        ..checkShelf(
          const FilterBand(type: 1, enabled: false, gainDb: 12, freqHz: 1000, q: 5),
          slot: 3,
        )
        ..checkShelf(
          const FilterBand(type: 1, enabled: true, gainDb: -6, freqHz: 1000, q: 4),
          slot: 3,
        );
      final p = DeviceParameter.filterBand(0, ChannelIo.output, 3);
      expect(() => const ParameterCommands().validateValue(p, ringing, Uint8List(2232)), rejects);
    });
  });

  group('ChannelLimits', () {
    const limits = ChannelLimits();

    test('channel index', () {
      limits.checkChannel(0);
      limits.checkChannel(3);
      expect(() => limits.checkChannel(-1), rejects);
      expect(() => limits.checkChannel(4), rejects);
      const twoChannel = ChannelLimits(channelCount: 2);
      expect(() => twoChannel.checkChannel(2), rejects);
    });

    test('volume, matrix, delay, load reject NaN/Inf and out-of-range', () {
      final checks = <String, void Function(double)>{
        'volume': limits.checkVolume,
        'matrix': limits.checkMatrixGain,
        'delay': (double v) => limits.checkDelay(v, input: true),
        'load': limits.checkLoad,
      };
      checks.forEach((name, check) {
        for (final v in [double.nan, double.infinity, double.negativeInfinity, 1e6, -1e6]) {
          expect(() => check(v), rejects, reason: '$name $v');
        }
      });
      limits.checkVolume(0);
      limits.checkMatrixGain(-6);
      limits.checkDelay(0, input: false);
      limits.checkLoad(8);
      expect(() => limits.checkDelay(-0.1, input: true), rejects);
      expect(() => limits.checkLoad(0), rejects);
    });

    test('limiter values', () {
      limits.checkRmsLimiter(attackMs: 10, release: 32, thresholdVrms: 80);
      limits.checkPeakLimiter(holdMs: 10, decayMs: 100, thresholdVp: 110);
      expect(() => limits.checkRmsLimiter(thresholdVrms: 0), rejects);
      expect(() => limits.checkRmsLimiter(thresholdVrms: double.nan), rejects);
      expect(() => limits.checkPeakLimiter(thresholdVp: -1), rejects);
      expect(() => limits.checkRmsLimiter(release: 33), rejects);
      expect(() => limits.checkRmsLimiter(attackMs: 0), rejects);
      expect(() => limits.checkPeakLimiter(holdMs: 40000), rejects);
    });

    test('delay: 100 ms on inputs, 20 ms on outputs', () {
      limits.checkDelay(100, input: true);
      limits.checkDelay(20, input: false);
      expect(() => limits.checkDelay(100.1, input: true), rejects);
      expect(() => limits.checkDelay(20.1, input: false), rejects);
    });

    test('stored values from older files stay readable', () {
      ChannelLimits.stored.checkDelay(500, input: false);
      ChannelLimits.stored.checkRmsLimiter(release: 100);
      FilterLimits.stored.validate(const BandTarget(freqHz: 10, gainDb: -30), slot: 1);
      expect(() => FilterLimits.stored.validate(const BandTarget(freqHz: 0), slot: 1), rejects);
    });

    test('a line needs its voltage from the amp', () {
      expect(ChannelLimits.canDriveLine(100, 92.3), isFalse);
      expect(ChannelLimits.canDriveLine(70.7, 92.3), isTrue);
      expect(ChannelLimits.canDriveLine(100, 127.4), isTrue);
    });

    test('limiter threshold respects the class maximum when known', () {
      limits.checkRmsLimiter(thresholdVrms: 85, classMaxVolts: 89.4);
      expect(() => limits.checkRmsLimiter(thresholdVrms: 95, classMaxVolts: 89.4), rejects);
      expect(() => limits.checkPeakLimiter(thresholdVp: 50, classMaxVolts: double.nan), rejects);
    });

    test('placeholders are marked as such', () {
      expect(limits.volumeDb.confirmed, isFalse);
      expect(limits.volumeDb.toString(), contains('placeholder'));
    });
  });
}
