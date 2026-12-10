import 'dart:typed_data';

import '../protocol/function_codes.dart';
import 'filter_band.dart';

/// Read-only view on the parts of a platform-005 (v118) sync image that the
/// core engine needs for read-back verification.
///
/// Offsets come from the project's own layout documentation. Only the filter
/// blocks are decoded here; the full codec is a later milestone.
class SdImageV118 {
  SdImageV118(this.bytes) {
    if (!acceptedLengths.contains(bytes.length)) {
      throw FormatException('Expected ${acceptedLengths.join(' or ')} bytes, got ${bytes.length}');
    }
  }

  static const int length = 2232;

  /// The v118 image, and the newer platform's 2687-byte image, whose first
  /// 2232 bytes have the same layout (proven field by field in its
  /// emulator). This view only reads those first bytes.
  static const List<int> acceptedLengths = [length, 2687];
  static const int channelCount = 4;
  static const int channelBase = 36;
  static const int channelStride = 515;
  static const int inputFiltersOffset = 85;
  static const int outputFiltersOffset = 226;
  static const int bandSize = 14;

  final Uint8List bytes;

  static int bandOffset(int channel, ChannelIo io, int slot) {
    RangeError.checkValueInInterval(channel, 0, channelCount - 1, 'channel');
    RangeError.checkValueInInterval(slot, 0, filterSlotCount - 1, 'slot');
    final block = io == ChannelIo.input ? inputFiltersOffset : outputFiltersOffset;
    return channelBase + channel * channelStride + block + slot * bandSize;
  }

  FilterBand band(int channel, ChannelIo io, int slot) {
    final o = bandOffset(channel, io, slot);
    final b = ByteData.sublistView(bytes);
    return FilterBand.fromRaw(
      rawType: b.getInt8(o),
      gainDb: b.getFloat32(o + 1, Endian.little),
      freqHz: b.getFloat32(o + 5, Endian.little),
      q: b.getFloat32(o + 9, Endian.little),
    );
  }

  /// Writes [band] into a mutable image (used by simulators and tests).
  static void writeBand(Uint8List image, int channel, ChannelIo io, int slot, FilterBand band) {
    final o = bandOffset(channel, io, slot);
    ByteData.sublistView(image)
      ..setInt8(o, band.rawType)
      ..setFloat32(o + 1, band.gainDb, Endian.little)
      ..setFloat32(o + 5, band.freqHz, Endian.little)
      ..setFloat32(o + 9, band.q, Endian.little);
  }
}
