import 'dart:convert';
import 'dart:io' show Directory, File, Platform;
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart' show MethodChannel;

import '../core/core.dart'
    show eqFileExtension, eqFileMaxBytes, showArchiveExtension, showArchiveMaxBytes;
import 'device_tools.dart' show presetFileExtension, presetFileMaxBytes;
import 'fir_files.dart' show PickedFile;
import 'show_library.dart';
import 'speaker_presets.dart' show speakerPresetFileExtension, speakerPresetFileMaxBytes;

export 'show_library.dart' show showFileExtension;

/// Where show files are opened from and saved to (U7). The app uses the
/// system file dialogs; tests inject [MemoryShowFileSource].
abstract interface class ShowFileSource {
  /// Lets the user pick a show file; null when cancelled.
  Future<PickedFile?> open();

  /// Saves [bytes] under a name the user picks (suggested [fileName]);
  /// returns where it went, or null when cancelled. Throws on a write
  /// error.
  Future<String?> save(String fileName, Uint8List bytes);

  /// Lets the user pick a preset (.sd) file (Device › Tools); null when
  /// cancelled.
  Future<PickedFile?> openPreset();

  /// Saves a preset (.sd) file, like [save].
  Future<String?> savePreset(String fileName, Uint8List bytes);

  /// Lets the user pick an exported speaker preset library (settings,
  /// Übertragen); null when cancelled.
  Future<PickedFile?> openSpeakerPresets();

  /// Saves an exported speaker preset library, like [save].
  Future<String?> saveSpeakerPresets(String fileName, Uint8List bytes);

  /// Lets the user pick a saved channel EQ; null when cancelled.
  Future<PickedFile?> openEq();

  /// Saves a channel EQ, like [save].
  Future<String?> saveEq(String fileName, Uint8List bytes);

  /// Saves FIR coefficients as text, like [save].
  Future<String?> saveFir(String fileName, Uint8List bytes);

  /// A file with all shows of a library ([ShowArchive]).
  Future<PickedFile?> openAllShows();
  Future<String?> saveAllShows(String fileName, Uint8List bytes);

  /// Shows the file at [path] in Finder (macOS), Explorer (Windows) or the
  /// Files app (iPad: its folder). False when that did not work.
  Future<bool> reveal(String path);
}

/// The native side of [SystemShowFileSource.reveal] and of dropping show
/// files into the window (`macos/Runner/MainFlutterWindow.swift`,
/// `windows/runner/flutter_window.cpp`, `ios/Runner/AppDelegate.swift`).
const MethodChannel nativeFilesChannel = MethodChannel('open_dsp/files');

/// Show files are JSON text of at most a few megabytes (four amps with FIR
/// are about 50 KB); larger files are refused unread.
const int showFileMaxBytes = 32 << 20;

/// A file name from a show name: characters file systems do not take are
/// replaced, the extension added.
String showFileName(String showName) => ShowLibrary.fileNameOf(showName);

/// The system dialogs (file_selector). iPadOS has no save dialog there:
/// the file goes to the app's documents, which the Files app shows
/// ("On my iPad"); [documents] gives that folder.
class SystemShowFileSource implements ShowFileSource {
  const SystemShowFileSource({this.documents});

  final Future<Directory?> Function()? documents;

  static const XTypeGroup _types = XTypeGroup(
    label: 'Show',
    extensions: [showFileExtension, 'json'],
    uniformTypeIdentifiers: ['public.json', 'public.data'],
  );

  static const XTypeGroup _presetTypes = XTypeGroup(
    label: 'Preset',
    extensions: [presetFileExtension],
    uniformTypeIdentifiers: ['public.data'],
  );

  static const XTypeGroup _speakerTypes = XTypeGroup(
    label: 'Speaker presets',
    extensions: [speakerPresetFileExtension, 'json'],
    uniformTypeIdentifiers: ['public.json', 'public.data'],
  );

  static const XTypeGroup _eqTypes = XTypeGroup(
    label: 'EQ',
    extensions: [eqFileExtension, 'json'],
    uniformTypeIdentifiers: ['public.json', 'public.data'],
  );

  static const XTypeGroup _allShowsTypes = XTypeGroup(
    label: 'Shows',
    extensions: [showArchiveExtension, 'json'],
    uniformTypeIdentifiers: ['public.json', 'public.data'],
  );

  @override
  Future<PickedFile?> openAllShows() => _open(_allShowsTypes, showArchiveMaxBytes);

  @override
  Future<String?> saveAllShows(String fileName, Uint8List bytes) =>
      _save(fileName, bytes, _allShowsTypes, showArchiveExtension);

  static const XTypeGroup _firTypes = XTypeGroup(
    label: 'FIR',
    extensions: ['txt'],
    uniformTypeIdentifiers: ['public.plain-text'],
  );

  @override
  Future<String?> saveFir(String fileName, Uint8List bytes) =>
      _save(fileName, bytes, _firTypes, 'txt');

  @override
  Future<PickedFile?> openEq() => _open(_eqTypes, eqFileMaxBytes);

  @override
  Future<String?> saveEq(String fileName, Uint8List bytes) =>
      _save(fileName, bytes, _eqTypes, eqFileExtension);

  @override
  Future<PickedFile?> open() => _open(_types, showFileMaxBytes);

  @override
  Future<PickedFile?> openSpeakerPresets() => _open(_speakerTypes, speakerPresetFileMaxBytes);

  @override
  Future<String?> saveSpeakerPresets(String fileName, Uint8List bytes) =>
      _save(fileName, bytes, _speakerTypes, speakerPresetFileExtension);

  @override
  Future<PickedFile?> openPreset() => _open(_presetTypes, presetFileMaxBytes);

  static Future<PickedFile?> _open(XTypeGroup types, int maxBytes) async {
    final f = await openFile(acceptedTypeGroups: [types]);
    if (f == null) return null;
    if (await f.length() > maxBytes) {
      return PickedFile(f.name, Uint8List(maxBytes + 1));
    }
    return PickedFile(f.name, await f.readAsBytes());
  }

  @override
  Future<String?> save(String fileName, Uint8List bytes) =>
      _save(fileName, bytes, _types, showFileExtension);

  @override
  Future<bool> reveal(String path) async =>
      await nativeFilesChannel.invokeMethod<bool>('reveal', path) ?? false;

  @override
  Future<String?> savePreset(String fileName, Uint8List bytes) =>
      _save(fileName, bytes, _presetTypes, presetFileExtension);

  Future<String?> _save(
    String fileName,
    Uint8List bytes,
    XTypeGroup types,
    String extension,
  ) async {
    if (Platform.isIOS) {
      final dir = await documents?.call();
      if (dir == null) return null;
      final f = File('${dir.path}/$fileName');
      await f.writeAsBytes(bytes, flush: true);
      return f.path;
    }
    final where = await getSaveLocation(suggestedName: fileName, acceptedTypeGroups: [types]);
    if (where == null) return null;
    var path = where.path;
    if (!path.toLowerCase().endsWith('.$extension')) path = '$path.$extension';
    await File(path).writeAsBytes(bytes, flush: true);
    return path;
  }
}

/// Hands out a prepared file and keeps what was saved (tests).
class MemoryShowFileSource implements ShowFileSource {
  MemoryShowFileSource([this.next]);

  /// The file the next [open] returns; null = the user cancels.
  PickedFile? next;

  /// The file the next [openPreset] returns; null = the user cancels.
  PickedFile? nextPreset;

  /// Saved files by name.
  final Map<String, Uint8List> saved = {};

  /// The next [save] is cancelled.
  bool cancelSave = false;

  @override
  Future<PickedFile?> open() async => next;

  /// Paths [reveal] was asked to show.
  final List<String> revealed = [];

  @override
  Future<bool> reveal(String path) async {
    revealed.add(path);
    return true;
  }

  @override
  Future<String?> save(String fileName, Uint8List bytes) async {
    if (cancelSave) return null;
    saved[fileName] = bytes;
    return fileName;
  }

  @override
  Future<PickedFile?> openPreset() async => nextPreset;

  @override
  Future<String?> savePreset(String fileName, Uint8List bytes) => save(fileName, bytes);

  /// The file the next [openSpeakerPresets] returns; null = the user cancels.
  PickedFile? nextSpeakerPresets;

  @override
  Future<PickedFile?> openSpeakerPresets() async => nextSpeakerPresets;

  @override
  Future<String?> saveSpeakerPresets(String fileName, Uint8List bytes) => save(fileName, bytes);

  /// The file the next [openAllShows] returns; null = the user cancels.
  PickedFile? nextAllShows;

  @override
  Future<PickedFile?> openAllShows() async => nextAllShows;

  @override
  Future<String?> saveAllShows(String fileName, Uint8List bytes) => save(fileName, bytes);

  /// The file the next [openEq] returns; null = the user cancels.
  PickedFile? nextEq;

  @override
  Future<PickedFile?> openEq() async => nextEq;

  @override
  Future<String?> saveEq(String fileName, Uint8List bytes) => save(fileName, bytes);

  @override
  Future<String?> saveFir(String fileName, Uint8List bytes) => save(fileName, bytes);

  /// The text of a saved file.
  String text(String fileName) => utf8.decode(saved[fileName]!);
}
