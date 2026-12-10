import 'filter_band.dart';

/// Thrown before anything is sent when a value is not acceptable.
class ValidationException implements Exception {
  ValidationException(this.message);
  final String message;
  @override
  String toString() => 'ValidationException: $message';
}

/// App-side safety limits for filter parameters.
///
/// These are conservative limits chosen by this project, not values read from
/// the device. They exist because the device accepts unsafe values (for
/// example NaN, which our docs show can hang the firmware). Adjust once real
/// device ranges are confirmed.
class FilterLimits {
  const FilterLimits({
    this.minFreqHz = 10,
    this.maxFreqHz = 24000,
    this.minGainDb = -30,
    this.maxGainDb = 15,
    this.minQ = 0.1,
    this.maxQ = 20,
    this.maxType = 127,
  });

  final double minFreqHz;
  final double maxFreqHz;
  final double minGainDb;
  final double maxGainDb;
  final double minQ;
  final double maxQ;
  final int maxType;

  void validate(BandTarget t, {required int slot}) {
    if (slot < 0 || slot >= filterSlotCount) {
      throw ValidationException('slot $slot out of range 0..${filterSlotCount - 1}');
    }
    _range('freqHz', t.freqHz, minFreqHz, maxFreqHz);
    _range('gainDb', t.gainDb, minGainDb, maxGainDb);
    _range('q', t.q, minQ, maxQ);
    final type = t.type;
    if (type != null && (type < 0 || type > maxType)) {
      throw ValidationException('type $type out of range 0..$maxType');
    }
  }

  static void _range(String name, double? v, double lo, double hi) {
    if (v == null) return;
    if (!v.isFinite) throw ValidationException('$name must be finite, got $v');
    if (v < lo || v > hi) throw ValidationException('$name $v out of range $lo..$hi');
  }
}
