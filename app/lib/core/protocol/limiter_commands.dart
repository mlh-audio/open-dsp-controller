import 'dart:typed_data';

import '../model/float32.dart';
import '../model/validation.dart';
import '../preset/scene_directory.dart';
import 'frame.dart';
import 'function_codes.dart';

/// Encoders for the single limiter commands (function codes 37-42, 46-48)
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

  /// Code 38: RMS release, one byte. A multiple of the attack time ("x
  /// attack" in the vendor software; newer-platform emulator range 2..32),
  /// not milliseconds.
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

  /// Code 48: RMS limiter auto flag, one byte (1 = auto). Newer platform
  /// only (emulator: 0 and 1 stored at channel block +67, other values
  /// dropped; the device does nothing else with it).
  Command rmsAuto(int channel, bool auto) =>
      _cmd(FunctionCode.rmsAuto, channel, Uint8List.fromList([auto ? 1 : 0]));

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

/// Encoders for the device's preset (scene) slots, function code 59.
///
/// Body: operation byte, slot byte, 32-byte name field (the scene name on
/// save, empty otherwise); 34 bytes for every operation. Slots are counted
/// from 0 on the wire.
///
/// | Op | Status | Meaning | Evidence (v118 emulator, own probes Dec 2026) |
/// |---|---|---|---|
/// | 0 | 2 | read the slot directory | 768 B = 24 x 32 B names, "Null" = empty |
/// | 1 | 0 | save current state + name in slot | name appears in the directory; device answers status 3 with the 34 B echoed |
/// | 2 | 1 | recall slot | state and scene name (2160) from the slot |
/// | 3 | 0 | clear names | resets the names of **all** slots to "Null", whatever slot is given; slot data stays |
/// | 4 | 2 | current scene name | 34 B: op, request byte 1, name |
///
/// Status per operation as another controller program sends it, observed
/// against the v118 emulator (Dec 2026): store and clear with status 0,
/// recall with status 1, directory read with status 2. Our own probes had
/// used status 1 for save and clear, which the emulator accepted too; the
/// observed statuses are used because they are what the firmware is
/// normally driven with. After a recall the emulator pushed a full sync
/// (function 27) on its own about 390 ms later. Confirm on a device.
///
/// There is no single-slot delete in the v118 firmware as far as probed
/// (operations 5-9 and 255 did nothing).
///
/// A read uses the operation byte of the request body. A read with an empty
/// body made the emulator reuse the previous request's bytes (no reply after
/// a save); every read here therefore sends the full 34-byte body.
abstract final class PresetCommands {
  static const int opDirectory = 0;
  static const int opSave = 1;
  static const int opRecall = 2;
  static const int opClearNames = 3;
  static const int opSceneName = 4;
  static const int nameLength = 32;

  static Command recall(int slot) => _cmd(opRecall, slot);

  /// Stores the device's current state in [slot] under [name].
  static Command save(int slot, String name) {
    ChannelLimits.checkText('scene name', name, nameLength);
    if (name.isEmpty || name == SceneDirectory.emptyName) {
      throw ValidationException('scene name must not be empty or "${SceneDirectory.emptyName}"');
    }
    return _cmd(opSave, slot, name: name, status: CommandStatus.store);
  }

  /// Resets the names of ALL slots (operation 3). The slot number in the
  /// body is ignored by the firmware (emulator).
  static Command clearAllNames() => _cmd(opClearNames, 0, status: CommandStatus.store);

  /// Factory reset (function 16, body [1]). Not used by any adapter yet.
  static Command factoryReset() => Command(
    function: FunctionCode.factoryReset,
    status: CommandStatus.write,
    body: Uint8List.fromList([1]),
  );

  /// Reads the slot directory (operation 0).
  static Command readDirectory() => _cmd(opDirectory, 0, status: CommandStatus.read);

  static Command _cmd(int op, int slot, {String name = '', int status = CommandStatus.write}) {
    if (slot < 0 || slot > 255) {
      throw ValidationException('preset slot $slot does not fit one byte');
    }
    final body = Uint8List(2 + nameLength)
      ..[0] = op
      ..[1] = slot
      ..setRange(2, 2 + name.length, name.codeUnits);
    return Command(function: FunctionCode.preset, status: status, body: body);
  }
}
