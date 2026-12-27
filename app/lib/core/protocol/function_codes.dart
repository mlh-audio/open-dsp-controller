/// Function codes of the amplifier UDP protocol (platform 005 / v118).
///
/// Platform 106 (v119) uses the same codes and payloads (header byte 1 is
/// the function code; proven in its emulator), plus [noiseGateThreshold]
/// and [promptMessage]; see the v119 adapter.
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

  /// Matrix cell: channel = output, segment = input, body f32 dB + mute byte.
  static const int matrix = 12;
  static const int delay = 14;

  /// Device-wide standby, one byte.
  static const int standby = 15;

  /// Output polarity, one byte (1 = inverted).
  static const int polarity = 18;

  /// Sync: full device state (.sd image). Status 2 reads it, status 1 imports.
  static const int sync = 27;

  /// Factory reset, body one byte (1). Observed from another controller
  /// program against the v118 emulator: the device answers about 660 ms
  /// later with a full sync (status 3). Confirm on a device.
  static const int factoryReset = 16;

  static const int filterType = 30;
  static const int filterBoost = 31;
  static const int filterFreq = 32;
  static const int filterFreqBoost = 33;
  static const int filterQ = 34;

  /// Bypass of a channel's whole filter block, one byte.
  static const int channelBypass = 36;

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

  /// FIR of one output: 32-byte name + 512 float32 taps (2080 bytes).
  /// Status 1 loads, status 2 reads, status 6 resets (newer platform only).
  static const int fir = 43;

  /// FIR bypass of one output, one byte (1 = bypassed, factory value).
  static const int firBypass = 44;

  /// Device scenes (preset slots). The first body byte selects the
  /// operation, see `PresetCommands`; a read (status 2) with operation 0
  /// returns the slot directory.
  static const int preset = 59;

  /// Noise gate on/off of an output, one byte (0 = on).
  static const int noiseGate = 69;

  /// Nominal load of an output, float32 Ohm.
  static const int load = 72;

  /// Newer platform only: noise gate threshold, one signed byte in dB.
  static const int noiseGateThreshold = 87;

  /// Full 10-band EQ block. The core engine never sends this for group EQ,
  /// because it would also overwrite the high-pass (slot 0) and low-pass
  /// (slot 9) of every member.
  static const int eqBlock = 52;

  /// Newer platform only [static analysis, not run]: notice the device sends
  /// to other registered controllers while an import or FIR transfer is in
  /// progress. (Name in the vendor software: prompt message.) Other change
  /// notices reuse the function code of the write that caused them.
  static const int promptMessage = 86;

  // ---------------------------------------------------------------------------
  // Newer platform single commands. Proven by write + read-back in the
  // newer-platform emulator and partly by the vendor software's packets
  // against it (E1 analysis, Dec 2026). The firmware does not check body
  // lengths: every encoder sends the exact size (workaround).

  /// Rotary encoder / display lock, global, one byte (1 = locked).
  static const int rotaryLock = 17;

  /// Input source of a channel, one byte 0..3.
  static const int source = 11;

  /// Gain matching of one input source: segment = source (0 analog,
  /// 1 network audio, 2 AES), body float32 dB + float32 ms.
  static const int gainMatching = 62;

  /// Source name (io = input) or speaker name (io = output), 16 bytes.
  static const int channelName = 77;

  /// Customer name of the device (the vendor software's "Name" column),
  /// 32 bytes. Not part of the state image; read back with status 2.
  static const int customerName = 60;

  /// Analog input feeding a channel, one byte 0..3.
  static const int analogInput = 79;

  /// Bridge mode of an output pair: channel = pair (0 = outputs 1+2,
  /// 1 = outputs 3+4), one byte 0/1 (other values are not stored). Both
  /// platforms (E2 analysis, emulators): same state byte and DSP word as an
  /// import. 0 = bridged, 1 = stereo [derived]; a state can also hold 2 =
  /// parallel.
  static const int bridge = 50;

  /// Input priorities of a channel: first, second, backup, threshold (s8).
  static const int priorities = 80;

  /// RMS limiter auto flag, one byte 0/1.
  static const int rmsAuto = 48;

  // Dynamic EQ: segment = band 0..3, see `DynamicEqCommands`.
  static const int deqAttack = 19;
  static const int deqHold = 20;
  static const int deqRelease = 21;
  static const int deqPoints = 22;
  static const int deqKnee = 23;
  static const int deqBypass = 24;
  static const int deqBlock = 53;

  /// Identify ("wink"). Status 0 sets the state from the body (0/1),
  /// status 1 toggles it, status 2 reads it (one byte).
  static const int identify = 83;

  /// Device info, read only (93 bytes: IP, MAC, serial, name, run time,
  /// identifier). A write is a factory function that overwrites serial and
  /// run time: this app never sends one.
  static const int deviceInfo = 71;

  /// Network setup: status 2 reads 23 bytes, status 1 writes them (the
  /// device takes a write only if its MAC matches the body).
  static const int networkConfig = 4;
}

/// Header status byte.
abstract final class CommandStatus {
  /// Status 0. Used for scene store and "clear all names" (function 59,
  /// operations 1 and 3); the device answers a store with a status 3 frame
  /// that echoes the 34-byte body. Observed from another controller
  /// program against the emulator; confirm on a device.
  static const int store = 0;

  /// Status 0 with a value body: "set to this value" where status 1
  /// toggles (identify, function 83; newer-platform emulator).
  static const int assign = 0;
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
