import 'dart:typed_data';

import '../model/validation.dart';
import 'preset_v118.dart';
import 'preset_v118_codec.dart';
import 'preset_validation.dart';

/// The newer platform's (platform 106, firmware 1.19 family) 2687-byte
/// device state.
///
/// Layout, from the vendor software V1.1.9 (static reading) and the
/// platform's emulator (write + read-back, `reports/v119_protocol_cleanroom.md`
/// ch. 5 and 11):
///
/// | Offset | Size | Field |
/// |---|---|---|
/// | 0 | 2232 | the v118 layout, unchanged ([PresetV118Codec]) |
/// | 2232 | 4 | noise gate threshold per output, signed byte, dB (command 87; vendor default -70) |
/// | 2236 | 451 | reserved, written as zeros by the vendor software, never read |
///
/// There is no separate model class: the first 2232 bytes are decoded and
/// validated with the v118 codec, the four threshold bytes are read here.
abstract final class PresetV119 {
  static const int length = 2687;
  static const int v118Length = PresetV118.length;
  static const int noiseGateOffset = 2232;
  static const int reservedOffset = 2236;
  static const int reservedLength = length - reservedOffset;

  /// Threshold the vendor software writes when it converts a v118 file.
  static const int defaultNoiseGateDb = -70;

  /// Platform digits of the newer platform's device names.
  static const PlatformId platform = PlatformId('B', '106');

  /// Version digits (name bytes 12-14) from which the firmware takes an
  /// import as its own format. Below, it runs a conversion of its own (see
  /// [V118Conversion.deviceConverts]).
  static const int firstOwnVersion = 119;

  /// Noise gate threshold of output [channel] in dB.
  static int noiseGateDb(Uint8List state, int channel) =>
      ByteData.sublistView(state).getInt8(noiseGateOffset + channel);

  /// Offsets the firmware does not take from an import (emulator, ch. 11):
  /// rotary lock (33), scene name (the firmware writes its own text),
  /// priorities (2200-2215), gain fields (2216-2231, the device's own
  /// value) and the two limiter "max" floats per channel (recomputed from
  /// the gain class). The device name (0-31) is never compared.
  static bool importIgnores(int offset) {
    if (offset < 32 || offset == 33) return true;
    if (offset >= 2160 && offset < 2192) return true;
    if (offset >= 2200 && offset < 2232) return true;
    if (offset >= PresetV118Codec.channelBase && offset < PresetV118Codec.tailOffset) {
      final o = (offset - PresetV118Codec.channelBase) % PresetV118Codec.channelStride;
      if (o >= 68 && o < 72) return true; // RMS max
      if (o >= 81 && o < 85) return true; // peak max
    }
    return false;
  }

  /// Names of the ignored fields, for reports.
  static const List<String> ignoredFields = [
    'rotaryLock',
    'sceneName',
    'priorities',
    'gains',
    'limiter max values',
  ];

  /// Field name of byte [offset], for read-back reports.
  static String fieldAt(int offset) {
    RangeError.checkValueInInterval(offset, 0, length - 1, 'offset');
    if (offset < v118Length) return PresetV118Codec.fieldAt(offset);
    if (offset < reservedOffset) return 'noiseGateThreshold[${offset - noiseGateOffset}]';
    return 'reserved';
  }

  /// The platform digits in the state's device name, or null.
  static PlatformId? platformOf(Uint8List state) =>
      PlatformId.tryParse(fixedText(Uint8List.sublistView(state, 0, 32)));

  /// The version digits (name bytes 12-14), or null if they are not digits.
  static int? versionOf(Uint8List state) {
    final name = fixedText(Uint8List.sublistView(state, 0, 32));
    if (name.length < 15) return null;
    return int.tryParse(name.substring(12, 15));
  }

  /// Converts a 2232-byte v118 state to the newer form the way the vendor
  /// software V1.1.9 does: four thresholds of [defaultNoiseGateDb] and 451
  /// zero bytes appended, nothing else changed.
  static Uint8List fromV118(Uint8List v118State) {
    if (v118State.length != v118Length) {
      throw FormatException('a v118 state has $v118Length bytes, got ${v118State.length}');
    }
    final out = Uint8List(length)..setRange(0, v118Length, v118State);
    for (var ch = 0; ch < 4; ch++) {
      out[noiseGateOffset + ch] = defaultNoiseGateDb & 0xFF;
    }
    return out;
  }

  /// Validates a 2687-byte state before it is sent: the v118 part with
  /// [validator] (values that could upset the firmware), the thresholds
  /// with [limits]. Throws [ValidationException] or [FormatException].
  static void validate(
    Uint8List state, {
    PresetValidator validator = const PresetValidator(),
    ChannelLimits limits = const ChannelLimits(),
  }) {
    if (state.length != length) {
      throw FormatException('state must be $length bytes, got ${state.length}');
    }
    validator.validate(PresetV118Codec.decode(Uint8List.sublistView(state, 0, v118Length)));
    for (var ch = 0; ch < 4; ch++) {
      final db = noiseGateDb(state, ch);
      try {
        limits.checkNoiseGateThreshold(db);
      } on ValidationException catch (e) {
        throw ValidationException('output ${ch + 1}: ${e.message}');
      }
    }
  }
}

/// How the newer-platform adapter imports a v118 file.
enum V118Conversion {
  /// Like the vendor software V1.1.9: the v118 file keeps its own device
  /// name (version digits 118) and the firmware runs its legacy conversion.
  /// In the emulator that conversion set the input volumes to -18 dB (file:
  /// 0 dB) and the gain fields to the device's gain class; the read-back
  /// check therefore leaves the input volumes out and reports them.
  deviceConverts,

  /// The file's values are taken literally: the device's own name is put in
  /// front, so the firmware sees its own format and converts nothing.
  literal,
}
