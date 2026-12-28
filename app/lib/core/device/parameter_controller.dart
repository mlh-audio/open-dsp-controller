import 'dart:async';
import 'dart:typed_data';

import '../group/filter_engine.dart';
import '../model/class_maximum.dart';
import '../model/device_parameter.dart';
import '../model/filter_band.dart';
import '../model/float32.dart';
import '../model/sd_v118.dart';
import '../model/validation.dart';
import '../platform/device_identity.dart';
import '../platform/platform_adapter.dart';
import '../preset/preset_v119.dart' show V118Conversion;
import '../preset/scene_directory.dart';
import '../problem/problem.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import '../protocol/parameter_commands.dart';
import '../session/device_session.dart';
import 'parameter_store.dart';

/// Timing of the [ParameterController]. Placeholders, not device values.
class ParameterControllerConfig {
  const ParameterControllerConfig({
    this.idleRefresh = const Duration(seconds: 10),
    this.noticeRefreshDelay = const Duration(milliseconds: 500),
    this.foreignImportRefreshDelay = const Duration(seconds: 2),
    this.minWriteInterval = const Duration(milliseconds: 50),
  });

  /// Re-read of the full state while the device is idle, to find changes
  /// made on the device (front-panel encoder, other controllers). UI spec
  /// 7.4 placeholder.
  final Duration idleRefresh;

  /// After a change notice, the full state is read again after this delay to
  /// confirm the notice (notices are known from static analysis only).
  final Duration noticeRefreshDelay;

  /// After another controller's import notice, re-read after this delay.
  final Duration foreignImportRefreshDelay;

  /// Shortest time between the end of one single-command write and the
  /// start of the next write of the same parameter set; values set in
  /// between are merged (latest wins). Limits a fader drag to about 20
  /// verified transactions per second on a fast network. Urgent writes
  /// (mute, standby) do not wait. Placeholder: the real device's load limit
  /// is not known.
  final Duration minWriteInterval;
}

/// Outcome of [ParameterController.set] / [ParameterController.setAll].
class ParameterWriteResult {
  ParameterWriteResult({
    required this.ok,
    required this.verified,
    required this.path,
    this.rounds = 0,
    this.deviating = const {},
    this.externalChanges = const [],
    this.apply,
    this.error,
    this.problem,
  });

  /// Every requested value is stored on the device.
  final bool ok;

  /// [ok] was proven by a read-back of the device state.
  final bool verified;
  final WritePath path;
  final int rounds;

  /// Parameters the device did not take, with the value it kept.
  final Map<DeviceParameter, Object?> deviating;

  /// Changes made outside this app that were found on the way.
  final List<ExternalChange> externalChanges;

  /// Report of the state import, for [WritePath.stateImport].
  final DeviceApplyReport? apply;
  final String? error;

  /// Why it failed, with a code (see [ProblemCode]); null when it worked.
  final AppProblem? problem;

  @override
  String toString() =>
      'ParameterWriteResult(ok=$ok verified=$verified ${path.name}'
      '${deviating.isEmpty ? '' : ' deviating=$deviating'}'
      '${error == null ? '' : ' error=$error'})';
}

/// Verified writes of single parameters, periodic re-reads and change
/// detection for one device.
///
/// * Parameters with a single command ([WritePath.singleCommand]) are
///   written in one session transaction: read, send what differs, read
///   back, repeat. Only the read-back counts.
/// * Parameters without a usable single command ([WritePath.stateImport])
///   go through [PlatformAdapter.editState] (full verified import, a
///   workaround). Active peak limiters are then marked unverified.
/// * Every full read is compared with the previous one; differences this
///   app did not cause are reported as [ExternalChange]s and the parameter
///   becomes [ParameterSyncState.changedOnDevice]. The app never writes such
///   a value back on its own.
/// * Change notices from the device (newer platform, static analysis only)
///   update the model at once and trigger a confirming re-read; an import
///   notice from another controller triggers a re-read later.
class ParameterController {
  ParameterController(
    this.adapter, {
    ParameterStore? store,
    this.config = const ParameterControllerConfig(),
    ParameterCommands? commands,
  }) : store =
           store ??
           ParameterStore(
             parameters: adapter.generation == PlatformGeneration.v119
                 ? DeviceParameter.allNewerPlatform
                 : DeviceParameter.all,
           ),
       commands = commands ?? const ParameterCommands() {
    _noticeSub = session.unsolicited.listen(_onUnsolicited);
  }

  final PlatformAdapter adapter;
  final ParameterStore store;
  final ParameterControllerConfig config;
  final ParameterCommands commands;

  DeviceSession get session => adapter.session;

  late final StreamSubscription<ReceivedFrame> _noticeSub;
  Timer? _idleTimer;
  Timer? _refreshTimer;
  bool _refreshQueued = false;
  bool _closed = false;

  /// Single-command writes that are queued but have not planned their
  /// commands yet, by parameter set (see [setAll]).
  final Map<String, _QueuedWrite> _queuedWrites = {};

  /// Calls of [setAll] that were merged into an already queued write.
  int coalescedWrites = 0;

  /// Per parameter set: completes when [ParameterControllerConfig
  /// .minWriteInterval] after its last write has passed.
  final Map<String, Future<void>> _cooldowns = {};

  /// Reads the full state and updates the model. Returns the changes made
  /// outside this app since the previous read.
  Future<List<ExternalChange>> refresh() {
    _refreshQueued = true;
    return session.enqueue((ctx) async {
      _refreshQueued = false;
      try {
        return store.ingest(await ctx.readSyncImage());
      } on DeviceCommException {
        return const <ExternalChange>[];
      }
    });
  }

  /// Starts the idle re-read. A tick is skipped while jobs are queued, the
  /// device is locked, or a re-read is already waiting.
  void startIdleRefresh() {
    _idleTimer?.cancel();
    _idleTimer = Timer.periodic(config.idleRefresh, (_) {
      if (_closed || _refreshQueued) return;
      if (session.pendingJobs > 0 || session.lockedBy != null) return;
      unawaited(refresh());
    });
  }

  void stopIdleRefresh() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  /// Sets one parameter. See [setAll].
  Future<ParameterWriteResult> set(DeviceParameter p, Object value) => setAll({p: value});

  /// Sets several parameters of this device. All values are validated before
  /// anything is queued ([ValidationException]); parameters that cannot be
  /// written throw [ArgumentError]. Single-command and state-import
  /// parameters cannot be mixed in one call.
  ///
  /// Latest value wins: while a single-command write for the same parameter
  /// set is still queued (it has not sent anything yet), a new call replaces
  /// its values instead of queuing another transaction, and both calls get
  /// the same result, which reports the latest values. So a fader drag keeps
  /// at most one transaction running and one waiting per parameter set, and
  /// every value that is sent is still verified by read-back.
  ///
  /// Writes that include an output or input mute or standby are queued as
  /// urgent ([DeviceSession.enqueue]): they run before queued normal jobs of
  /// this device.
  Future<ParameterWriteResult> setAll(Map<DeviceParameter, Object> values) {
    if (values.isEmpty) throw ArgumentError('nothing to write');
    values = _keepStoredPassQ(values);
    final g = adapter.generation;
    final paths = values.keys.map((p) => p.writePathOn(g)).toSet();
    if (paths.contains(WritePath.readOnly)) {
      throw ArgumentError(
        'read-only here: '
        '${values.keys.where((p) => p.writePathOn(g) == WritePath.readOnly).join(', ')}',
      );
    }
    if (paths.length > 1) {
      throw ArgumentError('single-command and state-import parameters must be set separately');
    }
    if (adapter.generation != PlatformGeneration.v119) {
      final newer = values.keys.where((p) => p.newerPlatformOnly).toList();
      if (newer.isNotEmpty) {
        throw ArgumentError('only the newer platform has ${newer.join(', ')}');
      }
    }
    for (final e in values.entries) {
      _validate(e.key, e.value);
    }
    for (final e in values.entries) {
      store.beginWrite(e.key, e.value);
    }
    if (paths.single != WritePath.singleCommand) return _writeByImport(values);
    final key = _keyOf(values.keys);
    final queued = _queuedWrites[key];
    if (queued != null) {
      queued.values = values;
      coalescedWrites++;
      return queued.result;
    }
    final write = _QueuedWrite(values);
    _queuedWrites[key] = write;
    write.result = _writeSingle(key, write);
    return write.result;
  }

  void _startCooldown(String key, bool urgent) {
    final interval = config.minWriteInterval;
    if (urgent || interval <= Duration.zero || _closed) return;
    final done = Completer<void>();
    _cooldowns[key] = done.future;
    Timer(interval, () {
      if (identical(_cooldowns[key], done.future)) _cooldowns.remove(key);
      done.complete();
    });
  }

  static String _keyOf(Iterable<DeviceParameter> ps) =>
      (ps.map((p) => p.toString()).toList()..sort()).join('|');

  static bool _isUrgent(Iterable<DeviceParameter> ps) =>
      ps.any((p) => p.kind == ParameterKind.mute || p.kind == ParameterKind.standby);

  /// Saves the device's current state in a preset slot; verified by the
  /// slot directory read-back.
  Future<PresetSlotResult> savePreset(int slot, String name) => adapter.savePreset(slot, name);

  /// Clears the names of all preset slots (the device has no single-slot
  /// delete); verified by the slot directory read-back.
  Future<PresetSlotResult> clearPresetNames() => adapter.clearPresetNames();

  /// Reads the scene slot directory.
  Future<SceneDirectory> readSceneDirectory() => adapter.readSceneDirectory();

  /// Recalls device scene [slot] (refused for an empty slot) and checks the
  /// limiters; [expectedFile] is the preset the app believes is in the
  /// slot. The whole state may change: every difference counts as own,
  /// peak limiters the firmware wrote are marked unverified.
  Future<DeviceApplyReport> recallPreset(int slot, {Uint8List? expectedFile}) => _wholeState(
    'recall',
    () => adapter.recallPreset(slot, expectedFile: expectedFile),
    'peak limiter written by a scene recall',
  );

  /// Imports a preset file (state, FIR blocks only with [applyFir]) with
  /// the adapter's verified import; the model takes the result as own.
  Future<DeviceApplyReport> importPreset(
    Uint8List file, {
    bool applyFir = false,
    bool muteDuringFirTransfer = true,
    V118Conversion? v118Conversion,
  }) => _wholeState(
    'import',
    () => adapter.importPreset(
      file,
      applyFir: applyFir,
      muteDuringFirTransfer: muteDuringFirTransfer,
      v118Conversion: v118Conversion,
    ),
    'peak limiter written by a state import',
  );

  Future<DeviceApplyReport> _wholeState(
    String operation,
    Future<DeviceApplyReport> Function() run,
    String peakReason,
  ) async {
    DeviceApplyReport report;
    try {
      report = await run();
    } on ProblemException catch (e) {
      report = DeviceApplyReport(
        operation: operation,
        error: e.problem.technical ?? e.toString(),
        problem: e.problem,
      );
    }
    final initial = report.initialImage;
    if (initial != null) store.ingest(initial);
    await _settleOwn(const {}, report.error, everything: true);
    final unverified = report.limiters?.peakUnverifiedChannels ?? const <int>[];
    if (unverified.isNotEmpty) markPeakUnverified(unverified, peakReason);
    return report;
  }

  /// Marks the active peak limiters of [channels] unverified, for example
  /// after a recall or import the app ran through the adapter.
  void markPeakUnverified(Iterable<int> channels, String reason) => store.markUnverified([
    for (final ch in channels) DeviceParameter.limiter(ParameterKind.peakThreshold, ch),
  ], reason);

  // ---------------------------------------------------------------------------

  /// Write path of [p] on this device.
  WritePath writePathOf(DeviceParameter p) => p.writePathOn(adapter.generation);

  /// Whether [setAll] and [setLimiter] take [values], going by their ranges
  /// (nothing is sent).
  bool accepts(Map<DeviceParameter, Object> values) {
    try {
      _keepStoredPassQ(values).forEach(_validate);
      final limits = commands.limits;
      for (final MapEntry(key: p, :value) in values.entries) {
        // Limiter values have an engine of their own.
        switch (p.kind) {
          case ParameterKind.rmsAttack:
            limits.checkRmsLimiter(attackMs: value as int);
          case ParameterKind.rmsRelease:
            limits.checkRmsLimiter(release: value as int);
          case ParameterKind.rmsThreshold:
            limits.checkRmsLimiter(thresholdVrms: (value as num).toDouble());
          case ParameterKind.peakHold:
            limits.checkPeakLimiter(holdMs: value as int);
          case ParameterKind.peakDecay:
            limits.checkPeakLimiter(decayMs: value as int);
          case ParameterKind.peakThreshold:
            limits.checkPeakLimiter(thresholdVp: (value as num).toDouble());
          default:
            break;
        }
      }
      return true;
    } on ValidationException {
      return false;
    }
  }

  void _validate(DeviceParameter p, Object v) =>
      commands.validateValue(p, v, store.image ?? Uint8List(SdImageV118.length));

  Future<ParameterWriteResult> _writeSingle(String key, _QueuedWrite write) async {
    final own = write.values.keys.toSet();
    final found = <ExternalChange>[];
    var round = 0;
    // The values are taken when the transaction plans its first commands;
    // until then later calls may replace them (see [setAll]).
    var values = write.values;
    void take() {
      if (identical(_queuedWrites[key], write)) _queuedWrites.remove(key);
      values = write.values;
    }

    final urgent = _isUrgent(own);
    final cooldown = urgent ? null : _cooldowns[key];
    if (cooldown != null) await cooldown;

    TransactionResult result;
    try {
      result = await session.transact(
        label: 'set ${own.join(', ')}',
        urgent: urgent,
        plan: (current) {
          round++;
          if (round == 1) take();
          // The first image of the transaction shows the device as it was
          // before our writes: differences are external. Later images
          // follow our own writes.
          found.addAll(store.ingest(current.bytes, ownWrites: round == 1 ? const {} : own));
          return _plan(values, current.bytes);
        },
        verify: (before, after) {
          final missing = [
            for (final e in values.entries)
              if (!e.key.holds(after.bytes, e.value)) e.key,
          ];
          return missing.isEmpty ? null : 'not stored: ${missing.join(', ')}';
        },
      );
    } on ValidationException catch (e) {
      take();
      // A stored value the plan needs (matrix half) is not usable.
      for (final p in own) {
        store.finishWrite(p, error: e.message);
      }
      return ParameterWriteResult(
        ok: false,
        verified: false,
        path: WritePath.singleCommand,
        error: e.message,
        problem: e.problem,
      );
    }
    // No read succeeded, so nothing was planned: later calls must not join
    // this finished write.
    take();
    _startCooldown(key, urgent);
    final image = result.finalImage?.bytes;
    if (image != null) found.addAll(store.ingest(image, ownWrites: own));
    for (final p in own) {
      store.finishWrite(p, image: image, error: result.ok ? null : result.error);
    }
    final last = store.image;
    return ParameterWriteResult(
      ok: result.ok,
      verified: result.ok,
      path: WritePath.singleCommand,
      rounds: result.rounds,
      deviating: {
        for (final e in values.entries)
          if (last == null || !e.key.holds(last, e.value))
            e.key: last == null ? null : e.key.decode(last),
      },
      externalChanges: found,
      error: result.error,
      problem: result.problem,
    );
  }

  /// High-pass and low-pass slots (0 and 9) take their shape from the type;
  /// Q is not used there (see `FilterDesign.biquads`). Both emulated
  /// firmwares acknowledge a single Q command to these slots but keep the
  /// stored value (finding E2E-1). Workaround: a band written to slot 0 or
  /// 9 keeps the device's stored Q, so no Q command is sent and the
  /// read-back does not show a false difference.
  Map<DeviceParameter, Object> _keepStoredPassQ(Map<DeviceParameter, Object> values) {
    final image = store.image;
    if (image == null) return values;
    Map<DeviceParameter, Object>? out;
    for (final e in values.entries) {
      final p = e.key;
      if (p.kind != ParameterKind.filterBand ||
          (p.index != highPassSlot && p.index != lowPassSlot)) {
        continue;
      }
      final v = e.value;
      if (v is! FilterBand) continue;
      final stored = (p.decode(image) as FilterBand).q;
      if (toFloat32(stored) == toFloat32(v.q) || (stored.isNaN && v.q.isNaN)) continue;
      (out ??= Map.of(values))[p] = FilterBand(
        type: v.type,
        enabled: v.enabled,
        gainDb: v.gainDb,
        freqHz: v.freqHz,
        q: stored,
      );
    }
    return out ?? values;
  }

  /// Commands for the values [current] does not hold yet. Parameters that
  /// share one command (matrix gain + mute, gain matching level + delay, the
  /// four priority bytes) go into a single command with all their targets.
  List<Command> _plan(Map<DeviceParameter, Object> values, Uint8List current) {
    final out = <Command>[];
    final groups = <Object>{};
    for (final e in values.entries) {
      final p = e.key;
      if (p.holds(current, e.value)) continue;
      if (p.kind == ParameterKind.filterBand) {
        // Several commands per band, values before the type when it gets
        // switched on (see planBandDelta).
        out.addAll(
          planBandDelta(
            channel: p.channel!,
            io: p.io!,
            slot: p.index!,
            current: p.decode(current) as FilterBand,
            target: ParameterCommands.bandDelta(
              p.decode(current) as FilterBand,
              e.value as FilterBand,
            ),
          ),
        );
        continue;
      }
      final group = ParameterCommands.commandGroup(p);
      if (group != null && !groups.add(group)) continue;
      out.add(commands.forParameter(p, e.value, current, pending: values));
    }
    return out;
  }

  Future<ParameterWriteResult> _writeByImport(Map<DeviceParameter, Object> values) async {
    final own = values.keys.toSet();
    final report = await adapter.editState('set ${values.keys.join(', ')}', (image) {
      for (final e in values.entries) {
        e.key.writeInto(image, e.value);
      }
    });
    final found = <ExternalChange>[];
    final initial = report.initialImage;
    if (initial != null) found.addAll(store.ingest(initial));
    final image = report.importResult?.finalImage ?? (report.importResult == null ? initial : null);
    if (image != null) {
      // An import rewrites the whole state; only our own fields may change.
      found.addAll(store.ingest(image, ownWrites: own));
    }
    for (final p in own) {
      store.finishWrite(p, image: image, error: report.error);
    }
    final unverified = report.limiters?.peakUnverifiedChannels ?? const <int>[];
    if (report.importResult != null && unverified.isNotEmpty) {
      markPeakUnverified(unverified, 'peak limiter written by a state import');
    }
    final ok =
        report.error == null &&
        image != null &&
        values.entries.every((e) => e.key.holds(image, e.value));
    return ParameterWriteResult(
      ok: ok,
      verified: ok,
      path: WritePath.stateImport,
      rounds: report.importResult?.attempts ?? 0,
      deviating: {
        for (final e in values.entries)
          if (image == null || !e.key.holds(image, e.value))
            e.key: image == null ? null : e.key.decode(image),
      },
      externalChanges: found,
      apply: report,
      error: report.error,
      problem:
          report.problem ??
          (ok
              ? null
              : AppProblem(
                  ProblemCode.writeDeviating,
                  facts: {ProblemFact.parameter: values.keys.map((p) => p.name).join(', ')},
                  technical: 'import did not store every value',
                )),
    );
  }

  // ---------------------------------------------------------------------------
  // Own engines (limiters, output mode): the adapter writes and verifies,
  // this keeps the model's sync states in step (U5).

  /// The parameters [target] sets on [channel], with the values the model
  /// expects afterwards (auto fills in attack and release).
  static Map<DeviceParameter, Object> limiterValues(int channel, LimiterTarget target) {
    final t = target.withAutoValues();
    DeviceParameter p(ParameterKind k) => DeviceParameter.limiter(k, channel);
    return {
      if (t.rmsAttackMs != null) p(ParameterKind.rmsAttack): t.rmsAttackMs!,
      if (t.rmsRelease != null) p(ParameterKind.rmsRelease): t.rmsRelease!,
      if (t.rmsThresholdVrms != null) p(ParameterKind.rmsThreshold): t.rmsThresholdVrms!,
      if (t.rmsBypass != null) p(ParameterKind.rmsBypass): t.rmsBypass!,
      if (t.rmsAuto != null) p(ParameterKind.rmsAuto): t.rmsAuto!,
      if (t.peakHoldMs != null) p(ParameterKind.peakHold): t.peakHoldMs!,
      if (t.peakDecayMs != null) p(ParameterKind.peakDecay): t.peakDecayMs!,
      if (t.peakThresholdVp != null) p(ParameterKind.peakThreshold): t.peakThresholdVp!,
      if (t.peakBypass != null) p(ParameterKind.peakBypass): t.peakBypass!,
    };
  }

  /// Writes limiter values of output [channel] through the adapter's
  /// limiter engine (verified there) and updates the model from a fresh
  /// read: the fields show `sending`, then `confirmed` or `deviating`.
  /// Throws [ValidationException] / [UnsupportedError] before anything is
  /// sent, like [PlatformAdapter.setLimiter].
  Future<LimiterWriteResult> setLimiter(int channel, LimiterTarget target) {
    // Checks run before anything is sent and throw synchronously
    // (ValidationException), so callers can report a refused value.
    final image = store.image;
    if (image != null) ClassMaximum.fromImage(image, channel)?.check(target);
    final values = limiterValues(channel, target);
    final future = adapter.setLimiter(channel, target);
    return _finishLimiter(channel, values, future);
  }

  Future<LimiterWriteResult> _finishLimiter(
    int channel,
    Map<DeviceParameter, Object> values,
    Future<LimiterWriteResult> future,
  ) async {
    for (final e in values.entries) {
      store.beginWrite(e.key, e.value);
    }
    LimiterWriteResult r;
    try {
      r = await future;
    } on DeviceCommException catch (e) {
      r = LimiterWriteResult(
        channel: channel,
        ok: false,
        readBackVerified: false,
        rounds: 0,
        error: e.message,
        problem: e.problem,
      );
    }
    await _settleOwn(values.keys.toSet(), r.error);
    // A peak threshold written again by the user is as proven as it gets.
    final peak = DeviceParameter.limiter(ParameterKind.peakThreshold, channel);
    if (r.ok && values.containsKey(peak)) store.clearUnverified(peak);
    return r;
  }

  /// Sets the output mode of [channel] (spec 9: the caller confirms). The
  /// newer platform has a verified single command (its 70 V also sets the
  /// output high-pass, emulator); v118 goes through a full verified import
  /// (workaround for [KnownIssue.outputModeSingleCommand]). Every change the
  /// operation caused counts as own; peak limiters it rewrote are marked
  /// unverified.
  Future<DeviceApplyReport> setOutputMode(int channel, OutputMode mode) async {
    final p = DeviceParameter.outputMode(channel);
    store.beginWrite(p, mode.code);
    DeviceApplyReport report;
    try {
      report = await adapter.setOutputMode(channel, mode);
    } on DeviceCommException catch (e) {
      report = DeviceApplyReport(operation: 'output mode', error: e.message, problem: e.problem);
    }
    final initial = report.initialImage;
    if (initial != null) store.ingest(initial);
    await _settleOwn({p}, report.error, everything: true);
    final unverified = report.limiters?.peakUnverifiedChannels ?? const <int>[];
    if (unverified.isNotEmpty) {
      markPeakUnverified(unverified, 'peak limiter written again by an output mode change');
    }
    return report;
  }

  /// Writes the stored peak threshold of [channel] again (spec 5.5 `Write
  /// again`) and clears its unverified mark when the device kept it.
  Future<PeakRefreshResult> refreshPeakThreshold(int channel) async {
    final p = DeviceParameter.limiter(ParameterKind.peakThreshold, channel);
    PeakRefreshResult r;
    try {
      r = await adapter.refreshPeakThreshold(channel);
    } on DeviceCommException catch (e) {
      r = PeakRefreshResult(channel: channel, ok: false, error: e.message, problem: e.problem);
    }
    if (r.ok) store.clearUnverified(p);
    return r;
  }

  /// Reads the state after an engine write and settles [own] in the model.
  /// With [everything] any difference counts as caused by the operation.
  Future<void> _settleOwn(
    Set<DeviceParameter> own,
    String? error, {
    bool everything = false,
  }) async {
    Uint8List? image;
    try {
      image = await session.enqueue((ctx) => ctx.readSyncImage());
    } on DeviceCommException {
      image = null;
    }
    if (image != null) {
      store.ingest(image, ownWrites: everything ? _allParameters : own);
    }
    for (final p in own) {
      store.finishWrite(p, image: image, error: error);
    }
  }

  Set<DeviceParameter> get _allParameters => {
    ...(adapter.generation == PlatformGeneration.v119
        ? DeviceParameter.allNewerPlatform
        : DeviceParameter.all),
  };

  // ---------------------------------------------------------------------------
  // Change notices

  /// Single-command codes whose notice can be decoded into a parameter.
  static const Set<int> _noticeCodes = {
    FunctionCode.volume,
    FunctionCode.mute,
    FunctionCode.matrix,
    FunctionCode.delay,
    FunctionCode.standby,
    FunctionCode.polarity,
    FunctionCode.channelBypass,
    FunctionCode.noiseGate,
    FunctionCode.noiseGateThreshold,
    FunctionCode.load,
    // Newer platform single commands (M11); their notices are assumed to
    // repeat the write like the others [static analysis, not run].
    FunctionCode.rotaryLock,
    FunctionCode.source,
    FunctionCode.analogInput,
    FunctionCode.channelName,
    FunctionCode.priorities,
    FunctionCode.gainMatching,
  };

  void _onUnsolicited(ReceivedFrame f) {
    if (_closed) return;
    final h = f.header;
    if (h.function == FunctionCode.promptMessage) {
      _scheduleRefresh(config.foreignImportRefreshDelay);
      return;
    }
    if (h.status != CommandStatus.write || !_noticeCodes.contains(h.function)) return;
    final decoded = decodeNotice(h, f.body);
    if (decoded.isEmpty) return;
    for (final (p, v) in decoded) {
      store.applyNotice(p, v);
    }
    _scheduleRefresh(config.noticeRefreshDelay);
  }

  /// Parameters and values a change notice announces. The notice repeats
  /// the header and body of the write that caused it [static analysis of
  /// the newer platform]; channel bitmasks address several channels.
  static List<(DeviceParameter, Object)> decodeNotice(CommandHeader h, Uint8List body) {
    final io = h.io == ChannelIo.input.code ? ChannelIo.input : ChannelIo.output;
    final channels = h.link == 0
        ? [h.channel]
        : [
            for (var c = 0; c < DeviceParameter.channelCount; c++)
              if (h.link & (1 << c) != 0) c,
          ];
    final out = <(DeviceParameter, Object)>[];
    final b = ByteData.sublistView(body);
    double? f32() => body.length >= 4 ? b.getFloat32(0, Endian.little) : null;
    int? u8() => body.isNotEmpty ? body[0] : null;
    for (final ch in channels) {
      final global = h.function == FunctionCode.standby || h.function == FunctionCode.rotaryLock;
      if (!global && (ch < 0 || ch >= DeviceParameter.channelCount)) {
        continue;
      }
      switch (h.function) {
        case FunctionCode.volume when f32() != null:
          out.add((DeviceParameter.volume(ch, io), f32()!));
        case FunctionCode.delay when f32() != null:
          out.add((DeviceParameter.delay(ch, io), f32()!));
        case FunctionCode.load when f32() != null:
          out.add((DeviceParameter.load(ch), f32()!));
        case FunctionCode.mute when u8() != null:
          out.add((DeviceParameter.mute(ch, io), u8() == 0));
        case FunctionCode.polarity when u8() != null:
          out.add((DeviceParameter.polarity(ch), u8() != 0));
        case FunctionCode.channelBypass when u8() != null:
          out.add((DeviceParameter.channelBypass(ch, io), u8() != 0));
        case FunctionCode.noiseGate when u8() != null:
          out.add((DeviceParameter.noiseGate(ch), u8() == 0));
        case FunctionCode.noiseGateThreshold when body.isNotEmpty:
          out.add((DeviceParameter.noiseGateThreshold(ch), b.getInt8(0)));
        case FunctionCode.matrix when body.length >= 5 && h.segment < 4:
          out
            ..add((DeviceParameter.matrixGain(ch, h.segment), f32()!))
            ..add((DeviceParameter.matrixMute(ch, h.segment), body[4] != 0));
        case FunctionCode.standby when u8() != null:
          return [(DeviceParameter.standby, u8() != 0)];
        case FunctionCode.rotaryLock when u8() != null:
          return [(DeviceParameter.rotaryLock, u8() != 0)];
        case FunctionCode.source when u8() != null:
          out.add((DeviceParameter.source(ch), u8()!));
        case FunctionCode.analogInput when u8() != null:
          out.add((DeviceParameter.analogInput(ch), u8()!));
        case FunctionCode.channelName when body.length == 16:
          final p = io == ChannelIo.input
              ? DeviceParameter.sourceName(ch)
              : DeviceParameter.speakerName(ch);
          out.add((p, p.decodeBytes(body)));
        case FunctionCode.priorities when body.length == 4:
          out
            ..add((DeviceParameter.priorityFirst(ch), body[0]))
            ..add((DeviceParameter.prioritySecond(ch), body[1]))
            ..add((DeviceParameter.priorityBackup(ch), body[2]))
            ..add((DeviceParameter.priorityThreshold(ch), b.getInt8(3)));
        case FunctionCode.gainMatching when body.length == 8 && h.segment < 3:
          out
            ..add((DeviceParameter.gainMatchingLevel(ch, h.segment), f32()!))
            ..add((
              DeviceParameter.gainMatchingDelay(ch, h.segment),
              b.getFloat32(4, Endian.little),
            ));
      }
    }
    return out;
  }

  void _scheduleRefresh(Duration delay) {
    _refreshTimer?.cancel();
    _refreshTimer = Timer(delay, () {
      if (!_closed && !_refreshQueued) unawaited(refresh());
    });
  }

  Future<void> close() async {
    _closed = true;
    _idleTimer?.cancel();
    _refreshTimer?.cancel();
    await _noticeSub.cancel();
    await store.close();
  }
}

class _QueuedWrite {
  _QueuedWrite(this.values);
  Map<DeviceParameter, Object> values;
  late final Future<ParameterWriteResult> result;
}
