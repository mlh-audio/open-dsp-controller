import 'dart:async';
import 'dart:typed_data';

import '../model/sd_v118.dart';
import '../problem/problem.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import '../transport/datagram_transport.dart';

/// Timing and retry policy of one [DeviceSession].
class SessionConfig {
  const SessionConfig({
    this.ackTimeout = const Duration(milliseconds: 150),
    this.ackTimeoutMax = const Duration(milliseconds: 1050),
    this.maxSendAttempts = 8,
    this.replyTimeout = const Duration(milliseconds: 400),
    this.maxReadAttempts = 20,
    this.maxVerifyRounds = 6,
    this.readAckGrace = const Duration(milliseconds: 50),
  });

  /// How long to wait for the ACK of one datagram before the first resend.
  /// Each further attempt waits twice as long, up to [ackTimeoutMax].
  final Duration ackTimeout;

  /// Longest wait for one ACK. Another controller program was observed
  /// (against the emulators, Dec 2026) resending an unacknowledged command
  /// 3 times, 1.05 s apart, and then giving up without a message. We start
  /// faster (lossy networks) and back off to that spacing, so a device that
  /// is busy applying an import (the emulator ACKed the next datagram only
  /// after ~375 ms) is not flooded with duplicates. Confirm on a device.
  final Duration ackTimeoutMax;

  /// Attempts per datagram (first send + retries) before giving up. With
  /// the defaults the last attempt ends after about 6.3 s, which covers the
  /// observed 3 x 1.05 s.
  final int maxSendAttempts;

  /// ACK wait for [attempt] (1-based): [ackTimeout] doubled per attempt,
  /// capped at [ackTimeoutMax] (or at [ackTimeout] if that is larger).
  Duration ackTimeoutFor(int attempt) {
    final cap = ackTimeoutMax > ackTimeout ? ackTimeoutMax : ackTimeout;
    var t = ackTimeout;
    for (var i = 1; i < attempt && t < cap; i++) {
      t *= 2;
    }
    return t > cap ? cap : t;
  }

  /// How long to wait for a complete reply to a read request.
  final Duration replyTimeout;

  /// Read requests per read before giving up.
  final int maxReadAttempts;

  /// Write + read-back rounds per transaction before reporting failure.
  final int maxVerifyRounds;

  /// The device also ACKs read requests, and that ACK can arrive after the
  /// reply. ACKs a read is still owed are therefore not taken as the ACK of
  /// a datagram sent within this time after the read. Since an ACK does not
  /// identify its datagram, this is the only way to keep a late read ACK
  /// from confirming a write that was lost. A genuine ACK swallowed this way
  /// only costs a resend.
  final Duration readAckGrace;
}

/// A send or read ran out of attempts. Raised inside a session job only.
///
/// [code] says what was missing: [ProblemCode.writeNoAck] (a datagram was
/// never acknowledged) or [ProblemCode.writeNoReadback] (no complete reply
/// to a read); operation-specific reads use their own code.
class SessionTimeoutException extends DeviceCommException {
  SessionTimeoutException(
    super.message, {
    this.code = ProblemCode.writeNoAck,
    this.host,
    this.attempts,
  });

  final ProblemCode code;
  final String? host;
  final int? attempts;

  @override
  AppProblem get problem => AppProblem(
    code,
    facts: {ProblemFact.host: ?host, ProblemFact.attempts: ?attempts},
    technical: message,
    cause: this,
  );

  @override
  String toString() => 'SessionTimeoutException: $message';
}

/// Counters for diagnostics and tests.
class SessionStats {
  int commandsSent = 0;
  int datagramsSent = 0;
  int retransmissions = 0;

  /// ACKs accepted for the datagram in flight.
  int acksMatched = 0;

  /// ACKs that arrived while nothing was waiting (late or duplicated).
  int acksUnmatched = 0;

  /// ACKs that arrived during a send shortly after a read and were taken
  /// as the read request's late ACK (see [SessionConfig.readAckGrace]).
  int acksOwedToRead = 0;

  /// Accepted ACKs that also echoed the datagram's header. The v118
  /// emulator never echoes, so this stays 0 there.
  int acksEchoed = 0;
  int readRequests = 0;
  int readsCompleted = 0;

  /// Datagrams of any kind received from this device (ACKs included). A
  /// change of this counter is the session's only sign of life, so the
  /// device monitor uses it for the online/offline decision.
  int datagramsReceived = 0;
  int transactions = 0;
  int verifyRounds = 0;
  int verifyMismatches = 0;

  /// Datagrams the operating system refused to send (no route, interface
  /// gone). See [TransportException].
  int sendErrors = 0;

  /// Transactions that ended without a confirmed read-back.
  int transactionsFailed = 0;

  /// Jobs queued as urgent ([DeviceSession.enqueue]), and how many of them
  /// were placed ahead of at least one queued normal job.
  int urgentJobs = 0;
  int urgentJobsAdvanced = 0;
}

/// Outcome of a verified transaction on one device.
class TransactionResult {
  TransactionResult({
    required this.label,
    required this.ok,
    required this.rounds,
    required this.firstSeq,
    required this.lastSeq,
    this.error,
    this.problem,
    this.finalImage,
  });

  final String label;

  /// True only if the read-back after the last write matched the target.
  final bool ok;
  final int rounds;

  /// Client-side sequence numbers of the commands this transaction sent
  /// (0 if none were needed).
  final int firstSeq;
  final int lastSeq;
  final String? error;

  /// Why the transaction failed, with a code; null when [ok].
  final AppProblem? problem;
  final SdImageV118? finalImage;

  @override
  String toString() =>
      'TransactionResult($label ok=$ok rounds=$rounds'
      '${error == null ? '' : ' error=$error'})';
}

/// Computes the commands needed to go from [current] to the desired state.
typedef TransactionPlanner = List<Command> Function(SdImageV118 current);

/// Returns null if [after] is acceptable, otherwise a reason.
typedef TransactionVerifier = String? Function(SdImageV118 before, SdImageV118 after);

/// Operations available to a job while it owns the session.
abstract interface class SessionContext {
  /// Sends [command], waiting for an ACK per datagram and resending to this
  /// device only. Returns the command's sequence number.
  Future<int> send(Command command);

  /// Reads the full sync image from this device.
  Future<Uint8List> readSyncImage();

  /// Sends the read [request] and returns the first complete reply frame
  /// that [accept] takes, or null after [attempts] requests without one.
  ///
  /// Unlike [readSyncImage] this never throws on timeout: periodic reads
  /// such as the heartbeat treat a missing reply as "no data this time".
  Future<ReceivedFrame?> readFrame(
    Command request, {
    required bool Function(ReceivedFrame frame) accept,
    int attempts = 1,
    Duration? timeout,
  });
}

/// Connection state for exactly one device.
///
/// Every device gets its own session: own target address, own job queue, own
/// ACK and reply state. Nothing is shared between devices, so a lost packet or
/// a late ACK on one device can never complete or redirect work on another.
///
/// Jobs run strictly one after another (FIFO); inside a job at most one
/// datagram is in flight. The protocol's ACK carries no sequence number and,
/// as the v118 emulator showed, does not even echo the acknowledged datagram
/// ([isDeviceAck]). The session keeps its own monotonic sequence numbers per
/// command and accepts any ACK from this device for the one datagram in
/// flight. An ACK can never confirm a write on its own, which is why every
/// write is confirmed by reading the device state back ([transact]).
class DeviceSession implements SessionContext {
  DeviceSession(this.address, this._sendRaw, {this.config = const SessionConfig()});

  final DeviceAddress address;
  final SessionConfig config;
  final void Function(DeviceAddress to, Uint8List data) _sendRaw;
  final SessionStats stats = SessionStats();

  /// How this session cuts frames into datagrams. v118 until the device's
  /// platform is known; the newer platform's adapter switches it to
  /// [Packetisation.v119] (the form that device and its vendor software
  /// send). Replies of either form are reassembled the same way.
  Packetisation packetisation = Packetisation.v118;

  int _lastSeq = 0;
  final List<_Job> _queue = [];
  bool _running = false;
  int _pendingJobs = 0;

  Uint8List? _inFlight;

  /// ACKs a finished read is still owed (see [SessionConfig.readAckGrace]).
  int _owedReadAcks = 0;
  Timer? _owedReadAcksTimer;

  /// ACKs that arrived while a read was waiting for its reply.
  int _readAcksSeen = 0;
  bool _reading = false;
  Completer<bool>? _ackWaiter;

  FrameReassembler? _replyAssembler;
  Completer<ReceivedFrame?>? _replyWaiter;
  bool Function(ReceivedFrame frame)? _replyAccept;

  final FrameReassembler _unsolicitedAssembler = FrameReassembler();
  final StreamController<ReceivedFrame> _unsolicited = StreamController.broadcast();

  /// Frames from the device that no job was waiting for (heartbeats etc.).
  Stream<ReceivedFrame> get unsolicited => _unsolicited.stream;

  /// Last sequence number handed out (monotonic, starts at 1).
  int get lastSequence => _lastSeq;

  /// Jobs queued or running.
  int get pendingJobs => _pendingJobs;

  String? _lockedBy;

  /// Label of the exclusive job that currently holds this device's queue
  /// (for example a preset import), or null.
  String? get lockedBy => _lockedBy;

  final StreamController<String?> _lockChanges = StreamController.broadcast(sync: true);

  /// [lockedBy] each time an exclusive job takes or releases the queue, so
  /// that a monitor can show the end of an import at once instead of at
  /// its next heartbeat (finding E2E-7). Synchronous: listeners run before
  /// the job's caller resumes.
  Stream<String?> get lockChanges => _lockChanges.stream;

  void _setLock(String? label) {
    if (label == _lockedBy) return;
    _lockedBy = label;
    if (!_lockChanges.isClosed) _lockChanges.add(label);
  }

  /// Runs [job] after all previously queued jobs of this device.
  ///
  /// An [urgent] job (mute, standby) runs right after the job that is
  /// running now, ahead of queued normal jobs, but never ahead of a queued
  /// exclusive job (an import or recall may itself set the same parameter,
  /// so passing it could leave the older value on the device). Urgent jobs
  /// keep their order among themselves. A running job is never interrupted.
  Future<T> enqueue<T>(Future<T> Function(SessionContext ctx) job, {bool urgent = false}) =>
      _enqueue(null, job, urgent: urgent);

  /// Like [enqueue], but marks the queue as locked by [label] while [job]
  /// runs. Jobs are already strictly serialized, so nothing of this device
  /// can interleave with [job]; the lock makes that visible ([lockedBy]) to
  /// callers that want to tell the user why their change waits. Urgent jobs
  /// queued later do not pass an exclusive job.
  Future<T> enqueueExclusive<T>(String label, Future<T> Function(SessionContext ctx) job) =>
      _enqueue(label, job);

  Future<T> _enqueue<T>(
    String? lockLabel,
    Future<T> Function(SessionContext ctx) job, {
    bool urgent = false,
  }) {
    final done = Completer<T>();
    _pendingJobs++;
    final entry = _Job(lockLabel, urgent, () async {
      _setLock(lockLabel);
      // Count and lock are released before anyone waiting on [done] runs.
      T? result;
      Object? error;
      StackTrace? trace;
      var failed = false;
      try {
        result = await job(this);
      } catch (e, st) {
        failed = true;
        error = e;
        trace = st;
      } finally {
        _pendingJobs--;
        _setLock(null);
      }
      if (failed) {
        done.completeError(error!, trace);
      } else {
        done.complete(result as T);
      }
    });
    if (urgent) {
      // After the last queued job that is urgent or exclusive, ahead of
      // every normal job behind it.
      var at = 0;
      for (var i = 0; i < _queue.length; i++) {
        if (_queue[i].urgent || _queue[i].lockLabel != null) at = i + 1;
      }
      _queue.insert(at, entry);
      stats.urgentJobs++;
      if (at < _queue.length - 1) stats.urgentJobsAdvanced++;
    } else {
      _queue.add(entry);
    }
    if (!_running) _pump();
    return done.future;
  }

  Future<void> _pump() async {
    _running = true;
    // Start asynchronously, like the former future chain, so a caller can
    // queue several jobs in one go before the first one starts.
    await Future<void>.value();
    while (_queue.isNotEmpty) {
      await _queue.removeAt(0).run();
    }
    _running = false;
  }

  /// Queues a write that is only confirmed by ACK, not by read-back.
  Future<int> sendUnverified(Command command) => enqueue((ctx) => ctx.send(command));

  /// Queues a full read of the sync image.
  Future<SdImageV118> read() => enqueue((ctx) async => SdImageV118(await ctx.readSyncImage()));

  /// Read, write what [plan] asks for, read back, and repeat until [verify]
  /// accepts the read-back or [SessionConfig.maxVerifyRounds] is used up.
  ///
  /// The whole transaction is one job, so no other job of this device can
  /// interleave between its read, its writes and its read-back. [urgent]
  /// queues it like [enqueue] does.
  Future<TransactionResult> transact({
    required String label,
    required TransactionPlanner plan,
    required TransactionVerifier verify,
    bool urgent = false,
  }) {
    return enqueue(urgent: urgent, (ctx) async {
      stats.transactions++;
      var rounds = 0;
      var firstSeq = 0;
      var lastSeq = 0;
      String? reason;
      AppProblem? problem;
      SdImageV118? current;
      while (rounds < config.maxVerifyRounds) {
        rounds++;
        stats.verifyRounds++;
        try {
          current ??= SdImageV118(await ctx.readSyncImage());
          final before = current;
          final commands = plan(before);
          for (final c in commands) {
            final seq = await ctx.send(c);
            if (firstSeq == 0) firstSeq = seq;
            lastSeq = seq;
          }
          final after = commands.isEmpty ? before : SdImageV118(await ctx.readSyncImage());
          reason = verify(before, after);
          if (reason == null) {
            return TransactionResult(
              label: label,
              ok: true,
              rounds: rounds,
              firstSeq: firstSeq,
              lastSeq: lastSeq,
              finalImage: after,
            );
          }
          stats.verifyMismatches++;
          problem = AppProblem(
            ProblemCode.writeDeviating,
            facts: {ProblemFact.host: address.host, ProblemFact.attempts: rounds},
            technical: reason,
          );
          current = after;
        } on DeviceCommException catch (e) {
          reason = e.message;
          problem = e.problem.copyWith(facts: {ProblemFact.attempts: rounds});
          current = null;
          // The operating system refuses to send: more rounds cannot help.
          if (e is TransportException) break;
        }
      }
      stats.transactionsFailed++;
      return TransactionResult(
        label: label,
        ok: false,
        rounds: rounds,
        firstSeq: firstSeq,
        lastSeq: lastSeq,
        error: reason,
        problem: problem,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // SessionContext (only called from inside a job)

  @override
  Future<int> send(Command command) async {
    final seq = ++_lastSeq;
    stats.commandsSent++;
    for (final datagram in command.encodeDatagrams(packetisation)) {
      var acked = false;
      for (var attempt = 1; attempt <= config.maxSendAttempts; attempt++) {
        if (attempt > 1) stats.retransmissions++;
        final waiter = Completer<bool>();
        _inFlight = datagram;
        _ackWaiter = waiter;
        _transmit(datagram);
        acked = await _waitFor(waiter, config.ackTimeoutFor(attempt), false);
        _inFlight = null;
        _ackWaiter = null;
        if (acked) break;
      }
      if (!acked) {
        throw SessionTimeoutException(
          'no ACK from $address for seq $seq ($command) after ${config.maxSendAttempts} attempts',
          host: address.host,
          attempts: config.maxSendAttempts,
        );
      }
    }
    return seq;
  }

  @override
  Future<Uint8List> readSyncImage() async {
    final frame = await readFrame(
      Command(function: FunctionCode.sync, status: CommandStatus.read),
      accept: (f) =>
          f.header.function == FunctionCode.sync &&
          SdImageV118.acceptedLengths.contains(f.body.length),
      attempts: config.maxReadAttempts,
    );
    if (frame == null) {
      throw SessionTimeoutException(
        'no complete sync image from $address after ${config.maxReadAttempts} requests',
        code: ProblemCode.writeNoReadback,
        host: address.host,
        attempts: config.maxReadAttempts,
      );
    }
    return frame.body;
  }

  @override
  Future<ReceivedFrame?> readFrame(
    Command request, {
    required bool Function(ReceivedFrame frame) accept,
    int attempts = 1,
    Duration? timeout,
  }) async {
    final datagrams = request.encodeDatagrams(packetisation);
    // One assembler for all attempts of this read: a lost reply datagram can
    // be filled in by the same step of the reply to a repeated request. This
    // job owns the session, so every reply describes the state after all of
    // our earlier writes. The frame checksum still has to match.
    final assembler = FrameReassembler();
    var requestsSent = 0;
    _reading = true;
    _readAcksSeen = 0;
    try {
      for (var attempt = 1; attempt <= attempts; attempt++) {
        stats.readRequests++;
        final waiter = Completer<ReceivedFrame?>();
        _replyAssembler = assembler;
        _replyAccept = accept;
        _replyWaiter = waiter;
        // The reply itself proves the request arrived, so the read does not
        // wait for the request's ACK.
        for (final d in datagrams) {
          _transmit(d);
        }
        requestsSent += datagrams.length;
        final frame = await _waitFor(waiter, timeout ?? config.replyTimeout, null);
        _replyWaiter = null;
        _replyAssembler = null;
        _replyAccept = null;
        if (frame != null) {
          stats.readsCompleted++;
          return frame;
        }
      }
      return null;
    } finally {
      _reading = false;
      _oweReadAcks(requestsSent - _readAcksSeen);
    }
  }

  void _oweReadAcks(int n) {
    _owedReadAcksTimer?.cancel();
    _owedReadAcks = n > 0 ? n : 0;
    if (_owedReadAcks == 0 || config.readAckGrace <= Duration.zero) {
      _owedReadAcks = 0;
      return;
    }
    _owedReadAcksTimer = Timer(config.readAckGrace, () => _owedReadAcks = 0);
  }

  // ---------------------------------------------------------------------------
  // Incoming

  /// Feeds one datagram that arrived from this device.
  void handleDatagram(Uint8List data) {
    final nd = NetworkData.tryParse(data);
    if (nd == null) return;
    stats.datagramsReceived++;
    if (nd.isAck) {
      final pending = _inFlight;
      final waiter = _ackWaiter;
      // The device's ACK does not identify the datagram (see isDeviceAck),
      // so any ACK from this device confirms the datagram in flight. A late
      // ACK can therefore confirm the wrong datagram; read-back in
      // transact() is what catches that.
      if (_reading) _readAcksSeen++;
      if (pending != null && waiter != null && !waiter.isCompleted && _owedReadAcks > 0) {
        // Most likely the late ACK of the preceding read request.
        _owedReadAcks--;
        stats.acksOwedToRead++;
      } else if (pending != null && waiter != null && !waiter.isCompleted && isDeviceAck(data)) {
        stats.acksMatched++;
        if (ackMatchesPacket(data, pending)) stats.acksEchoed++;
        waiter.complete(true);
      } else {
        stats.acksUnmatched++;
      }
      return;
    }
    // Data from the device: acknowledge it like the reference client does.
    // A refused send here must not break the receive path; the device
    // resends, and the next job reports the problem.
    try {
      _transmit(ackFor(data));
    } on TransportException {
      // Counted in _transmit.
    }
    final assembler = _replyAssembler;
    final waiter = _replyWaiter;
    final accept = _replyAccept;
    if (assembler != null && waiter != null && accept != null && !waiter.isCompleted) {
      final frame = assembler.add(data);
      if (frame == null) return;
      if (accept(frame)) {
        waiter.complete(frame);
      } else if (!_unsolicited.isClosed) {
        // Something else completed while we waited (a late heartbeat, a
        // change notice): pass it on instead of dropping it.
        _unsolicited.add(frame);
      }
      return;
    }
    final frame = _unsolicitedAssembler.add(data);
    if (frame != null && !_unsolicited.isClosed) _unsolicited.add(frame);
  }

  Future<void> close() {
    _owedReadAcksTimer?.cancel();
    _lockChanges.close();
    return _unsolicited.close();
  }

  /// Throws [TransportException] when the operating system refuses the
  /// datagram; the job fails at once instead of waiting for an ACK that
  /// cannot come.
  void _transmit(Uint8List datagram) {
    stats.datagramsSent++;
    try {
      _sendRaw(address, datagram);
    } on TransportException {
      stats.sendErrors++;
      rethrow;
    }
  }

  static Future<T> _waitFor<T>(Completer<T> c, Duration timeout, T onTimeout) {
    final timer = Timer(timeout, () {
      if (!c.isCompleted) c.complete(onTimeout);
    });
    return c.future.whenComplete(timer.cancel);
  }
}

class _Job {
  _Job(this.lockLabel, this.urgent, this.run);
  final String? lockLabel;
  final bool urgent;
  final Future<void> Function() run;
}
