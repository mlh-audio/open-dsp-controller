import 'package:flutter/foundation.dart';

import '../core/model/device_parameter.dart';
import '../core/model/filter_band.dart';
import '../core/problem/problem.dart';
import '../core/protocol/function_codes.dart' show ChannelIo;

enum EventSeverity { info, warning, error }

/// The block of a channel (or the amp) an event is about, in the user's
/// words in the log ("Top L · Limiter …", design v4 9).
enum LogBlock {
  level,
  mute,
  delay,
  polarity,
  gate,
  matrix,
  crossover,
  peq,
  fir,
  dynamicEq,
  limiter,
  output,
  source,
  standby,
  identify,
  name,
  device;

  /// The block of [p]; filter slots 0 and 9 are the crossover (Weiche).
  static LogBlock of(DeviceParameter p) => switch (p.kind) {
    ParameterKind.volume => level,
    ParameterKind.mute => mute,
    ParameterKind.delay => delay,
    ParameterKind.polarity => polarity,
    ParameterKind.noiseGate || ParameterKind.noiseGateThreshold => gate,
    ParameterKind.matrixGain || ParameterKind.matrixMute => matrix,
    ParameterKind.filterBand => p.index == highPassSlot || p.index == lowPassSlot ? crossover : peq,
    ParameterKind.channelBypass => peq,
    ParameterKind.firBypass => fir,
    ParameterKind.rmsAttack ||
    ParameterKind.rmsRelease ||
    ParameterKind.rmsThreshold ||
    ParameterKind.rmsBypass ||
    ParameterKind.peakHold ||
    ParameterKind.peakDecay ||
    ParameterKind.peakThreshold ||
    ParameterKind.peakBypass ||
    ParameterKind.rmsAuto => limiter,
    ParameterKind.deqAttack ||
    ParameterKind.deqHold ||
    ParameterKind.deqRelease ||
    ParameterKind.deqKnee ||
    ParameterKind.deqPoints ||
    ParameterKind.deqCrossover ||
    ParameterKind.deqBypass => dynamicEq,
    ParameterKind.load ||
    ParameterKind.outputMode ||
    ParameterKind.amplifierGain ||
    ParameterKind.bridge => output,
    ParameterKind.source ||
    ParameterKind.analogInput ||
    ParameterKind.gainMatchingLevel ||
    ParameterKind.gainMatchingDelay ||
    ParameterKind.priorityFirst ||
    ParameterKind.prioritySecond ||
    ParameterKind.priorityBackup ||
    ParameterKind.priorityThreshold => source,
    ParameterKind.speakerName || ParameterKind.sourceName || ParameterKind.sceneName => name,
    ParameterKind.standby => standby,
    ParameterKind.rotaryLock => device,
  };
}

/// What a write or change was about, in parts the UI puts into the user's
/// language (never the technical `out1.noiseGate=true`): channel, block,
/// the value (a number, bool or text only) and the amp's value.
@immutable
class LogSubject {
  const LogSubject({
    this.channel,
    this.io,
    this.block,
    this.parameter,
    this.value,
    this.deviceValue,
    this.count = 1,
    this.name,
  });

  /// One write of [values] (all on one channel or the amp): channel and
  /// block when they are the same for every value, the value when there is
  /// only one plain value.
  factory LogSubject.ofValues(
    Map<DeviceParameter, Object?> values, {
    Map<DeviceParameter, Object?> deviating = const {},
  }) {
    if (values.isEmpty) return const LogSubject(count: 0);
    final keys = values.keys.toList();
    final first = keys.first;
    final sameChannel = keys.every((k) => k.channel == first.channel && k.io == first.io);
    final blocks = keys.map(LogBlock.of).toSet();
    final single = keys.length == 1;
    final dev = deviating.isEmpty ? null : deviating.entries.first;
    return LogSubject(
      channel: sameChannel ? first.channel : null,
      io: sameChannel ? first.io : null,
      block: blocks.length == 1 ? blocks.first : null,
      parameter: single ? first.kind : null,
      value: single ? plain(values[first]) : null,
      deviceValue: single && dev != null ? plain(dev.value) : null,
      count: keys.length,
    );
  }

  final int? channel;
  final ChannelIo? io;
  final LogBlock? block;

  /// The one parameter written (for its unit), or null for several.
  final ParameterKind? parameter;

  /// A number, bool or text; other values (filter bands) are left out.
  final Object? value;
  final Object? deviceValue;

  /// How many values the write had.
  final int count;

  /// A name the user gave (show, scene, preset, FIR file) or typed (IP).
  final String? name;

  static Object? plain(Object? v) => switch (v) {
    final num n => n,
    final bool b => b,
    final String s => s,
    _ => null,
  };

  Map<String, Object?> toJson() => {
    'ch': ?channel,
    'io': ?io?.name,
    'block': ?block?.name,
    'par': ?parameter?.name,
    'v': ?value,
    'dv': ?deviceValue,
    if (count != 1) 'n': count,
    'name': ?name,
  };

  static LogSubject? fromJson(Object? j) {
    if (j is! Map) return null;
    final count = j['n'];
    return LogSubject(
      channel: j['ch'] is int ? j['ch'] as int : null,
      io: ChannelIo.values.asNameMap()[j['io']],
      block: LogBlock.values.asNameMap()[j['block']],
      parameter: ParameterKind.values.asNameMap()[j['par']],
      value: plain(j['v']),
      deviceValue: plain(j['dv']),
      count: count is int ? count : 1,
      name: j['name'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LogSubject &&
      other.channel == channel &&
      other.io == io &&
      other.block == block &&
      other.parameter == parameter &&
      other.value == value &&
      other.deviceValue == deviceValue &&
      other.count == count &&
      other.name == name;

  @override
  int get hashCode => Object.hash(channel, io, block, parameter, value, deviceValue, count, name);
}

/// What happened. The UI turns each kind into a localised text; exported
/// diagnostics use the English name (section 14.3).
enum EventKind {
  modeLive,
  modeDemo,
  modeOffline,
  hostAdded,
  hostRemoved,
  transportFailed,
  deviceConnecting,
  deviceNoAnswer,
  deviceOnline,
  deviceInSync,
  deviceOffline,
  deviceError,
  deviceLocked,
  deviceDeviating,

  /// No value differs, but a peak limiter could not be checked.
  devicePeakUnverified,
  deviceTelemetryStale,
  deviceUnsupported,
  uiLocked,
  uiUnlocked,
  uiOperate,
  muteAllJoined,
  writeConfirmed,
  writeDeviating,
  writeFailed,
  muteAll,
  unmuteAll,
  mutesRestored,
  undone,
  redone,
  changedOnDevice,
  showOpened,
  showOpenFailed,
  showSaveFailed,

  /// Show files and scenes (U7): a show file saved, the prepared show
  /// sent to an amp, the show took an amp's state, a scene stored or
  /// recalled.
  showSaved,
  showRestored,
  showSent,
  showTaken,
  sceneStored,
  sceneRecalled,
  sceneNamesCleared,
  presetImported,
  presetExported,
  firLoaded,
  firRemoved,
  firFailed,

  /// Network setup (U8): sent and found at the new address, sent back to
  /// the previous setup, or not found; an amp moved to another address.
  networkChanged,
  networkReverted,
  networkNotFound,
  hostMoved,

  /// Speaker presets (tools package): applied to an output, unlocked, locked.
  speakerPresetApplied,
  speakerPresetUnlocked,
  speakerPresetLocked,

  /// A coded problem that is not a device state change or a write result
  /// (socket lost, probe not sent, unreadable heartbeat). The UI shows the
  /// code's text (error catalogue, F1b).
  problem,

  /// A coded problem of an amp or channel that went away by itself
  /// (protection over, temperature back, open load gone; design v4 9).
  problemEnded,
}

@immutable
class LogEvent {
  const LogEvent({
    required this.time,
    required this.kind,
    required this.severity,
    this.device,
    this.host,
    this.detail,
    this.code,
    this.subject,
  });

  final DateTime time;
  final EventKind kind;
  final EventSeverity severity;

  /// The user's label or the IP of the device, if the event is about one.
  final String? device;

  /// The amp's address (filter of the log view, channel names).
  final String? host;

  /// What the event is about in parts for the user's language. The UI
  /// never shows [detail].
  final LogSubject? subject;

  /// Untranslated detail (an error message from the engine, an IP).
  final String? detail;

  /// Error code, if the event is about a problem (stable, see
  /// [ProblemCode.id]).
  final ProblemCode? code;

  bool get isProblem => severity != EventSeverity.info;

  /// One JSON object per line in the log on disk.
  Map<String, Object?> toJson() => {
    't': time.toIso8601String(),
    'sev': severity.name,
    'kind': kind.name,
    'code': ?code?.id,
    'dev': ?device,
    'host': ?host,
    'detail': ?detail,
    if (subject != null) 'sub': subject!.toJson(),
  };

  /// Reads a line of the log on disk; null for a damaged line.
  static LogEvent? fromJson(Map<String, Object?> j) {
    final time = DateTime.tryParse(j['t'] as String? ?? '');
    final kind = EventKind.values.asNameMap()[j['kind']];
    final sev = EventSeverity.values.asNameMap()[j['sev']];
    if (time == null || kind == null || sev == null) return null;
    final code = j['code'];
    return LogEvent(
      time: time,
      kind: kind,
      severity: sev,
      device: j['dev'] as String?,
      host: j['host'] as String?,
      detail: j['detail'] as String?,
      code: code is String ? ProblemCode.fromId(code) : null,
      subject: LogSubject.fromJson(j['sub']),
    );
  }

  /// One line for the exported diagnostic file (English, section 3.2).
  String toDiagnosticLine() => [
    time.toIso8601String(),
    severity.name,
    ?device,
    ?host,
    kind.name,
    ?code?.id,
    ?detail,
    if (subject != null) subject!.toJson().toString(),
  ].join('\t');
}

/// The event log (section 3.2). Newest last, at most [capacity] entries.
class EventLog extends ChangeNotifier {
  EventLog({DateTime Function()? clock, this.capacity = 500}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final int capacity;

  /// Wall clock of the log (fixed in tests and goldens).
  DateTime now() => _clock();
  final List<LogEvent> _events = [];

  List<LogEvent> get events => List.unmodifiable(_events);

  /// Gets every new event (the log on disk, F1b). Errors in the sink are
  /// its own business; the in-memory log never fails because of it.
  void Function(LogEvent event)? sink;

  void add(
    EventKind kind,
    EventSeverity severity, {
    String? device,
    String? host,
    String? detail,
    ProblemCode? code,
    LogSubject? subject,
  }) {
    _events.add(
      LogEvent(
        time: _clock(),
        kind: kind,
        severity: severity,
        device: device,
        host: host,
        detail: detail,
        code: code,
        subject: subject,
      ),
    );
    if (_events.length > capacity) _events.removeRange(0, _events.length - capacity);
    // The panel does not open by itself (Marvin, 2026-12-11): problems show
    // at the affected spot and in the top bar counter.
    try {
      sink?.call(_events.last);
    } on Object {
      // A full disk must not break the app.
    }
    notifyListeners();
  }

  void clear() {
    _events.clear();
    notifyListeners();
  }

  /// Logs [problem] with its code; severity follows the problem's.
  void addProblem(
    AppProblem problem, {
    String? device,
    String? host,
    LogSubject? subject,
    EventKind kind = EventKind.problem,
  }) => add(
    kind,
    switch (problem.effectiveSeverity) {
      ProblemSeverity.info || ProblemSeverity.hint => EventSeverity.info,
      ProblemSeverity.warning => EventSeverity.warning,
      ProblemSeverity.error => EventSeverity.error,
    },
    device: device,
    host: host,
    detail: problem.technical,
    code: problem.code,
    subject: subject,
  );

  String exportText() => _events.map((e) => e.toDiagnosticLine()).join('\n');
}
