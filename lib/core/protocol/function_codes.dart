/// Function codes of the amplifier UDP protocol (platform 005 / v118).
///
/// Only the codes used by the core engine are listed here; the full table is
/// in the project documentation.
abstract final class FunctionCode {
  static const int discovery = 0;
  static const int heartbeat = 6;
  static const int volume = 9;
  static const int mute = 10;

  /// Sync: full device state (.sd image). Status 2 reads it, status 1 imports.
  static const int sync = 27;

  static const int filterType = 30;
  static const int filterBoost = 31;
  static const int filterFreq = 32;
  static const int filterFreqBoost = 33;
  static const int filterQ = 34;

  /// Full 10-band EQ block. The core engine never sends this for group EQ,
  /// because it would also overwrite the high-pass (slot 0) and low-pass
  /// (slot 9) of every member.
  static const int eqBlock = 52;
}

/// Header status byte.
abstract final class CommandStatus {
  static const int write = 1;
  static const int read = 2;
}

/// Header io byte.
enum ChannelIo {
  input(0),
  output(1);

  const ChannelIo(this.code);
  final int code;
}
