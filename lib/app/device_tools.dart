import 'dart:typed_data';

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
