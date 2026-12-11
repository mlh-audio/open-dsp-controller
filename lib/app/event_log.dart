import 'package:flutter/foundation.dart';

import '../core/problem/problem.dart';

enum EventSeverity { info, warning, error }

/// What happened. The UI turns each kind into a localised text; exported
/// diagnostics use the English name (section 14.3).
enum EventKind {
  modeLive,
  modeDemo,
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

  /// Set when an error arrives; the shell opens the panel and clears it.
  bool _openRequested = false;

  List<LogEvent> get events => List.unmodifiable(_events);

  bool get openRequested => _openRequested;
  void acknowledgeOpenRequest() => _openRequested = false;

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
    // Opens by itself on errors, never for normal confirmations.
    if (severity == EventSeverity.error) _openRequested = true;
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
