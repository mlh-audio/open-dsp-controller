import '../problem/problem.dart';
import 'filter_band.dart';
import 'filter_response.dart';

/// Thrown before anything is sent when a value is not acceptable.
///
/// [code] is [ProblemCode.writeInvalid] unless the throw site knows better;
/// [facts] carry what the UI needs for its message (parameter, range).
class ValidationException implements ProblemException {
  ValidationException(this.message, {this.code = ProblemCode.writeInvalid, this.facts = const {}});
  final String message;
  final ProblemCode code;
  final Map<String, Object?> facts;

  @override
  AppProblem get problem => AppProblem(code, facts: facts, technical: message, cause: this);

  @override
  String toString() => 'ValidationException: $message';
}

/// An inclusive range for one parameter.
///
/// [confirmed] is false for every range this project picked on its own
/// (app-side placeholder). Those must be checked against real devices before
/// they are relied on; they are deliberately conservative.
class ValueRange {
  const ValueRange(this.name, this.min, this.max, {this.unit = '', this.confirmed = false})
    : assert(min <= max);

  final String name;
  final double min;
  final double max;
  final String unit;
  final bool confirmed;

  /// Throws unless [v] is finite and inside the range.
  void check(num v) {
    final facts = <String, Object?>{
      ProblemFact.parameter: name,
      ProblemFact.requested: v,
      ProblemFact.min: min,
      ProblemFact.max: max,
      if (unit.isNotEmpty) ProblemFact.unit: unit.trim(),
    };
    if (v is double && !v.isFinite) {
      throw ValidationException('$name must be finite, got $v', facts: facts);
    }
    if (v < min || v > max) {
      throw ValidationException(
        '$name $v$unit out of range ${_fmt(min)}..${_fmt(max)}$unit',
        code: ProblemCode.writeOutOfRange,
        facts: facts,
      );
    }
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  String toString() =>
      '$name ${_fmt(min)}..${_fmt(max)}$unit${confirmed ? '' : ' (app-side placeholder)'}';
}

/// Rules that hold whatever limits are configured. Values outside these are
/// physically meaningless or are known to upset the firmware (our docs show
/// that NaN hangs it and that frequency 0, negative or above 24 kHz gives an
/// unstable filter).
abstract final class HardLimits {
  /// Nyquist at the documented 48 kHz sample rate.
  static const double maxFreqHz = 24000;

  static void finite(String name, double v) {
    if (!v.isFinite) throw ValidationException('$name must be finite, got $v');
  }

  static void positive(String name, double v) {
    finite(name, v);
    if (v <= 0) throw ValidationException('$name must be > 0, got $v');
  }
}

/// Number of documented filter types per slot kind (codes 0..10).
///
/// Slots 0 and 9 (high-/low-pass) and slots 1-8 (parametric) each have 11
/// type codes in the documentation. These are documented values.
const int filterTypeCount = 11;

/// App-side safety limits for filter parameters.
///
/// The defaults are the ranges the original PC software offers (observed
/// against the emulators, Dec 2026), not values read from the device. They
/// exist because the device does no checking of its own. [stored] is wider
/// and checks whole states and files. Wider custom limits are allowed, but [HardLimits] always apply:
/// freq and Q must be finite and > 0, freq at most 24 kHz, gain finite.
class FilterLimits {
  const FilterLimits({
    this.minFreqHz = 20,
    this.maxFreqHz = 20000,
    this.minGainDb = -24,
    this.maxGainDb = 24,
    this.minQ = 0.1,
    this.maxQ = 20,
    this.maxShelfQ = 1.25,
  });

  /// For values that are already stored somewhere (an amp's own state, a
  /// preset or show file): wide enough that older files and amps set with
  /// other software can still be read back and sent.
  static const FilterLimits stored = FilterLimits(minFreqHz: 10, maxFreqHz: 24000, minGainDb: -30);

  final double minFreqHz;
  final double maxFreqHz;
  final double minGainDb;
  final double maxGainDb;
  final double minQ;
  final double maxQ;

  /// Highest Q the app sets on a shelf, where Q is the shelf slope (see
  /// [FilterDesign.shelfQ]). Above it a shelf starts to ring.
  final double maxShelfQ;

  /// Highest resonance of a shelf that is still sent. Reached only far above
  /// [maxShelfQ], for example with values from other software.
  static const double maxShelfResonance = 4;

  /// Highest Q for a band of [type] in [slot].
  double maxQFor(int slot, int type) => _isShelf(slot, type) ? maxShelfQ : maxQ;

  static bool _isShelf(int slot, int type) =>
      slot != highPassSlot && slot != lowPassSlot && (PeqType.fromCode(type)?.isShelf ?? false);

  /// [b] in [slot] with the given fields changed by the user. A shelf gets a
  /// Q of at most [maxShelfQ] with every change that can make it ring (type,
  /// gain, Q, switching on); moving its frequency leaves Q alone.
  FilterBand edit(
    FilterBand b,
    int slot, {
    int? type,
    bool? enabled,
    double? gainDb,
    double? freqHz,
    double? q,
  }) {
    final t = type ?? b.type;
    var nextQ = q ?? b.q;
    final critical = type != null || gainDb != null || q != null || enabled == true;
    if (critical && _isShelf(slot, t) && nextQ > maxShelfQ) nextQ = maxShelfQ;
    return FilterBand(
      type: t,
      enabled: enabled ?? b.enabled,
      gainDb: gainDb ?? b.gainDb,
      freqHz: freqHz ?? b.freqHz,
      q: nextQ,
    );
  }

  /// Refuses an active shelf that rings: see [FilterDesign.shelfQ]. Values
  /// the amp already holds are not checked, only what would be sent.
  void checkShelf(FilterBand b, {required int slot}) {
    if (!b.enabled || !_isShelf(slot, b.type) || !(b.q > maxShelfQ)) return;
    if (FilterDesign.shelfQ(b.gainDb, b.q) <= maxShelfResonance) return;
    ValueRange('q', minQ, maxShelfQ).check(b.q);
  }

  ValueRange get freq => ValueRange('freqHz', minFreqHz, maxFreqHz, unit: ' Hz');
  ValueRange get gain => ValueRange('gainDb', minGainDb, maxGainDb, unit: ' dB');
  ValueRange get qRange => ValueRange('q', minQ, maxQ);

  /// Validates a partial target for [slot]. Null fields are not checked.
  void validate(BandTarget t, {required int slot}) {
    checkSlot(slot);
    final f = t.freqHz;
    if (f != null) {
      HardLimits.positive('freqHz', f);
      if (f > HardLimits.maxFreqHz) {
        throw ValidationException('freqHz $f above ${HardLimits.maxFreqHz} Hz (Nyquist)');
      }
      freq.check(f);
    }
    final g = t.gainDb;
    if (g != null) {
      HardLimits.finite('gainDb', g);
      gain.check(g);
    }
    final q = t.q;
    if (q != null) {
      HardLimits.positive('q', q);
      qRange.check(q);
    }
    final type = t.type;
    if (type != null) checkType(type);
  }

  /// Validates a complete band, for example one taken from a preset before
  /// it is written. Disabled bands are checked too: enabling them later must
  /// not activate unsafe values.
  ///
  /// Exception: a high-pass or low-pass slot (0 or 9) may store Q = 0,
  /// enabled or not. Q is not used there (the type sets the shape), both
  /// emulated firmwares keep Q = 0 in these slots for a single Q command,
  /// and refusing it would make the device's own state impossible to import
  /// back (milestone 5 for disabled slots; extended to enabled ones after
  /// finding E2E-1, Marvin 2026-12-11). Q > 0 stays required for all PEQ
  /// slots; single-band writes ([validate]) are not affected.
  void validateBand(FilterBand b, {required int slot}) {
    final storedZeroQ = (slot == highPassSlot || slot == lowPassSlot) && b.q == 0;
    validate(
      BandTarget(
        type: b.type,
        enabled: b.enabled,
        gainDb: b.gainDb,
        freqHz: b.freqHz,
        q: storedZeroQ ? null : b.q,
      ),
      slot: slot,
    );
  }

  static void checkSlot(int slot) {
    if (slot < 0 || slot >= filterSlotCount) {
      throw ValidationException('slot $slot out of range 0..${filterSlotCount - 1}');
    }
  }

  static void checkType(int type) {
    if (type < 0 || type >= filterTypeCount) {
      throw ValidationException('filter type $type out of range 0..${filterTypeCount - 1}');
    }
  }
}

/// App-side limits for the non-filter parameters of one channel.
///
/// Every range here is an app-side placeholder ([ValueRange.confirmed] is
/// false) unless noted: what the original PC software offers, with a lower
/// top level (+12 instead of +18 dB) and load minimum 1 Ohm. They are meant to stop obviously wrong or unsafe
/// values before they are sent, not to describe what the device accepts.
/// Encoders for these commands come with the platform adapters; they must
/// call these checks before building a frame.
class ChannelLimits {
  const ChannelLimits({
    this.channelCount = 4,
    this.volumeDb = const ValueRange('volumeDb', -80, 12, unit: ' dB'),
    this.matrixGainDb = const ValueRange('matrixGainDb', -80, 12, unit: ' dB'),
    this.inputDelayMs = const ValueRange('delayMs', 0, 100, unit: ' ms'),
    this.outputDelayMs = const ValueRange('delayMs', 0, 20, unit: ' ms'),
    this.rmsAttackMs = const ValueRange('rmsAttackMs', 1, 2000, unit: ' ms'),
    this.rmsRelease = const ValueRange('rmsRelease', 2, 32),
    this.peakHoldMs = const ValueRange('peakHoldMs', 0, 2000, unit: ' ms'),
    this.peakDecayMs = const ValueRange('peakDecayMs', 20, 1000, unit: ' ms'),
    this.thresholdVolts = const ValueRange('thresholdVolts', 0.1, 200, unit: ' V'),
    this.loadOhms = const ValueRange('loadOhms', 1, 999, unit: ' Ohm'),
    this.gainMatchingDb = const ValueRange('gainMatchingDb', -18, 18, unit: ' dB'),
    this.gainMatchingDelayMs = const ValueRange('gainMatchingDelayMs', 0, 10, unit: ' ms'),
    this.priorityThresholdDb = const ValueRange('priorityThresholdDb', -100, 0, unit: ' dB'),
    this.noiseGateThresholdDb = const ValueRange('noiseGateThresholdDb', -100, 0, unit: ' dB'),
  });

  /// Limits for the newer platform (platform 106): its emulator stores a
  /// peak hold of 0 as 1, so 1 is the lowest value here. Outside RMS release
  /// 2..32, peak decay 20..4000 and noise gate -100..0 dB it acknowledges
  /// but ignores values. Emulator, not hardware: [ValueRange.confirmed]
  /// stays false.
  static const ChannelLimits newerPlatform = ChannelLimits(
    peakHoldMs: ValueRange('peakHoldMs', 1, 2000, unit: ' ms'),
  );

  /// For values that are already stored somewhere (an amp's own state, a
  /// preset or show file), see [FilterLimits.stored].
  static const ChannelLimits stored = ChannelLimits(
    volumeDb: ValueRange('volumeDb', -80, 18, unit: ' dB'),
    matrixGainDb: ValueRange('matrixGainDb', -80, 18, unit: ' dB'),
    inputDelayMs: ValueRange('delayMs', 0, 1000, unit: ' ms'),
    outputDelayMs: ValueRange('delayMs', 0, 1000, unit: ' ms'),
    rmsRelease: ValueRange('rmsRelease', 1, 255),
    peakDecayMs: ValueRange('peakDecayMs', 1, 10000, unit: ' ms'),
    loadOhms: ValueRange('loadOhms', 0.1, 10000, unit: ' Ohm'),
    gainMatchingDb: ValueRange('gainMatchingDb', -40, 20, unit: ' dB'),
    gainMatchingDelayMs: ValueRange('gainMatchingDelayMs', 0, 100, unit: ' ms'),
  );

  /// Whether an output with [maxVrms] can drive a [lineVolts] line (70.7 V
  /// or 100 V, small tolerance).
  static bool canDriveLine(double lineVolts, double maxVrms) => maxVrms >= lineVolts * 0.98;

  /// Channels per device. 4 for the documented four-channel platform.
  final int channelCount;
  final ValueRange volumeDb;
  final ValueRange matrixGainDb;
  final ValueRange inputDelayMs;
  final ValueRange outputDelayMs;
  final ValueRange rmsAttackMs;

  /// Stored as one byte: a multiple of the attack time (the vendor software
  /// shows "x Atk"), not milliseconds.
  final ValueRange rmsRelease;
  final ValueRange peakHoldMs;
  final ValueRange peakDecayMs;

  /// Limiter thresholds (RMS in Vrms, peak in Vp).
  final ValueRange thresholdVolts;
  final ValueRange loadOhms;

  /// Gain matching per input source (level and delay).
  final ValueRange gainMatchingDb;
  final ValueRange gainMatchingDelayMs;

  /// Switch-over threshold of an input priority chain (signed byte; dB is
  /// assumed, not documented).
  final ValueRange priorityThresholdDb;

  /// Newer platform only: noise gate threshold (signed byte, dB; the vendor
  /// software's default is -70).
  final ValueRange noiseGateThresholdDb;

  void checkChannel(int channel) {
    if (channel < 0 || channel >= channelCount) {
      throw ValidationException('channel $channel out of range 0..${channelCount - 1}');
    }
  }

  void checkVolume(double db) => volumeDb.check(db);
  void checkMatrixGain(double db) => matrixGainDb.check(db);

  /// Delay range of an input or output channel.
  ValueRange delayMs({required bool input}) => input ? inputDelayMs : outputDelayMs;
  void checkDelay(double ms, {required bool input}) => delayMs(input: input).check(ms);
  void checkLoad(double ohms) => loadOhms.check(ohms);
  void checkGainMatching(double db) => gainMatchingDb.check(db);
  void checkGainMatchingDelay(double ms) => gainMatchingDelayMs.check(ms);
  void checkPriorityThreshold(int db) => priorityThresholdDb.check(db);
  void checkNoiseGateThreshold(int db) => noiseGateThresholdDb.check(db);

  /// Text fields are fixed-size Latin-1 byte fields on the device. Only
  /// printable ASCII is accepted, so what the user typed is what the device
  /// stores and other software shows.
  static void checkText(String name, String text, int maxBytes) {
    if (text.length > maxBytes) {
      throw ValidationException(
        '$name "$text" longer than $maxBytes characters',
        code: ProblemCode.writeNameInvalid,
        facts: {ProblemFact.parameter: name, ProblemFact.max: maxBytes},
      );
    }
    for (final c in text.codeUnits) {
      if (c < 0x20 || c > 0x7E) {
        throw ValidationException(
          '$name may only contain printable ASCII characters',
          code: ProblemCode.writeNameInvalid,
          facts: {ProblemFact.parameter: name, ProblemFact.max: maxBytes},
        );
      }
    }
  }

  /// RMS limiter: attack is stored as int16, release as one byte.
  void checkRmsLimiter({
    int? attackMs,
    int? release,
    double? thresholdVrms,
    double? classMaxVolts,
  }) {
    if (attackMs != null) rmsAttackMs.check(attackMs);
    if (release != null) rmsRelease.check(release);
    if (thresholdVrms != null) _threshold('rms threshold', thresholdVrms, classMaxVolts);
  }

  /// Peak limiter: hold and decay are stored as int16.
  void checkPeakLimiter({int? holdMs, int? decayMs, double? thresholdVp, double? classMaxVolts}) {
    if (holdMs != null) peakHoldMs.check(holdMs);
    if (decayMs != null) peakDecayMs.check(decayMs);
    if (thresholdVp != null) _threshold('peak threshold', thresholdVp, classMaxVolts);
  }

  /// [classMaxVolts] is the maximum for the device's gain class once the
  /// adapter knows it. Without it only [thresholdVolts] applies.
  void _threshold(String name, double v, double? classMaxVolts) {
    HardLimits.positive(name, v);
    thresholdVolts.check(v);
    if (classMaxVolts != null) {
      HardLimits.positive('classMaxVolts', classMaxVolts);
      if (v > classMaxVolts) {
        throw ValidationException(
          '$name $v V above the class maximum $classMaxVolts V',
          code: ProblemCode.limAboveClassMax,
          facts: {
            ProblemFact.parameter: name,
            ProblemFact.requested: v,
            ProblemFact.max: classMaxVolts,
            ProblemFact.unit: 'V',
          },
        );
      }
    }
  }
}

/// Ranges of the newer platform's dynamic EQ single commands, as its
/// emulator stored them (values outside were acknowledged but dropped; E1
/// analysis, Dec 2026). Emulator, not hardware: [ValueRange.confirmed]
/// stays false. How it sounds is not checked (see
/// `DeviceParameter.unconfirmedFunction`).
abstract final class DynamicEqLimits {
  static const ValueRange attackMs = ValueRange('deqAttackMs', 1, 65535, unit: ' ms');
  static const ValueRange holdMs = ValueRange('deqHoldMs', 1, 500, unit: ' ms');
  static const ValueRange releaseMs = ValueRange('deqReleaseMs', 1, 2000, unit: ' ms');
  static const ValueRange knee = ValueRange('deqKnee', 1, 100);

  /// Band index. The firmware does not check it: band 4 and above write
  /// into the next channel's block (emulator). Workaround: refused here.
  static void checkBand(int band) {
    if (band < 0 || band > 3) {
      throw ValidationException(
        'dynamic EQ band $band out of range 0..3',
        code: ProblemCode.writeOutOfRange,
        facts: {
          ProblemFact.parameter: 'deqBand',
          ProblemFact.requested: band,
          ProblemFact.min: 0,
          ProblemFact.max: 3,
        },
      );
    }
  }

  /// Level range of the curve points, dB (range of the vendor software).
  static const ValueRange pointDb = ValueRange('deqPoint', -135, 21, unit: ' dB');

  /// The four points of a band describe input level against output level:
  ///
  /// 1. input level below which the band is closed (−135 = never),
  /// 2. input level from which it is 1:1; steeper between 1 and 2,
  /// 3. input level from which it is compressed,
  /// 4. output level at +21 dB input (21 = no compression).
  ///
  /// They must rise. Neutral: −135, −60, 0, 21. Whether it sounds like that
  /// on an amp is not checked.
  static void checkPoints(List<double> points) {
    if (points.length != 4) {
      throw ValidationException('dynamic EQ band needs 4 values, got ${points.length}');
    }
    for (final v in points) {
      HardLimits.finite('deqPoint', v);
      pointDb.check(v);
    }
    for (var i = 1; i < points.length; i++) {
      if (points[i] < points[i - 1]) {
        throw ValidationException('dynamic EQ points must rise, got $points');
      }
    }
  }
}
