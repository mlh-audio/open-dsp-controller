/// Function codes of the amplifier UDP protocol (platform 005 / v118).
///
/// Platform 106 (v119) uses the same codes as far as our documentation
/// goes, but its payload layouts are not confirmed; see the v119 adapter.
///
/// Only the codes used by the core engine are listed here; the full table is
/// in the project documentation.
abstract final class FunctionCode {
  /// Discovery: read request (status 2), usually sent as broadcast. The
  /// device answers with a 79-byte data frame (name, model text, raw info)
  /// and does not ACK the request.
  static const int discovery = 0;

  /// Heartbeat / telemetry: read request (status 2), 92-byte reply. Status 0
  /// or 1 gets no reply (v118 emulator).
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

  // Limiter commands. Header: channel, io = output. Bodies little-endian.
  static const int rmsAttack = 37; // int16 ms
  static const int rmsRelease = 38; // one byte, unit not documented
  static const int rmsThreshold = 39; // float32 Vrms
  static const int peakHold = 40; // int16 ms
  static const int peakDecay = 41; // int16 ms
  static const int peakThreshold = 42; // float32 Vp
  static const int rmsBypass = 46; // one byte
  static const int peakBypass = 47; // one byte

  /// Output mode Low-Z / 70 V / 100 V as a single command. The v118 adapter
  /// never sends it: our documentation shows the single command writing a
  /// wrong gain for 70 V and 100 V, while the same setting through a full
  /// preset import is correct.
  static const int outputMode = 49;

  /// Preset save / recall / delete (first body byte selects the operation).
  static const int preset = 59;

  /// Full 10-band EQ block. The core engine never sends this for group EQ,
  /// because it would also overwrite the high-pass (slot 0) and low-pass
  /// (slot 9) of every member.
  static const int eqBlock = 52;

  /// Newer platform only [static analysis, not run]: notice the device sends
  /// to other registered controllers while an import or FIR transfer is in
  /// progress.
  static const int promptMessage = 86;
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
