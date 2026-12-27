import 'dart:io';

import '../core/core.dart';
import 'app_controller.dart';
import 'app_version.dart';
import 'event_log.dart';
import 'log_store.dart';

/// The diagnostic file the user saves and sends to support (F1b). Plain
/// English text, readable without tools.
///
/// What is in it: app version, system, mode, network problems, per amp the
/// IP address, platform, firmware digits, health, current problem codes and
/// the session counters, the current problems, and the event log (from disk
/// when there is one, so a problem from before a restart is included).
///
/// What is not in it: show names, amp and channel labels (the user's own
/// words), file names. IP addresses stay: support needs them to tell amps
/// apart, and the user decides whether to send the file.
abstract final class Diagnostics {
  /// Lines of the event log in the file.
  static const maxEvents = 2000;

  static Future<String> build(
    AppController c, {
    FileLogStore? store,
    String? operatingSystem,
  }) async {
    final b = StringBuffer();
    final now = c.eventLog.now();
    b
      ..writeln('Open DSP Controller diagnostics')
      ..writeln('created: ${now.toIso8601String()}')
      ..writeln('app: $appVersion+$appBuild${appPreRelease ? ' (pre-release)' : ''}')
      ..writeln('system: ${operatingSystem ?? _system()}')
      ..writeln('mode: ${c.mode?.name ?? 'start screen'}')
      ..writeln('ui locked: ${c.uiLocked}')
      ..writeln();

    final fleet = c.fleet;
    b.writeln('== network');
    b.writeln('transport: ${c.transportProblem?.toString() ?? 'ok'}');
    b.writeln('socket: ${fleet?.networkProblem?.toString() ?? 'ok'}');
    b.writeln();

    final devices = fleet?.devices ?? const [];
    b.writeln('== amps (${devices.length})');
    for (final d in devices) {
      final id = d.identity;
      b.writeln(
        [
          d.host,
          'platform=${d.generation?.name ?? '?'}',
          if (id != null) 'firmware=${id.platformDigits}.${id.firmwareDigits}',
          if (id?.gainClass != null) 'class=${id!.gainClass}',
          'health=${d.health.name}',
          if (d.state?.problem != null) 'problem=${d.state!.problem!.code.id}',
          if (d.supportProblem != null) 'support=${d.supportProblem!.code.id}',
        ].join(' '),
      );
      final m = d.monitor;
      if (m != null) {
        final s = m.session.stats;
        final ms = m.stats;
        b.writeln(
          '  session: commands=${s.commandsSent} datagrams=${s.datagramsSent} '
          'retransmissions=${s.retransmissions} received=${s.datagramsReceived} '
          'transactions=${s.transactions} failed=${s.transactionsFailed} '
          'verifyMismatches=${s.verifyMismatches} sendErrors=${s.sendErrors}',
        );
        b.writeln(
          '  heartbeat: parsed=${ms.heartbeatsParsed} timeouts=${ms.heartbeatTimeouts} '
          'errors=${ms.heartbeatErrors} malformed=${ms.heartbeatsMalformed}',
        );
      }
    }
    b.writeln();

    final current = c.problems.current;
    b.writeln('== current problems (${current.length})');
    for (final p in current) {
      b.writeln(
        [
          p.since.toIso8601String(),
          p.severity.name,
          p.place.name,
          ?p.host,
          scrub(p.problem).toString(),
        ].join('\t'),
      );
    }
    b.writeln();

    var events = store == null ? const <LogEvent>[] : await store.tail(maxEvents);
    final fromDisk = events.isNotEmpty;
    if (!fromDisk) events = c.eventLog.events;
    // Amps are named by their IP address, never by the user's label.
    final hostOf = {for (final d in devices) d.displayName: d.host};
    b.writeln('== event log (${events.length}, ${fromDisk ? 'from disk' : 'this session'})');
    for (final e in events) {
      b.writeln(
        _line(e, e.host ?? (e.device == null ? null : hostOf[e.device] ?? _ipOrAmp(e.device!))),
      );
    }
    return b.toString();
  }

  /// [p] without the user's own words (amp labels).
  static AppProblem scrub(AppProblem p) => AppProblem(
    p.code,
    facts: {
      for (final e in p.facts.entries)
        if (e.key != ProblemFact.deviceName) e.key: e.value,
    },
    technical: p.technical,
    severity: p.severity,
  );

  static String _line(LogEvent e, String? amp) => [
    e.time.toIso8601String(),
    e.severity.name,
    ?amp,
    e.kind.name,
    ?e.code?.id,
    // Show names are the user's own words.
    if (e.kind != EventKind.showOpened && e.kind != EventKind.showOpenFailed) ?e.detail,
    // Channel, block and value; never the user's own names.
    if (e.subject != null)
      ({
        ...e.subject!.toJson(),
      }..remove('name')).entries.map((x) => '${x.key}=${x.value}').join(' '),
  ].join('\t');

  /// An amp of an earlier show: its IP address if the log has one, else
  /// just "amp".
  static String _ipOrAmp(String device) => DeviceDiscovery.isValidIpv4(device) ? device : 'amp';

  static String _system() {
    try {
      return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
    } on Object {
      return 'unknown';
    }
  }

  /// File name for a diagnostic file created at [t].
  static String fileName(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'open-dsp-diagnostics-${t.year}${two(t.month)}${two(t.day)}-'
        '${two(t.hour)}${two(t.minute)}${two(t.second)}.txt';
  }
}
