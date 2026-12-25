import 'float32.dart';

/// Slot index of the high-pass filter in a 10-slot channel EQ.
const int highPassSlot = 0;

/// Slot index of the low-pass filter in a 10-slot channel EQ.
const int lowPassSlot = 9;

/// Parametric EQ slots that group operations may touch.
const List<int> peqSlots = [1, 2, 3, 4, 5, 6, 7, 8];

const int filterSlotCount = 10;

/// Whether [a] and [b] sound the same in [slot]. The high- and low-pass do
/// not use Q (the type sets the shape), and the band write leaves the
/// stored one alone.
bool sameFilterIn(int slot, FilterBand a, FilterBand b) =>
    a == b ||
    ((slot == highPassSlot || slot == lowPassSlot) &&
        a.rawType == b.rawType &&
        toFloat32(a.freqHz) == toFloat32(b.freqHz) &&
        toFloat32(a.gainDb) == toFloat32(b.gainDb));

/// PEQ band [slot] (1–8) after a reset: a bell at 0 dB, switched off, one
/// octave apart from 63 Hz to 8 kHz.
FilterBand neutralPeqBand(int slot) => FilterBand(
  type: 0,
  enabled: false,
  gainDb: 0,
  freqHz: const [63.0, 125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0][slot - 1],
  q: 1.41,
);

/// One filter slot as stored on the device.
///
/// The device stores a signed type byte. A disabled filter of type `t` is
/// stored as `-t - 1`, so the raw value alone carries type and on/off.
class FilterBand {
  const FilterBand({
    required this.type,
    required this.enabled,
    required this.gainDb,
    required this.freqHz,
    required this.q,
  });

  factory FilterBand.fromRaw({
    required int rawType,
    required double gainDb,
    required double freqHz,
    required double q,
  }) {
    final enabled = rawType >= 0;
    return FilterBand(
      type: enabled ? rawType : -rawType - 1,
      enabled: enabled,
      gainDb: gainDb,
      freqHz: freqHz,
      q: q,
    );
  }

  /// Filter type code (>= 0).
  final int type;
  final bool enabled;
  final double gainDb;
  final double freqHz;
  final double q;

  int get rawType => encodeFilterType(type, enabled: enabled);

  @override
  bool operator ==(Object other) =>
      other is FilterBand &&
      other.rawType == rawType &&
      toFloat32(other.gainDb) == toFloat32(gainDb) &&
      toFloat32(other.freqHz) == toFloat32(freqHz) &&
      toFloat32(other.q) == toFloat32(q);

  @override
  int get hashCode => Object.hash(rawType, toFloat32(gainDb), toFloat32(freqHz), toFloat32(q));

  @override
  String toString() =>
      'FilterBand(type=$type ${enabled ? 'on' : 'off'} gain=$gainDb f=$freqHz q=$q)';
}

int encodeFilterType(int type, {required bool enabled}) => enabled ? type : -type - 1;

/// Desired values for one slot. Null fields are left as they are on the device.
class BandTarget {
  const BandTarget({this.type, this.enabled, this.gainDb, this.freqHz, this.q});

  final int? type;
  final bool? enabled;
  final double? gainDb;
  final double? freqHz;
  final double? q;

  bool get isEmpty =>
      type == null && enabled == null && gainDb == null && freqHz == null && q == null;

  /// True if [band] already has every value this target asks for
  /// (compared at device precision, i.e. float32).
  bool isSatisfiedBy(FilterBand band) =>
      (type == null || band.type == type) &&
      (enabled == null || band.enabled == enabled) &&
      (gainDb == null || toFloat32(band.gainDb) == toFloat32(gainDb!)) &&
      (freqHz == null || toFloat32(band.freqHz) == toFloat32(freqHz!)) &&
      (q == null || toFloat32(band.q) == toFloat32(q!));

  @override
  String toString() => 'BandTarget(type=$type enabled=$enabled gain=$gainDb f=$freqHz q=$q)';
}
