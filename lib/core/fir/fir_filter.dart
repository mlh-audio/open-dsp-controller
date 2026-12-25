import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../model/validation.dart';

/// The FIR filter of one output channel: a name and 512 coefficients.
///
/// Wire and file form (function 43 and the FIR blocks of a preset file):
/// 32-byte name (ASCII, zero padded), then 512 little-endian float32 taps,
/// tap 0 first; 2080 bytes in total.
///
/// Evidence (v118 emulator, own probes, Dec 2026): the firmware stores the
/// taps in the DSP's 8.24 fixed-point format. A tap of 200.0 came back as
/// -56.0 (the value wraps), so taps outside -128 .. < 128 are refused here
/// before anything is sent. Read-back differs from the sent value by up to
/// about 3e-8 per tap; compare with [FirFilter.defaultTolerance].
class FirFilter {
  FirFilter({required this.name, required List<double> taps}) : taps = Float32List.fromList(taps) {
    if (taps.length != tapCount) {
      throw ValidationException('FIR needs $tapCount taps, got ${taps.length}');
    }
  }

  /// The firmware's own "empty" state: tap 0 = 1.0, all others 0, name
  /// "---" (factory state in both emulators).
  factory FirFilter.unitImpulse() =>
      FirFilter(name: emptyName, taps: List<double>.generate(tapCount, (i) => i == 0 ? 1.0 : 0.0));

  /// Decodes a 2080-byte block. A 2048-byte block (old files without a name
  /// in front) gets an empty name.
  factory FirFilter.decode(Uint8List bytes) {
    final int tapsAt;
    String name;
    if (bytes.length == blockSize) {
      tapsAt = nameLength;
      final raw = bytes.sublist(0, nameLength);
      final end = raw.indexOf(0);
      name = latin1.decode(end < 0 ? raw : raw.sublist(0, end));
    } else if (bytes.length == tapsSize) {
      tapsAt = 0;
      name = '';
    } else {
      throw FormatException('FIR block must be $blockSize or $tapsSize bytes, got ${bytes.length}');
    }
    final b = ByteData.sublistView(bytes);
    return FirFilter(
      name: name,
      taps: [for (var i = 0; i < tapCount; i++) b.getFloat32(tapsAt + i * 4, Endian.little)],
    );
  }

  static const int tapCount = 512;
  static const int nameLength = 32;
  static const int tapsSize = tapCount * 4;
  static const int blockSize = nameLength + tapsSize;

  /// Name the firmware reports for a channel without a loaded FIR.
  static const String emptyName = '---';

  /// Largest difference per tap accepted on read-back. Read-back is
  /// quantised: our own emulator probes and a read-back after another
  /// controller program's FIR import (v118 emulator) both showed at most
  /// 2.98e-8 absolute (1e-4 relative). Never compare bit-exact.
  static const double defaultTolerance = 1e-6;

  /// Usable tap range of the 8.24 format (upper bound exclusive).
  static const double tapMin = -128;
  static const double tapMaxExclusive = 128;

  final String name;
  final Float32List taps;

  /// True for the firmware's pass-through state (tap 0 = 1, rest 0).
  bool get isUnitImpulse {
    if (taps[0] != 1.0) return false;
    for (var i = 1; i < tapCount; i++) {
      if (taps[i] != 0) return false;
    }
    return true;
  }

  /// Throws [ValidationException] if this filter must not be sent: name not
  /// printable ASCII or longer than 32 characters, a tap not finite or
  /// outside the 8.24 range.
  void validate() {
    ChannelLimits.checkText('FIR name', name, nameLength);
    for (var i = 0; i < tapCount; i++) {
      final t = taps[i];
      if (!t.isFinite) throw ValidationException('FIR tap $i is not finite');
      if (t < tapMin || t >= tapMaxExclusive) {
        throw ValidationException('FIR tap $i = $t outside $tapMin .. < $tapMaxExclusive');
      }
    }
  }

  /// The 2080-byte block. Validates first.
  Uint8List encode() {
    validate();
    return encodeUnchecked();
  }

  /// The 2080-byte block without validation (files may carry what the
  /// device sent; sending always goes through [encode]).
  Uint8List encodeUnchecked() {
    final out = Uint8List(blockSize);
    final n = latin1.encode(name.length > nameLength ? name.substring(0, nameLength) : name);
    out.setRange(0, n.length, n);
    final b = ByteData.sublistView(out);
    for (var i = 0; i < tapCount; i++) {
      b.setFloat32(nameLength + i * 4, taps[i], Endian.little);
    }
    return out;
  }

  /// Compares the taps with [other]. Names are compared exactly.
  FirComparison compareTo(FirFilter other, {double tolerance = defaultTolerance}) {
    var maxError = 0.0;
    final differing = <int>[];
    for (var i = 0; i < tapCount; i++) {
      final a = taps[i];
      final b = other.taps[i];
      final e = (a.isNaN || b.isNaN) ? double.infinity : (a - b).abs();
      maxError = math.max(maxError, e);
      if (e > tolerance) differing.add(i);
    }
    return FirComparison(
      nameMatches: name == other.name,
      maxError: maxError,
      differingTaps: differing,
    );
  }

  /// The coefficients as text, one per line (read by [FirCoefficientParser]
  /// and other FIR tools).
  String toText() => '${taps.join('\n')}\n';

  /// Same name and the same taps within [defaultTolerance]: what a
  /// quantised read-back of this filter gives.
  bool sameAs(FirFilter other) {
    final c = compareTo(other);
    return c.nameMatches && c.differingTaps.isEmpty;
  }

  @override
  String toString() => 'FirFilter("$name", ${isUnitImpulse ? 'unit impulse' : '$tapCount taps'})';
}

/// Result of [FirFilter.compareTo].
class FirComparison {
  const FirComparison({
    required this.nameMatches,
    required this.maxError,
    required this.differingTaps,
  });

  final bool nameMatches;
  final double maxError;

  /// Indices of taps that differ by more than the tolerance.
  final List<int> differingTaps;

  bool get matches => nameMatches && differingTaps.isEmpty;

  @override
  String toString() =>
      'FirComparison(name ${nameMatches ? 'ok' : 'differs'}, maxError $maxError, '
      '${differingTaps.length} taps differ)';
}

/// Coefficients read from a text file, before they become a [FirFilter].
class FirCoefficientImport {
  const FirCoefficientImport({required this.taps, required this.valuesInFile});

  /// Always [FirFilter.tapCount] values; zero padded at the end.
  final List<double> taps;

  /// Number of coefficients the file contained.
  final int valuesInFile;

  /// True if the file had fewer than 512 values and zeros were appended.
  bool get padded => valuesInFile < FirFilter.tapCount;

  FirFilter toFilter(String name) => FirFilter(name: name, taps: taps)..validate();
}

/// Parses coefficient files: plain text, one or more numbers per line,
/// separated by commas, semicolons, tabs or spaces. Empty lines and lines
/// starting with `#`, `;`, `%` or `//` are ignored. Decimal point only.
///
/// At most 512 values; shorter files are zero padded (reported via
/// [FirCoefficientImport.padded]). Any value that is not a finite number in
/// the 8.24 range refuses the whole file, with the line number.
abstract final class FirCoefficientParser {
  static final RegExp _separators = RegExp(r'[,;\s]+');

  static FirCoefficientImport parse(String text) {
    final values = <double>[];
    final lines = const LineSplitter().convert(text);
    for (var ln = 0; ln < lines.length; ln++) {
      var line = lines[ln].trim();
      if (ln == 0 && line.startsWith('﻿')) line = line.substring(1).trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('%') || line.startsWith('//')) {
        continue;
      }
      if (line.startsWith(';')) continue;
      for (final token in line.split(_separators)) {
        if (token.isEmpty) continue;
        final v = double.tryParse(token);
        if (v == null) {
          throw ValidationException('line ${ln + 1}: "$token" is not a number');
        }
        if (!v.isFinite) throw ValidationException('line ${ln + 1}: value is not finite');
        if (v < FirFilter.tapMin || v >= FirFilter.tapMaxExclusive) {
          throw ValidationException(
            'line ${ln + 1}: $v outside ${FirFilter.tapMin} .. < ${FirFilter.tapMaxExclusive}',
          );
        }
        values.add(v);
        if (values.length > FirFilter.tapCount) {
          throw ValidationException(
            'more than ${FirFilter.tapCount} coefficients (line ${ln + 1}); the device has '
            '${FirFilter.tapCount} taps per channel',
          );
        }
      }
    }
    if (values.isEmpty) throw ValidationException('no coefficients in file');
    return FirCoefficientImport(
      taps: [...values, ...List<double>.filled(FirFilter.tapCount - values.length, 0)],
      valuesInFile: values.length,
    );
  }
}
