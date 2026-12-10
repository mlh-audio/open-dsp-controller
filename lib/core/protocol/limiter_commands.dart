import 'dart:typed_data';

import '../model/float32.dart';
import '../model/validation.dart';
import 'frame.dart';
import 'function_codes.dart';

/// Encoders for the single limiter commands (function codes 37-42, 46, 47)
/// in the documented platform-005 (v118) layout.
///
/// The header addresses one output channel (`channel`, `io` = output). Every
/// encoder checks its value with [ChannelLimits] (placeholder ranges) and
/// refuses values that must never reach the wire (non-finite floats, values
/// that do not fit their storage type), even if the caller skipped
/// validation.
class LimiterCommands {
  const LimiterCommands({this.limits = const ChannelLimits()});

  final ChannelLimits limits;

  /// Code 37: RMS attack, int16 ms.
  Command rmsAttack(int channel, int attackMs) {
    limits.checkRmsLimiter(attackMs: attackMs);
    return _cmd(FunctionCode.rmsAttack, channel, _i16('attackMs', attackMs));
  }

  /// Code 38: RMS release, one byte (unit not documented).
  Command rmsRelease(int channel, int release) {
    limits.checkRmsLimiter(release: release);
    return _cmd(FunctionCode.rmsRelease, channel, _u8('release', release));
  }

  /// Code 39: RMS threshold, float32 Vrms.
  Command rmsThreshold(int channel, double vrms) {
    limits.checkRmsLimiter(thresholdVrms: vrms);
    return _cmd(FunctionCode.rmsThreshold, channel, _f32('thresholdVrms', vrms));
  }

  /// Code 46: RMS bypass, one byte (1 = bypassed).
  Command rmsBypass(int channel, bool bypass) =>
      _cmd(FunctionCode.rmsBypass, channel, Uint8List.fromList([bypass ? 1 : 0]));

  /// Code 40: peak hold, int16 ms.
  Command peakHold(int channel, int holdMs) {
    limits.checkPeakLimiter(holdMs: holdMs);
    return _cmd(FunctionCode.peakHold, channel, _i16('holdMs', holdMs));
  }

  /// Code 41: peak decay, int16 ms.
  Command peakDecay(int channel, int decayMs) {
    limits.checkPeakLimiter(decayMs: decayMs);
    return _cmd(FunctionCode.peakDecay, channel, _i16('decayMs', decayMs));
  }

  /// Code 42: peak threshold, float32 Vp.
  Command peakThreshold(int channel, double vp) {
    limits.checkPeakLimiter(thresholdVp: vp);
    return _cmd(FunctionCode.peakThreshold, channel, _f32('thresholdVp', vp));
  }

  /// Code 47: peak bypass, one byte (1 = bypassed).
  Command peakBypass(int channel, bool bypass) =>
      _cmd(FunctionCode.peakBypass, channel, Uint8List.fromList([bypass ? 1 : 0]));

  Command _cmd(int fn, int channel, Uint8List body) {
    limits.checkChannel(channel);
    return Command(
      function: fn,
      status: CommandStatus.write,
      channel: channel,
      io: ChannelIo.output.code,
      body: body,
    );
  }

  static Uint8List _i16(String name, int v) {
    if (v < -32768 || v > 32767) throw ValidationException('$name $v does not fit int16');
    return (ByteData(2)..setInt16(0, v, Endian.little)).buffer.asUint8List();
  }

  static Uint8List _u8(String name, int v) {
    if (v < 0 || v > 255) throw ValidationException('$name $v does not fit one byte');
    return Uint8List.fromList([v]);
  }

  static Uint8List _f32(String name, double v) {
    if (!v.isFinite) throw ValidationException('$name must be finite, got $v');
    if (!toFloat32(v).isFinite) throw ValidationException('$name $v overflows float32');
    return float32Bytes(v);
  }
}

/// Encoder for preset recall (function code 59).
///
/// Body: operation byte (2 = recall), slot byte, 32-byte name field (empty
/// on recall). Slots are counted from 0 on the wire. The number of slots is
/// not documented, so only the byte range is checked.
abstract final class PresetCommands {
  static const int opRecall = 2;
  static const int nameLength = 32;

  static Command recall(int slot) {
    if (slot < 0 || slot > 255) {
      throw ValidationException('preset slot $slot does not fit one byte');
    }
    final body = Uint8List(2 + nameLength)
      ..[0] = opRecall
      ..[1] = slot;
    return Command(function: FunctionCode.preset, status: CommandStatus.write, body: body);
  }
}
