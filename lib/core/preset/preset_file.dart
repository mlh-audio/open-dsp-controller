import 'dart:convert';
import 'dart:typed_data';

import '../fir/fir_filter.dart';
import 'preset_v118.dart';

/// How a preset file was laid out.
enum PresetFileForm {
  /// Device state only (2232 bytes for v118, 2687 bytes for the newer
  /// platform). What older vendor software and our M3 codec write.
  stateOnly,

  /// State + 4 FIR blocks of 2080 bytes + 16-byte trailer "FIR==2080": the
  /// form the vendor software V1.1.9 exports for both platforms.
  stateWithFir,

  /// State + 4 FIR blocks of 2048 bytes (taps only, no names), no trailer.
  /// V1.1.9 still reads this older form; names come back empty.
  stateWithUnnamedFir,
}

/// A preset (.sd) file: the device state, optionally with one FIR per output.
///
/// Layout as documented from the vendor software V1.1.9 (static reading of
/// the program, never run; see `reports/v119_pc_software_findings.md`):
///
/// ```
/// state (2232 B v118 / 2687 B newer platform)
/// + 4 x FIR block (32 B name + 512 x float32 = 2080 B)
/// + 16 B ASCII trailer "FIR==2080", zero padded
/// ```
///
/// A full newer-platform export is 11023 bytes, a v118 export 10568 bytes.
/// The trailer gives the FIR block size; without a trailer the file is
/// either the plain state or the older unnamed form (blocks of 2048 bytes).
///
/// This class only splits and joins the parts. The state itself is decoded
/// and validated by the platform's codec, the FIR blocks by [FirFilter].
class PresetFile {
  PresetFile({required Uint8List state, List<FirFilter>? firs, PresetFileForm? form})
    : state = Uint8List.fromList(state),
      firs = firs == null ? null : List.unmodifiable(firs),
      form = form ?? (firs == null ? PresetFileForm.stateOnly : PresetFileForm.stateWithFir) {
    if (!stateLengths.contains(state.length)) {
      throw FormatException(
        'state must be ${stateLengths.join(' or ')} bytes, got ${state.length}',
      );
    }
    if (firs != null && firs.length != outputCount) {
      throw FormatException('a preset file carries $outputCount FIR blocks, got ${firs.length}');
    }
  }

  /// Splits [bytes] into state and FIR blocks. Throws [FormatException] for
  /// any length that does not match one of the documented forms.
  factory PresetFile.parse(Uint8List bytes) {
    final trailerSize = _trailerSize(bytes);
    if (trailerSize != null) {
      final blockSize = trailerSize;
      if (blockSize != FirFilter.blockSize && blockSize != FirFilter.tapsSize) {
        throw FormatException('unknown FIR block size $blockSize in trailer');
      }
      final stateLength = bytes.length - trailerLength - outputCount * blockSize;
      if (!stateLengths.contains(stateLength)) {
        throw FormatException(
          'file of ${bytes.length} bytes with FIR==$blockSize leaves $stateLength bytes of state; '
          'expected ${stateLengths.join(' or ')}',
        );
      }
      return PresetFile(
        state: Uint8List.sublistView(bytes, 0, stateLength),
        firs: _firs(bytes, stateLength, blockSize),
        form: blockSize == FirFilter.blockSize
            ? PresetFileForm.stateWithFir
            : PresetFileForm.stateWithUnnamedFir,
      );
    }
    if (stateLengths.contains(bytes.length)) return PresetFile(state: bytes);
    final unnamedState = bytes.length - outputCount * FirFilter.tapsSize;
    if (stateLengths.contains(unnamedState)) {
      return PresetFile(
        state: Uint8List.sublistView(bytes, 0, unnamedState),
        firs: _firs(bytes, unnamedState, FirFilter.tapsSize),
        form: PresetFileForm.stateWithUnnamedFir,
      );
    }
    throw FormatException('${bytes.length} bytes is not a known preset file size');
  }

  static const int outputCount = 4;
  static const int trailerLength = 16;
  static const String trailerPrefix = 'FIR==';

  /// State length of the newer platform (v118 layout + 4 noise-gate
  /// thresholds + 451 reserved bytes).
  static const int v119StateLength = 2687;
  static const List<int> stateLengths = [PresetV118.length, v119StateLength];

  /// The device state bytes (name first).
  final Uint8List state;

  /// One FIR per output, or null if the file has none.
  final List<FirFilter>? firs;

  final PresetFileForm form;

  bool get hasFir => firs != null;

  /// True if the state is the newer platform's 2687-byte form.
  bool get isV119State => state.length == v119StateLength;

  /// Device name from the first 32 bytes of the state.
  String get deviceName => fixedText(Uint8List.sublistView(state, 0, 32));

  /// The V1.1.9 form: state, then (if [includeFir] and present) the four
  /// 2080-byte FIR blocks and the trailer. FIR blocks are written as they
  /// are; validate before sending them to a device.
  Uint8List encode({bool includeFir = true}) {
    final b = BytesBuilder(copy: false)..add(state);
    final f = firs;
    if (includeFir && f != null) {
      for (final fir in f) {
        b.add(fir.encodeUnchecked());
      }
      final trailer = Uint8List(trailerLength);
      final t = ascii.encode('$trailerPrefix${FirFilter.blockSize}');
      trailer.setRange(0, t.length, t);
      b.add(trailer);
    }
    return b.takeBytes();
  }

  /// The FIR block size announced by a trailer, or null if there is none.
  static int? _trailerSize(Uint8List bytes) {
    if (bytes.length < trailerLength) return null;
    final t = Uint8List.sublistView(bytes, bytes.length - trailerLength);
    final prefix = ascii.encode(trailerPrefix);
    for (var i = 0; i < prefix.length; i++) {
      if (t[i] != prefix[i]) return null;
    }
    var i = prefix.length;
    var digits = '';
    while (i < t.length && t[i] >= 0x30 && t[i] <= 0x39) {
      digits += String.fromCharCode(t[i]);
      i++;
    }
    if (digits.isEmpty) throw const FormatException('FIR trailer without a block size');
    return int.parse(digits);
  }

  static List<FirFilter> _firs(Uint8List bytes, int start, int blockSize) => [
    for (var ch = 0; ch < outputCount; ch++)
      FirFilter.decode(
        Uint8List.fromList(bytes.sublist(start + ch * blockSize, start + (ch + 1) * blockSize)),
      ),
  ];

  @override
  String toString() =>
      'PresetFile(${state.length} B state, ${form.name}${hasFir ? ', ${firs!.length} FIR' : ''})';
}
