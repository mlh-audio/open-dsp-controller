// U3a: sidebar, inspector, block chain, tokens v2, mute all restore and
// undo/redo (design addendum sections 3, 4.3, 8, 9).

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/screens/channel_workspace_screen.dart';
import 'package:open_dsp_controller/ui/theme/tokens.dart';
import 'package:open_dsp_controller/ui/widgets/block_chain.dart';
import 'package:open_dsp_controller/ui/widgets/sidebar.dart';
import 'package:open_dsp_controller/ui/widgets/top_bar.dart';

import '../flows/flows.dart' show restoreHold, typeValue;
import '../support/app_harness.dart';

const host = '192.0.2.11';

double _luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

/// WCAG contrast of [fg] (opaque) on [bg].
double contrast(Color fg, Color bg) {
  final a = _luminance(fg);
  final b = _luminance(bg);
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

void main() {
  group('tokens v4 (design v4 global rules, WCAG AA)', () {
    for (final (name, t) in [('dark', AppTokens.dark), ('light', AppTokens.light)]) {
      test('$name: text levels reach 4.5:1 on every layer text sits on', () {
        for (final bg in [
          t.bgCanvas,
          t.bgBase,
          t.bgToolbar,
          t.bgSurface,
          t.bgSurfaceTop,
          t.bgElevated,
        ]) {
          for (final fg in [t.textPrimary, t.textSecondary, t.textTertiary]) {
            expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$fg on $bg');
          }
        }
      });

      test('$name: primary and secondary text reach 4.5:1 on controls', () {
        for (final bg in [t.bgControl, t.bgSelected, t.bgWell]) {
          for (final fg in [t.textPrimary, t.textSecondary]) {
            expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$fg on $bg');
          }
        }
      });

      test('$name: text on the accent reaches 4.5:1', () {
        expect(contrast(t.onAccent, t.accent), greaterThanOrEqualTo(4.5));
      });

      test('$name: state colours reach 3:1 on panels', () {
        for (final c in [
          t.accent,
          t.group,
          t.ok,
          t.deviating,
          t.error,
          t.mute,
          t.unverified,
          t.hint,
        ]) {
          expect(contrast(c, t.bgSurface), greaterThanOrEqualTo(3), reason: '$c');
        }
      });
    }

    test('agreed v4 values (DECISIONS.md, ds1 sheet)', () {
      expect(AppTokens.dark.accent, const Color(0xFF5A93E0));
      expect(AppTokens.light.accent, const Color(0xFF2E6BC6));
      const t = AppTokens.dark;
      expect(t.bgCanvas, const Color(0xFF1C1C1E));
      expect(t.bgBase, const Color(0xFF232325));
      expect(t.bgSurface, const Color(0xFF242426));
      expect(t.ok, const Color(0xFF41B36A));
      expect(t.deviating, const Color(0xFFE2A23B));
      expect(t.error, const Color(0xFFE5554D));
      expect(t.mute, const Color(0xFFC9463F));
      expect(t.unverified, const Color(0xFF9F92DA));
      // No gradients, light edges or card shadows in v4.
      expect(t.bgSurfaceTop, t.bgSurface);
      expect(t.highlight.a, 0);
      expect(t.shadow.a, 0);
    });
  });

  group('sidebar and inspector', () {
    testApp('sidebar lists every amp; a tap opens its page on In 1', (h) async {
      for (final d in h.controller.fleet!.devices) {
        expect(find.byKey(AppKeys.sidebarAmp(d.host)), findsOneWidget);
      }
      expect(find.bySemanticsLabel(RegExp(r'^Demo Amp 1, confirmed$')), findsOneWidget);
      await h.tap(find.byKey(AppKeys.sidebarAmp(host)));
      expect(find.byKey(AppKeys.screenWorkspace), findsOneWidget);
      final ws = OpenDspApp.shellKey.currentState!.workspace!;
      expect(ws.host, host);
      expect(ws.channel, const WorkspaceChannel.input(0));
      expect(find.byKey(AppKeys.workspaceBack), findsOneWidget);
    });

    testApp('inspector: empty, then the channel picked in the overview', (h) async {
      expect(find.byKey(AppKeys.inspectorEmpty), findsOneWidget);
      await h.tap(find.byKey(AppKeys.channelRow(host, 1)));
      expect(find.byKey(AppKeys.inspector), findsOneWidget);
      expect(find.byKey(AppKeys.channelVolume(host, 'out2')), findsOneWidget);
      expect(find.byKey(AppKeys.channelFader(host, 'out2')), findsOneWidget);
      expect(find.byKey(AppKeys.inspectorTelemetry(host, 1)), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Out 2 Level, −3\.0 dB, confirmed$')), findsOneWidget);
      // Still the overview: selecting does not navigate.
      expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
    });

    testApp('inspector toggle hides and shows the docked inspector', (h) async {
      expect(find.byKey(AppKeys.inspectorEmpty), findsOneWidget);
      await h.tap(find.byKey(AppKeys.inspectorToggle));
      expect(find.byKey(AppKeys.inspectorEmpty), findsNothing);
      await h.tap(find.byKey(AppKeys.inspectorToggle));
      expect(find.byKey(AppKeys.inspectorEmpty), findsOneWidget);
    });

    testApp('inspector: empty state names the table; fader has a dB scale', (h) async {
      expect(find.text('No channel selected'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.channelRow(host, 1)));
      final fader = find.byKey(AppKeys.channelFader(host, 'out2'));
      for (final mark in ['−80 dB', '−20', '−10', '0', '+12']) {
        expect(
          find.descendant(of: fader, matching: find.text(mark)),
          findsOneWidget,
          reason: mark,
        );
      }
      expect(find.byKey(AppKeys.channelDelayMetres(host, 'out2')), findsOneWidget);
      expect(find.text('Crossover, EQ and FIR combined'), findsOneWidget);
    });

    testApp('delay in metres writes the delay in ms', (h) async {
      await h.tap(find.byKey(AppKeys.channelRow(host, 0)));
      await typeValue(h, AppKeys.channelDelayMetres(host, 'out1'), '3.43');
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).delay(0, ChannelIo.output), closeTo(10, 0.05));
    });

    testApp('iPad: a tap on a channel slides the inspector in, "Done" closes it', (h) async {
      expect(find.byKey(AppKeys.inspectorEmpty), findsNothing);
      expect(find.byKey(AppKeys.inspectorToggle), findsNothing);
      await h.tap(find.byKey(AppKeys.channelRow(host, 0)));
      await h.settle(const Duration(milliseconds: 400));
      expect(find.byKey(AppKeys.inspectorSlideIn), findsOneWidget);
      expect(find.byKey(AppKeys.channelVolume(host, 'out1')), findsOneWidget);
      final done = h.tester.getSize(find.byKey(AppKeys.inspectorDone));
      expect(done.height, greaterThanOrEqualTo(44));
      await h.tap(find.byKey(AppKeys.inspectorDone));
      await h.settle(const Duration(milliseconds: 400));
      expect(find.byKey(AppKeys.inspector), findsNothing);
      expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
    }, size: TestSizes.ipad);

    testApp('wide window: DEMO label in the sidebar, amps summary in the status bar', (h) async {
      expect(find.byKey(AppKeys.demoBanner), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Sidebar), matching: find.text('DEMO')),
        findsOneWidget,
      );
      expect(
        h.tester.widget<Text>(find.byKey(AppKeys.statusBarSummary)).data,
        '4 amps · 4 confirmed',
      );
    }, size: TestSizes.wide);

    testApp('amp page: confirmation line with the time of the read-back', (h) async {
      await h.openAmpPage(host);
      await h.settle();
      expect(
        find.descendant(
          of: find.byKey(AppKeys.confirmationLine(host)),
          matching: find.textContaining(RegExp(r'^Confirmed by the amp · \d\d:\d\d$')),
        ),
        findsOneWidget,
      );
    });

    testApp('top bar counter: words on desktop, framed 44 pt button on iPad', (h) async {
      expect(
        find.descendant(of: find.byType(TopBar), matching: find.text('No problems')),
        findsOneWidget,
      );
    });

    testApp('iPad: the problem counter is a 44 pt target', (h) async {
      h.demo.setScenario(DemoFleet.hosts[3], const DemoScenario(DemoScenarioKind.offline));
      await h.settle(const Duration(milliseconds: 4500));
      final size = h.tester.getSize(find.byKey(AppKeys.problemCounter));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
      expect(find.byKey(AppKeys.problemCount), findsOneWidget);
    }, size: TestSizes.ipad);

    testApp('narrow window: the DEMO label moves next to the title', (h) async {
      expect(find.byType(Sidebar), findsNothing);
      expect(find.descendant(of: find.byType(TopBar), matching: find.text('DEMO')), findsOneWidget);
    }, size: TestSizes.narrow);
  });

  group('block chain as navigation (addendum 4.3)', () {
    testApp('outputs show the full chain, inputs the short one', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
      for (final b in ChainBlock.chainOf(const WorkspaceChannel.output(0))) {
        expect(find.byKey(AppKeys.block(b.id)), findsOneWidget, reason: b.id);
      }
      expect(find.byKey(AppKeys.block('source')), findsNothing);
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'in1')));
      expect({
        for (final b in ChainBlock.values)
          if (find.byKey(AppKeys.block(b.id)).evaluate().isNotEmpty) b,
      }, ChainBlock.chainOf(const WorkspaceChannel.input(0)).toSet());
    });

    testApp('summaries come from the read-back, with their state', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
      expect(find.bySemanticsLabel(RegExp(r'^PEQ, \d of 8 on, confirmed$')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp(r'^Output, Low-Z · \d+ Ω, confirmed$')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp(r'^Matrix, ← Mix L, Mix R, confirmed$')), findsWidgets);
    });

    testApp('a block opens below the chain; later editors show read values', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
      expect(find.byKey(AppKeys.blockDetail('noisegate')), findsOneWidget);
      await h.tap(find.byKey(AppKeys.block('hplp')));
      expect(find.byKey(AppKeys.blockDetail('hplp')), findsOneWidget);
      expect(find.byKey(AppKeys.eqEditor), findsOneWidget);
      expect(find.byKey(AppKeys.matrixPanel), findsNothing);
      // Switching the channel keeps the block when the chain has it.
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out2')));
      expect(find.byKey(AppKeys.blockDetail('hplp')), findsOneWidget);
      expect(h.demo.amp(host).applied, isEmpty, reason: 'navigation only reads');
    });

    testApp('the inspector signal flow opens a block on the amp page', (h) async {
      await h.tap(find.byKey(AppKeys.channelRow(host, 2)));
      await h.tap(find.byKey(AppKeys.inspectorBlock('limiter')));
      final ws = OpenDspApp.shellKey.currentState!.workspace!;
      expect(ws.channel, const WorkspaceChannel.output(2));
      expect(ws.block, ChainBlock.limiter);
      expect(find.byKey(AppKeys.limiterRmsThreshold(host, 2)), findsOneWidget);
    });
  });

  group('undo / redo (addendum 8)', () {
    final volP = DeviceParameter.volume(0, ChannelIo.output);

    testApp('undo writes the confirmed value from before, redo again', (h) async {
      final amp = h.demo.amp(host);
      final fleet = h.controller.fleet!;
      expect(fleet.history.canUndo, isFalse);
      await h.tap(find.byKey(AppKeys.channelRow(host, 0)));
      await typeValue(h, AppKeys.channelVolume(host, 'out1'), '-9');
      await h.settle(const Duration(seconds: 1));
      expect(volP.decode(amp.image), -9.0);
      expect(fleet.history.undoCount, 1);

      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 1));
      expect(volP.decode(amp.image), -3.0);
      expect(h.device(host).stateOf(volP), ParameterSyncState.confirmed);
      expect(fleet.history.canUndo, isFalse);
      expect(fleet.history.canRedo, isTrue);

      await h.tap(find.byKey(AppKeys.redo));
      await h.settle(const Duration(seconds: 1));
      expect(volP.decode(amp.image), -9.0);
      final kinds = h.controller.eventLog.events.map((e) => e.kind);
      expect(kinds, containsAll([EventKind.undone, EventKind.redone]));
    });

    testApp('a fader drag is one undo step', (h) async {
      await h.tap(find.byKey(AppKeys.channelRow(host, 0)));
      await h.tester.drag(find.byKey(AppKeys.channelFader(host, 'out1')), const Offset(-60, 0));
      await h.settle(const Duration(seconds: 1));
      final fleet = h.controller.fleet!;
      expect(fleet.history.undoCount, 1);
      expect(h.device(host).outputVolume(0), lessThan(-3.0));
      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputVolume(0), -3.0);
    });

    testApp('Ctrl+Z undoes; nothing to undo does nothing', (h) async {
      await h.tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await h.tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await h.tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await h.settle();
      expect(h.demo.amp(host).applied, isEmpty);

      await h.tap(find.byKey(AppKeys.mute(host, 0)));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputMuted(0), isTrue);
      await h.tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await h.tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await h.tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputMuted(0), isFalse);
    });

    testApp('changed on the device since: undo asks before it overwrites', (h) async {
      final amp = h.demo.amp(host);
      await h.tap(find.byKey(AppKeys.channelRow(host, 0)));
      await typeValue(h, AppKeys.channelVolume(host, 'out1'), '-9');
      await h.settle(const Duration(seconds: 1));
      // Front panel: someone turns it to -12 dB.
      volP.writeInto(amp.image, -12.0);
      // Fake clock: the read-back only completes while time is pumped.
      unawaited(h.controller.fleet!.refresh(host));
      await h.settle(const Duration(seconds: 2));
      expect(h.device(host).outputVolume(0), -12.0);

      await h.tap(find.byKey(AppKeys.undo));
      expect(find.byKey(AppKeys.undoConflictOverwrite), findsOneWidget);
      await h.tap(find.byKey(AppKeys.undoConflictCancel));
      await h.settle(const Duration(seconds: 1));
      expect(volP.decode(amp.image), -12.0, reason: 'cancel sends nothing');
      expect(h.controller.fleet!.history.canUndo, isTrue);

      await h.tap(find.byKey(AppKeys.undo));
      await h.tap(find.byKey(AppKeys.undoConflictOverwrite));
      await h.settle(const Duration(seconds: 1));
      expect(volP.decode(amp.image), -3.0);
    });

    testApp('UI lock: undo is off', (h) async {
      await h.tap(find.byKey(AppKeys.mute(host, 0)));
      await h.settle(const Duration(seconds: 1));
      await h.choose(find.byKey(AppKeys.uiLock), AppKeys.lockLevel('operate'));
      expect(await h.controller.undo(), UndoOutcome.unavailable);
      expect(h.device(host).outputMuted(0), isTrue);
    });
  });

  group('mute all restore (addendum 8)', () {
    testApp('without a stored state the button says unmute all', (h) async {
      for (final d in h.controller.fleet!.devices) {
        for (var ch = 0; ch < 4; ch++) {
          if (d.outputMuted(ch) == false) {
            unawaited(h.controller.fleet!.setOutputMute(d.host, ch, true));
            await h.settle(const Duration(seconds: 1));
          }
        }
      }
      await h.settle(const Duration(seconds: 1));
      expect(h.controller.fleet!.canRestoreMutes, isFalse);
      expect(find.byKey(AppKeys.unmuteAll), findsOneWidget);
      expect(find.byKey(AppKeys.muteAllBar), findsOneWidget);
      expect(find.textContaining('previous state not known'), findsOneWidget);
      expect(find.bySemanticsLabel('Hold 2 s: all loud again'), findsOneWidget);
      await h.hold(find.byKey(AppKeys.unmuteAll), restoreHold);
      await h.settle(const Duration(seconds: 2));
      expect(h.device(host).outputMuted(3), isFalse, reason: 'unmute all, nothing to restore');
    });

    testApp('a health change during the restore does not mute the amp again', (h) async {
      final fleet = h.controller.fleet!;
      unawaited(fleet.muteAll());
      await h.settle(const Duration(seconds: 2));
      expect(fleet.canRestoreMutes, isTrue);
      var done = false;
      final pending = fleet.restoreMutes().whenComplete(() => done = true);
      // The amp has confirmed its restored mutes while the others are still
      // sending; now its health changes (e.g. a late heartbeat). That is no
      // amp coming back, so it must not be muted again.
      for (var i = 0; i < 300 && h.device(host).outputMuted(0) != false; i++) {
        await h.tester.pump(const Duration(milliseconds: 10));
      }
      expect(h.device(host).outputMuted(0), isFalse);
      expect(done, isFalse, reason: 'restore still on its way');
      expect(fleet.muteAllActive, isTrue);
      final joined = fleet.muteJoining(host);
      await h.settle(const Duration(seconds: 3));
      await pending;
      expect(await joined, isNull, reason: 'nothing sent');
      expect(fleet.muteAllActive, isFalse);
      expect(h.device(host).outputMuted(0), isFalse);
      expect(h.device(host).outputMuted(3), isTrue, reason: 'muted before mute all');
    });

    testApp('restore leaves an offline amp alone and ends mute all', (h) async {
      const off = '192.0.2.13';
      final fleet = h.controller.fleet!;
      unawaited(fleet.muteAll());
      await h.settle(const Duration(seconds: 2));
      expect(fleet.canRestoreMutes, isTrue);
      h.demo.setScenario(off, const DemoScenario(DemoScenarioKind.offline));
      await h.settle(const Duration(milliseconds: 4500));
      final pending = fleet.restoreMutes();
      await h.settle(const Duration(seconds: 3));
      final results = await pending;
      expect(results.map((r) => r.device.host), isNot(contains(off)));
      // Nothing is sent to it later without asking (DECISIONS 17).
      expect(fleet.canRestoreMutes, isFalse);
      expect(fleet.muteAllActive, isFalse);
      expect(h.device(host).outputMuted(0), isFalse);
      expect(h.device(host).outputMuted(3), isTrue, reason: 'muted before mute all');
    });
  });
}
