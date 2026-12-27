import 'package:flutter/foundation.dart';

import '../core/core.dart';

/// Preset (.sd) file extension, as the vendor software writes it.
const String presetFileExtension = 'sd';

/// A full newer-platform .sd file with FIR is 11023 bytes; anything far
/// larger is refused unread.
const int presetFileMaxBytes = 64 << 10;

/// Byte range of the scene name in both platforms' state (32 bytes).
const int _sceneNameAt = 2160;

/// A file name for an exported preset: amp label and scene name, characters
/// file systems do not take replaced.
String presetFileName(String amp, String? scene) {
  String clean(String s) => s.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_').trim();
  final parts = [clean(amp), if (scene != null && clean(scene).isNotEmpty) clean(scene)];
  final base = parts.where((p) => p.isNotEmpty).join(' - ');
  return '${base.isEmpty ? 'Preset' : base}.$presetFileExtension';
}

/// What a picked preset file holds, shown before anything is sent
/// (spec 8.2). Built by [PresetFileInfo.describe]; never throws.
class PresetFileInfo {
  PresetFileInfo._({
    required this.fileName,
    required this.bytes,
    this.file,
    this.invalid = false,
    this.tooLarge = false,
    this.olderPlatform = false,
    this.deviceName = '',
    this.sceneName = '',
    this.gainClass,
    this.newerFileOnOlderAmp = false,
    this.classDiffers = false,
    this.converts = false,
  });

  /// Reads [bytes] for an amp of the newer platform ([ampNewer]) with gain
  /// class [ampClass] (null when unknown).
  factory PresetFileInfo.describe(
    String fileName,
    Uint8List bytes, {
    required bool ampNewer,
    int? ampClass,
  }) {
    if (bytes.length > presetFileMaxBytes) {
      return PresetFileInfo._(fileName: fileName, bytes: bytes, invalid: true, tooLarge: true);
    }
    final PresetFile file;
    try {
      file = PresetFile.parse(bytes);
    } on FormatException {
      return PresetFileInfo._(fileName: fileName, bytes: bytes, invalid: true);
    }
    final older = file.state.length == PresetV118.length;
    final identity = DeviceIdentity.parse(file.deviceName);
    final cls = identity.gainClass;
    return PresetFileInfo._(
      fileName: fileName,
      bytes: bytes,
      file: file,
      olderPlatform: older,
      deviceName: file.deviceName,
      sceneName: fixedText(Uint8List.sublistView(file.state, _sceneNameAt, _sceneNameAt + 32)),
      gainClass: cls,
      newerFileOnOlderAmp: !older && !ampNewer,
      classDiffers: cls != null && ampClass != null && cls != ampClass,
      converts: older && ampNewer,
    );
  }

  final String fileName;
  final Uint8List bytes;

  /// The parsed file; null when [invalid].
  final PresetFile? file;

  /// Not a preset file of a documented form (or [tooLarge]).
  final bool invalid;
  final bool tooLarge;

  /// The file holds the older platform's 2232-byte state.
  final bool olderPlatform;

  /// Device name and scene name stored in the file.
  final String deviceName;
  final String sceneName;

  /// Gain class from the file's device name (null when the name does not
  /// follow the scheme).
  final int? gainClass;

  /// A newer-platform file for an older amp: refused (no down-conversion).
  final bool newerFileOnOlderAmp;

  /// The file's gain class is not the amp's: limiter voltages would be
  /// wrong. The user has to confirm.
  final bool classDiffers;

  /// An older-platform file for a newer amp: converted on import
  /// ([V118Conversion]).
  final bool converts;

  bool get hasFir => file?.hasFir ?? false;

  /// Can be sent to the amp at all.
  bool get importable => !invalid && !newerFileOnOlderAmp;
}

/// One output whose limiter would let more through afterwards (design v4
/// guard level 3: possible speaker damage).
@immutable
class LimiterRise {
  const LimiterRise({
    required this.channel,
    required this.peak,
    this.from,
    this.to,
    this.turnedOff = false,
  });

  /// Output channel (0-based).
  final int channel;

  /// The peak limiter (Vp); otherwise the RMS limiter (Vrms).
  final bool peak;

  /// Threshold before and after (volts); null when [turnedOff].
  final double? from;
  final double? to;

  /// The limiter was on and is off afterwards.
  final bool turnedOff;
}

/// What a whole-state change (preset file import, slot recall) does to one
/// amp, compared value by value: how many values change, which limiters
/// rise and which outputs lose their high-pass. Computed by the app before
/// anything is sent; never throws.
@immutable
class StateChanges {
  const StateChanges({
    required this.count,
    this.limiterRises = const [],
    this.highPassRemoved = const [],
  });

  /// Values that differ (fields the amp does not take are not counted).
  final int count;
  final List<LimiterRise> limiterRises;

  /// Output channels (0-based) whose high-pass is on before and off (or
  /// bypassed) afterwards.
  final List<int> highPassRemoved;

  /// A limiter rises or a high-pass goes: the guard is the red hold with
  /// the consequence named (DECISIONS 5, 8, 16).
  bool get dangerous => limiterRises.isNotEmpty || highPassRemoved.isNotEmpty;

  /// Output channels with a limiter rise, in order, each once.
  List<int> get risingChannels => {for (final r in limiterRises) r.channel}.toList()..sort();

  /// Compares [before] with [after] (same platform). [ignore] leaves out
  /// byte offsets the amp does not take (from the import plan).
  static StateChanges compare(
    Uint8List before,
    Uint8List after, {
    bool Function(int offset)? ignore,
  }) {
    final newer = before.length >= PresetV119.length && after.length >= PresetV119.length;
    final params = newer ? DeviceParameter.allNewerPlatform : DeviceParameter.all;
    bool ignored(DeviceParameter p) {
      if (ignore == null) return false;
      for (var o = p.offset; o < p.offset + p.length; o++) {
        if (ignore(o)) return true;
      }
      return false;
    }

    var count = 0;
    for (final p in params) {
      if (p.offset + p.length > before.length || p.offset + p.length > after.length) continue;
      if (p == DeviceParameter.sceneName || ignored(p)) continue;
      if (p.differs(before, after)) count++;
    }

    final rises = <LimiterRise>[];
    final hp = <int>[];
    for (var ch = 0; ch < DeviceParameter.channelCount; ch++) {
      for (final peak in const [false, true]) {
        final bypass = DeviceParameter.limiter(
          peak ? ParameterKind.peakBypass : ParameterKind.rmsBypass,
          ch,
        );
        final threshold = DeviceParameter.limiter(
          peak ? ParameterKind.peakThreshold : ParameterKind.rmsThreshold,
          ch,
        );
        if (ignored(bypass) && ignored(threshold)) continue;
        final offBefore = bypass.decode(before) as bool;
        final offAfter = bypass.decode(after) as bool;
        if (offBefore) continue; // off before: nothing to protect that rises
        if (offAfter) {
          rises.add(LimiterRise(channel: ch, peak: peak, turnedOff: true));
          continue;
        }
        final from = (threshold.decode(before) as double);
        final to = (threshold.decode(after) as double);
        if (from.isFinite && to.isFinite && to > from + 0.05) {
          rises.add(LimiterRise(channel: ch, peak: peak, from: from, to: to));
        }
      }
      final band = DeviceParameter.filterBand(ch, ChannelIo.output, highPassSlot);
      final bypass = DeviceParameter.channelBypass(ch, ChannelIo.output);
      if (ignored(band)) continue;
      final hpBefore =
          (band.decode(before) as FilterBand).enabled && !(bypass.decode(before) as bool);
      final hpAfter = (band.decode(after) as FilterBand).enabled && !(bypass.decode(after) as bool);
      if (hpBefore && !hpAfter) hp.add(ch);
    }
    return StateChanges(count: count, limiterRises: rises, highPassRemoved: hp);
  }
}

/// What importing a preset file would change on an amp (design v4 .sd
/// import dialog, DECISIONS 5 and 10): built from the import plan the
/// platform adapter would send, against the amp's last read-back. Nothing
/// is sent.
@immutable
class PresetImportPreview {
  const PresetImportPreview({
    required this.changes,
    required this.conversion,
    this.firCount = 0,
    this.classMatches = false,
  });

  /// Null when the amp's state is not read yet or the platform refuses
  /// the file (the dialog then says why, from [PresetFileInfo]).
  static PresetImportPreview? build(
    StateImageAdapter adapter,
    Uint8List? current,
    PresetFileInfo info, {
    required V118Conversion conversion,
    int? ampClass,
  }) {
    final file = info.file;
    if (file == null || current == null || !info.importable) return null;
    final ImportPlan plan;
    try {
      plan = adapter.planFileImport(file, v118Conversion: conversion);
    } on Object {
      return null;
    }
    if (plan.bytes.length != current.length) return null;
    return PresetImportPreview(
      changes: StateChanges.compare(current, plan.bytes, ignore: plan.ignore),
      conversion: conversion,
      firCount: file.firs?.length ?? 0,
      classMatches: info.gainClass != null && ampClass != null && info.gainClass == ampClass,
    );
  }

  final StateChanges changes;
  final V118Conversion conversion;

  /// FIR filters in the file; they are loaded with the import (the .sd
  /// file carries the whole amp, DECISIONS 16).
  final int firCount;

  /// The file names the same power class as the amp.
  final bool classMatches;
}
