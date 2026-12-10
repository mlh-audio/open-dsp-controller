import 'dart:typed_data';

import '../model/device_parameter.dart';
import '../model/float32.dart';
import '../model/validation.dart';
import 'frame.dart';
import 'function_codes.dart';

/// Encoders for the single-value commands of milestone 7 in the documented
/// platform-005 (v118) layout.
///
/// Header fields follow what the v118 emulator sweep sent and read back:
///
/// | Code | Body | Header | Stored at (channel block / image) |
/// |---|---|---|---|
/// | 9 volume | f32 dB | channel, io | in +369, out +44 |
/// | 10 mute | u8, 0 = muted | channel, io | in 2192 + ch, out +48 |
/// | 12 matrix | f32 dB + u8 mute | channel = output, segment = input | +24 + 5 x input |
/// | 14 delay | f32 ms | channel, io | in +50, out +54 |
/// | 15 standby | u8, 1 = standby | - | 32 |
/// | 18 polarity | u8, 1 = inverted | channel | +58 |
/// | 36 channel bypass | u8, 1 = bypassed | channel, io | in +225, out +366 |
/// | 44 FIR bypass | u8, 1 = bypassed | channel, io = output | +368 |
/// | 69 noise gate | u8, 0 = on | channel, io = output | +373 |
/// | 72 load | f32 Ohm | channel | +374 |
///
/// Every encoder validates its value with [ChannelLimits] (placeholder
/// ranges) and refuses values that must never reach the wire (non-finite
/// floats, values outside their storage type), also when the caller skipped
/// validation.
class ParameterCommands {
  const ParameterCommands({this.limits = const ChannelLimits()});

  final ChannelLimits limits;

  /// Code 9: input or output volume in dB.
  Command volume(int channel, ChannelIo io, double db) {
    limits.checkVolume(db);
    return _ch(FunctionCode.volume, channel, io: io, body: _f32('volumeDb', db));
  }

  /// Code 10: input or output mute. The device stores 0 for muted.
  Command mute(int channel, ChannelIo io, {required bool muted}) =>
      _ch(FunctionCode.mute, channel, io: io, body: _u8(muted ? 0 : 1));

  /// Code 12: one matrix cell of [output], fed by [input]. The command
  /// always carries gain and mute together. Mute byte 1 = muted is
  /// [derived] from our own preset builder, not confirmed on hardware.
  Command matrix(int output, int input, {required double gainDb, required bool muted}) {
    limits.checkMatrixGain(gainDb);
    if (input < 0 || input >= 4) throw ValidationException('matrix input $input out of 0..3');
    return _ch(
      FunctionCode.matrix,
      output,
      segment: input,
      body: Uint8List.fromList([..._f32('matrixGainDb', gainDb), muted ? 1 : 0]),
    );
  }

  /// Code 14: input or output delay in ms.
  Command delay(int channel, ChannelIo io, double ms) {
    limits.checkDelay(ms);
    return _ch(FunctionCode.delay, channel, io: io, body: _f32('delayMs', ms));
  }

  /// Code 18: output polarity (the device state has no input polarity).
  Command polarity(int channel, {required bool inverted}) =>
      _ch(FunctionCode.polarity, channel, body: _u8(inverted ? 1 : 0));

  /// Code 36: bypass of the whole filter block of one channel side.
  Command channelBypass(int channel, ChannelIo io, {required bool bypassed}) =>
      _ch(FunctionCode.channelBypass, channel, io: io, body: _u8(bypassed ? 1 : 0));

  /// Code 69: noise gate on/off of an output. The device stores 0 for "on".
  Command noiseGate(int channel, {required bool enabled}) =>
      _ch(FunctionCode.noiseGate, channel, io: ChannelIo.output, body: _u8(enabled ? 0 : 1));

  /// Code 44: FIR bypass of an output, 1 = bypassed (factory value).
  /// v118 emulator: stored at channel block +368, read back via the image.
  Command firBypass(int channel, {required bool bypassed}) =>
      _ch(FunctionCode.firBypass, channel, io: ChannelIo.output, body: _u8(bypassed ? 1 : 0));

  /// Code 72: nominal load of an output in Ohm.
  Command load(int channel, double ohms) {
    limits.checkLoad(ohms);
    return _ch(FunctionCode.load, channel, body: _f32('loadOhms', ohms));
  }

  /// Code 15: standby of the whole amp (1 = standby).
  Command standby({required bool standby}) => Command(
    function: FunctionCode.standby,
    status: CommandStatus.write,
    body: _u8(standby ? 1 : 0),
  );

  /// Newer platform only, code 87: noise gate threshold in dB, one signed
  /// byte per output (stored at 2232 + channel of the 2687-byte state).
  /// Proven in the newer-platform emulator; the v118 adapter never sends it.
  Command noiseGateThreshold(int channel, int db) {
    limits.checkNoiseGateThreshold(db);
    if (db < -128 || db > 127) throw ValidationException('threshold $db does not fit a byte');
    return _ch(
      FunctionCode.noiseGateThreshold,
      channel,
      io: ChannelIo.output,
      body: Uint8List.fromList([db & 0xFF]),
    );
  }

  /// Checks [v] for [p] without sending anything: type and storage first
  /// ([ValidationException] instead of [ArgumentError]), then the range
  /// checks of the parameter's encoder. [current] is the state the value
  /// would go into (needed for matrix cells). Used by the live controller
  /// and by offline show-file edits.
  void validateValue(DeviceParameter p, Object v, Uint8List current) {
    final l = limits;
    // Type and storage checks first: encode throws ArgumentError.
    try {
      p.encode(v);
    } on ArgumentError catch (e) {
      throw ValidationException('${p.name}: ${e.message}');
    }
    switch (p.kind) {
      case ParameterKind.gainMatchingLevel:
        l.checkGainMatching((v as num).toDouble());
      case ParameterKind.gainMatchingDelay:
        l.checkGainMatchingDelay((v as num).toDouble());
      case ParameterKind.priorityThreshold:
        l.checkPriorityThreshold(v as int);
      case ParameterKind.sourceName || ParameterKind.speakerName || ParameterKind.sceneName:
        ChannelLimits.checkText(p.name, v as String, p.length);
      case ParameterKind.source ||
          ParameterKind.priorityFirst ||
          ParameterKind.prioritySecond ||
          ParameterKind.priorityBackup:
        // Source codes 0..2 follow the documented order analog / network
        // audio / AES [derived].
        if (v is! int || v < 0 || v > 2) {
          throw ValidationException('${p.name} must be a source code 0..2, got $v');
        }
      case ParameterKind.bridge:
        // Raw byte: only "off" (0) and the value 1 are offered until the
        // meaning of other values is known.
        if (v is! int || v < 0 || v > 1) {
          throw ValidationException('${p.name} must be 0 or 1, got $v');
        }
      case _ when p.writePath == WritePath.singleCommand:
        // Builds the command once against an empty state, which runs the
        // encoder's own range checks.
        forParameter(p, v, current);
      default:
        break;
    }
  }

  /// The single command that sets [parameter] to [value]. [current] is the
  /// device state the command is planned against; matrix commands take the
  /// other half of the cell (gain or mute) from it.
  ///
  /// Throws [ArgumentError] for parameters without a single command and
  /// [ValidationException] for values outside the limits.
  Command forParameter(DeviceParameter parameter, Object value, Uint8List current) {
    final ch = parameter.channel;
    final io = parameter.io;
    return switch (parameter.kind) {
      ParameterKind.volume => volume(ch!, io!, _double(value)),
      ParameterKind.mute => mute(ch!, io!, muted: _bool(value)),
      ParameterKind.delay => delay(ch!, io!, _double(value)),
      ParameterKind.channelBypass => channelBypass(ch!, io!, bypassed: _bool(value)),
      ParameterKind.matrixGain => matrix(
        ch!,
        parameter.index!,
        gainDb: _double(value),
        muted: DeviceParameter.matrixMute(ch, parameter.index!).decode(current) as bool,
      ),
      ParameterKind.matrixMute => matrix(
        ch!,
        parameter.index!,
        gainDb: _storedGain(DeviceParameter.matrixGain(ch, parameter.index!), current),
        muted: _bool(value),
      ),
      ParameterKind.polarity => polarity(ch!, inverted: _bool(value)),
      ParameterKind.noiseGate => noiseGate(ch!, enabled: _bool(value)),
      ParameterKind.noiseGateThreshold => noiseGateThreshold(ch!, _intValue(value)),
      ParameterKind.firBypass => firBypass(ch!, bypassed: _bool(value)),
      ParameterKind.load => load(ch!, _double(value)),
      ParameterKind.standby => standby(standby: _bool(value)),
      _ => throw ArgumentError.value(parameter, 'parameter', 'has no single command'),
    };
  }

  /// The matrix gain stored on the device, sent again with a mute change.
  /// A stored value outside the limits (for example a factory -100 dB) is
  /// refused: sending it would be a write the user never asked for.
  double _storedGain(DeviceParameter p, Uint8List current) {
    final v = p.decode(current) as double;
    if (!v.isFinite) {
      throw ValidationException('stored matrix gain is not finite; set the gain first');
    }
    return v;
  }

  Command _ch(int fn, int channel, {ChannelIo? io, int segment = 0, required Uint8List body}) {
    limits.checkChannel(channel);
    return Command(
      function: fn,
      status: CommandStatus.write,
      channel: channel,
      segment: segment,
      io: io?.code ?? 0,
      body: body,
    );
  }

  static Uint8List _u8(int v) => Uint8List.fromList([v]);

  static Uint8List _f32(String name, double v) {
    if (!v.isFinite) throw ValidationException('$name must be finite, got $v');
    if (!toFloat32(v).isFinite) throw ValidationException('$name $v overflows float32');
    return float32Bytes(v);
  }

  static double _double(Object v) =>
      v is num ? v.toDouble() : throw ValidationException('expected a number, got $v');

  static int _intValue(Object v) =>
      v is int ? v : throw ValidationException('expected an integer, got $v');

  static bool _bool(Object v) =>
      v is bool ? v : throw ValidationException('expected a bool, got $v');
}
