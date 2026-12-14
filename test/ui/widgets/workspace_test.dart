import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show DropdownButton, DropdownMenuItem, InkWell;
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/screens/channel_workspace_screen.dart';

import '../support/app_harness.dart';

const older = '192.0.2.11';
const newer = '192.0.2.14';

void main() {
  group('channel workspace (demo)', () {
    testApp('opens from the card on In 1 with routing, back returns', (h) async {
      await h.openAmpPage(older);
      expect(find.byKey(AppKeys.screenWorkspace), findsOneWidget);
      expect(OpenDspApp.shellKey.currentState!.workspace?.channel, const WorkspaceChannel.input(0));
      expect(find.byKey(AppKeys.block('source')), findsOneWidget);
      expect(find.byKey(AppKeys.blockDetail('source')), findsOneWidget);
      expect(find.byKey(AppKeys.block('limiter')), findsNothing, reason: 'outputs only');
      expect(find.byKey(AppKeys.routingPanel(older, 0)), findsOneWidget);
      expect(find.byKey(AppKeys.polarity(older, 0)), findsNothing, reason: 'outputs only');
      for (final ref in WorkspaceChannel.all) {
        expect(find.byKey(AppKeys.channelSelect(older, ref.id)), findsOneWidget);
      }
      await h.tap(find.byKey(AppKeys.workspaceBack));
      expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
    });

    testApp('a channel name in the overview opens that output on its first block', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(older, 2)));
      expect(
        OpenDspApp.shellKey.currentState!.workspace?.channel,
        const WorkspaceChannel.output(2),
      );
      expect(find.byKey(AppKeys.blockDetail('noisegate')), findsOneWidget);
      expect(find.byKey(AppKeys.matrixPanel), findsNothing);
      expect(find.byKey(AppKeys.polarity(older, 2)), findsOneWidget);
      expect(find.byKey(AppKeys.block('source')), findsNothing, reason: 'inputs only');
      // No inspector on amp pages: the channel bar has level, mute, delay.
      expect(find.byKey(AppKeys.inspector), findsNothing);
      expect(find.byKey(AppKeys.inspectorToggle), findsNothing);
      expect(find.byKey(AppKeys.channelBar(older, 'out3')), findsOneWidget);
      // Navigating to the overview closes the workspace.
      await h.tap(find.byKey(AppKeys.navOverview));
      expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
    });

    testApp('channel bar semantics: name + value + unit + state, delay in metres', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(older, 0)));
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Level, −3\.0 dB, confirmed$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Mute, off, confirmed$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Delay, 0\.00 ms, confirmed$')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Out 1 delay in metres, 0\.00 m, confirmed$')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Polarity, Normal, confirmed$')), findsOneWidget);
      expect(find.byKey(AppKeys.channelBarLive(older, 0)), findsOneWidget);
    });

    testApp('typing a delay in metres writes milliseconds', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(older, 0)));
      await h.tap(find.byKey(AppKeys.channelDelayMetres(older, 'out1')));
      await h.tester.enterText(
        find.descendant(
          of: find.byKey(AppKeys.channelDelayMetres(older, 'out1')),
          matching: find.byType(EditableText),
        ),
        '3.43',
      );
      await h.tester.testTextInput.receiveAction(TextInputAction.done);
      await h.settle(const Duration(seconds: 1));
      expect(h.device(older).delay(0, ChannelIo.output), closeTo(10, 0.01));
    });

    testApp('inputs show the input meter with its unconfirmed mark', (h) async {
      await h.openAmpPage(older);
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.inputMeter(older, 0)), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Input level .* dB, not yet checked on an amp$')),
        findsOneWidget,
      );
      expect(find.byKey(AppKeys.polarity(older, 0)), findsNothing);
    });

    testApp('German workspace uses German numbers and words', (h) async {
      await h.openAmpPage(older);
      expect(find.bySemanticsLabel(RegExp(r'^Ein 1 Pegel, 0,0 dB, bestätigt$')), findsOneWidget);
      expect(find.byKey(AppKeys.priorityFlow(older, 0)), findsOneWidget);
      expect(find.bySemanticsLabel('Analog → AES → Analog'), findsOneWidget);
      expect(find.text('Umschalten bei Signalausfall'), findsOneWidget);
      expect(find.text('Quellenabgleich'), findsOneWidget);
    }, settings: const AppSettings(language: AppLanguage.german));

    testApp('older platform offers analog and AES, priorities writable', (h) async {
      await h.openAmpPage(older);
      // Connection: Analog, AES and Automatic; no Dante on this amp.
      InkWell seg(int code) =>
          h.tester.widget<InkWell>(find.byKey(AppKeys.sourceItem(older, 0, code)));
      expect(seg(1).onTap, isNull, reason: 'no Dante');
      expect(seg(2).onTap, isNotNull);
      expect(seg(3).onTap, isNotNull);
      expect(seg(0).onTap, isNull, reason: 'already chosen');
      // The failover chain applies only with "Automatic".
      DropdownButton<int> prio(int i) => h.tester.widget<DropdownButton<int>>(
        find.descendant(
          of: find.byKey(AppKeys.priority(older, 0, i)),
          matching: find.byType(DropdownButton<int>),
        ),
      );
      expect(prio(0).onChanged, isNull);
      await h.tap(find.byKey(AppKeys.sourceItem(older, 0, 3)));
      expect(prio(0).onChanged, isNotNull);
      expect([for (final DropdownMenuItem<int> i in prio(0).items!) i.value], [0, 2]);
      expect(find.byKey(AppKeys.readOnlyHint), findsNothing);
      expect(find.byKey(AppKeys.gainMatchLevel(older, 0, 0)), findsOneWidget);
      expect(find.byKey(AppKeys.gainMatchLevel(older, 0, 2)), findsOneWidget);
      expect(find.byKey(AppKeys.gainMatchLevel(older, 0, 1)), findsNothing, reason: 'no Dante');
    });

    testApp('older platform: collected source changes can be discarded', (h) async {
      await h.openAmpPage(older);
      await h.tap(find.byKey(AppKeys.sourceItem(older, 0, 2)));
      expect(find.byKey(AppKeys.pendingBar(older, 0)), findsOneWidget);
      expect(
        find.textContaining('1 change not sent yet. Sending can interrupt the sound'),
        findsOneWidget,
      );
      // Choosing the amp's value again drops the entry.
      await h.tap(find.byKey(AppKeys.sourceItem(older, 0, 0)));
      expect(find.byKey(AppKeys.pendingBar(older, 0)), findsNothing);
      await h.tap(find.byKey(AppKeys.sourceItem(older, 0, 2)));
      await h.tap(find.byKey(AppKeys.pendingDiscard));
      expect(find.byKey(AppKeys.pendingBar(older, 0)), findsNothing);
      await h.settle(const Duration(seconds: 2));
      expect(h.device(older).value(DeviceParameter.source(0)), 0, reason: 'nothing sent');
    });

    testApp('newer platform: priority chain and names writable by single command', (h) async {
      await h.openAmpPage(newer);
      final d = h.device(newer);
      expect(d.writeBlock(DeviceParameter.priorityFirst(0)), isNull);
      expect(d.writeBlock(DeviceParameter.priorityThreshold(0)), isNull);
      expect(d.writeBlock(DeviceParameter.sourceName(0)), isNull);
      expect(d.writeBlock(DeviceParameter.source(0)), isNull);
      // Still not taken by its import and no single command known.
      expect(d.writeBlock(DeviceParameter.sceneName), WriteBlock.notTakenByImport);
      expect(find.byKey(AppKeys.readOnlyHint), findsNothing);
      // Applied at once on this platform: no bar of changes not sent.
      await h.tap(find.byKey(AppKeys.sourceItem(newer, 0, 3)));
      await h.settle(const Duration(seconds: 3));
      expect(find.byKey(AppKeys.pendingBar(newer, 0)), findsNothing);
      expect(d.value(DeviceParameter.source(0)), 3);
      final p = h.tester.widget<DropdownButton<int>>(
        find.descendant(
          of: find.byKey(AppKeys.priority(newer, 0, 0)),
          matching: find.byType(DropdownButton<int>),
        ),
      );
      expect(p.onChanged, isNotNull);
    });

    testApp('rotary lock: blocked on the older platform (E2E-3), writable on the newer', (h) async {
      await h.settle(const Duration(seconds: 1));
      expect(h.device(older).writeBlock(DeviceParameter.rotaryLock), WriteBlock.notTakenByImport);
      expect(h.device(newer).writeBlock(DeviceParameter.rotaryLock), isNull);
    });

    testApp('matrix page shows all 16 cells; off ones say so by text', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(older, 0)));
      await h.tap(find.byKey(AppKeys.matrixSelect(older)));
      expect(find.byKey(AppKeys.matrixPanel), findsOneWidget);
      expect(find.byKey(AppKeys.matrixMarked), findsNothing, reason: 'opened from the button');
      expect(find.byKey(AppKeys.chainStrip), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp(r'^Mix L to Sub L, 0\.0 dB, on, confirmed$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Mix R to Sub L, −6\.0 dB, on, confirmed$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^.* to Sub L, −80\.0 dB, off, confirmed$')),
        findsNWidgets(2),
      );
      expect(
        find.descendant(
          of: find.byKey(AppKeys.matrixCell(older, 2, 0)),
          matching: find.text('off'),
        ),
        findsOneWidget,
      );
    });

    testApp('matrix junction menu: matrix page with the channel marked, or on to an output', (
      h,
    ) async {
      await h.openAmpPage(older);
      await h.tap(find.byKey(AppKeys.block('matrix')));
      expect(find.byKey(AppKeys.matrixMenuOpen), findsOneWidget);
      // In 1 feeds Out 1 and Out 2 in the demo.
      await h.tap(find.byKey(AppKeys.matrixMenuChannel('out1')));
      expect(
        OpenDspApp.shellKey.currentState!.workspace?.channel,
        const WorkspaceChannel.output(0),
      );
      await h.tap(find.byKey(AppKeys.block('matrix')));
      expect(find.byKey(AppKeys.matrixMenuChannel('in1')), findsOneWidget);
      await h.tap(find.byKey(AppKeys.matrixMenuOpen));
      expect(find.byKey(AppKeys.matrixPanel), findsOneWidget);
      expect(find.byKey(AppKeys.matrixMarked), findsOneWidget);
      expect(find.text('Mix L → Sub L'), findsOneWidget, reason: 'first open route of Out 1');
      // Total to the output: input 0 + matrix 0 + output −3.
      expect(find.text('Input 0 · Matrix 0 · Output −3'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.matrixOpenInput));
      expect(OpenDspApp.shellKey.currentState!.workspace?.channel, const WorkspaceChannel.input(0));
      expect(find.byKey(AppKeys.matrixPanel), findsNothing);
    });

    testApp('offline amp: workspace stays, controls are disabled', (h) async {
      await h.openAmpPage(older);
      h.demo.setScenario(older, const DemoScenario(DemoScenarioKind.offline));
      await h.settle(const Duration(milliseconds: 4500));
      expect(h.health(older), FleetHealth.offline);
      expect(h.device(older).canWrite(DeviceParameter.volume(0, ChannelIo.input)), isFalse);
      await h.tap(find.byKey(AppKeys.channelVolume(older, 'in1')));
      expect(
        find.descendant(
          of: find.byKey(AppKeys.channelVolume(older, 'in1')),
          matching: find.byType(EditableText),
        ),
        findsNothing,
      );
      await h.tap(find.byKey(AppKeys.matrixSelect(older)));
      await h.tap(find.byKey(AppKeys.matrixCell(older, 0, 0)));
      await h.tap(find.byKey(AppKeys.matrixGain));
      expect(
        find.descendant(of: find.byKey(AppKeys.matrixGain), matching: find.byType(EditableText)),
        findsNothing,
      );
    });

    testApp('opening reads the amp again and writes nothing', (h) async {
      final amp = h.demo.amp(older);
      // Changed on the device (front panel) while the app watches.
      final p = DeviceParameter.volume(1, ChannelIo.input);
      amp.image.setRange(p.offset, p.offset + p.length, p.encode(-9.0));
      await h.openAmpPage(older);
      await h.settle(const Duration(seconds: 1));
      expect(h.device(older).volume(1, ChannelIo.input), -9.0);
      expect(h.device(older).stateOf(p), ParameterSyncState.changedOnDevice);
      expect(amp.applied, isEmpty);
    });
  });
}
