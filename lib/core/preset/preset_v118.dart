import 'dart:convert';
import 'dart:typed_data';

import '../model/filter_band.dart';

/// Typed model of a platform-005 (v118) preset: the 2232-byte `.sd` file,
/// which is also the body of a sync read (27, status 2) and of a sync
/// import (27, status 1).
///
/// Written from the project's own layout documentation (little-endian,
/// packed, no checksum). [PresetV118Codec] reads and writes it; decoding and
/// re-encoding an image gives back the identical bytes (see the codec for
/// the one documented exception, NaN payloads).
///
/// Fields whose meaning is not documented beyond their storage type are kept
/// as raw integers or raw bytes so that nothing is lost on a roundtrip.
class PresetV118 {
  PresetV118({
    required this.deviceName,
    required this.standby,
    required this.rotaryLock,
    required this.bridge,
    required this.channels,
    required this.linkInput,
    required this.linkOutput,
    required this.sceneName,
    required this.inputMutes,
    required this.analogMatrix,
    required this.priorities,
    required this.gains,
  }) {
    _checkLen('deviceName', deviceName.length, 32);
    _checkLen('bridge', bridge.length, 2);
    _checkLen('channels', channels.length, channelCount);
    _checkLen('linkInput', linkInput.length, 8);
    _checkLen('linkOutput', linkOutput.length, 8);
    _checkLen('sceneName', sceneName.length, 32);
    _checkLen('inputMutes', inputMutes.length, 4);
    _checkLen('analogMatrix', analogMatrix.length, 4);
    _checkLen('priorities', priorities.length, 4);
    _checkLen('gains', gains.length, 4);
  }

  static const int length = 2232;
  static const int channelCount = 4;

  /// Device name, 32 bytes, NUL-padded. The firmware does not take it from an
  /// imported file (it keeps its own and puts it into every export); its
  /// flow letter and platform digits are what the import check compares.
  final Uint8List deviceName;
  int standby;
  int rotaryLock;

  /// Two raw bridge bytes.
  final List<int> bridge;
  final List<ChannelPresetV118> channels;

  /// Link bitmasks, int32 each.
  final List<int> linkInput;
  final List<int> linkOutput;

  /// Scene name, 32 bytes, NUL-padded.
  final Uint8List sceneName;
  final List<int> inputMutes;
  final List<int> analogMatrix;
  final List<SourcePriority> priorities;

  /// Four floats at the end of the image; meaning not documented beyond
  /// "gains", kept as is.
  final List<double> gains;

  String get deviceNameText => fixedText(deviceName);
  String get sceneNameText => fixedText(sceneName);
  set sceneNameText(String v) => setFixedText(sceneName, v);

  /// Platform identity encoded in the device name, or null if the name is
  /// too short to carry one.
  PlatformId? get platformId => PlatformId.tryParse(deviceNameText);
}

/// One 515-byte channel block.
class ChannelPresetV118 {
  ChannelPresetV118({
    required this.gainMatching,
    required this.matrix,
    required this.volumeOutDb,
    required this.muteOut,
    required this.source,
    required this.delayInMs,
    required this.delayOutMs,
    required this.polarity,
    required this.rmsLimiter,
    required this.peakLimiter,
    required this.inputEq,
    required this.outputEq,
    required this.outputMode,
    required this.firBypass,
    required this.volumeInDb,
    required this.noiseGate,
    required this.loadOhms,
    required this.sourceName,
    required this.speakerName,
    required this.dynamicEq,
  }) {
    _checkLen('gainMatching', gainMatching.length, 3);
    _checkLen('matrix', matrix.length, 4);
    _checkLen('sourceName', sourceName.length, 16);
    _checkLen('speakerName', speakerName.length, 16);
  }

  static const int length = 515;

  /// Gain matching for the analog, network-audio and AES inputs, in that
  /// order.
  final List<GainMatching> gainMatching;

  /// Input mix of this channel: four inputs, each a gain and a mute byte.
  final List<MatrixCell> matrix;
  double volumeOutDb;

  /// Raw output mute byte. The documentation reads 1 as "output on".
  int muteOut;
  int source;
  double delayInMs;
  double delayOutMs;
  int polarity;
  RmsLimiter rmsLimiter;
  PeakLimiter peakLimiter;
  FilterBlock inputEq;
  FilterBlock outputEq;

  /// Raw output mode byte (Low-Z / 70 V / 100 V). Setting this through an
  /// import is the documented reliable path; see the project report.
  int outputMode;
  int firBypass;
  double volumeInDb;

  /// Raw noise gate byte; the documentation reads 0 as "gate on".
  int noiseGate;
  double loadOhms;
  final Uint8List sourceName;
  final Uint8List speakerName;
  DynamicEq dynamicEq;

  String get sourceNameText => fixedText(sourceName);
  set sourceNameText(String v) => setFixedText(sourceName, v);
  String get speakerNameText => fixedText(speakerName);
  set speakerNameText(String v) => setFixedText(speakerName, v);
}

class GainMatching {
  GainMatching({required this.volumeDb, required this.delayMs});
  double volumeDb;
  double delayMs;
}

class MatrixCell {
  MatrixCell({required this.gainDb, required this.mute});
  double gainDb;

  /// Raw mute byte.
  int mute;
}

class RmsLimiter {
  RmsLimiter({
    required this.attackMs,
    required this.release,
    required this.thresholdVrms,
    required this.bypass,
    required this.auto,
    required this.max,
  });

  /// int16.
  int attackMs;

  /// One byte; unit not documented.
  int release;
  double thresholdVrms;
  int bypass;
  int auto;

  /// Float stored next to the threshold; kept as is, not interpreted.
  double max;
}

class PeakLimiter {
  PeakLimiter({
    required this.holdMs,
    required this.decayMs,
    required this.thresholdVp,
    required this.bypass,
    required this.max,
  });

  /// int16.
  int holdMs;

  /// int16.
  int decayMs;
  double thresholdVp;
  int bypass;

  /// Float stored next to the threshold; kept as is, not interpreted.
  double max;
}

/// One stored filter slot: the band plus its raw reset byte.
class FilterSlot {
  FilterSlot(this.band, {this.reset = 0});
  FilterBand band;
  int reset;
}

/// Ten filter slots (0 = high-pass, 1-8 = PEQ, 9 = low-pass) and a bypass
/// byte: 141 bytes, the same layout as the body of the full EQ block command.
class FilterBlock {
  FilterBlock({required this.slots, required this.bypass}) {
    _checkLen('slots', slots.length, filterSlotCount);
  }
  static const int length = 141;
  final List<FilterSlot> slots;
  int bypass;
}

/// Dynamic EQ block (105 bytes). Not interpreted, kept for the roundtrip.
class DynamicEq {
  DynamicEq({
    required this.attackTimes,
    required this.holdTimes,
    required this.releaseTimes,
    required this.knees,
    required this.bandPoints,
    required this.frequencies,
    required this.bypass,
  }) {
    _checkLen('attackTimes', attackTimes.length, 4);
    _checkLen('holdTimes', holdTimes.length, 4);
    _checkLen('releaseTimes', releaseTimes.length, 4);
    _checkLen('knees', knees.length, 4);
    _checkLen('bandPoints', bandPoints.length, 16);
    _checkLen('frequencies', frequencies.length, 3);
  }
  static const int length = 105;
  final List<int> attackTimes;
  final List<int> holdTimes;
  final List<int> releaseTimes;
  final List<int> knees;

  /// 4 bands x 4 points, row-major.
  final List<double> bandPoints;
  final List<double> frequencies;
  int bypass;
}

class SourcePriority {
  SourcePriority({
    required this.first,
    required this.second,
    required this.backup,
    required this.threshold,
  });
  int first;
  int second;
  int backup;

  /// Signed byte.
  int threshold;
}

/// Flow letter and platform digits from a device name such as
/// `00000B00-005118`: character 5 is the flow letter, characters 9-11 the
/// platform. These are the two things the documented import check compares.
class PlatformId {
  const PlatformId(this.flow, this.platform);
  final String flow;
  final String platform;

  static PlatformId? tryParse(String name) {
    if (name.length < 12) return null;
    return PlatformId(name.substring(5, 6), name.substring(9, 12));
  }

  /// The platform this codec is written for.
  static const PlatformId v118 = PlatformId('B', '005');

  @override
  bool operator ==(Object other) =>
      other is PlatformId && other.flow == flow && other.platform == platform;

  @override
  int get hashCode => Object.hash(flow, platform);

  @override
  String toString() => 'flow $flow / platform $platform';
}

/// Text up to the first NUL of a fixed-size byte field (Latin-1).
String fixedText(Uint8List field) {
  final end = field.indexOf(0);
  return latin1.decode(end < 0 ? field : field.sublist(0, end), allowInvalid: true);
}

/// Writes [text] into a fixed-size field and NUL-pads the rest.
/// Throws if it does not fit or is not Latin-1.
void setFixedText(Uint8List field, String text) {
  final b = latin1.encode(text);
  if (b.length > field.length) {
    throw ArgumentError.value(text, 'text', 'longer than ${field.length} bytes');
  }
  field.fillRange(0, field.length, 0);
  field.setRange(0, b.length, b);
}

void _checkLen(String name, int actual, int expected) {
  if (actual != expected) {
    throw ArgumentError('$name must have $expected entries, got $actual');
  }
}
