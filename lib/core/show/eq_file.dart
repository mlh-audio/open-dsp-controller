part of 'show_file.dart';

/// Extension of a saved channel EQ.
const String eqFileExtension = 'dspeq';

/// An EQ file is a few hundred bytes of JSON; larger files are refused
/// unread.
const int eqFileMaxBytes = 1 << 20;

const String _eqFormat = 'open-dsp-eq';

/// The 10 filter slots of a channel as a file of its own (EQ page), to use
/// the same EQ in another show or on another computer.
class EqFile {
  EqFile({required this.name, required List<FilterBand> bands}) : bands = List.unmodifiable(bands) {
    if (bands.length != filterSlotCount) {
      throw ShowFormatException('EQ: $filterSlotCount bands expected, got ${bands.length}');
    }
  }

  /// Where the EQ came from, as the user saw it (`Amp 1 · Top L`).
  final String name;

  /// High-pass (slot 0), PEQ bands 1–8, low-pass (slot 9).
  final List<FilterBand> bands;

  String encode() => const JsonEncoder.withIndent('  ').convert({
    'format': _eqFormat,
    'formatVersion': 1,
    'name': name,
    'bands': [for (final b in bands) SpeakerPreset._bandJson(b)],
  });

  /// Reads an EQ file. Throws [ShowFormatException] when the text is not
  /// one, comes from a newer version, or has values no amp takes.
  factory EqFile.decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (e) {
      throw ShowFormatException('not JSON: ${e.message}');
    }
    if (json is! Map || json['format'] != _eqFormat) throw ShowFormatException('not an EQ file');
    if (json['formatVersion'] != 1) {
      throw ShowFormatException('unknown EQ file version ${json['formatVersion']}');
    }
    final list = _listOf(json['bands'], 'bands');
    final f = EqFile(
      name: json['name'] is String ? json['name'] as String : '',
      bands: [for (final (i, b) in list.indexed) SpeakerPreset._bandFrom(b, 'band $i')],
    );
    for (final (slot, b) in f.bands.indexed) {
      try {
        FilterLimits.stored.validateBand(b, slot: slot);
      } on ValidationException catch (e) {
        throw ShowFormatException('band $slot: ${e.message}');
      }
    }
    return f;
  }
}
