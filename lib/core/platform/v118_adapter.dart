import 'dart:async';
import 'dart:typed_data';

import '../model/float32.dart';
import '../model/validation.dart';
import '../preset/preset_import.dart';
import '../preset/preset_v118.dart';
import '../preset/preset_v118_codec.dart';
import '../preset/preset_validation.dart';
import '../protocol/frame.dart';
import '../protocol/limiter_commands.dart';
import '../session/device_session.dart';
import 'device_identity.dart';
import 'platform_adapter.dart';

/// Timing and policy of the v118 adapter. Durations are placeholders with
/// margin over what our documentation measured in emulation; none is
/// confirmed on real hardware.
class V118AdapterConfig {
  const V118AdapterConfig({
    this.importConfig = const ImportConfig(),
    this.recallSettle = const Duration(milliseconds: 800),
    this.maxLimiterRounds = 4,
    this.restoreAfterErasedSlot = true,
    this.refreshNudgeFactor = 0.95,
    this.limits = const ChannelLimits(),
  });

  final ImportConfig importConfig;

  /// Wait after a preset recall before reading back. Documented: the DSP
  /// writes of a recall take about 510 ms in emulation.
  final Duration recallSettle;

  /// Write + read-back rounds per limiter write.
  final int maxLimiterRounds;

  /// After recalling a slot that turns out to be erased, import the state
  /// from before the recall again.
  final bool restoreAfterErasedSlot;

  /// [V118Adapter.refreshPeakThreshold] first writes the stored threshold
  /// times this factor (a slightly lower threshold, the safe direction),
  /// then the stored threshold itself.
  final double refreshNudgeFactor;

  final ChannelLimits limits;
}

/// Adapter for platform 005 (firmware 1.18 family).
///
/// Workarounds, not fixes, for documented firmware behaviour:
///
/// * **Limiter read-back after import, recall and power-up.** Every whole-
///   device operation ends with a read of the stored limiter values of all
///   channels. Values that differ from what the app expects are written
///   again with single commands and verified; an erased slot (0xFF data) is
///   detected and, by default, the previous state is imported again.
/// * **Peak threshold race.** Our documentation derives (emulation only)
///   that the firmware can hand the DSP the hold value instead of the peak
///   threshold. The stored state still shows the right threshold, so a
///   read-back cannot see it, and writing the threshold again carries the
///   same risk as the first write. The adapter therefore does not claim to
///   have checked it: every channel whose peak threshold the firmware
///   wrote is reported as [ChannelLimiterReport.peakLiveStateUnverified].
///   [refreshPeakThreshold] re-writes one channel's threshold, so a channel
///   the user measured as stuck can be retried without reloading the whole
///   preset, which would expose all four channels again.
/// * **70 V / 100 V.** The output mode is never sent as a single command
///   (documented to write a wrong gain). [setOutputMode] reads the device
///   state, changes the mode byte and imports the full state.
/// * **Import interruption.** Whole-device operations hold the device queue
///   for their whole duration, see [PresetImporter].
class V118Adapter implements PlatformAdapter {
  V118Adapter(
    this.session,
    this.identity, {
    this.config = const V118AdapterConfig(),
    this.validator = const PresetValidator(),
  }) : commands = LimiterCommands(limits: config.limits),
       importer = PresetImporter(validator: validator, config: config.importConfig);

  @override
  final DeviceSession session;
  @override
  final DeviceIdentity identity;
  final V118AdapterConfig config;
  final PresetValidator validator;
  final LimiterCommands commands;
  final PresetImporter importer;

  @override
  PlatformGeneration get generation => PlatformGeneration.v118;

  @override
  Set<KnownIssue> get knownIssues => const {
    KnownIssue.peakThresholdSafeloadRace,
    KnownIssue.outputModeSingleCommand,
    KnownIssue.emptyPresetSlot,
    KnownIssue.peakOvershoot,
  };

  static const int channelCount = PresetV118.channelCount;

  // ---------------------------------------------------------------------------
  // Single limiter writes

  @override
  Future<LimiterWriteResult> setLimiter(int channel, LimiterTarget target) {
    _validateTarget(channel, target);
    return session.enqueue((ctx) => _writeLimiter(ctx, channel, target));
  }

  void _validateTarget(int channel, LimiterTarget t) {
    final l = config.limits;
    l.checkChannel(channel);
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
        _ => throw StateError(f),
      };
      out.add((f, cmd));
    }
    // Threshold last, after hold and decay, so the device has its final hold
    // value before the threshold is written.
    out.sort((a, b) => (a.$1 == 'peak.threshold' ? 1 : 0) - (b.$1 == 'peak.threshold' ? 1 : 0));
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
    Uint8List? image = current;
    LimiterState? state;
    while (rounds < config.maxLimiterRounds) {
      rounds++;
      try {
        image ??= await ctx.readSyncImage();
        state = LimiterState.read(image, channel);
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
            if (n >= 2) adjusted[f] = state.valueOf(f);
          }
        }
        error = null;
      } on SessionTimeoutException catch (e) {
        error = e.message;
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
        if (sent.contains('peak.threshold')) KnownIssue.peakThresholdSafeloadRace,
        if (sent.any((f) => f.startsWith('peak.'))) KnownIssue.peakOvershoot,
      ],
      error: state == null ? (error ?? 'no read-back') : error,
    );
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

  Future<LimiterCheckReport> _checkLimiters(
    SessionContext ctx, {
    List<LimiterTarget?>? expected,
    required bool correct,
    required bool peakWrittenByFirmware,
    Uint8List? image,
  }) async {
    try {
      image ??= await ctx.readSyncImage();
    } on SessionTimeoutException catch (e) {
      return LimiterCheckReport(channels: const [], error: 'could not read device: ${e.message}');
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
  Future<DeviceApplyReport> importPreset(Uint8List presetFile) {
    final preset = PresetV118Codec.decode(presetFile);
    final bytes = importer.prepare(preset);
    final expected = [for (final c in preset.channels) LimiterTarget.fromPreset(c)];
    return session.enqueueExclusive('preset import', (ctx) async {
      final r = await importer.importWithin(ctx, bytes);
      if (r.attempts == 0) {
        return DeviceApplyReport(operation: 'import', importResult: r, error: r.error);
      }
      final limiters = await _checkLimiters(
        ctx,
        expected: expected,
        correct: true,
        peakWrittenByFirmware: true,
        image: r.finalImage,
      );
      return DeviceApplyReport(
        operation: 'import',
        importResult: r,
        limiters: limiters,
        caveats: const [KnownIssue.peakThresholdSafeloadRace],
      );
    });
  }

  @override
  Future<DeviceApplyReport> recallPreset(int slot, {Uint8List? expectedFile}) {
    final recall = PresetCommands.recall(slot);
    List<LimiterTarget>? expected;
    if (expectedFile != null) {
      final p = PresetV118Codec.decode(expectedFile);
      validator.validate(p);
      expected = [for (final c in p.channels) LimiterTarget.fromPreset(c)];
    }
    return session.enqueueExclusive('preset recall', (ctx) async {
      Uint8List before;
      try {
        before = await ctx.readSyncImage();
      } on SessionTimeoutException catch (e) {
        return DeviceApplyReport(
          operation: 'recall',
          error: 'could not read device before recall: ${e.message}',
        );
      }
      try {
        await ctx.send(recall);
      } on SessionTimeoutException catch (e) {
        return DeviceApplyReport(operation: 'recall', error: e.message);
      }
      await Future<void>.delayed(config.recallSettle);
      Uint8List after;
      try {
        after = await ctx.readSyncImage();
      } on SessionTimeoutException catch (e) {
        return DeviceApplyReport(
          operation: 'recall',
          recallSent: true,
          error: 'could not read device after recall: ${e.message}',
        );
      }

      final erased = _looksErased(after);
      if (erased) {
        ImportResult? restored;
        String? error = 'slot $slot looks erased (0xFF data was loaded)';
        if (config.restoreAfterErasedSlot) {
          final backup = _validBackup(before);
          if (backup == null) {
            error = '$error; the state before the recall is not valid, nothing restored';
          } else {
            restored = await importer.importWithin(ctx, backup);
            error = restored.ok
                ? '$error; previous state restored'
                : '$error; restoring the previous state failed';
          }
        }
        final previous = _validBackup(before);
        final limiters = await _checkLimiters(
          ctx,
          expected: previous == null
              ? null
              : [
                  for (final c in PresetV118Codec.decode(previous).channels)
                    LimiterTarget.fromPreset(c),
                ],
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
          caveats: const [KnownIssue.emptyPresetSlot, KnownIssue.peakThresholdSafeloadRace],
          error: error,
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
        caveats: const [KnownIssue.peakThresholdSafeloadRace],
      );
    });
  }

  @override
  Future<DeviceApplyReport> setOutputMode(int channel, OutputMode mode) {
    config.limits.checkChannel(channel);
    return session.enqueueExclusive(
      'output mode',
      (ctx) => _editAndImport(
        ctx,
        'output mode',
        (image) =>
            image[PresetV118Codec.channelBase +
                    channel * PresetV118Codec.channelStride +
                    ChannelLayout.outputMode] =
                mode.code,
        caveat: KnownIssue.outputModeSingleCommand,
      ),
    );
  }

  @override
  Future<DeviceApplyReport> editState(String label, void Function(Uint8List image) edit) =>
      session.enqueueExclusive(label, (ctx) => _editAndImport(ctx, label, edit));

  @override
  Future<PresetSlotResult> savePreset(int slot, String name) {
    final cmd = PresetCommands.save(slot, name);
    return _presetSlot('save', slot, cmd);
  }

  @override
  Future<PresetSlotResult> deletePreset(int slot) =>
      _presetSlot('delete', slot, PresetCommands.delete(slot));

  Future<PresetSlotResult> _presetSlot(String op, int slot, Command cmd) =>
      session.enqueue((ctx) async {
        try {
          await ctx.send(cmd);
          return PresetSlotResult(operation: op, slot: slot, acknowledged: true);
        } on SessionTimeoutException catch (e) {
          return PresetSlotResult(operation: op, slot: slot, acknowledged: false, error: e.message);
        }
      });

  /// Read, edit a copy, import with verification, check the limiters. Runs
  /// inside a job that holds the device queue.
  Future<DeviceApplyReport> _editAndImport(
    SessionContext ctx,
    String label,
    void Function(Uint8List image) edit, {
    KnownIssue? caveat,
  }) async {
    Uint8List current;
    try {
      current = await ctx.readSyncImage();
    } on SessionTimeoutException catch (e) {
      return DeviceApplyReport(operation: label, error: 'could not read device: ${e.message}');
    }
    final initial = Uint8List.fromList(current);
    final expected = [
      for (final c in PresetV118Codec.decode(current).channels) LimiterTarget.fromPreset(c),
    ];
    final edited = Uint8List.fromList(current);
    edit(edited);
    if (edited.length != current.length) {
      return DeviceApplyReport(
        operation: label,
        initialImage: initial,
        error: 'edit changed the state length',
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
    final Uint8List bytes;
    try {
      bytes = importer.prepare(PresetV118Codec.decode(edited));
    } on ValidationException catch (e) {
      // Re-importing a state with invalid values (for example NaN) could
      // hang the device, so nothing is sent.
      return DeviceApplyReport(
        operation: label,
        initialImage: initial,
        error: 'device state is not valid, nothing changed: ${e.message}',
      );
    }
    final r = await importer.importWithin(ctx, bytes);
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
      caveats: [?caveat, KnownIssue.peakThresholdSafeloadRace],
      error: r.ok ? null : r.error,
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
          caveats: const [KnownIssue.peakThresholdSafeloadRace],
          error: after.peakThresholdVp == target ? null : 'stored ${after.peakThresholdVp}',
        );
      } on SessionTimeoutException catch (e) {
        return PeakRefreshResult(channel: channel, ok: false, sentValues: sent, error: e.message);
      } on ValidationException catch (e) {
        return PeakRefreshResult(channel: channel, ok: false, sentValues: sent, error: e.message);
      }
    });
  }

  // ---------------------------------------------------------------------------

  static bool _looksErased(Uint8List image) {
    for (var ch = 0; ch < channelCount; ch++) {
      if (!LimiterState.read(image, ch).looksErased) return false;
    }
    return true;
  }

  /// [image] if it is a valid preset to import again, otherwise null.
  Uint8List? _validBackup(Uint8List image) {
    if (_looksErased(image)) return null;
    try {
      return importer.prepare(PresetV118Codec.decode(image));
    } on ValidationException {
      return null;
    } on FormatException {
      return null;
    }
  }
}
