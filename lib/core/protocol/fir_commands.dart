import 'dart:typed_data';

import '../fir/fir_filter.dart';
import '../model/validation.dart';
import 'frame.dart';
import 'function_codes.dart';

/// Encoders for the FIR commands (functions 43 and 44). Header: channel =
/// output channel 0..3, io = output.
///
/// | Request | Status | Body | Evidence |
/// |---|---|---|---|
/// | load FIR | 1 | 2080 B (name + taps) | v118 emulator: stored, read back within 3e-8 |
/// | read FIR | 2 | none | both emulators: 2080 B reply |
/// | remove FIR | 6 | none | newer platform only [static]; ignored by the v118 emulator |
/// | FIR bypass | 1 | u8, 1 = bypassed | v118 emulator: stored at channel block +368 |
/// | read bypass | 2 | none | v118 emulator: 1 B reply, factory value 1 |
abstract final class FirCommands {
  /// Status value of the newer platform's "reset to pass-through" request.
  static const int statusRemove = 6;

  /// Function 43, status 1: load [filter] into output [channel]. Validates
  /// the filter (finite taps in the 8.24 range, ASCII name).
  static Command load(int channel, FirFilter filter) => Command(
    function: FunctionCode.fir,
    status: CommandStatus.write,
    channel: _ch(channel),
    io: ChannelIo.output.code,
    body: filter.encode(),
  );

  /// Function 43, status 2: read the FIR of output [channel].
  static Command read(int channel) => Command(
    function: FunctionCode.fir,
    status: CommandStatus.read,
    channel: _ch(channel),
    io: ChannelIo.output.code,
  );

  /// Function 43, status 6: newer platform only. The v118 adapter loads a
  /// unit impulse instead (see `V118Adapter.removeFir`).
  static Command remove(int channel) => Command(
    function: FunctionCode.fir,
    status: statusRemove,
    channel: _ch(channel),
    io: ChannelIo.output.code,
  );

  /// Function 44, status 1: FIR bypass of output [channel].
  static Command bypass(int channel, {required bool bypassed}) => Command(
    function: FunctionCode.firBypass,
    status: CommandStatus.write,
    channel: _ch(channel),
    io: ChannelIo.output.code,
    body: Uint8List.fromList([bypassed ? 1 : 0]),
  );

  static int _ch(int channel) {
    if (channel < 0 || channel > 3) throw ValidationException('FIR channel $channel out of 0..3');
    return channel;
  }
}
