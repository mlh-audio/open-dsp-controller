import 'dart:convert';
import 'dart:typed_data';

import '../platform/device_identity.dart';
import '../protocol/function_codes.dart';
import 'filter_band.dart';
import 'sd_v118.dart';

/// How a parameter can be changed by this app.
enum WritePath {
  /// One documented single command, verified by reading the state back.
  singleCommand,

  /// No single command is documented (or the documented one is known to
  /// misbehave). The value is changed by reading the full state, editing it
  /// and importing it again with verification: a workaround with the cost of
  /// a full import (device locked for about a second, peak limiters
  /// unverified afterwards).
  stateImport,

  /// Shown only. Written by their own engines (filters, limiters, output
  /// mode) or not at all.
  readOnly,
}

/// How well the meaning of a parameter's bytes is backed by our
/// documentation. Mirrors the tags of the project reports.
enum Evidence {
  /// Write + read-back observed in an emulator run of the real firmware.
  provenEmulator,

  /// Read from the documented layout or the vendor software, not run.
  documented,

  /// Plausible reading (for example the meaning of a byte value); needs a
  /// device check.
  derived,
}

/// What a parameter is. Together with channel and index this names one
/// value of the device state.
enum ParameterKind {
  // Per channel, input and output side.
  volume,
  mute,
  delay,
  channelBypass,

  // Per output channel: matrix cell (index = input 0..3).
  matrixGain,
  matrixMute,

  // Per output channel.
  polarity,
  noiseGate,
  load,
  outputMode,
  firBypass,
  speakerName,

  /// Newer platform only: noise gate threshold in dB (signed byte at
  /// 2232 + channel of the 2687-byte state; single command 87).
  noiseGateThreshold,

  // Per input channel.
  source,
  sourceName,

  /// index = source 0..2 (analog, network audio, AES in the documented order).
  gainMatchingLevel,
  gainMatchingDelay,
  priorityFirst,
  prioritySecond,

  /// Backup on (1) or off (0), not a source code.
  priorityBackup,
  priorityThreshold,

  // Filters (index = slot 0..9) and limiter fields.
  filterBand,
  rmsAttack,
  rmsRelease,
  rmsThreshold,
  rmsBypass,
  peakHold,
  peakDecay,
  peakThreshold,
  peakBypass,

  /// RMS limiter "auto" flag (byte +67 of the channel block; 1 = auto).
  /// Newer-platform emulator: the device only stores it, the vendor
  /// software then sets attack 16 ms and release 16 itself. Written by the
  /// limiter engine (`LimiterTarget.rmsAuto`).
  rmsAuto,

  /// Selected analog input 0..3 of a channel (2196 + channel). The vendor
  /// software labels them "Analog-1..4"; the firmware writes any byte into
  /// the DSP input mux unchecked (newer-platform emulator).
  analogInput,

  /// Amplifier gain in dB per output (2216 + 4 x channel), set by the device
  /// from its power class. Read only. The newer platform's gain command (8)
  /// does store it (limited to 27..45 dB, emulator), but whether it survives
  /// a restart and what the limiters make of it is not checked, so the app
  /// does not send it.
  amplifierGain,

  // Dynamic EQ of a channel (block at +410, 105 bytes). index = band 0..3
  // (crossover: 0..2). The firmware ignores the header io; it does not
  // check the band index (see `DynamicEqCommands`).
  deqAttack,
  deqHold,
  deqRelease,
  deqKnee,

  /// Four float32 values per band that the firmware turns into a level ->
  /// gain table, see [DynamicEqLimits.checkPoints].
  deqPoints,

  /// Three float32 crossover frequencies; stored by the block command 53
  /// only, no DSP write seen in the emulator. Read only.
  deqCrossover,

  /// One byte for the whole block, 1 = bypassed (factory state). Every
  /// value is stored by the firmware.
  deqBypass,

  // Device-wide.
  standby,
  rotaryLock,

  /// index = pair (0 = outputs 1+2, 1 = outputs 3+4).
  bridge,
  sceneName,
}

/// One value of the device state image: where it is stored, how it is
/// decoded, and how it can be written.
///
/// Values are plain Dart objects: `double` (float32 fields), `int`, `bool`,
/// `String` (fixed Latin-1 fields) or [FilterBand]. Comparison is always
/// done on the stored bytes ([bytesIn] / [encode]), so float rounding and
/// NaN payloads never produce false differences.
///
/// The model covers platform 005 (v118) images. The newer platform keeps
/// the same first 2232 bytes; its extra fields come with its adapter.
class DeviceParameter {
  const DeviceParameter._(this.kind, {this.channel, this.io, this.index});

  // -- Per channel ------------------------------------------------------------

  factory DeviceParameter.volume(int channel, ChannelIo io) =>
      DeviceParameter._(ParameterKind.volume, channel: _ch(channel), io: io);
  factory DeviceParameter.mute(int channel, ChannelIo io) =>
      DeviceParameter._(ParameterKind.mute, channel: _ch(channel), io: io);
  factory DeviceParameter.delay(int channel, ChannelIo io) =>
      DeviceParameter._(ParameterKind.delay, channel: _ch(channel), io: io);
  factory DeviceParameter.channelBypass(int channel, ChannelIo io) =>
      DeviceParameter._(ParameterKind.channelBypass, channel: _ch(channel), io: io);

  /// Matrix cell of output [output] fed by input [input].
  factory DeviceParameter.matrixGain(int output, int input) => DeviceParameter._(
    ParameterKind.matrixGain,
    channel: _ch(output),
    io: ChannelIo.output,
    index: _idx(input, 4, 'input'),
  );
  factory DeviceParameter.matrixMute(int output, int input) => DeviceParameter._(
    ParameterKind.matrixMute,
    channel: _ch(output),
    io: ChannelIo.output,
    index: _idx(input, 4, 'input'),
  );

  factory DeviceParameter.polarity(int channel) =>
      DeviceParameter._(ParameterKind.polarity, channel: _ch(channel), io: ChannelIo.output);
  factory DeviceParameter.noiseGate(int channel) =>
      DeviceParameter._(ParameterKind.noiseGate, channel: _ch(channel), io: ChannelIo.output);
  factory DeviceParameter.load(int channel) =>
      DeviceParameter._(ParameterKind.load, channel: _ch(channel), io: ChannelIo.output);
  factory DeviceParameter.outputMode(int channel) =>
      DeviceParameter._(ParameterKind.outputMode, channel: _ch(channel), io: ChannelIo.output);
  factory DeviceParameter.firBypass(int channel) =>
      DeviceParameter._(ParameterKind.firBypass, channel: _ch(channel), io: ChannelIo.output);

  /// Newer platform only (see [ParameterKind.noiseGateThreshold]).
  factory DeviceParameter.noiseGateThreshold(int channel) => DeviceParameter._(
    ParameterKind.noiseGateThreshold,
    channel: _ch(channel),
    io: ChannelIo.output,
  );
  factory DeviceParameter.speakerName(int channel) =>
      DeviceParameter._(ParameterKind.speakerName, channel: _ch(channel), io: ChannelIo.output);

  factory DeviceParameter.source(int channel) =>
      DeviceParameter._(ParameterKind.source, channel: _ch(channel), io: ChannelIo.input);
  factory DeviceParameter.sourceName(int channel) =>
      DeviceParameter._(ParameterKind.sourceName, channel: _ch(channel), io: ChannelIo.input);
  factory DeviceParameter.gainMatchingLevel(int channel, int source) => DeviceParameter._(
    ParameterKind.gainMatchingLevel,
    channel: _ch(channel),
    io: ChannelIo.input,
    index: _idx(source, 3, 'source'),
  );
  factory DeviceParameter.gainMatchingDelay(int channel, int source) => DeviceParameter._(
    ParameterKind.gainMatchingDelay,
    channel: _ch(channel),
    io: ChannelIo.input,
    index: _idx(source, 3, 'source'),
  );
  factory DeviceParameter.priorityFirst(int channel) =>
      DeviceParameter._(ParameterKind.priorityFirst, channel: _ch(channel), io: ChannelIo.input);
  factory DeviceParameter.prioritySecond(int channel) =>
      DeviceParameter._(ParameterKind.prioritySecond, channel: _ch(channel), io: ChannelIo.input);
  factory DeviceParameter.priorityBackup(int channel) =>
      DeviceParameter._(ParameterKind.priorityBackup, channel: _ch(channel), io: ChannelIo.input);
  factory DeviceParameter.priorityThreshold(int channel) => DeviceParameter._(
    ParameterKind.priorityThreshold,
    channel: _ch(channel),
    io: ChannelIo.input,
  );

  /// Analog input (0..3) feeding [channel] (see [ParameterKind.analogInput]).
  factory DeviceParameter.analogInput(int channel) =>
      DeviceParameter._(ParameterKind.analogInput, channel: _ch(channel), io: ChannelIo.input);

  /// Amplifier gain of output [channel] (read only).
  factory DeviceParameter.amplifierGain(int channel) =>
      DeviceParameter._(ParameterKind.amplifierGain, channel: _ch(channel), io: ChannelIo.output);

  /// One field of a channel's dynamic EQ. [kind] must be one of
  /// [deqKinds]; [band] is 0..3 (0..2 for [ParameterKind.deqCrossover]) and
  /// null for [ParameterKind.deqBypass].
  factory DeviceParameter.deq(ParameterKind kind, int channel, [int? band]) {
    if (!deqKinds.contains(kind)) throw ArgumentError.value(kind, 'kind', 'not a dynamic EQ field');
    if (kind == ParameterKind.deqBypass) {
      if (band != null) throw ArgumentError.value(band, 'band', 'bypass is one byte per channel');
      return DeviceParameter._(kind, channel: _ch(channel), io: ChannelIo.output);
    }
    if (band == null) throw ArgumentError.notNull('band');
    final count = kind == ParameterKind.deqCrossover ? deqCrossoverCount : deqBandCount;
    return DeviceParameter._(
      kind,
      channel: _ch(channel),
      io: ChannelIo.output,
      index: _idx(band, count, 'band'),
    );
  }

  factory DeviceParameter.filterBand(int channel, ChannelIo io, int slot) => DeviceParameter._(
    ParameterKind.filterBand,
    channel: _ch(channel),
    io: io,
    index: _idx(slot, filterSlotCount, 'slot'),
  );

  /// One limiter field of an output channel. [kind] must be one of the
  /// `rms*` / `peak*` kinds.
  factory DeviceParameter.limiter(ParameterKind kind, int channel) {
    if (!limiterKinds.contains(kind)) throw ArgumentError.value(kind, 'kind', 'not a limiter');
    return DeviceParameter._(kind, channel: _ch(channel), io: ChannelIo.output);
  }

  /// The same field on channel [channel] (same kind, io and index); for
  /// copying a channel's settings to another channel. Device-wide
  /// parameters have no channel and are refused.
  DeviceParameter onChannel(int channel) {
    if (this.channel == null) throw ArgumentError('$name has no channel');
    return DeviceParameter._(kind, channel: _ch(channel), io: io, index: index);
  }

  // -- Device-wide ------------------------------------------------------------

  static const DeviceParameter standby = DeviceParameter._(ParameterKind.standby);
  static const DeviceParameter rotaryLock = DeviceParameter._(ParameterKind.rotaryLock);
  static const DeviceParameter sceneName = DeviceParameter._(ParameterKind.sceneName);
  factory DeviceParameter.bridge(int pair) =>
      DeviceParameter._(ParameterKind.bridge, index: _idx(pair, 2, 'pair'));

  static const Set<ParameterKind> limiterKinds = {
    ParameterKind.rmsAttack,
    ParameterKind.rmsRelease,
    ParameterKind.rmsThreshold,
    ParameterKind.rmsBypass,
    ParameterKind.peakHold,
    ParameterKind.peakDecay,
    ParameterKind.peakThreshold,
    ParameterKind.peakBypass,
    ParameterKind.rmsAuto,
  };

  static const Set<ParameterKind> deqKinds = {
    ParameterKind.deqAttack,
    ParameterKind.deqHold,
    ParameterKind.deqRelease,
    ParameterKind.deqKnee,
    ParameterKind.deqPoints,
    ParameterKind.deqCrossover,
    ParameterKind.deqBypass,
  };

  /// Bands of the dynamic EQ. The firmware does not check the band index of
  /// its single commands: band 4 and above land in the next channel's
  /// block (newer-platform emulator). Workaround: never more than this.
  static const int deqBandCount = 4;
  static const int deqCrossoverCount = 3;

  /// Offset of the dynamic EQ block in a channel block, and its length.
  static const int deqBlockOffset = 410;
  static const int deqBlockLength = 105;

  /// Kinds only the newer platform writes with a single command of its own
  /// (newer-platform emulator, write + read-back; E1 analysis Dec 2026).
  /// On v118 they keep [writePath].
  static const Set<ParameterKind> newerPlatformSingleCommands = {
    ParameterKind.priorityFirst,
    ParameterKind.prioritySecond,
    ParameterKind.priorityBackup,
    ParameterKind.priorityThreshold,
    ParameterKind.deqAttack,
    ParameterKind.deqHold,
    ParameterKind.deqRelease,
    ParameterKind.deqKnee,
    ParameterKind.deqPoints,
    ParameterKind.deqBypass,
  };

  static const int channelCount = SdImageV118.channelCount;

  final ParameterKind kind;
  final int? channel;
  final ChannelIo? io;
  final int? index;

  // -- Layout -----------------------------------------------------------------

  int get _c => SdImageV118.channelBase + channel! * SdImageV118.channelStride;

  /// Offset of the newer platform's noise gate thresholds (one signed byte
  /// per output after the v118 layout).
  static const int noiseGateThresholdBase = 2232;

  /// True for parameters that exist only in the newer platform's 2687-byte
  /// state.
  bool get newerPlatformOnly => kind == ParameterKind.noiseGateThreshold;

  /// Byte offset in the state image (2232 bytes for v118; the newer
  /// platform's 2687 bytes start with the same layout).
  int get offset => switch (kind) {
    ParameterKind.volume => _c + (io == ChannelIo.input ? 369 : 44),
    ParameterKind.mute => io == ChannelIo.input ? 2192 + channel! : _c + 48,
    ParameterKind.delay => _c + (io == ChannelIo.input ? 50 : 54),
    ParameterKind.channelBypass => _c + (io == ChannelIo.input ? 225 : 366),
    ParameterKind.matrixGain => _c + 24 + index! * 5,
    ParameterKind.matrixMute => _c + 28 + index! * 5,
    ParameterKind.polarity => _c + 58,
    ParameterKind.noiseGate => _c + 373,
    ParameterKind.load => _c + 374,
    ParameterKind.outputMode => _c + 367,
    ParameterKind.firBypass => _c + 368,
    ParameterKind.speakerName => _c + 394,
    ParameterKind.noiseGateThreshold => noiseGateThresholdBase + channel!,
    ParameterKind.source => _c + 49,
    ParameterKind.sourceName => _c + 378,
    ParameterKind.gainMatchingLevel => _c + index! * 8,
    ParameterKind.gainMatchingDelay => _c + index! * 8 + 4,
    ParameterKind.priorityFirst => 2200 + channel! * 4,
    ParameterKind.prioritySecond => 2201 + channel! * 4,
    ParameterKind.priorityBackup => 2202 + channel! * 4,
    ParameterKind.priorityThreshold => 2203 + channel! * 4,
    ParameterKind.filterBand => SdImageV118.bandOffset(channel!, io!, index!),
    ParameterKind.rmsAttack => _c + 59,
    ParameterKind.rmsRelease => _c + 61,
    ParameterKind.rmsThreshold => _c + 62,
    ParameterKind.rmsBypass => _c + 66,
    ParameterKind.peakHold => _c + 72,
    ParameterKind.peakDecay => _c + 74,
    ParameterKind.peakThreshold => _c + 76,
    ParameterKind.peakBypass => _c + 80,
    ParameterKind.rmsAuto => _c + 67,
    ParameterKind.analogInput => 2196 + channel!,
    ParameterKind.amplifierGain => 2216 + channel! * 4,
    ParameterKind.deqAttack => _c + deqBlockOffset + index! * 2,
    ParameterKind.deqHold => _c + deqBlockOffset + 8 + index! * 2,
    ParameterKind.deqRelease => _c + deqBlockOffset + 16 + index! * 2,
    ParameterKind.deqKnee => _c + deqBlockOffset + 24 + index!,
    ParameterKind.deqPoints => _c + deqBlockOffset + 28 + index! * 16,
    ParameterKind.deqCrossover => _c + deqBlockOffset + 92 + index! * 4,
    ParameterKind.deqBypass => _c + deqBlockOffset + 104,
    ParameterKind.standby => 32,
    ParameterKind.rotaryLock => 33,
    ParameterKind.bridge => 34 + index!,
    ParameterKind.sceneName => 2160,
  };

  /// Number of stored bytes.
  int get length => switch (kind) {
    ParameterKind.volume ||
    ParameterKind.delay ||
    ParameterKind.matrixGain ||
    ParameterKind.load ||
    ParameterKind.gainMatchingLevel ||
    ParameterKind.gainMatchingDelay ||
    ParameterKind.rmsThreshold ||
    ParameterKind.peakThreshold ||
    ParameterKind.amplifierGain ||
    ParameterKind.deqCrossover => 4,
    ParameterKind.rmsAttack ||
    ParameterKind.peakHold ||
    ParameterKind.peakDecay ||
    ParameterKind.deqAttack ||
    ParameterKind.deqHold ||
    ParameterKind.deqRelease => 2,
    ParameterKind.deqPoints => 16,
    ParameterKind.sourceName || ParameterKind.speakerName => 16,
    ParameterKind.sceneName => 32,
    // Type byte + 3 floats; the reset byte after it is not part of the band.
    ParameterKind.filterBand => 13,
    _ => 1,
  };

  /// How this app writes the parameter on a device of generation [g]: the
  /// newer platform has single commands for [newerPlatformSingleCommands];
  /// everything else follows [writePath].
  WritePath writePathOn(PlatformGeneration g) =>
      g == PlatformGeneration.v119 && newerPlatformSingleCommands.contains(kind)
      ? WritePath.singleCommand
      : writePath;

  /// How the v118 platform writes the parameter (see [writePathOn] for the
  /// newer platform).
  WritePath get writePath => switch (kind) {
    ParameterKind.volume ||
    ParameterKind.mute ||
    ParameterKind.delay ||
    ParameterKind.channelBypass ||
    ParameterKind.matrixGain ||
    ParameterKind.matrixMute ||
    ParameterKind.polarity ||
    ParameterKind.noiseGate ||
    ParameterKind.load ||
    ParameterKind.firBypass ||
    ParameterKind.noiseGateThreshold ||
    ParameterKind.standby ||
    // Filter bands: codes 30-34, only the fields that differ (U4).
    ParameterKind.filterBand ||
    // Single commands of both platforms. On the older platform the emulator
    // sweep (E2 analysis, Dec 2026) shows the same state image, DSP words
    // and EEPROM bytes as a full import of the same value. The rotary lock
    // is not taken from an import there at all (finding E2E-3).
    ParameterKind.source ||
    ParameterKind.sourceName ||
    ParameterKind.speakerName ||
    ParameterKind.gainMatchingLevel ||
    ParameterKind.gainMatchingDelay ||
    ParameterKind.rotaryLock ||
    ParameterKind.analogInput ||
    ParameterKind.bridge => WritePath.singleCommand,
    // The older platform stores the priorities but never reads them (E2):
    // no single command, import only. The app does not offer them there.
    ParameterKind.priorityFirst ||
    ParameterKind.prioritySecond ||
    ParameterKind.priorityBackup ||
    ParameterKind.priorityThreshold => WritePath.stateImport,
    // Scene name: the name of the last recalled device scene, set by the
    // firmware on recall (the newer platform writes its own text on
    // import). Shown only.
    // Output mode has its own adapter path (setOutputMode); limiters have
    // their own engine.
    _ => WritePath.readOnly,
  };

  /// Evidence for the storage location and the meaning of the value.
  Evidence get evidence => switch (kind) {
    // Single write + read-back in the v118 emulator sweep.
    ParameterKind.volume ||
    ParameterKind.delay ||
    ParameterKind.channelBypass ||
    ParameterKind.matrixGain ||
    ParameterKind.polarity ||
    ParameterKind.load ||
    ParameterKind.standby ||
    ParameterKind.filterBand ||
    ParameterKind.rmsAttack ||
    ParameterKind.rmsRelease ||
    ParameterKind.rmsThreshold ||
    ParameterKind.rmsBypass ||
    ParameterKind.peakHold ||
    ParameterKind.peakDecay ||
    ParameterKind.peakThreshold ||
    ParameterKind.peakBypass ||
    ParameterKind.noiseGate ||
    ParameterKind.firBypass ||
    ParameterKind.noiseGateThreshold ||
    ParameterKind.mute ||
    // Newer-platform emulator, single write + read-back (E1, Dec 2026).
    ParameterKind.rmsAuto ||
    ParameterKind.analogInput ||
    ParameterKind.amplifierGain ||
    ParameterKind.rotaryLock ||
    ParameterKind.sourceName ||
    ParameterKind.speakerName ||
    ParameterKind.gainMatchingLevel ||
    ParameterKind.gainMatchingDelay ||
    ParameterKind.deqAttack ||
    ParameterKind.deqHold ||
    ParameterKind.deqRelease ||
    ParameterKind.deqKnee ||
    ParameterKind.deqBypass => Evidence.provenEmulator,
    // Byte value meaning only from our own preset builder or field order.
    ParameterKind.matrixMute ||
    ParameterKind.source ||
    ParameterKind.priorityFirst ||
    ParameterKind.prioritySecond ||
    ParameterKind.priorityBackup ||
    ParameterKind.priorityThreshold ||
    ParameterKind.bridge ||
    // Stored as sent; the effect is not checked on an amp.
    ParameterKind.deqPoints ||
    ParameterKind.deqCrossover => Evidence.derived,
    _ => Evidence.documented,
  };

  /// True for functions the app keeps behind "unconfirmed functions" until
  /// a device check: the dynamic EQ (the vendor software shows none for the
  /// emulated model, so the meaning of its values is open).
  bool get unconfirmedFunction => deqKinds.contains(kind);

  /// Field name in the style of the preset codec's diff output.
  String get name {
    final ch = channel == null ? '' : '${io == ChannelIo.input ? 'in' : 'out'}${channel! + 1}.';
    final ix = index == null ? '' : '[$index]';
    return '$ch${kind.name}$ix';
  }

  // -- Values -----------------------------------------------------------------

  /// The stored bytes of this parameter in [image].
  Uint8List bytesIn(Uint8List image) => Uint8List.sublistView(image, offset, offset + length);

  /// Decodes the value stored in [image].
  Object decode(Uint8List image) => decodeBytes(bytesIn(image));

  /// Decodes [bytes] (exactly [length] bytes).
  Object decodeBytes(Uint8List bytes) {
    final b = ByteData.sublistView(bytes);
    return switch (kind) {
      ParameterKind.mute => b.getUint8(0) == 0, // true = muted (0 = muted)
      ParameterKind.noiseGate => b.getUint8(0) == 0, // true = gate on (0 = on)
      ParameterKind.matrixMute ||
      ParameterKind.polarity ||
      ParameterKind.channelBypass ||
      ParameterKind.rmsBypass ||
      ParameterKind.peakBypass ||
      ParameterKind.standby ||
      ParameterKind.rotaryLock ||
      ParameterKind.deqBypass => b.getUint8(0) != 0,
      ParameterKind.firBypass => b.getUint8(0) != 0,
      // 0xFF (erased EEPROM) reads as off.
      ParameterKind.rmsAuto => b.getUint8(0) == 1,
      ParameterKind.deqAttack ||
      ParameterKind.deqHold ||
      ParameterKind.deqRelease => b.getUint16(0, Endian.little),
      ParameterKind.deqPoints => List<double>.unmodifiable([
        for (var i = 0; i < 4; i++) b.getFloat32(i * 4, Endian.little),
      ]),
      ParameterKind.priorityThreshold || ParameterKind.noiseGateThreshold => b.getInt8(0),
      ParameterKind.rmsAttack ||
      ParameterKind.peakHold ||
      ParameterKind.peakDecay => b.getInt16(0, Endian.little),
      ParameterKind.sourceName ||
      ParameterKind.speakerName ||
      ParameterKind.sceneName => _text(bytes),
      ParameterKind.filterBand => FilterBand.fromRaw(
        rawType: b.getInt8(0),
        gainDb: b.getFloat32(1, Endian.little),
        freqHz: b.getFloat32(5, Endian.little),
        q: b.getFloat32(9, Endian.little),
      ),
      _ when length == 4 => b.getFloat32(0, Endian.little),
      _ => b.getUint8(0),
    };
  }

  /// Encodes [value] into the stored bytes. Throws [ArgumentError] if the
  /// value has the wrong type or does not fit the field; range checks are
  /// the job of `ChannelLimits`.
  Uint8List encode(Object value) {
    final out = Uint8List(length);
    final b = ByteData.sublistView(out);
    void flag(bool v, {bool zeroMeansTrue = false}) => b.setUint8(0, (v != zeroMeansTrue) ? 1 : 0);
    switch (kind) {
      case ParameterKind.mute:
        flag(_bool(value), zeroMeansTrue: true);
      case ParameterKind.noiseGate:
        flag(_bool(value), zeroMeansTrue: true);
      case ParameterKind.matrixMute ||
          ParameterKind.polarity ||
          ParameterKind.channelBypass ||
          ParameterKind.rmsBypass ||
          ParameterKind.peakBypass ||
          ParameterKind.standby ||
          ParameterKind.rotaryLock ||
          ParameterKind.firBypass ||
          ParameterKind.rmsAuto ||
          ParameterKind.deqBypass:
        flag(_bool(value));
      case ParameterKind.deqAttack || ParameterKind.deqHold || ParameterKind.deqRelease:
        b.setUint16(0, _int(value, 0, 65535), Endian.little);
      case ParameterKind.deqPoints:
        if (value is! List || value.length != 4 || value.any((v) => v is! num)) {
          throw ArgumentError.value(value, name, 'not four numbers');
        }
        for (var i = 0; i < 4; i++) {
          b.setFloat32(i * 4, (value[i] as num).toDouble(), Endian.little);
        }
      case ParameterKind.priorityThreshold || ParameterKind.noiseGateThreshold:
        b.setInt8(0, _int(value, -128, 127));
      case ParameterKind.rmsAttack || ParameterKind.peakHold || ParameterKind.peakDecay:
        b.setInt16(0, _int(value, -32768, 32767), Endian.little);
      case ParameterKind.sourceName || ParameterKind.speakerName || ParameterKind.sceneName:
        final t = latin1.encode(_string(value));
        if (t.length > length) {
          throw ArgumentError.value(value, name, 'longer than $length bytes');
        }
        out.setRange(0, t.length, t);
      case ParameterKind.filterBand:
        if (value is! FilterBand) throw ArgumentError.value(value, name, 'not a FilterBand');
        b
          ..setInt8(0, value.rawType)
          ..setFloat32(1, value.gainDb, Endian.little)
          ..setFloat32(5, value.freqHz, Endian.little)
          ..setFloat32(9, value.q, Endian.little);
      case _ when length == 4:
        if (value is! num) throw ArgumentError.value(value, name, 'not a number');
        b.setFloat32(0, value.toDouble(), Endian.little);
      default:
        b.setUint8(0, _int(value, 0, 255));
    }
    return out;
  }

  /// Writes [value] into a mutable [image] (simulators, state edits).
  void writeInto(Uint8List image, Object value) =>
      image.setRange(offset, offset + length, encode(value));

  /// True if [image] stores exactly [value].
  bool holds(Uint8List image, Object value) => _sameBytes(bytesIn(image), encode(value));

  /// True if this parameter's bytes differ between the two images.
  bool differs(Uint8List a, Uint8List b) => !_sameBytes(bytesIn(a), bytesIn(b));

  // -- Catalogue --------------------------------------------------------------

  /// Every parameter of a four-channel v118 image, in a stable order.
  static final List<DeviceParameter> all = List.unmodifiable(_buildAll());

  /// [all] plus the fields only the newer platform's 2687-byte state has.
  static final List<DeviceParameter> allNewerPlatform = List.unmodifiable([
    ...all,
    for (var ch = 0; ch < channelCount; ch++) DeviceParameter.noiseGateThreshold(ch),
  ]);

  static List<DeviceParameter> _buildAll() {
    final out = <DeviceParameter>[
      standby,
      rotaryLock,
      DeviceParameter.bridge(0),
      DeviceParameter.bridge(1),
      sceneName,
    ];
    for (var ch = 0; ch < channelCount; ch++) {
      for (final io in ChannelIo.values) {
        out
          ..add(DeviceParameter.volume(ch, io))
          ..add(DeviceParameter.mute(ch, io))
          ..add(DeviceParameter.delay(ch, io))
          ..add(DeviceParameter.channelBypass(ch, io));
        for (var s = 0; s < filterSlotCount; s++) {
          out.add(DeviceParameter.filterBand(ch, io, s));
        }
      }
      out
        ..add(DeviceParameter.source(ch))
        ..add(DeviceParameter.sourceName(ch))
        ..add(DeviceParameter.priorityFirst(ch))
        ..add(DeviceParameter.prioritySecond(ch))
        ..add(DeviceParameter.priorityBackup(ch))
        ..add(DeviceParameter.priorityThreshold(ch))
        ..add(DeviceParameter.analogInput(ch))
        ..add(DeviceParameter.amplifierGain(ch));
      for (var s = 0; s < 3; s++) {
        out
          ..add(DeviceParameter.gainMatchingLevel(ch, s))
          ..add(DeviceParameter.gainMatchingDelay(ch, s));
      }
      for (var i = 0; i < 4; i++) {
        out
          ..add(DeviceParameter.matrixGain(ch, i))
          ..add(DeviceParameter.matrixMute(ch, i));
      }
      out
        ..add(DeviceParameter.polarity(ch))
        ..add(DeviceParameter.noiseGate(ch))
        ..add(DeviceParameter.load(ch))
        ..add(DeviceParameter.outputMode(ch))
        ..add(DeviceParameter.firBypass(ch))
        ..add(DeviceParameter.speakerName(ch));
      for (final k in limiterKinds) {
        out.add(DeviceParameter.limiter(k, ch));
      }
      for (var band = 0; band < deqBandCount; band++) {
        for (final k in [
          ParameterKind.deqAttack,
          ParameterKind.deqHold,
          ParameterKind.deqRelease,
          ParameterKind.deqKnee,
          ParameterKind.deqPoints,
        ]) {
          out.add(DeviceParameter.deq(k, ch, band));
        }
      }
      for (var i = 0; i < deqCrossoverCount; i++) {
        out.add(DeviceParameter.deq(ParameterKind.deqCrossover, ch, i));
      }
      out.add(DeviceParameter.deq(ParameterKind.deqBypass, ch));
    }
    return out;
  }

  // -- Helpers ----------------------------------------------------------------

  static int _ch(int channel) => _idx(channel, channelCount, 'channel');

  static int _idx(int v, int count, String what) {
    if (v < 0 || v >= count) throw RangeError.range(v, 0, count - 1, what);
    return v;
  }

  bool _bool(Object v) => v is bool ? v : throw ArgumentError.value(v, name, 'not a bool');

  int _int(Object v, int min, int max) {
    if (v is! int) throw ArgumentError.value(v, name, 'not an int');
    if (v < min || v > max) throw ArgumentError.value(v, name, 'outside $min..$max');
    return v;
  }

  String _string(Object v) => v is String ? v : throw ArgumentError.value(v, name, 'not text');

  static String _text(Uint8List bytes) {
    final end = bytes.indexOf(0);
    return latin1.decode(end < 0 ? bytes : bytes.sublist(0, end), allowInvalid: true);
  }

  static bool _sameBytes(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is DeviceParameter &&
      other.kind == kind &&
      other.channel == channel &&
      other.io == io &&
      other.index == index;

  @override
  int get hashCode => Object.hash(kind, channel, io, index);

  @override
  String toString() => name;
}
