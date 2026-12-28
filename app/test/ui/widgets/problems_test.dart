import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons, Locale, Text;
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/diagnostics.dart';
import 'package:open_dsp_controller/app/error_handlers.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/l10n/app_localizations.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/log_texts.dart';
import 'package:open_dsp_controller/ui/problem_texts.dart';
import 'package:open_dsp_controller/ui/screens/channel_workspace_screen.dart';
import 'package:open_dsp_controller/ui/theme/tokens.dart';
import 'package:open_dsp_controller/ui/widgets/hold_button.dart';

import '../support/app_harness.dart';

void main() {
  group('catalogue', () {
    for (final locale in const [Locale('en'), Locale('de')]) {
      test('every code has title, cause and next step (${locale.languageCode})', () {
        final l10n = lookupAppLocalizations(locale);
        for (final c in ProblemCode.values) {
          expect(l10n.problemTitle(c).trim(), isNotEmpty, reason: c.id);
          expect(l10n.problemCause(c).trim(), isNotEmpty, reason: c.id);
          expect(l10n.problemAction(c).trim(), isNotEmpty, reason: c.id);
          // A title is short enough for the list and the card.
          expect(l10n.problemTitle(c).length, lessThanOrEqualTo(48), reason: c.id);
        }
      });
    }

    test('German texts are translated', () {
      final en = lookupAppLocalizations(const Locale('en'));
      final de = lookupAppLocalizations(const Locale('de'));
      for (final c in ProblemCode.values) {
        expect(de.problemCause(c), isNot(en.problemCause(c)), reason: c.id);
      }
    });
  });

  testApp('no problems: the counter shows none and the list says so', (h) async {
    expect(h.controller.problems.count, 0);
    expect(find.byKey(AppKeys.problemCount), findsNothing);
    await h.tap(find.byKey(AppKeys.problemCounter));
    expect(find.byKey(AppKeys.problemListEmpty), findsOneWidget);
    expect(find.byKey(AppKeys.problemFullLog), findsOneWidget);
  });

  testApp('a channel fault is counted, jumps to its channel and drops off when gone', (h) async {
    final host = DemoFleet.hosts[1];
    h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.channelStatus, 2));
    await h.settle(const Duration(seconds: 1));
    final key = 'ch:$host:1:${ProblemCode.chFault.id}';
    expect(h.controller.problems.current.map((p) => p.key), contains(key));
    expect(h.controller.problems.worst, ProblemSeverity.error);
    expect(find.byKey(AppKeys.problemCount), findsOneWidget);

    await h.tap(find.byKey(AppKeys.problemCounter));
    expect(find.byKey(AppKeys.problemItem(key)), findsOneWidget);
    await h.tap(find.byKey(AppKeys.problemItem(key)));
    final ws = OpenDspApp.shellKey.currentState!.workspace!;
    expect(ws.host, host);
    expect(ws.channel, const WorkspaceChannel.output(1));

    h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.normal));
    await h.settle(const Duration(seconds: 1));
    expect(h.controller.problems.current.map((p) => p.key), isNot(contains(key)));
    expect(find.byKey(AppKeys.problemCount), findsNothing);
  });

  testApp('an offline amp: reconnect in its row, help in the problem list', (h) async {
    final host = DemoFleet.hosts[2];
    h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.offline));
    await h.settle(const Duration(seconds: 5));
    final key = 'dev:$host:${ProblemCode.devOffline.id}';
    expect(h.controller.problems.current.map((p) => p.key), contains(key));
    // Mockup mac_01: the amp row says offline and offers "Erneut
    // verbinden"; no second notice under it.
    expect(find.byKey(AppKeys.problemNotice(host)), findsNothing);
    expect(find.byKey(AppKeys.retryHost(host)), findsOneWidget);

    await h.tap(find.byKey(AppKeys.problemCounter));
    await h.tap(find.byKey(AppKeys.problemHelp(key)));
    expect(find.byKey(AppKeys.problemHelpSheet), findsOneWidget);
    // Code, IP and firmware are folded under "Für den Support".
    expect(find.textContaining(ProblemCode.devOffline.id), findsNothing);
    await h.tap(find.byKey(AppKeys.problemSupport));
    expect(find.textContaining(ProblemCode.devOffline.id), findsOneWidget);
    expect(find.byKey(AppKeys.problemRetry), findsOneWidget);
    await h.tap(find.byKey(AppKeys.problemHelpClose));
    expect(find.byKey(AppKeys.problemHelpSheet), findsNothing);
  });

  testApp(
    'live mode without network: the reason and a retry at the top',
    (h) async {
      expect(find.byKey(AppKeys.transportError), findsOneWidget);
      expect(h.controller.problems.current.first.code, ProblemCode.netBindFailed);
      expect(find.byKey(AppKeys.networkRetry), findsOneWidget);
    },
    mode: AppMode.live,
    liveFails: true,
  );

  testApp('a deviating value can be accepted from its help page', (h) async {
    final host = DemoFleet.hosts.first;
    final fleet = h.controller.fleet!;
    final d = fleet.device(host)!;
    final store = d.parameters!.store;
    final p = DeviceParameter.volume(0, ChannelIo.output);
    store.beginWrite(p, -12.0);
    store.finishWrite(p, image: store.image);
    h.controller.problems.refresh();
    await h.settle();
    final key = 'par:$host:${p.name}:${ProblemCode.writeDeviating.id}';
    final problem = h.controller.problems.current.firstWhere((x) => x.key == key);
    expect(problem.problem.facts[ProblemFact.requested], -12.0);
    expect(problem.channel, 0);

    await h.tap(find.byKey(AppKeys.problemCounter));
    await h.tap(find.byKey(AppKeys.problemHelp(key)));
    expect(find.byKey(AppKeys.problemSetAgain), findsOneWidget);
    await h.tap(find.byKey(AppKeys.problemAccept));
    expect(store.stateOf(p), ParameterSyncState.confirmed);
    expect(h.controller.problems.current.map((x) => x.key), isNot(contains(key)));
  });

  testApp('a fault that came and went unseen stays until "Gesehen"', (h) async {
    final host = DemoFleet.hosts[1];
    final key = 'ch:$host:1:${ProblemCode.chFault.id}';
    h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.channelStatus, 2));
    await h.settle(const Duration(seconds: 1));
    h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.normal));
    await h.settle(const Duration(seconds: 1));
    final center = h.controller.problems;
    expect(center.count, 0);
    expect(center.recent.map((e) => e.key), [key]);
    // The log has both: the fault with its channel, and its end.
    final texts = h.controller.eventLog.events.map((e) => e.kind).toList();
    expect(texts, containsAllInOrder([EventKind.problem, EventKind.problemEnded]));

    await h.tap(find.byKey(AppKeys.problemCounter));
    expect(find.byKey(AppKeys.problemRecent(key)), findsOneWidget);
    expect(find.byKey(AppKeys.problemListEmpty), findsNothing);
    await h.tap(find.byKey(AppKeys.problemSeen(key)));
    expect(center.recent, isEmpty);
    expect(center.resolved.map((e) => e.key), [key]);
    expect(find.byKey(AppKeys.problemListEmpty), findsOneWidget);
    expect(find.byKey(AppKeys.problemResolved(key)), findsOneWidget);
  });

  testApp('a fault seen while it lasted goes straight to "Zuletzt gelöst"', (h) async {
    final host = DemoFleet.hosts[1];
    final key = 'ch:$host:1:${ProblemCode.chFault.id}';
    h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.channelStatus, 2));
    await h.settle(const Duration(seconds: 1));
    await h.tap(find.byKey(AppKeys.problemCounter));
    expect(find.byKey(AppKeys.problemItem(key)), findsOneWidget);
    h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.normal));
    await h.settle(const Duration(seconds: 1));
    expect(h.controller.problems.recent, isEmpty);
    expect(h.controller.problems.resolved.map((e) => e.key), [key]);
  });

  testApp('open load: a hint on a spare output, a warning when a load is lost', (h) async {
    final host = DemoFleet.hosts[2];
    // The output drove a load (current flows), then reports open load.
    h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.channelStatus, 3));
    await h.settle(const Duration(seconds: 1));
    final lost = 'ch:$host:1:${ProblemCode.chLoadLost.id}';
    expect(h.controller.problems.current.map((p) => p.key), contains(lost));
    expect(h.controller.problems.worst, ProblemSeverity.warning);
    // The overview says the same: warning glyph and word, warning colour.
    final t = AppTokens.of(h.tester.element(find.byKey(AppKeys.channelStatus(host, 1))));
    Finder inStatus(Finder f) =>
        find.descendant(of: find.byKey(AppKeys.channelStatus(host, 1)), matching: f);
    expect(inStatus(find.text('Load lost')), findsOneWidget);
    expect(inStatus(find.byIcon(Icons.warning_amber_rounded)), findsOneWidget);
    final load = find.descendant(
      of: find.byKey(AppKeys.loadEstimate(host, 1)),
      matching: find.text('open'),
      matchRoot: true,
    );
    expect(h.tester.widget<Text>(load).style!.color, t.deviating);
  });

  testApp('the log speaks the user\'s language, never parameter names', (h) async {
    final host = DemoFleet.hosts.first;
    // Fleet writes finish with the simulated network: let time run instead
    // of awaiting them (an await here never returns in a widget test).
    unawaited(h.controller.fleet!.setOutputVolume(host, 0, -12));
    await h.settle(const Duration(seconds: 2));
    unawaited(h.controller.fleet!.setParameter(host, DeviceParameter.noiseGate(0), true));
    await h.settle(const Duration(seconds: 2));
    final texts = LogTexts(
      lookupAppLocalizations(const Locale('de')),
      'de',
      fleet: h.controller.fleet,
    );
    final lines = h.controller.eventLog.events.map(texts.event).toList();
    expect(lines.join('\n'), isNot(contains('noiseGate')));
    expect(lines.join('\n'), isNot(contains('out1')));
    expect(lines, contains(endsWith('Pegel −12,0 dB am Amp bestätigt')));
    expect(lines, contains(endsWith('Gate an am Amp bestätigt')));

    // The status bar shows the latest entry in the same words.
    final latest = h.tester.widget<Text>(find.byKey(AppKeys.eventLogLatest));
    expect(latest.data, isNot(contains('=')));
  });

  testApp('the log opens as a table with filters', (h) async {
    h.demo.setScenario(DemoFleet.hosts[1], const DemoScenario(DemoScenarioKind.channelStatus, 2));
    await h.settle(const Duration(seconds: 1));
    await h.tap(find.byKey(AppKeys.problemCounter));
    await h.tap(find.byKey(AppKeys.problemFullLog));
    expect(find.byKey(AppKeys.eventLogOnlyProblems), findsOneWidget);
    final all = find.byKey(AppKeys.eventLogRow(0));
    expect(all, findsOneWidget);
    await h.tap(find.byKey(AppKeys.eventLogShowProblems));
    expect(find.textContaining('Kanalschutz aktiv'), findsWidgets);
  }, settings: const AppSettings(language: AppLanguage.german));

  testApp('sending a lower limiter again is a red 2 s hold', (h) async {
    final host = DemoFleet.hosts.first;
    final d = h.controller.fleet!.device(host)!;
    final store = d.parameters!.store;
    final p = DeviceParameter.limiter(ParameterKind.peakThreshold, 0);
    final amp = d.value(p)! as double;
    store.beginWrite(p, amp + 10);
    store.finishWrite(p, image: store.image);
    h.controller.problems.refresh();
    await h.settle();
    final key = 'par:$host:${p.name}:${ProblemCode.writeDeviating.id}';
    await h.tap(find.byKey(AppKeys.problemCounter));
    await h.tap(find.byKey(AppKeys.problemHelp(key)));
    expect(find.byKey(AppKeys.problemValues), findsOneWidget);
    expect(find.byKey(AppKeys.problemResendWarning), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is HoldButton && w.key == AppKeys.problemSetAgain),
      findsOneWidget,
    );
  });

  testApp('an unexpected error is listed once and can be cleared', (h) async {
    h.controller.reportUnexpected(StateError('boom'), StackTrace.current);
    h.controller.reportUnexpected(StateError('boom'), StackTrace.current);
    await h.settle();
    final listed = h.controller.problems.current.where((p) => p.code == ProblemCode.appUnexpected);
    expect(listed, hasLength(1));
    expect(
      h.controller.eventLog.events.where((e) => e.code == ProblemCode.appUnexpected),
      hasLength(1),
    );
    await h.tap(find.byKey(AppKeys.problemCounter));
    await h.tap(find.byKey(AppKeys.problemDismiss(listed.single.key)));
    expect(
      h.controller.problems.current.where((p) => p.code == ProblemCode.appUnexpected),
      isEmpty,
    );
  });

  testWidgets('resume after a pause reads the amps again and says so', (tester) async {
    var now = DateTime(2026, 12, 11, 10);
    final c = AppController(
      fleetFactory: TestFleetFactory(),
      eventLog: EventLog(clock: () => now),
    );
    final started = c.start(mode: AppMode.demo);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await started;
    c.onPaused();
    now = now.add(const Duration(seconds: 1));
    c.onResumed();
    expect(c.eventLog.events.where((e) => e.code == ProblemCode.devResumed), isEmpty);
    c.onPaused();
    now = now.add(const Duration(seconds: 30));
    c.onResumed();
    expect(c.eventLog.events.where((e) => e.code == ProblemCode.devResumed), hasLength(1));
    final stop = c.shutdown();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await stop;
    c.dispose();
    // Re-reads still queued time out on their own (see AppHarness.dispose).
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testApp('diagnostics name amps by IP, never by label', (h) async {
    h.demo.setScenario(DemoFleet.hosts[1], const DemoScenario(DemoScenarioKind.channelStatus, 2));
    await h.settle(const Duration(seconds: 1));
    final text = await h.controller.diagnosticsText();
    expect(text, contains('== amps (${DemoFleet.hosts.length})'));
    expect(text, contains(DemoFleet.hosts[1]));
    expect(text, contains(ProblemCode.chFault.id));
    expect(text, contains('== event log'));
    expect(text, isNot(contains('Demo Amp')));
    expect(
      Diagnostics.fileName(DateTime(2026, 12, 11, 9, 5, 7)),
      'open-dsp-diagnostics-20261211-090507.txt',
    );
  });

  test('saveDiagnostics writes the file into the folder', () async {
    final dir = await Directory.systemTemp.createTemp('diag');
    addTearDown(() => dir.delete(recursive: true));
    final c = AppController(fleetFactory: TestFleetFactory(), diagnosticsFolder: () async => dir);
    final f = await c.saveDiagnostics();
    expect(f, isNotNull);
    expect(await f!.readAsString(), startsWith('Open DSP Controller diagnostics'));
    c.dispose();
  });

  test('global handlers log framework and async errors', () async {
    final c = AppController(fleetFactory: TestFleetFactory());
    final flutterBefore = FlutterError.onError;
    final platformBefore = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = flutterBefore;
      PlatformDispatcher.instance.onError = platformBefore;
      c.dispose();
    });
    FlutterError.onError = (_) {};
    installErrorHandlers(c);
    FlutterError.onError!(FlutterErrorDetails(exception: StateError('in build')));
    expect(
      PlatformDispatcher.instance.onError!(ArgumentError('async'), StackTrace.current),
      isTrue,
    );
    await Future<void>.delayed(Duration.zero);
    final logged = c.eventLog.events.where((e) => e.code == ProblemCode.appUnexpected).toList();
    expect(logged, hasLength(2));
    expect(logged.first.detail, contains('in build'));
    expect(c.problems.current.where((p) => p.code == ProblemCode.appUnexpected), hasLength(1));
  });
}
