import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show DropdownButton, DropdownMenuItem;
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
      await h.tap(find.byKey(AppKeys.openWorkspace(older)));
      expect(find.byKey(AppKeys.screenWorkspace), findsOneWidget);
      expect(OpenDspApp.shellKey.currentState!.workspace?.channel, const WorkspaceChannel.input(0));
      expect(find.byKey(AppKeys.block('source')), findsOneWidget);
      expect(find.byKey(AppKeys.blockDetail('source')), findsOneWidget);
      expect(find.byKey(AppKeys.block('limiter')), findsNothing, reason: 'outputs only');
      expect(find.byKey(AppKeys.importHint), findsOneWidget);
      expect(find.byKey(AppKeys.polarity(older, 0)), findsNothing, reason: 'outputs only');
      for (final ref in WorkspaceChannel.all) {
        expect(find.byKey(AppKeys.channelSelect(older, ref.id)), findsOneWidget);
      }
      await h.tap(find.byKey(AppKeys.workspaceBack));
      expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
    });

    testApp('a channel name in the overview opens that output on the matrix', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(older, 2)));
      expect(
        OpenDspApp.shellKey.currentState!.workspace?.channel,
        const WorkspaceChannel.output(2),
      );
      expect(find.byKey(AppKeys.matrixPanel), findsOneWidget);
      expect(find.byKey(AppKeys.polarity(older, 2)), findsOneWidget);
      expect(find.byKey(AppKeys.block('source')), findsNothing, reason: 'inputs only');
      expect(find.byKey(AppKeys.blockDetail('matrix')), findsOneWidget);
      // Navigating to the overview closes the workspace.
      await h.tap(find.byKey(AppKeys.navOverview));
      expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
    });

    testApp('quick strip semantics: name + value + unit + state, delay in metres', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(older, 0)));
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Level, −3\.0 dB, confirmed$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Mute, off, confirmed$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Delay, 0\.00 ms, confirmed$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Polarity, Normal, confirmed$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Out 1 Name, Sub L, confirmed$')), findsOneWidget);
      expect(find.text('0.00 m'), findsOneWidget);
      expect(find.byTooltip('≈ 0.00 m at 343 m/s'), findsOneWidget);
    });

    testApp('German workspace uses German numbers and words', (h) async {
      await h.tap(find.byKey(AppKeys.openWorkspace(older)));
      expect(find.bySemanticsLabel(RegExp(r'^Ein 1 Pegel, 0,0 dB, bestätigt$')), findsOneWidget);
      expect(find.byKey(AppKeys.priorityFlow(older, 0)), findsOneWidget);
      final flow = h.tester.widget<Text>(find.byKey(AppKeys.priorityFlow(older, 0))).data!;
      expect(flow, 'Analog → AES → Analog · umschalten unter −40 dB');
    }, settings: const AppSettings(language: AppLanguage.german));

    testApp('older platform offers analog and AES, priorities writable', (h) async {
      await h.tap(find.byKey(AppKeys.openWorkspace(older)));
      final picker = h.tester.widget<DropdownButton<int>>(find.byKey(AppKeys.source(older, 0)));
      expect([for (final DropdownMenuItem<int> i in picker.items!) i.value], [0, 2]);
      expect(picker.onChanged, isNotNull);
      expect(find.byKey(AppKeys.readOnlyHint), findsNothing);
      expect(find.byKey(AppKeys.gainMatchLevel(older, 0, 0)), findsOneWidget);
      expect(find.byKey(AppKeys.gainMatchLevel(older, 0, 2)), findsOneWidget);
      expect(find.byKey(AppKeys.gainMatchLevel(older, 0, 1)), findsNothing, reason: 'no Dante');
    });

    testApp('newer platform: priority chain and names writable by single command', (h) async {
      await h.tap(find.byKey(AppKeys.openWorkspace(newer)));
      final d = h.device(newer);
      expect(d.writeBlock(DeviceParameter.priorityFirst(0)), isNull);
      expect(d.writeBlock(DeviceParameter.priorityThreshold(0)), isNull);
      expect(d.writeBlock(DeviceParameter.sourceName(0)), isNull);
      expect(d.writeBlock(DeviceParameter.source(0)), isNull);
      // Still not taken by its import and no single command known.
      expect(d.writeBlock(DeviceParameter.sceneName), WriteBlock.notTakenByImport);
      expect(find.byKey(AppKeys.readOnlyHint), findsNothing);
      final p = h.tester.widget<DropdownButton<int>>(find.byKey(AppKeys.priority(newer, 0, 0)));
      expect(p.onChanged, isNotNull);
    });

    testApp('rotary lock: blocked on the older platform (E2E-3), writable on the newer', (h) async {
      await h.settle(const Duration(seconds: 1));
      expect(h.device(older).writeBlock(DeviceParameter.rotaryLock), WriteBlock.notTakenByImport);
      expect(h.device(newer).writeBlock(DeviceParameter.rotaryLock), isNull);
    });

    testApp('matrix shows all 16 cells; muted ones say so by text', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(older, 0)));
      expect(
        find.bySemanticsLabel(RegExp(r'^In 1 to Out 1, 0\.0 dB, open, confirmed$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^In 2 to Out 1, −6\.0 dB, open, confirmed$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^In 3 to Out 1, −80\.0 dB, muted, confirmed$')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byKey(AppKeys.matrixCell(older, 2, 0)), matching: find.text('M')),
        findsOneWidget,
      );
    });

    testApp('offline amp: workspace stays, controls are disabled', (h) async {
      await h.tap(find.byKey(AppKeys.openWorkspace(older)));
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
      await h.tap(find.byKey(AppKeys.channelSelect(older, 'out1')));
      await h.tap(find.byKey(AppKeys.matrixCell(older, 0, 0)));
      expect(find.byKey(AppKeys.matrixGain), findsNothing);
    });

    testApp('opening reads the amp again and writes nothing', (h) async {
      final amp = h.demo.amp(older);
      // Changed on the device (front panel) while the app watches.
      final p = DeviceParameter.volume(1, ChannelIo.input);
      amp.image.setRange(p.offset, p.offset + p.length, p.encode(-9.0));
      await h.tap(find.byKey(AppKeys.openWorkspace(older)));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(older).volume(1, ChannelIo.input), -9.0);
      expect(h.device(older).stateOf(p), ParameterSyncState.changedOnDevice);
      expect(amp.applied, isEmpty);
    });
  });
}
