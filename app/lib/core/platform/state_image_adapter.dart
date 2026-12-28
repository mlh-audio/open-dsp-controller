import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../fir/fir_filter.dart';
import '../model/device_parameter.dart';
import '../model/float32.dart';
import '../model/validation.dart';
import '../preset/preset_file.dart';
import '../preset/preset_import.dart';
import '../preset/preset_v118.dart';
import '../preset/preset_v118_codec.dart';
import '../preset/preset_v119.dart';
import '../preset/preset_validation.dart';
import '../preset/scene_directory.dart';
import '../problem/problem.dart';
import '../protocol/fir_commands.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import '../protocol/limiter_commands.dart';
import '../protocol/parameter_commands.dart';
import '../session/device_session.dart';
import 'device_identity.dart';
import 'device_info.dart';
import 'platform_adapter.dart';

/// Timing and policy of a platform adapter. Durations are placeholders with
/// margin over what our documentation measured in emulation; none is
/// confirmed on real hardware.
class AdapterConfig {
  const AdapterConfig({
    this.importConfig = const ImportConfig(),
    this.recallSettle = const Duration(milliseconds: 800),
    this.maxLimiterRounds = 4,
    this.restoreAfterErasedSlot = true,
    this.refreshNudgeFactor = 0.95,
    this.limits = const ChannelLimits(),
    this.firSettle = const Duration(milliseconds: 300),
    this.maxFirAttempts = 3,
    this.firTolerance = FirFilter.defaultTolerance,
    this.presetSaveSettle = const Duration(milliseconds: 500),
    this.v118Conversion = V118Conversion.deviceConverts,
  });

  final ImportConfig importConfig;

  /// Wait after a preset recall before reading back. Documented: the DSP
  /// writes of a recall take about 510 ms in emulation; the emulator also
  /// pushed a full sync on its own ~390 ms after the recall ACK (seen with
  /// another controller program). The session ACKs that push like any
  /// data frame; the read-back after this wait stays the authority.
  final Duration recallSettle;

  /// Write + read-back rounds per limiter write.
  final int maxLimiterRounds;

  /// A limiter field that stays unchanged after this many write rounds is
  /// reported as adjusted by the device (clamped) and not resent. Was 2;
  /// with 2, a write lost twice while a late ACK confirmed it looked like a
  /// clamp in the loss harness (about 1 in 60 runs).
  static const int unchangedRoundsBeforeAdjusted = 3;

  /// After recalling a slot that turns out to be erased, import the state
  /// from before the recall again.
  final bool restoreAfterErasedSlot;

  /// [StateImageAdapter.refreshPeakThreshold] first writes the stored threshold
  /// times this factor (a slightly lower threshold, the safe direction),
  /// then the stored threshold itself.
  final double refreshNudgeFactor;

  final ChannelLimits limits;

  /// Wait after a FIR load before reading it back. Placeholder: the load is
  /// 5 datagrams plus about 100 DSP safeloads in emulation; the time on
  /// hardware is not measured.
  final Duration firSettle;

  /// Load + read-back rounds per FIR.
  final int maxFirAttempts;

  /// Largest accepted difference per tap on FIR read-back.
  final double firTolerance;

  /// Wait after a scene save before reading the directory. Placeholder: the
  /// save writes the EEPROM; time on hardware not measured.
  final Duration presetSaveSettle;

  /// Newer platform: how a v118 file is imported (see [V118Conversion]).
  final V118Conversion v118Conversion;
}

/// The v118 adapter's name for [AdapterConfig].
typedef V118AdapterConfig = AdapterConfig;

/// What a whole-state import sends and how its read-back is judged.
class ImportPlan {
  ImportPlan({
    required this.bytes,
    required this.expectedLimiters,
    this.ignore,
    this.notes = const [],
  });

  /// The state to send.
  final Uint8List bytes;

  /// Limiter values the device must hold afterwards.
  final List<LimiterTarget> expectedLimiters;

  /// Offsets the device does not take from an import (left out of the
  /// read-back comparison); null = compare everything after the name.
  final bool Function(int offset)? ignore;

  /// Facts about the import to show the user (for example fields the device
  /// does not take from a file).
  final List<String> notes;
}

/// What both documented platforms share: the same 2232-byte layout at the
/// start of the state image, the same command codes and limiter, FIR and
/// scene commands. Workarounds every whole-device operation runs, not fixes:
///
/// * **Limiter read-back after import, recall and power-up.** Every whole-
///   device operation ends with a read of the stored limiter values of all
///   channels. Values that differ from what the app expects are written
///   again with single commands and verified; an erased slot (0xFF data) is
///   detected and, by default, the previous state is imported again.
/// * **Peak threshold safeload timing.** Both firmwares hand limiter values
///   to the DSP through a software safeload. Whatever goes wrong there stays
///   inside the DSP: the stored state still shows the intended threshold, so
///   no read-back can see it ([peakRaceIssue] says how well this is backed).
///   Every channel whose peak threshold the firmware wrote is reported as
///   [ChannelLimiterReport.peakLiveStateUnverified], and
///   [refreshPeakThreshold] re-writes one channel's threshold.
/// * **Import interruption.** Whole-device operations hold the device queue
///   for their whole duration, see [PresetImporter].
///
/// Platform specifics are the abstract members below.
abstract class StateImageAdapter implements PlatformAdapter {
  StateImageAdapter(
    this.session,
    this.identity, {
    required this.config,
    this.validator = const PresetValidator(),
  }) : commands = LimiterCommands(limits: config.limits),
       paramCommands = ParameterCommands(limits: config.limits),
       importer = PresetImporter(validator: validator, config: config.importConfig);

  @override
  final DeviceSession session;
  @override
  final DeviceIdentity identity;
  final AdapterConfig config;
  final PresetValidator validator;
  final LimiterCommands commands;
  final ParameterCommands paramCommands;
  final PresetImporter importer;

  static const int channelCount = PresetV118.channelCount;

  // ---------------------------------------------------------------------------
  // Platform specifics

  /// Length of this platform's state image.
  int get stateLength;

  /// Size of this platform's scene directory reply.
  int get sceneDirectoryLength;

  /// Platform digits the device must report before an import.
  PlatformId get platformId;

  /// The issue that makes a peak threshold written by the firmware
  /// unverifiable by read-back on this platform.
  KnownIssue get peakRaceIssue;

  /// Validates [file] for this platform and says what to send. Throws
  /// [ValidationException] or [FormatException] before anything is sent.
  ImportPlan planFileImport(PresetFile file, {V118Conversion? v118Conversion});

  /// Plan for importing a state read from this device again (backup after
  /// an erased slot, state edits). Throws [ValidationException] if the
  /// state is not safe to send.
  ImportPlan planStateImport(Uint8List state);

  /// Error text if [edited] changes something this platform's import does
  /// not take, else null. Checked before anything is sent.
  String? refuseEdit(Uint8List current, Uint8List edited) => null;

  /// Limiter values of every channel of [state].
  List<LimiterTarget> limiterTargetsOf(Uint8List state) => [
    for (final c in PresetV118Codec.decode(
      Uint8List.sublistView(state, 0, PresetV118.length),
    ).channels)
      LimiterTarget.fromPreset(c),
  ];

  Future<ImportResult> importPlanWithin(SessionContext ctx, ImportPlan plan) =>
      importer.importWithin(
        ctx,
        plan.bytes,
        platform: platformId,
        ignore: plan.ignore,
        fieldAt: stateLength == PresetV118.length ? null : PresetV119.fieldAt,
      );

  // ---------------------------------------------------------------------------
  // Single limiter writes

  /// The platform has the RMS auto command (48). Off unless proven.
  bool get supportsRmsAuto => false;

  @override
  Future<LimiterWriteResult> setLimiter(int channel, LimiterTarget target) {
    _validateTarget(channel, target);
    return session.enqueue((ctx) => _writeLimiter(ctx, channel, target.withAutoValues()));
  }

  void _validateTarget(int channel, LimiterTarget t) {
    final l = config.limits;
    l.checkChannel(channel);
    if (t.rmsAuto != null && !supportsRmsAuto) {
      throw UnsupportedError('RMS limiter auto is not known on this platform');
    }
    if (t.rmsAuto == true &&
        ((t.rmsAttackMs != null && t.rmsAttackMs != LimiterTarget.autoAttackMs) ||
            (t.rmsRelease != null && t.rmsRelease != LimiterTarget.autoRelease))) {
      throw ValidationException(
        'RMS auto sets attack ${LimiterTarget.autoAttackMs} ms and release '
        '${LimiterTarget.autoRelease}; other values cannot be set with it',
        facts: {ProblemFact.channel: channel, ProblemFact.parameter: 'rms.auto'},
      );
    }
    l.checkRmsLimiter(
      attackMs: t.rmsAttackMs,
      release: t.rmsRelease,
      thresholdVrms: t.rmsThresholdVrms,
    );
    l.checkPeakLimiter(
      holdMs: t.peakHoldMs,
      decayMs: t.peakDecayMs,
      thresholdVp: t.peakThresholdVp,
    );
  }

  List<(String, Command)> _plan(int channel, LimiterTarget t, List<String> fields) {
    final out = <(String, Command)>[];
    for (final f in fields) {
      final cmd = switch (f) {
        'rms.attack' => commands.rmsAttack(channel, t.rmsAttackMs!),
        'rms.release' => commands.rmsRelease(channel, t.rmsRelease!),
        'rms.threshold' => commands.rmsThreshold(channel, t.rmsThresholdVrms!),
        'rms.bypass' => commands.rmsBypass(channel, t.rmsBypass!),
        'peak.hold' => commands.peakHold(channel, t.peakHoldMs!),
        'peak.decay' => commands.peakDecay(channel, t.peakDecayMs!),
        'peak.threshold' => commands.peakThreshold(channel, t.peakThresholdVp!),
        'peak.bypass' => commands.peakBypass(channel, t.peakBypass!),
        'rms.auto' => commands.rmsAuto(channel, t.rmsAuto!),
        _ => throw StateError(f),
      };
      out.add((f, cmd));
    }
    // Auto flag first, then attack/release (the vendor software's order).
    // Threshold last, after hold and decay, so the device has its final hold
    // value before the threshold is written.
    int rank(String f) => f == 'rms.auto' ? -1 : (f == 'peak.threshold' ? 1 : 0);
    out.sort((a, b) => rank(a.$1) - rank(b.$1));
    return out;
  }

  /// Read, write differing fields, read back; repeat. A field the device
  /// acknowledged but left unchanged in two rounds is reported as
  /// [LimiterWriteResult.deviceAdjusted] instead of being sent forever.
  Future<LimiterWriteResult> _writeLimiter(
    SessionContext ctx,
    int channel,
    LimiterTarget target, {
    Uint8List? current,
  }) async {
    final sent = <String>[];
    final unchangedRounds = <String, int>{};
    final adjusted = <String, Object>{};
    var rounds = 0;
    String? error;
    AppProblem? problem;
    Uint8List? image = current;
    LimiterState? state;
    while (rounds < config.maxLimiterRounds) {
      rounds++;
      try {
        image ??= await ctx.readSyncImage();
        state = LimiterState.read(image, channel);
        final locked = _lockedByAuto(state, target);
        if (rounds == 1 && locked != null) {
          return LimiterWriteResult(
            channel: channel,
            ok: false,
            readBackVerified: true,
            rounds: rounds,
            mismatches: target.differences(state),
            stored: state,
            error: locked,
            problem: AppProblem(
              ProblemCode.writeInvalid,
              facts: {ProblemFact.channel: channel, ProblemFact.parameter: 'rms.auto'},
              technical: locked,
            ),
          );
        }
        final todo = target.differences(state).where((f) => !adjusted.containsKey(f)).toList();
        if (todo.isEmpty) break;
        final before = state;
        for (final (field, cmd) in _plan(channel, target, todo)) {
          await ctx.send(cmd);
          sent.add(field);
        }
        image = await ctx.readSyncImage();
        state = LimiterState.read(image, channel);
        for (final f in todo) {
          if (before.valueOf(f) == state.valueOf(f) && target.differences(state).contains(f)) {
            final n = (unchangedRounds[f] ?? 0) + 1;
            unchangedRounds[f] = n;
            if (n >= AdapterConfig.unchangedRoundsBeforeAdjusted) adjusted[f] = state.valueOf(f);
          }
        }
        error = null;
        problem = null;
      } on DeviceCommException catch (e) {
        error = e.message;
        problem = e.problem;
        image = null;
      }
    }
    final mismatches = state == null ? LimiterState.fields : target.differences(state);
    return LimiterWriteResult(
      channel: channel,
      ok: state != null && mismatches.isEmpty,
      readBackVerified: state != null,
      rounds: rounds,
      sentFields: sent,
      mismatches: mismatches,
      deviceAdjusted: adjusted,
      stored: state,
      caveats: [
        if (sent.contains('peak.threshold')) peakRaceIssue,
        if (sent.any((f) => f.startsWith('peak.'))) KnownIssue.peakOvershoot,
      ],
      error: state == null ? (error ?? 'no read-back') : error,
      problem: state == null
          ? (problem ?? const AppProblem(ProblemCode.writeNoReadback, technical: 'no read-back'))
          : mismatches.isEmpty
          ? null
          : (problem ??
                AppProblem(
                  ProblemCode.writeDeviating,
                  facts: {ProblemFact.channel: channel, ProblemFact.fields: mismatches},
                  technical: 'limiter fields not stored: ${mismatches.join(', ')}',
                )),
    );
  }

  /// While RMS auto is on, attack and release are locked like in the vendor
  /// software: a change needs `rmsAuto: false` in the same target.
  String? _lockedByAuto(LimiterState s, LimiterTarget t) {
    if (!supportsRmsAuto || !s.rmsAuto || t.rmsAuto != null) return null;
    final attack = t.rmsAttackMs != null && t.rmsAttackMs != s.rmsAttackMs;
    final release = t.rmsRelease != null && t.rmsRelease != s.rmsRelease;
    if (!attack && !release) return null;
    return 'RMS auto is on: attack and release are locked (turn auto off in the same write)';
  }

  // ---------------------------------------------------------------------------
  // Limiter check

  @override
  Future<LimiterCheckReport> checkLimiters({List<LimiterTarget?>? expected, bool correct = true}) {
    _checkExpected(expected);
    return session.enqueueExclusive(
      'limiter check',
      (ctx) => _checkLimiters(
        ctx,
        expected: expected,
        correct: correct,
        // Called after power-up or on demand: the firmware wrote every peak
        // threshold at power-up, so none can be confirmed.
        peakWrittenByFirmware: true,
      ),
    );
  }

  void _checkExpected(List<LimiterTarget?>? expected) {
    if (expected == null) return;
    if (expected.length != channelCount) {
      throw ValidationException('expected limiter list needs $channelCount entries');
    }
    for (var ch = 0; ch < channelCount; ch++) {
      final t = expected[ch];
      if (t != null) _validateTarget(ch, t);
    }
  }

  /// Limiter check inside a job that already holds the device queue.
  Future<LimiterCheckReport> checkLimitersWithin(
    SessionContext ctx, {
    List<LimiterTarget?>? expected,
    Uint8List? image,
    bool correct = true,
    bool peakWrittenByFirmware = false,
  }) => _checkLimiters(
    ctx,
    expected: expected,
    correct: correct,
    peakWrittenByFirmware: peakWrittenByFirmware,
    image: image,
  );

  Future<LimiterCheckReport> _checkLimiters(
    SessionContext ctx, {
    List<LimiterTarget?>? expected,
    required bool correct,
    required bool peakWrittenByFirmware,
    Uint8List? image,
  }) async {
    try {
      image ??= await ctx.readSyncImage();
    } on DeviceCommException catch (e) {
      return LimiterCheckReport(
        channels: const [],
        error: 'could not read device: ${e.message}',
        problem: e.problem,
      );
    }
    final reports = <ChannelLimiterReport>[];
    for (var ch = 0; ch < channelCount; ch++) {
      final stored = LimiterState.read(image, ch);
      final want = expected?[ch];
      final mismatches = want?.differences(stored) ?? const <String>[];
      LimiterWriteResult? correction;
      if (correct && want != null && mismatches.isNotEmpty) {
        correction = await _writeLimiter(ctx, ch, want, current: image);
      }
      final now = correction?.stored ?? stored;
      reports.add(
        ChannelLimiterReport(
          channel: ch,
          stored: now,
          problems: now.implausible(),
          mismatches: mismatches,
          correction: correction,
          peakLiveStateUnverified:
              !now.peakBypass &&
              (peakWrittenByFirmware ||
                  (correction?.sentFields.contains('peak.threshold') ?? false)),
        ),
      );
    }
    return LimiterCheckReport(channels: reports);
  }

  // ---------------------------------------------------------------------------
  // Whole-device operations

  @override
  Future<DeviceApplyReport> importPreset(
    Uint8List presetFile, {
    bool applyFir = false,
    bool muteDuringFirTransfer = true,
    V118Conversion? v118Conversion,
  }) {
    final file = PresetFile.parse(presetFile);
    final plan = planFileImport(file, v118Conversion: v118Conversion);
    final firs = applyFir ? file.firs : null;
    if (applyFir && firs == null) {
      throw ValidationException('file has no FIR blocks to apply', code: ProblemCode.fileSdInvalid);
    }
    for (final f in firs ?? const <FirFilter>[]) {
      f.validate();
    }
    return session.enqueueExclusive('preset import', (ctx) async {
      final r = await importPlanWithin(ctx, plan);
      if (r.attempts == 0) {
        return DeviceApplyReport(
          operation: 'import',
          importResult: r,
          notes: plan.notes,
          error: r.error,
          problem: r.problem,
        );
      }
      final limiters = await _checkLimiters(
        ctx,
        expected: plan.expectedLimiters,
        correct: true,
        peakWrittenByFirmware: true,
        image: r.finalImage,
      );
      List<FirWriteResult>? firResults;
      if (firs != null) {
        firResults = [
          for (var ch = 0; ch < firs.length; ch++)
            await _loadFir(ctx, 'load', ch, firs[ch], mute: muteDuringFirTransfer),
        ];
      }
      return DeviceApplyReport(
        operation: 'import',
        importResult: r,
        limiters: limiters,
        firResults: firResults,
        notes: plan.notes,
        caveats: [peakRaceIssue],
      );
    });
  }

  @override
  Future<PresetFile> exportPresetFile({bool includeFir = true}) => session.enqueue((ctx) async {
    final state = await ctx.readSyncImage();
    if (!includeFir) return PresetFile(state: state);
    final firs = <FirFilter>[];
    for (var ch = 0; ch < channelCount; ch++) {
      final f = await _readFirFrame(ctx, ch);
      if (f == null) {
        throw SessionTimeoutException(
          'no FIR reply for output ${ch + 1}',
          code: ProblemCode.firNoReadback,
          host: session.address.host,
        );
      }
      firs.add(f);
    }
    return PresetFile(state: state, firs: firs);
  });

  @override
  Future<DeviceApplyReport> recallPreset(
    int slot, {
    Uint8List? expectedFile,
    bool allowEmptySlot = false,
  }) {
    _checkSlot(slot);
    final recall = PresetCommands.recall(slot);
    List<LimiterTarget>? expected;
    if (expectedFile != null) {
      expected = planFileImport(PresetFile.parse(expectedFile)).expectedLimiters;
    }
    return session.enqueueExclusive('preset recall', (ctx) async {
      if (!allowEmptySlot) {
        final dir = await _readDirectory(ctx);
        if (dir == null) {
          return DeviceApplyReport(
            operation: 'recall',
            error: 'could not read the scene directory; nothing recalled',
            problem: const AppProblem(
              ProblemCode.sceneDirUnreadable,
              technical: 'could not read the scene directory; nothing recalled',
            ),
          );
        }
        if (dir[slot].isEmpty) {
          return DeviceApplyReport(
            operation: 'recall',
            caveats: const [KnownIssue.emptyPresetSlot],
            error: 'slot $slot is empty; nothing recalled',
            problem: AppProblem(
              ProblemCode.sceneSlotEmpty,
              facts: {ProblemFact.slot: slot},
              technical: 'slot $slot is empty; nothing recalled',
            ),
          );
        }
      }
      Uint8List before;
      try {
        before = await ctx.readSyncImage();
      } on DeviceCommException catch (e) {
        return DeviceApplyReport(
          operation: 'recall',
          error: 'could not read device before recall: ${e.message}',
          problem: e.problem,
        );
      }
      try {
        await ctx.send(recall);
      } on DeviceCommException catch (e) {
        return DeviceApplyReport(operation: 'recall', error: e.message, problem: e.problem);
      }
      await Future<void>.delayed(config.recallSettle);
      Uint8List after;
      try {
        after = await ctx.readSyncImage();
      } on DeviceCommException catch (e) {
        return DeviceApplyReport(
          operation: 'recall',
          recallSent: true,
          error: 'could not read device after recall: ${e.message}',
          problem: e.problem,
        );
      }

      final erased = looksErased(after);
      if (erased) {
        ImportResult? restored;
        String? error = 'slot $slot looks erased (0xFF data was loaded)';
        if (config.restoreAfterErasedSlot) {
          final backup = _validBackup(before);
          if (backup == null) {
            error = '$error; the state before the recall is not valid, nothing restored';
          } else {
            restored = await importPlanWithin(ctx, backup);
            error = restored.ok
                ? '$error; previous state restored'
                : '$error; restoring the previous state failed';
          }
        }
        final previous = _validBackup(before);
        final limiters = await _checkLimiters(
          ctx,
          expected: previous?.expectedLimiters,
          correct: restored != null,
          peakWrittenByFirmware: true,
          image: restored?.finalImage,
        );
        return DeviceApplyReport(
          operation: 'recall',
          recallSent: true,
          erasedSlotLoaded: true,
          restoredPrevious: restored,
          limiters: limiters,
          caveats: [KnownIssue.emptyPresetSlot, peakRaceIssue],
          error: error,
          problem: AppProblem(
            restored?.ok ?? false
                ? ProblemCode.sceneSlotErasedRestored
                : ProblemCode.sceneSlotErasedNotRestored,
            facts: {ProblemFact.slot: slot},
            technical: error,
          ),
        );
      }

      final limiters = await _checkLimiters(
        ctx,
        expected: expected,
        correct: true,
        peakWrittenByFirmware: true,
        image: after,
      );
      return DeviceApplyReport(
        operation: 'recall',
        recallSent: true,
        limiters: limiters,
        caveats: [peakRaceIssue],
      );
    });
  }

  @override
  Future<DeviceApplyReport> editState(String label, void Function(Uint8List image) edit) =>
      session.enqueueExclusive(label, (ctx) => editAndImport(ctx, label, edit));

  // ---------------------------------------------------------------------------
  // Scenes

  /// Slots of this platform's directory.
  int get sceneSlotCount => sceneDirectoryLength ~/ SceneDirectory.nameLength;

  void _checkSlot(int slot) {
    if (slot < 0 || slot >= sceneSlotCount) {
      throw ValidationException(
        'scene slot $slot out of 0..${sceneSlotCount - 1}',
        code: ProblemCode.writeOutOfRange,
        facts: {ProblemFact.slot: slot, ProblemFact.min: 0, ProblemFact.max: sceneSlotCount - 1},
      );
    }
  }

  @override
  Future<SceneDirectory> readSceneDirectory() => session.enqueue((ctx) async {
    final dir = await _readDirectory(ctx);
    if (dir == null) {
      throw SessionTimeoutException(
        'no scene directory from ${session.address}',
        code: ProblemCode.sceneDirUnreadable,
        host: session.address.host,
      );
    }
    return dir;
  });

  @override
  Future<PresetSlotResult> savePreset(int slot, String name) {
    _checkSlot(slot);
    final cmd = PresetCommands.save(slot, name);
    return _presetSlot('save', slot, cmd, (d) => d[slot].name == name);
  }

  @override
  Future<PresetSlotResult> clearPresetNames() =>
      _presetSlot('clearNames', null, PresetCommands.clearAllNames(), (d) => d.used.isEmpty);

  Future<PresetSlotResult> _presetSlot(
    String op,
    int? slot,
    Command cmd,
    bool Function(SceneDirectory d) check,
  ) => session.enqueue((ctx) async {
    try {
      await ctx.send(cmd);
    } on DeviceCommException catch (e) {
      return PresetSlotResult(
        operation: op,
        slot: slot,
        acknowledged: false,
        error: e.message,
        problem: e.problem,
      );
    }
    await Future<void>.delayed(config.presetSaveSettle);
    final dir = await _readDirectory(ctx);
    if (dir == null) {
      return PresetSlotResult(
        operation: op,
        slot: slot,
        acknowledged: true,
        error: 'could not read the scene directory back',
        problem: AppProblem(
          ProblemCode.sceneSaveUnconfirmed,
          facts: {ProblemFact.slot: ?slot},
          technical: 'could not read the scene directory back',
        ),
      );
    }
    final ok = check(dir);
    return PresetSlotResult(
      operation: op,
      slot: slot,
      acknowledged: true,
      verified: ok,
      directory: dir,
      error: ok ? null : 'directory read-back does not show the change',
      problem: ok
          ? null
          : AppProblem(
              ProblemCode.sceneSaveUnconfirmed,
              facts: {ProblemFact.slot: ?slot},
              technical: 'directory read-back does not show the change',
            ),
    );
  });

  Future<SceneDirectory?> _readDirectory(SessionContext ctx) async {
    final f = await ctx.readFrame(
      PresetCommands.readDirectory(),
      accept: (f) =>
          f.header.function == FunctionCode.preset && f.body.length == sceneDirectoryLength,
      attempts: session.config.maxReadAttempts,
    );
    return f == null ? null : SceneDirectory.parse(f.body);
  }

  // ---------------------------------------------------------------------------
  // FIR

  @override
  Future<FirReadResult> readFir(int channel) {
    config.limits.checkChannel(channel);
    return session.enqueue((ctx) async {
      final f = await _readFirFrame(ctx, channel);
      final b = await ctx.readFrame(
        Command(
          function: FunctionCode.firBypass,
          status: CommandStatus.read,
          channel: channel,
          io: ChannelIo.output.code,
        ),
        accept: (r) =>
            r.header.function == FunctionCode.firBypass &&
            r.header.channel == channel &&
            r.body.length == 1,
        attempts: session.config.maxReadAttempts,
      );
      return FirReadResult(
        channel: channel,
        filter: f,
        bypassed: b == null ? null : b.body[0] != 0,
        error: f == null || b == null ? 'no complete reply from the device' : null,
        problem: f == null || b == null
            ? AppProblem(
                ProblemCode.firNoReadback,
                facts: {ProblemFact.channel: channel},
                technical: 'no complete reply from the device',
              )
            : null,
      );
    });
  }

  @override
  Future<FirWriteResult> loadFir(int channel, FirFilter filter, {bool muteDuringTransfer = true}) {
    config.limits.checkChannel(channel);
    filter.validate();
    return session.enqueueExclusive(
      'FIR load',
      (ctx) => _loadFir(ctx, 'load', channel, filter, mute: muteDuringTransfer),
    );
  }

  Future<FirFilter?> _readFirFrame(SessionContext ctx, int channel) async {
    final f = await ctx.readFrame(
      FirCommands.read(channel),
      accept: (r) =>
          r.header.function == FunctionCode.fir &&
          r.header.channel == channel &&
          r.body.length == FirFilter.blockSize,
      attempts: session.config.maxReadAttempts,
    );
    return f == null ? null : FirFilter.decode(f.body);
  }

  /// Mute (if asked and not muted), load + read back up to
  /// [AdapterConfig.maxFirAttempts] times, restore the mute. Runs inside
  /// a job that holds the device queue.
  Future<FirWriteResult> loadFirWithin(
    SessionContext ctx,
    String op,
    int channel,
    FirFilter filter, {
    required bool mute,
    String? workaround,
    Command? command,
  }) => _loadFir(ctx, op, channel, filter, mute: mute, workaround: workaround, command: command);

  Future<FirWriteResult> _loadFir(
    SessionContext ctx,
    String op,
    int channel,
    FirFilter filter, {
    required bool mute,
    String? workaround,
    Command? command,
  }) async {
    final muteParam = DeviceParameter.mute(channel, ChannelIo.output);
    var mutedHere = false;
    if (mute) {
      try {
        final image = await ctx.readSyncImage();
        if (!(muteParam.decode(image) as bool)) {
          await ctx.send(paramCommands.mute(channel, ChannelIo.output, muted: true));
          mutedHere = true;
        }
      } on DeviceCommException catch (e) {
        return FirWriteResult(
          operation: op,
          channel: channel,
          attempts: 0,
          workaround: workaround,
          error:
              'could not mute output ${channel + 1} for the transfer, nothing loaded: ${e.message}',
          problem: e.problem.copyWith(facts: {ProblemFact.channel: channel}),
        );
      }
    }
    final cmd = command ?? FirCommands.load(channel, filter);
    var attempts = 0;
    FirComparison? cmp;
    String? error;
    ProblemCode? code;
    AppProblem? sendProblem;
    while (attempts < config.maxFirAttempts) {
      attempts++;
      try {
        await ctx.send(cmd);
      } on DeviceCommException catch (e) {
        error = e.message;
        sendProblem = e.problem;
        code = null;
        continue;
      }
      await Future<void>.delayed(config.firSettle);
      final back = await _readFirFrame(ctx, channel);
      if (back == null) {
        error = 'no FIR read-back';
        code = ProblemCode.firNoReadback;
        continue;
      }
      cmp = back.compareTo(filter, tolerance: config.firTolerance);
      if (cmp.matches) {
        error = null;
        code = null;
        sendProblem = null;
        break;
      }
      error = 'read-back differs';
      code = ProblemCode.firReadbackDiffers;
    }
    var restored = true;
    if (mutedHere) restored = await _unmute(ctx, channel, muteParam);
    return FirWriteResult(
      operation: op,
      channel: channel,
      attempts: attempts,
      comparison: cmp,
      mutedForTransfer: mutedHere,
      muteRestored: restored,
      workaround: workaround,
      error: restored
          ? error
          : [?error, 'output ${channel + 1} is still muted (unmute not confirmed)'].join('; '),
      problem: error == null && restored
          ? null
          : code != null
          ? AppProblem(
              code,
              facts: {ProblemFact.channel: channel, ProblemFact.attempts: attempts},
              technical: error,
            )
          : sendProblem?.copyWith(facts: {ProblemFact.channel: channel}) ??
                AppProblem(
                  ProblemCode.writeNoAck,
                  facts: {ProblemFact.channel: channel},
                  technical: 'output ${channel + 1} is still muted (unmute not confirmed)',
                ),
    );
  }

  Future<bool> _unmute(SessionContext ctx, int channel, DeviceParameter muteParam) async {
    for (var i = 0; i < config.maxLimiterRounds; i++) {
      try {
        await ctx.send(paramCommands.mute(channel, ChannelIo.output, muted: false));
        final image = await ctx.readSyncImage();
        if (!(muteParam.decode(image) as bool)) return true;
      } on DeviceCommException {
        // try again
      }
    }
    return false;
  }

  /// Read, edit a copy, import with verification, check the limiters. Runs
  /// inside a job that holds the device queue.
  Future<DeviceApplyReport> editAndImport(
    SessionContext ctx,
    String label,
    void Function(Uint8List image) edit, {
    KnownIssue? caveat,
  }) async {
    Uint8List current;
    try {
      current = await ctx.readSyncImage();
    } on DeviceCommException catch (e) {
      return DeviceApplyReport(
        operation: label,
        error: 'could not read device: ${e.message}',
        problem: e.problem,
      );
    }
    final initial = Uint8List.fromList(current);
    final List<LimiterTarget> expected;
    try {
      expected = limiterTargetsOf(current);
    } on FormatException catch (e) {
      return DeviceApplyReport(
        operation: label,
        initialImage: initial,
        error: 'device state cannot be decoded: ${e.message}',
        problem: AppProblem(
          ProblemCode.devStateUndecodable,
          technical: 'device state cannot be decoded: ${e.message}',
          cause: e,
        ),
      );
    }
    final edited = Uint8List.fromList(current);
    edit(edited);
    if (edited.length != current.length) {
      return DeviceApplyReport(
        operation: label,
        initialImage: initial,
        error: 'edit changed the state length',
        problem: const AppProblem(
          ProblemCode.appUnexpected,
          technical: 'edit changed the state length',
        ),
      );
    }
    var same = true;
    for (var i = PresetImporter.verifyFrom; i < edited.length; i++) {
      if (edited[i] != current[i]) {
        same = false;
        break;
      }
    }
    if (same) {
      return DeviceApplyReport(
        operation: label,
        initialImage: initial,
        limiters: await _checkLimiters(
          ctx,
          expected: expected,
          correct: false,
          peakWrittenByFirmware: false,
          image: current,
        ),
      );
    }
    final refused = refuseEdit(current, edited);
    if (refused != null) {
      return DeviceApplyReport(
        operation: label,
        initialImage: initial,
        error: '$refused; nothing sent',
        problem: AppProblem(ProblemCode.writeNotTakenByImport, technical: '$refused; nothing sent'),
      );
    }
    final ImportPlan plan;
    try {
      plan = planStateImport(edited);
    } on ValidationException catch (e) {
      // Re-importing a state with invalid values (for example NaN) could
      // hang the device, so nothing is sent.
      return DeviceApplyReport(
        operation: label,
        initialImage: initial,
        error: 'device state is not valid, nothing changed: ${e.message}',
        problem: AppProblem(
          ProblemCode.devStateUndecodable,
          facts: e.facts,
          technical: 'device state is not valid, nothing changed: ${e.message}',
          cause: e,
        ),
      );
    }
    final r = await importPlanWithin(ctx, plan);
    final limiters = await _checkLimiters(
      ctx,
      expected: expected,
      correct: true,
      peakWrittenByFirmware: r.attempts > 0,
      image: r.finalImage,
    );
    return DeviceApplyReport(
      operation: label,
      initialImage: initial,
      importResult: r,
      limiters: limiters,
      caveats: [?caveat, peakRaceIssue],
      error: r.ok ? null : r.error,
      problem: r.ok ? null : r.problem,
    );
  }

  @override
  Future<PeakRefreshResult> refreshPeakThreshold(int channel) {
    config.limits.checkChannel(channel);
    return session.enqueue((ctx) async {
      final sent = <double>[];
      try {
        final state = LimiterState.read(await ctx.readSyncImage(), channel);
        final target = state.peakThresholdVp;
        if (state.implausible().any((p) => p.startsWith('peak.threshold'))) {
          return PeakRefreshResult(
            channel: channel,
            ok: false,
            error: 'stored peak threshold $target is not usable; set it with setLimiter',
            problem: AppProblem(
              ProblemCode.writeInvalid,
              facts: {ProblemFact.channel: channel, ProblemFact.deviceValue: target},
              technical: 'stored peak threshold $target is not usable; set it with setLimiter',
            ),
          );
        }
        // The documentation shows the firmware skipping DSP writes for a
        // value it already stores, so the same value alone would change
        // nothing. A slightly lower value first, then the stored one.
        final nudge = toFloat32(target * config.refreshNudgeFactor);
        for (final v in [nudge, target]) {
          await ctx.send(commands.peakThreshold(channel, v));
          sent.add(v);
        }
        final after = LimiterState.read(await ctx.readSyncImage(), channel);
        return PeakRefreshResult(
          channel: channel,
          ok: after.peakThresholdVp == target,
          thresholdVp: target,
          sentValues: sent,
          caveats: [peakRaceIssue],
          error: after.peakThresholdVp == target ? null : 'stored ${after.peakThresholdVp}',
          problem: after.peakThresholdVp == target
              ? null
              : AppProblem(
                  ProblemCode.writeDeviating,
                  facts: {
                    ProblemFact.channel: channel,
                    ProblemFact.requested: target,
                    ProblemFact.deviceValue: after.peakThresholdVp,
                  },
                  technical: 'stored ${after.peakThresholdVp}',
                ),
        );
      } on DeviceCommException catch (e) {
        return PeakRefreshResult(
          channel: channel,
          ok: false,
          sentValues: sent,
          error: e.message,
          problem: e.problem,
        );
      } on ValidationException catch (e) {
        return PeakRefreshResult(
          channel: channel,
          ok: false,
          sentValues: sent,
          error: e.message,
          problem: e.problem,
        );
      }
    });
  }

  // ---------------------------------------------------------------------------

  static bool looksErased(Uint8List image) {
    for (var ch = 0; ch < channelCount; ch++) {
      if (!LimiterState.read(image, ch).looksErased) return false;
    }
    return true;
  }

  /// A plan to import [image] again if it is a valid state, otherwise null.
  ImportPlan? _validBackup(Uint8List image) {
    if (looksErased(image)) return null;
    try {
      return planStateImport(image);
    } on ValidationException {
      return null;
    } on FormatException {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Device functions outside the state image

  /// The platform has the device functions (identify, device info, customer
  /// name, network setup). Off unless proven.
  bool get hasDeviceFunctions => false;

  void _requireDeviceFunctions(String what) {
    if (!hasDeviceFunctions) throw UnsupportedError('$what is not known on this platform');
  }

  Future<ReceivedFrame?> _readFunction(SessionContext ctx, int fn, int length) => ctx.readFrame(
    Command(function: fn, status: CommandStatus.read),
    accept: (f) => f.header.function == fn && f.body.length == length,
    attempts: session.config.maxReadAttempts,
  );

  Future<DeviceValueResult<T>> _readValue<T extends Object>(
    String op,
    int fn,
    int length,
    T Function(Uint8List body) decode,
  ) {
    _requireDeviceFunctions(op);
    return session.enqueue((ctx) async {
      final f = await _readFunction(ctx, fn, length);
      if (f == null) {
        return DeviceValueResult<T>(
          operation: op,
          error: 'no reply to $op',
          problem: AppProblem(
            ProblemCode.devNoAnswer,
            facts: {ProblemFact.host: session.address.host},
            technical: 'no $length-byte reply to function $fn',
          ),
        );
      }
      try {
        return DeviceValueResult<T>(operation: op, value: decode(f.body));
      } on FormatException catch (e) {
        return DeviceValueResult<T>(
          operation: op,
          error: e.message,
          problem: AppProblem(ProblemCode.devStateUndecodable, technical: e.message, cause: e),
        );
      }
    });
  }

  /// Read, send [command] if the device does not hold the value yet, read
  /// back; up to [AdapterConfig.maxLimiterRounds] rounds. Only the read-back
  /// counts.
  Future<DeviceValueResult<T>> _writeValue<T extends Object>(
    String op,
    Command command,
    int length,
    T Function(Uint8List body) decode,
    bool Function(T value) holds,
  ) => session.enqueue((ctx) async {
    T? last;
    var attempts = 0;
    String? error;
    AppProblem? problem;
    for (var round = 0; round <= config.maxLimiterRounds; round++) {
      try {
        final f = await _readFunction(ctx, command.function, length);
        if (f == null) {
          error = 'no read-back of $op';
          problem = AppProblem(ProblemCode.writeNoReadback, technical: error);
        } else {
          last = decode(f.body);
          if (holds(last)) {
            return DeviceValueResult<T>(
              operation: op,
              value: last,
              verified: true,
              attempts: attempts,
            );
          }
          error = 'device kept $last';
          problem = AppProblem(
            ProblemCode.writeDeviating,
            facts: {ProblemFact.parameter: op, ProblemFact.deviceValue: '$last'},
            technical: error,
          );
        }
        if (round == config.maxLimiterRounds) break;
        await ctx.send(command);
        attempts++;
      } on DeviceCommException catch (e) {
        error = e.message;
        problem = e.problem;
      }
    }
    return DeviceValueResult<T>(
      operation: op,
      value: last,
      attempts: attempts,
      error: error ?? 'not verified',
      problem: problem,
    );
  });

  static bool _flag(Uint8List b) => b[0] != 0;

  static String _text(Uint8List b) {
    final end = b.indexOf(0);
    final used = end < 0 ? b : b.sublist(0, end);
    return used.every((x) => x == 0xFF) ? '' : latin1.decode(used, allowInvalid: true);
  }

  @override
  Future<DeviceValueResult<DeviceInfo>> readDeviceInfo() =>
      _readValue('device info', FunctionCode.deviceInfo, DeviceInfo.length, DeviceInfo.decode);

  @override
  Future<DeviceValueResult<bool>> readIdentify() =>
      _readValue('identify', FunctionCode.identify, 1, _flag);

  @override
  Future<DeviceValueResult<bool>> setIdentify(bool on) {
    _requireDeviceFunctions('identify');
    return _writeValue(
      'identify',
      Command(
        function: FunctionCode.identify,
        status: CommandStatus.assign,
        body: Uint8List.fromList([on ? 1 : 0]),
      ),
      1,
      _flag,
      (v) => v == on,
    );
  }

  @override
  Future<DeviceValueResult<String>> readCustomerName() =>
      _readValue('customer name', FunctionCode.customerName, 32, _text);

  @override
  Future<DeviceValueResult<String>> setCustomerName(String name) {
    _requireDeviceFunctions('customer name');
    final cmd = paramCommands.customerName(name);
    return _writeValue('customer name', cmd, 32, _text, (v) => v == name);
  }

  @override
  Future<DeviceValueResult<NetworkConfig>> readNetworkConfig() => _readValue(
    'network setup',
    FunctionCode.networkConfig,
    NetworkConfig.length,
    NetworkConfig.decode,
  );
}
