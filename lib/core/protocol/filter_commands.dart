import 'dart:typed_data';

import '../model/filter_band.dart';
import '../model/float32.dart';
import '../model/validation.dart';
import 'frame.dart';
import 'function_codes.dart';

/// Encoders for single-band filter writes (function codes 30-34).
///
/// The header addresses one band: `channel`, `segment` = slot, `io`. Bodies
/// are little-endian. As a last line of defence every encoder refuses values
/// that must never reach the wire (non-finite floats, slots outside 0-9),
/// even if the caller skipped [FilterLimits].
abstract final class FilterCommands {
  /// Code 30: signed type byte. Disabled filters use `-type - 1`.
  static Command type({
    required int channel,
    required ChannelIo io,
    required int slot,
    required int rawType,
  }) {
    if (rawType < -128 || rawType > 127) {
      throw ValidationException('raw filter type $rawType does not fit a signed byte');
    }
    return _cmd(FunctionCode.filterType, channel, io, slot, Uint8List.fromList([rawType & 0xFF]));
  }

  /// Code 31: boost (gain) in dB, float32.
  static Command boost({
    required int channel,
    required ChannelIo io,
    required int slot,
    required double gainDb,
  }) => _cmd(FunctionCode.filterBoost, channel, io, slot, _f32('gainDb', gainDb));

  /// Code 32: centre/corner frequency in Hz, float32.
  static Command freq({
    required int channel,
    required ChannelIo io,
    required int slot,
    required double freqHz,
  }) => _cmd(FunctionCode.filterFreq, channel, io, slot, _f32('freqHz', freqHz));

  /// Code 33: frequency then boost, two float32 values.
  static Command freqBoost({
    required int channel,
    required ChannelIo io,
    required int slot,
    required double freqHz,
    required double gainDb,
  }) => _cmd(
    FunctionCode.filterFreqBoost,
    channel,
    io,
    slot,
    Uint8List.fromList([..._f32('freqHz', freqHz), ..._f32('gainDb', gainDb)]),
  );

  /// Code 34: Q, float32.
  static Command q({
    required int channel,
    required ChannelIo io,
    required int slot,
    required double q,
  }) => _cmd(FunctionCode.filterQ, channel, io, slot, _f32('q', q));

  static Uint8List _f32(String name, double v) {
    if (!v.isFinite) throw ValidationException('$name must be finite, got $v');
    if (!toFloat32(v).isFinite) {
      throw ValidationException('$name $v overflows float32');
    }
    return float32Bytes(v);
  }

  static Command _cmd(int fn, int channel, ChannelIo io, int slot, Uint8List body) {
    if (slot < 0 || slot >= filterSlotCount) {
      throw ValidationException('slot $slot out of range 0..${filterSlotCount - 1}');
    }
    if (channel < 0 || channel > 255) {
      throw ValidationException('channel $channel does not fit the header byte');
    }
    return Command(
      function: fn,
      status: CommandStatus.write,
      channel: channel,
      segment: slot,
      io: io.code,
      body: body,
    );
  }
}
