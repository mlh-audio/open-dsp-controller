import 'dart:async';
import 'dart:typed_data';

import '../model/validation.dart';
import '../problem/problem.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import '../session/device_session.dart';
import 'preset_v118.dart';
import 'preset_v118_codec.dart';
import 'preset_validation.dart';

/// Timing and retry policy of a preset import.
class ImportConfig {
  const ImportConfig({this.settle = const Duration(milliseconds: 600), this.maxAttempts = 3});

  /// Wait after the last import datagram was acknowledged before reading the
  /// state back. Our documentation measured the device applying an import
  /// in stages over roughly 240 ms; another controller program's import
  /// against the v118 emulator showed the device taking ~375 ms before it
  /// ACKed the next datagram (it applied the sync). That program sends the
  /// FIR blocks right after the sync without a wait (stop-and-wait per
  /// datagram) and reads back only after the user closes its success
  /// dialog. 600 ms keeps margin over both. Emulation timing only; not
  /// confirmed on real hardware.
  final Duration settle;

  /// Imports (send + settle + read-back) before giving up.
  final int maxAttempts;
}

/// Outcome of [PresetImporter.importPreset].
class ImportResult {
  ImportResult({
    required this.ok,
    required this.attempts,
    this.mismatchedFields = const [],
    this.error,
    this.problem,
    this.finalImage,
  });

  /// True only if a full sync read after the import matched the preset in
  /// every byte except the device name.
  final bool ok;
  final int attempts;

  /// Fields that still differed after the last attempt (empty when [ok]).
  final List<String> mismatchedFields;
  final String? error;

  /// Why it failed, with a code (see [ProblemCode]); null when it worked.
  final AppProblem? problem;

  /// The image read back after the last attempt, if any.
  final Uint8List? finalImage;

  @override
  String toString() =>
      'ImportResult(ok=$ok attempts=$attempts'
      '${error == null ? '' : ' error=$error'}'
      '${mismatchedFields.isEmpty ? '' : ' mismatched=$mismatchedFields'})';
}

/// Imports a v118 preset into one device and proves it arrived.
///
/// Workaround for documented device behaviour, not a fix of it: another
/// command that reaches the device during a multi-datagram import can make it
/// drop the import (and the command) while everything is still acknowledged.
/// So the importer
///
/// 1. validates the whole preset before anything is queued,
/// 2. holds the device's queue for the whole import ([DeviceSession.
///    enqueueExclusive]), so no other command of this app can reach that
///    device in between,
/// 3. checks that the device reports the same flow letter and platform as
///    the preset (the documented import check), and sends nothing otherwise,
/// 4. after sending, waits [ImportConfig.settle] and reads the full state
///    back; only a byte-identical read-back (device name excluded, the
///    device keeps its own) counts as success, otherwise it imports again.
///
/// What this cannot see: whether the DSP actually runs the values the state
/// image shows. Our documentation describes a limiter race on v118 after
/// preset loads; re-checking the limiters afterwards belongs to the v118
/// platform adapter. Commands from other software on the network can also
/// still interrupt an import; the read-back then reports it.
class PresetImporter {
  const PresetImporter({
    this.validator = const PresetValidator(),
    this.config = const ImportConfig(),
  });

  final PresetValidator validator;
  final ImportConfig config;

  /// First byte compared after an import. Bytes before it are the device
  /// name, which the device does not take from the file.
  static const int verifyFrom = 32;

  /// Throws [ValidationException] (before queueing anything) if the preset
  /// has invalid values. Otherwise returns an honest result.
  Future<ImportResult> importPreset(DeviceSession session, PresetV118 preset) {
    final bytes = prepare(preset);
    return session.enqueueExclusive('preset import', (ctx) => importWithin(ctx, bytes));
  }

  /// Validates [preset] and checks its platform. Throws
  /// [ValidationException]; returns the image to send otherwise.
  Uint8List prepare(PresetV118 preset) {
    validator.validate(preset);
    final filePlatform = preset.platformId;
    if (filePlatform != PlatformId.v118) {
      throw ValidationException(
        'preset is for ${filePlatform ?? 'an unknown platform'}, this codec writes '
        '${PlatformId.v118} only',
        code: ProblemCode.importPlatformMismatch,
        facts: {
          ProblemFact.filePlatform: filePlatform?.toString(),
          ProblemFact.devicePlatform: PlatformId.v118.toString(),
        },
      );
    }
    return PresetV118Codec.encode(preset);
  }

  /// Runs the import steps 3 and 4 inside a job that already holds the
  /// device's queue, so a caller can add its own steps (for example a
  /// limiter check) to the same locked job. [bytes] must come from
  /// [prepare].
  ///
  /// [platform] is the platform the device must report (v118 by default).
  /// [ignore] names offsets the device does not take from an import; they
  /// are left out of the read-back comparison.
  Future<ImportResult> importWithin(
    SessionContext ctx,
    Uint8List bytes, {
    PlatformId platform = PlatformId.v118,
    bool Function(int offset)? ignore,
    String Function(int offset)? fieldAt,
  }) async {
    Uint8List? current;
    try {
      current = await ctx.readSyncImage();
    } on DeviceCommException catch (e) {
      return ImportResult(
        ok: false,
        attempts: 0,
        error: 'could not read device: ${e.message}',
        problem: AppProblem(
          ProblemCode.importReadFailed,
          technical: 'could not read device: ${e.message}',
          cause: e,
        ),
      );
    }
    final devicePlatform = PlatformId.tryParse(
      fixedText(Uint8List.sublistView(current, 0, verifyFrom)),
    );
    if (devicePlatform != platform) {
      return ImportResult(
        ok: false,
        attempts: 0,
        error: 'device reports ${devicePlatform ?? 'no platform'}, preset is $platform',
        problem: AppProblem(
          ProblemCode.importPlatformMismatch,
          facts: {
            ProblemFact.devicePlatform: devicePlatform?.toString(),
            ProblemFact.filePlatform: platform.toString(),
          },
          technical: 'device reports ${devicePlatform ?? 'no platform'}, preset is $platform',
        ),
        finalImage: current,
      );
    }

    var attempts = 0;
    String? error;
    AppProblem? problem;
    var mismatched = <String>[];
    Uint8List? after;
    while (attempts < config.maxAttempts) {
      attempts++;
      try {
        await ctx.send(
          Command(function: FunctionCode.sync, status: CommandStatus.write, body: bytes),
        );
        await Future<void>.delayed(config.settle);
        after = await ctx.readSyncImage();
        mismatched = diffFields(bytes, after, ignore: ignore, fieldAt: fieldAt);
        if (mismatched.isEmpty) {
          return ImportResult(ok: true, attempts: attempts, finalImage: after);
        }
        error = 'read-back differs';
        problem = AppProblem(
          ProblemCode.importReadbackDiffers,
          facts: {ProblemFact.fields: List<String>.unmodifiable(mismatched)},
          technical: 'read-back differs in ${mismatched.length} field(s)',
        );
      } on DeviceCommException catch (e) {
        error = e.message;
        problem = e.problem;
      }
    }
    return ImportResult(
      ok: false,
      attempts: attempts,
      mismatchedFields: mismatched,
      error: error,
      problem: problem?.copyWith(facts: {ProblemFact.attempts: attempts}),
      finalImage: after,
    );
  }

  /// Names of the fields in which [actual] differs from [expected], ignoring
  /// the device name.
  static List<String> diffFields(
    Uint8List expected,
    Uint8List actual, {
    bool Function(int offset)? ignore,
    String Function(int offset)? fieldAt,
  }) {
    if (actual.length != expected.length) return ['length ${actual.length}'];
    final out = <String>{};
    for (var i = verifyFrom; i < expected.length; i++) {
      if (expected[i] != actual[i] && !(ignore?.call(i) ?? false)) {
        out.add((fieldAt ?? PresetV118Codec.fieldAt)(i));
      }
    }
    return out.toList();
  }
}
