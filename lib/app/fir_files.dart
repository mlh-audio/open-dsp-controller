import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

import '../core/core.dart';

/// A file the user picked: its name (with extension) and its bytes.
class PickedFile {
  const PickedFile(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

/// Where the FIR panel gets coefficient files from. The app uses the
/// system file dialog; tests inject [MemoryFirFileSource].
abstract interface class FirFileSource {
  /// Lets the user pick one coefficient file; null when cancelled.
  Future<PickedFile?> pick();
}

/// The system "open file" dialog (file_selector): text and CSV files.
class SystemFirFileSource implements FirFileSource {
  const SystemFirFileSource();

  static const XTypeGroup _types = XTypeGroup(
    label: 'FIR',
    extensions: FirFileImport.extensions,
    // iPadOS needs uniform type identifiers.
    uniformTypeIdentifiers: ['public.plain-text', 'public.comma-separated-values-text'],
  );

  @override
  Future<PickedFile?> pick() async {
    final f = await openFile(acceptedTypeGroups: const [_types]);
    if (f == null) return null;
    final length = await f.length();
    if (length > FirFileImport.maxBytes) {
      // Not read: far larger than 512 coefficients as text.
      return PickedFile(f.name, Uint8List(FirFileImport.maxBytes + 1));
    }
    return PickedFile(f.name, await f.readAsBytes());
  }
}

/// Hands out a prepared file (tests, demo).
class MemoryFirFileSource implements FirFileSource {
  MemoryFirFileSource([this.next]);

  /// The file the next [pick] returns; null = the user cancels.
  PickedFile? next;
  int picks = 0;

  @override
  Future<PickedFile?> pick() async {
    picks++;
    return next;
  }
}

/// A coefficient file read for loading (spec 5.4): the coefficients and
/// the FIR name proposed from the file name.
class FirFileImport {
  const FirFileImport({required this.fileName, required this.proposedName, required this.import});

  /// Extensions the file dialog offers (the vendor software also takes
  /// .xls; that needs a spreadsheet parser this app does not have yet).
  static const List<String> extensions = ['txt', 'text', 'csv'];

  /// Larger files are refused unread: 512 coefficients as text are a few
  /// kilobytes.
  static const int maxBytes = 1 << 20;

  final String fileName;

  /// File name without extension, printable ASCII only, cut to 32
  /// characters (the device's name field).
  final String proposedName;
  final FirCoefficientImport import;

  /// Reads [file]. Throws [FirFileException] with a coded problem
  /// ([ProblemCode.firFileInvalid]) when it cannot be used.
  static FirFileImport read(PickedFile file) {
    final ext = _extension(file.name);
    if (ext == 'xls' || ext == 'xlsx') {
      throw FirFileException(file.name, 'spreadsheet files are not read yet', spreadsheet: true);
    }
    if (file.bytes.length > maxBytes) {
      throw FirFileException(file.name, 'file larger than ${maxBytes ~/ 1024} KB');
    }
    String text;
    try {
      text = utf8.decode(file.bytes);
    } on FormatException {
      text = latin1.decode(file.bytes);
    }
    if (text.contains('\u0000')) {
      throw FirFileException(file.name, 'binary file, expected text');
    }
    final FirCoefficientImport import;
    try {
      import = FirCoefficientParser.parse(text);
    } on ValidationException catch (e) {
      throw FirFileException(file.name, e.message);
    }
    return FirFileImport(fileName: file.name, proposedName: proposeName(file.name), import: import);
  }

  /// FIR name from a file name: extension dropped, characters the device
  /// cannot store replaced by `_`, at most 32 characters.
  static String proposeName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    var base = dot > 0 ? fileName.substring(0, dot) : fileName;
    base = String.fromCharCodes(base.runes.map((r) => r >= 0x20 && r < 0x7f ? r : 0x5f)).trim();
    if (base.isEmpty) base = 'FIR';
    return base.length > FirFilter.nameLength ? base.substring(0, FirFilter.nameLength) : base;
  }

  static String _extension(String name) {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }
}

/// A coefficient file that cannot be loaded, with the reason.
class FirFileException implements Exception {
  FirFileException(this.fileName, this.reason, {this.spreadsheet = false});

  final String fileName;
  final String reason;

  /// An Excel file: the panel suggests saving it as CSV.
  final bool spreadsheet;

  /// Without the file name (personal data, F2).
  AppProblem get problem => AppProblem(ProblemCode.firFileInvalid, technical: reason);

  @override
  String toString() => 'FirFileException($fileName: $reason)';
}
