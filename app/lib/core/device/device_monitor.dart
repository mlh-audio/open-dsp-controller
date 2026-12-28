import 'dart:async';
import 'dart:typed_data';

import '../platform/device_identity.dart';
import '../problem/problem.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import '../session/device_session.dart';
import '../telemetry/heartbeat.dart';

/// Timing of a [DeviceMonitor]. App-side values; where another controller
/// program was observed against the emulators (Dec 2026), its value is
/// given for comparison. Nothing here is checked on a real amplifier.
class MonitorConfig {
  const MonitorConfig({
    this.heartbeatInterval = const Duration(milliseconds: 200),
    this.heartbeatTimeout = const Duration(milliseconds: 150),
    this.offlinePollInterval = const Duration(seconds: 1),
    this.telemetryStaleAfter = const Duration(seconds: 1),
    this.offlineAfter = const Duration(milliseconds: 3500),
    this.foreignLockTimeout = const Duration(seconds: 10),
  });

  /// Heartbeat poll period (5 Hz). Another controller program polls on a
  /// fixed 141 ms timer (about 7 Hz, independent of reply time, observed
  /// against the emulators); 5 Hz stays below that load. The device's own
  /// measurement rate is
  /// unknown, so values are "latest", not synchronized samples. On the older
  /// platform the open-load detection counts polls, so this rate changes how
  /// fast code 3 appears.
  final Duration heartbeatInterval;

  /// How long one heartbeat request waits for its reply. A missing reply is
  /// not retried; the next poll is the retry. Kept below the poll period so
  /// a lost reply does not delay the next poll.
  final Duration heartbeatTimeout;

  /// Poll period while the device is offline.
  final Duration offlinePollInterval;

  /// Telemetry counts as stale when the last heartbeat is older than this.
  final Duration telemetryStaleAfter;

  /// The device counts as offline when nothing at all arrived for this long.
  /// 3.5 s = when another controller program was observed to stop polling
  /// and report "connection failed" (about 25 polls without a heartbeat
  /// reply). That program needs heartbeat replies, ACKs alone do not keep
  /// it connected; this monitor counts any datagram, so it is the more
  /// tolerant of the two. Previous placeholder: 5 s.
  final Duration offlineAfter;

  /// How long an import notice from another controller keeps the device
  /// locked if no further notice arrives.
  final Duration foreignLockTimeout;
}

enum ConnectionState {
  /// Nothing received yet and [MonitorConfig.offlineAfter] not yet passed.
  connecting,
  online,
  offline,
}

enum TelemetryFreshness { none, fresh, stale }

/// Overall device state (UI spec section 7.2), in priority order: the first
/// that applies wins.
enum DeviceHealth {
  /// Platform not supported: nothing is sent to the device.
  unsupported,
  offline,
  connecting,

  /// Own exclusive job (import) or another controller's import notice.
  locked,

  /// Communication error reported by a job, or a channel in an error state
  /// (fault, DC protect, short/overload, power error, over temperature).
  error,

  /// Parameters reported as deviating or unverified.
  deviating,

  /// At least one job (other than the heartbeat) queued or running.
  sending,

  /// Device answers, but the heartbeat is not fresh. Controls stay usable;
  /// meters must not look live.
  telemetryStale,
  inSync,
}

/// Heartbeat counters of one [DeviceMonitor] (diagnostics export).
class MonitorStats {
  int heartbeatsParsed = 0;

  /// Polls without a reply within the heartbeat timeout.
  int heartbeatTimeouts = 0;

  /// Polls that failed with an error (the system refused to send).
  int heartbeatErrors = 0;

  /// Replies of a length the parser does not know.
  int heartbeatsMalformed = 0;
}

/// Snapshot of one device's state. Equality ignores the "last heard"
/// timestamps so that a stream of states only fires on visible changes.
class DeviceState {
  const DeviceState({
    required this.supported,
    required this.connection,
    required this.telemetry,
    this.offlineSince,
    this.lastHeardAt,
    this.lastTelemetryAt,
    this.lockedBy,
    this.foreignLock = false,
    this.activeJobs = 0,
    this.problem,
    this.deviatingCount = 0,
    this.unverifiedCount = 0,
    this.worstChannelSeverity = StatusSeverity.none,
  });

  final bool supported;
  final ConnectionState connection;
  final TelemetryFreshness telemetry;

  /// Times on the monitor's clock.
  final Duration? offlineSince;
  final Duration? lastHeardAt;
  final Duration? lastTelemetryAt;

  /// Label of this app's exclusive job (for example a preset import).
  final String? lockedBy;

  /// Another controller announced an import or FIR transfer (newer
  /// platform notice, from static analysis only).
  final bool foreignLock;

  /// Jobs queued or running on the session, the monitor's own heartbeat
  /// not counted.
  final int activeJobs;

  /// Last problem a job reported ([DeviceMonitor.reportProblem]), until
  /// cleared. Makes the device health [DeviceHealth.error].
  final AppProblem? problem;

  /// English text of [problem] (log and tests).
  String? get error => problem == null ? null : (problem!.technical ?? problem!.code.id);

  /// Parameter counts reported by the parameter model (milestone 7).
  final int deviatingCount;
  final int unverifiedCount;

  /// Worst channel status severity of the latest fresh heartbeat.
  final StatusSeverity worstChannelSeverity;

  bool get isLocked => lockedBy != null || foreignLock;

  DeviceHealth get health {
    if (!supported) return DeviceHealth.unsupported;
    if (connection == ConnectionState.offline) return DeviceHealth.offline;
    if (connection == ConnectionState.connecting) return DeviceHealth.connecting;
    if (isLocked) return DeviceHealth.locked;
    if (error != null || worstChannelSeverity == StatusSeverity.error) return DeviceHealth.error;
    if (deviatingCount > 0 || unverifiedCount > 0) return DeviceHealth.deviating;
    if (activeJobs > 0) return DeviceHealth.sending;
    if (telemetry != TelemetryFreshness.fresh) return DeviceHealth.telemetryStale;
    return DeviceHealth.inSync;
  }

  @override
  bool operator ==(Object other) =>
      other is DeviceState &&
      other.supported == supported &&
      other.connection == connection &&
      other.telemetry == telemetry &&
      other.offlineSince == offlineSince &&
      other.lockedBy == lockedBy &&
      other.foreignLock == foreignLock &&
      other.activeJobs == activeJobs &&
      other.problem == problem &&
      other.deviatingCount == deviatingCount &&
      other.unverifiedCount == unverifiedCount &&
      other.worstChannelSeverity == worstChannelSeverity;

  @override
  int get hashCode => Object.hash(
    supported,
    connection,
    telemetry,
    offlineSince,
    lockedBy,
    foreignLock,
    activeJobs,
    problem,
    deviatingCount,
    unverifiedCount,
    worstChannelSeverity,
  );

  @override
  String toString() =>
      'DeviceState(${health.name} conn=${connection.name} tele=${telemetry.name}'
      '${lockedBy != null ? ' locked=$lockedBy' : ''}${foreignLock ? ' foreignLock' : ''}'
      ' jobs=$activeJobs${problem != null ? ' problem=$problem' : ''})';
}

/// A frame the device sent without being asked, other than heartbeat and
/// discovery: on the newer platform a change notice after another
/// controller's write [static analysis], on both platforms possibly a late
/// reply. The parameter model (milestone 7) decides what to do with it.
class DeviceNotice {
  DeviceNotice(this.frame, this.receivedAt);
  final ReceivedFrame frame;
  final Duration receivedAt;
  int get function => frame.header.function;
}

/// Polls one device's heartbeat and turns everything the session sees into
/// an observable [DeviceState] and a [TelemetrySnapshot] stream.
///
/// Telemetry and control are kept apart: a device whose heartbeat is late
/// is still online and controllable ([TelemetryFreshness.stale]); only when
/// nothing at all arrives for [MonitorConfig.offlineAfter] is it offline.
/// Any datagram from the device (ACK, reply, notice) counts as a sign of
/// life.
///
/// The heartbeat runs as an ordinary job on the session queue, so it never
/// interleaves with a write, a read-back or an import, and at most one
/// heartbeat is queued at a time. During a long job (an import) heartbeats
/// therefore pause and telemetry goes stale while the device is locked.
class DeviceMonitor {
  DeviceMonitor(
    this.session,
    this.generation, {
    this.config = const MonitorConfig(),
    Duration Function()? now,
  }) : _now = now ?? _stopwatchClock() {
    _started = _now();
    _noticeSub = session.unsolicited.listen(_onUnsolicited);
    _lockSub = session.lockChanges.listen((_) => _publish());
    _state = _compute();
  }

  static Duration Function() _stopwatchClock() {
    final sw = Stopwatch()..start();
    return () => sw.elapsed;
  }

  final DeviceSession session;
  final PlatformGeneration generation;
  final MonitorConfig config;
  final Duration Function() _now;
  late final Duration _started;
  late final StreamSubscription<ReceivedFrame> _noticeSub;
  late final StreamSubscription<String?> _lockSub;

  Timer? _timer;
  bool _heartbeatQueued = false;
  Duration? _lastPollAt;
  int _seenDatagrams = 0;
  Duration? _lastHeardAt;
  Duration? _offlineSince;
  Duration? _foreignLockUntil;
  AppProblem? _problem;
  int _malformedInRow = 0;

  /// Heartbeat counters for diagnostics (spec 3.2: only in the log).
  final MonitorStats stats = MonitorStats();
  int _deviating = 0;
  int _unverified = 0;
  TelemetrySnapshot? _telemetry;
  late DeviceState _state;

  final StreamController<DeviceState> _states = StreamController.broadcast();
  final StreamController<TelemetrySnapshot> _telemetryOut = StreamController.broadcast();
  final StreamController<DeviceNotice> _notices = StreamController.broadcast();
  final StreamController<AppProblem> _problems = StreamController.broadcast();

  /// Problems the monitor finds on its own, for the event log (not shown as
  /// device state): [ProblemCode.devHeartbeatMalformed] after
  /// [malformedHeartbeatsBeforeReport] unreadable heartbeats in a row, and
  /// [ProblemCode.netSendFailed] when the system refuses to send a poll.
  Stream<AppProblem> get problems => _problems.stream;

  /// Unreadable heartbeats in a row before one problem is reported.
  static const int malformedHeartbeatsBeforeReport = 3;

  bool get supported =>
      generation == PlatformGeneration.v118 || generation == PlatformGeneration.v119;

  /// Current state; [states] emits every change.
  DeviceState get state => _state;
  Stream<DeviceState> get states => _states.stream;

  /// Latest heartbeat, also when stale (check [DeviceState.telemetry] and
  /// [TelemetrySnapshot.receivedAt] before showing it as live).
  TelemetrySnapshot? get latestTelemetry => _telemetry;
  Stream<TelemetrySnapshot> get telemetry => _telemetryOut.stream;

  Stream<DeviceNotice> get notices => _notices.stream;

  bool get running => _timer != null;

  /// Starts polling. Does nothing for an unsupported platform.
  void start() {
    if (_timer != null || !supported) return;
    _timer = Timer.periodic(config.heartbeatInterval, (_) => _tick());
    _tick();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Records a problem from a job (for example repeated failed
  /// transactions, [ProblemCode.devCommError]). The device shows as
  /// [DeviceHealth.error] until [clearError].
  void reportProblem(AppProblem problem) {
    _problem = problem;
    refresh();
  }

  /// Records an error from a job as [ProblemCode.devCommError].
  void reportError(String message) =>
      reportProblem(AppProblem(ProblemCode.devCommError, technical: message));

  void clearError() {
    if (_problem == null) return;
    _problem = null;
    refresh();
  }

  /// Parameter counts from the parameter model.
  void reportParameters({required int deviating, required int unverified}) {
    _deviating = deviating;
    _unverified = unverified;
    refresh();
  }

  /// Recomputes the state now instead of at the next tick.
  void refresh() {
    _observeSession();
    _publish();
  }

  void _tick() {
    _observeSession();
    if (!_heartbeatQueued && _shouldPoll()) _pollHeartbeat();
    _publish();
  }

  bool _shouldPoll() {
    if (_state.connection != ConnectionState.offline) return true;
    final last = _lastPollAt;
    return last == null || _now() - last >= config.offlinePollInterval;
  }

  void _observeSession() {
    final received = session.stats.datagramsReceived;
    if (received != _seenDatagrams) {
      _seenDatagrams = received;
      _lastHeardAt = _now();
    }
  }

  void _pollHeartbeat() {
    _heartbeatQueued = true;
    _lastPollAt = _now();
    session
        .enqueue(
          (ctx) => ctx.readFrame(
            Command(function: FunctionCode.heartbeat, status: CommandStatus.read),
            accept: _isHeartbeat,
            timeout: config.heartbeatTimeout,
          ),
        )
        .then((frame) {
          if (frame != null) {
            _takeHeartbeat(frame.body);
          } else {
            stats.heartbeatTimeouts++;
          }
        })
        .catchError((Object e) {
          // A missing reply is normal (offline detection handles it); a
          // send the system refused is worth a log line.
          stats.heartbeatErrors++;
          if (e is ProblemException && !_problems.isClosed) {
            _problems.add(e.problem);
          }
        })
        .whenComplete(() {
          _heartbeatQueued = false;
          if (!_states.isClosed) refresh();
        });
  }

  /// Any heartbeat reply, whatever its length: one the parser cannot read
  /// is counted and reported ([ProblemCode.devHeartbeatMalformed]) instead
  /// of silently timing out.
  static bool _isHeartbeat(ReceivedFrame f) =>
      f.header.function == FunctionCode.heartbeat && f.header.status != CommandStatus.read;

  void _takeHeartbeat(Uint8List body) {
    final snap = HeartbeatParser.tryParse(body, generation);
    if (snap == null) {
      stats.heartbeatsMalformed++;
      _malformedInRow++;
      if (_malformedInRow == malformedHeartbeatsBeforeReport && !_problems.isClosed) {
        _problems.add(
          AppProblem(
            ProblemCode.devHeartbeatMalformed,
            facts: {ProblemFact.length: body.length, ProblemFact.host: session.address.host},
            technical:
                'heartbeat of ${body.length} bytes not readable '
                '($_malformedInRow in a row; expected ${HeartbeatParser.length} or '
                '${HeartbeatParser.shortLength})',
          ),
        );
      }
      return;
    }
    _malformedInRow = 0;
    stats.heartbeatsParsed++;
    final t = snap.at(_now());
    _telemetry = t;
    if (!_telemetryOut.isClosed) _telemetryOut.add(t);
  }

  void _onUnsolicited(ReceivedFrame f) {
    final now = _now();
    _lastHeardAt = now;
    if (_isHeartbeat(f)) {
      // A reply that came after its request timed out is still the latest
      // data the device has.
      _takeHeartbeat(f.body);
    } else if (f.header.function == FunctionCode.discovery) {
      // Answer to someone's discovery broadcast; nothing to do here.
    } else {
      if (generation == PlatformGeneration.v119 &&
          f.header.function == FunctionCode.promptMessage) {
        _foreignLockUntil = now + config.foreignLockTimeout;
      }
      if (!_notices.isClosed) _notices.add(DeviceNotice(f, now));
    }
    _publish();
  }

  DeviceState _compute() {
    final now = _now();
    final heard = _lastHeardAt;
    final ConnectionState connection;
    if (heard == null) {
      connection = now - _started > config.offlineAfter
          ? ConnectionState.offline
          : ConnectionState.connecting;
    } else {
      connection = now - heard > config.offlineAfter
          ? ConnectionState.offline
          : ConnectionState.online;
    }
    if (connection == ConnectionState.offline) {
      _offlineSince ??= heard ?? _started;
    } else {
      _offlineSince = null;
    }

    final tele = _telemetry;
    final TelemetryFreshness freshness;
    if (tele == null) {
      freshness = TelemetryFreshness.none;
    } else if (connection == ConnectionState.offline ||
        now - tele.receivedAt! > config.telemetryStaleAfter) {
      freshness = TelemetryFreshness.stale;
    } else {
      freshness = TelemetryFreshness.fresh;
    }

    final until = _foreignLockUntil;
    final foreign = until != null && now < until;
    if (!foreign) _foreignLockUntil = null;

    return DeviceState(
      supported: supported,
      connection: connection,
      telemetry: freshness,
      offlineSince: _offlineSince,
      lastHeardAt: heard,
      lastTelemetryAt: tele?.receivedAt,
      lockedBy: session.lockedBy,
      foreignLock: foreign,
      activeJobs: session.pendingJobs - (_heartbeatQueued ? 1 : 0),
      problem: _problem,
      deviatingCount: _deviating,
      unverifiedCount: _unverified,
      worstChannelSeverity: freshness == TelemetryFreshness.fresh
          ? tele!.worstSeverity
          : StatusSeverity.none,
    );
  }

  void _publish() {
    final next = _compute();
    final changed = next != _state;
    _state = next;
    if (changed && !_states.isClosed) _states.add(next);
  }

  Future<void> close() async {
    stop();
    await _noticeSub.cancel();
    await _lockSub.cancel();
    await _states.close();
    await _telemetryOut.close();
    await _notices.close();
    await _problems.close();
  }
}
