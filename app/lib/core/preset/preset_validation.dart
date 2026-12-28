import '../model/filter_band.dart';
import '../model/validation.dart';
import '../problem/problem.dart';
import 'preset_v118.dart';

/// Checks a whole preset with the same rules the single commands use, before
/// any of it is sent.
///
/// * Hard rules: every float finite, filter frequency and Q > 0, frequency at
///   most 24 kHz, filter type 0-10. Disabled filters are checked too.
/// * [FilterLimits.stored] and [ChannelLimits.stored]: wider than what the
///   editors offer, so an amp's own state always fits back.
/// * Fields the project does not interpret (dynamic EQ, the limiter "max"
///   floats, the gains at the end) are only checked to be finite.
class PresetValidator {
  const PresetValidator({
    this.filters = FilterLimits.stored,
    this.channel = ChannelLimits.stored,
    this.classMaxVolts,
  });

  final FilterLimits filters;
  final ChannelLimits channel;

  /// Limiter threshold maximum of the target device's gain class, once known.
  final double? classMaxVolts;

  /// Every problem found, each prefixed with the field path. Empty if valid.
  List<String> issues(PresetV118 p) {
    final out = <String>[];
    void run(String path, void Function() check) {
      try {
        check();
      } on ValidationException catch (e) {
        out.add('$path: ${e.message}');
      }
    }

    for (var i = 0; i < p.gains.length; i++) {
      run('gains[$i]', () => HardLimits.finite('gain', p.gains[i]));
    }
    for (var ch = 0; ch < p.channels.length; ch++) {
      final c = p.channels[ch];
      final at = 'channel[$ch]';
      for (var k = 0; k < c.gainMatching.length; k++) {
        run(
          '$at.gainMatching[$k].volumeDb',
          () => channel.checkGainMatching(c.gainMatching[k].volumeDb),
        );
        run(
          '$at.gainMatching[$k].delayMs',
          () => channel.checkGainMatchingDelay(c.gainMatching[k].delayMs),
        );
      }
      for (var j = 0; j < c.matrix.length; j++) {
        run('$at.matrix[$j].gainDb', () => channel.checkMatrixGain(c.matrix[j].gainDb));
      }
      run('$at.volumeOutDb', () => channel.checkVolume(c.volumeOutDb));
      run('$at.volumeInDb', () => channel.checkVolume(c.volumeInDb));
      run('$at.delayInMs', () => channel.checkDelay(c.delayInMs, input: true));
      run('$at.delayOutMs', () => channel.checkDelay(c.delayOutMs, input: false));
      run('$at.loadOhms', () => channel.checkLoad(c.loadOhms));
      final rms = c.rmsLimiter;
      run(
        '$at.rmsLimiter',
        () => channel.checkRmsLimiter(
          attackMs: rms.attackMs,
          release: rms.release,
          thresholdVrms: rms.thresholdVrms,
          classMaxVolts: classMaxVolts,
        ),
      );
      run('$at.rmsLimiter.max', () => HardLimits.finite('max', rms.max));
      final pk = c.peakLimiter;
      run(
        '$at.peakLimiter',
        () => channel.checkPeakLimiter(
          holdMs: pk.holdMs,
          decayMs: pk.decayMs,
          thresholdVp: pk.thresholdVp,
          classMaxVolts: classMaxVolts,
        ),
      );
      run('$at.peakLimiter.max', () => HardLimits.finite('max', pk.max));
      for (final (name, block) in [('inputEq', c.inputEq), ('outputEq', c.outputEq)]) {
        for (var s = 0; s < filterSlotCount; s++) {
          run('$at.$name.slot[$s]', () => filters.validateBand(block.slots[s].band, slot: s));
        }
      }
      final d = c.dynamicEq;
      for (var i = 0; i < d.bandPoints.length; i++) {
        run('$at.dynamicEq.bandPoints[$i]', () => HardLimits.finite('point', d.bandPoints[i]));
      }
      for (var i = 0; i < d.frequencies.length; i++) {
        run('$at.dynamicEq.frequencies[$i]', () => HardLimits.finite('freq', d.frequencies[i]));
      }
    }
    return out;
  }

  /// Throws a [ValidationException] listing every problem.
  void validate(PresetV118 p) {
    final found = issues(p);
    if (found.isNotEmpty) {
      throw ValidationException(
        'preset has ${found.length} invalid value(s): ${found.join('; ')}',
        code: ProblemCode.importPresetInvalid,
        facts: {
          ProblemFact.count: found.length,
          // Field paths only, never the values (they are the user's setup).
          ProblemFact.fields: [for (final f in found) f.split(':').first],
        },
      );
    }
  }
}
