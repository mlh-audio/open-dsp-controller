import 'package:flutter/foundation.dart';

import '../core/problem/problem.dart';

enum EventSeverity { info, warning, error }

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
}

@immutable
class LogEvent {
  const LogEvent({
    required this.time,
    required this.kind,
    required this.severity,
    this.device,
    this.detail,
    this.code,
  });

  final DateTime time;
  final EventKind kind;
  final EventSeverity severity;

  /// The user's label or the IP of the device, if the event is about one.
  final String? device;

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
    'detail': ?detail,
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
      detail: j['detail'] as String?,
      code: code is String ? ProblemCode.fromId(code) : null,
    );
  }

  /// One line for the exported diagnostic file (English, section 3.2).
  String toDiagnosticLine() =>
      [time.toIso8601String(), severity.name, ?device, kind.name, ?code?.id, ?detail].join('\t');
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
    String? detail,
    ProblemCode? code,
  }) {
    _events.add(
      LogEvent(
        time: _clock(),
        kind: kind,
        severity: severity,
        device: device,
        detail: detail,
        code: code,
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
  void addProblem(AppProblem problem, {String? device, EventKind kind = EventKind.problem}) => add(
    kind,
    switch (problem.effectiveSeverity) {
      ProblemSeverity.info || ProblemSeverity.hint => EventSeverity.info,
      ProblemSeverity.warning => EventSeverity.warning,
      ProblemSeverity.error => EventSeverity.error,
    },
    device: device,
    detail: problem.technical,
    code: problem.code,
  );

  String exportText() => _events.map((e) => e.toDiagnosticLine()).join('\n');
}
