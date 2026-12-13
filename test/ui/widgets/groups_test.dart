import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/app_shell.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

final a1 = DemoFleet.hosts[0]; // Sub L, Sub R, Top L, Top R
final a2 = DemoFleet.hosts[1]; // Front fill, Delay L, Delay R, Spare

/// Builds a group from the overview selection (addendum 4.2 and 6).
Future<String> groupFromSelection(AppHarness h, List<(String, int)> rows, {String? name}) async {
  await h.tap(find.byKey(AppKeys.overviewSelect));
  for (final (host, ch) in rows) {
    await h.tap(find.byKey(AppKeys.rowSelect(host, ch)));
  }
  await h.tap(find.byKey(AppKeys.selectionGroup));
  if (name != null) await h.tester.enterText(find.byKey(AppKeys.groupNameField), name);
  await h.tap(find.byKey(AppKeys.groupNameConfirm));
  await h.settle();
  return h.controller.groups.groups.last.id;
}

void main() {
  GroupChannel out(String host, int ch) => (host: host, io: ChannelIo.output, channel: ch);

  testApp('group from selection: name suggested from the channel names', (h) async {
    await h.tap(find.byKey(AppKeys.overviewSelect));
    await h.tap(find.byKey(AppKeys.rowSelect(a1, 0)));
    await h.tap(find.byKey(AppKeys.rowSelect(a1, 1)));
    expect(find.text('2 channels selected'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.selectionGroup));
    final field = h.tester.widget<TextField>(find.byKey(AppKeys.groupNameField));
    expect(field.controller!.text, 'Subs');
    await h.tap(find.byKey(AppKeys.groupNameConfirm));
    await h.settle();
    final g = h.controller.groups.groups.single;
    expect(g.name, 'Subs');
    expect(g.members, hasLength(2));
    // The groups screen opens on the new group; the sidebar lists it.
    expect(find.byKey(AppKeys.screenGroups), findsOneWidget);
    expect(find.byKey(AppKeys.groupOffset(g.id)), findsOneWidget);
    expect(find.byKey(AppKeys.sidebarGroup(g.id)), findsOneWidget);
    expect(find.byKey(AppKeys.groupInspector), findsOneWidget);
    // Nothing was written to the amps by creating the group.
    for (final host in DemoFleet.hosts) {
      expect(h.demo.amp(host).applied, isEmpty, reason: host);
    }
    // The overview tags the rows.
    await h.tap(find.byKey(AppKeys.navOverview));
    expect(find.byKey(AppKeys.rowGroup(a1, 0)), findsOneWidget);
    expect(find.byKey(AppKeys.rowGroup(a1, 2)), findsNothing);
    expect(find.bySemanticsLabel('Group Subs'), findsNWidgets(2));
  });

  testApp('cmd-click selects rows without the Select button', (h) async {
    await h.tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await h.tap(find.byKey(AppKeys.channelRow(a1, 2)));
    await h.tap(find.byKey(AppKeys.channelRow(a1, 3)));
    await h.tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    expect(find.byKey(AppKeys.selectionBar), findsOneWidget);
    expect(find.text('2 channels selected'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.selectionCancel));
    expect(find.byKey(AppKeys.selectionBar), findsNothing);
  });

  testApp('relative level: −1 dB moves every member; one undo step', (h) async {
    final id = await groupFromSelection(h, [(a1, 0), (a1, 2), (a2, 1)], name: 'Mains');
    await h.tap(find.byKey(AppKeys.groupMinus(id)));
    await h.settle();
    expect(h.device(a1).outputVolume(0), -4); // was -3
    expect(h.device(a1).outputVolume(2), -1); // was 0
    expect(h.device(a2).outputVolume(1), -4);
    expect(h.controller.groups.group(id)!.volumeOffsetDb, -1);
    // The sidebar names the group with its channel count.
    expect(find.bySemanticsLabel('Mains, 3 channels'), findsOneWidget);
    // Exact entry.
    await h.tap(find.byKey(AppKeys.groupOffset(id)));
    await h.tester.enterText(find.byType(TextField).last, '-3');
    await h.tester.testTextInput.receiveAction(TextInputAction.done);
    await h.settle();
    expect(h.device(a1).outputVolume(2), -3);
    // Undo: back to −1 on both amps in one step.
    await h.tap(find.byKey(AppKeys.undo));
    await h.settle();
    expect(h.device(a1).outputVolume(2), -1);
    expect(h.device(a2).outputVolume(1), -4);
    expect(h.controller.groups.group(id)!.volumeOffsetDb, -1);
    for (final key in [
      AppKeys.groupMemberState(id, '${a1}_output0'),
      AppKeys.groupMemberState(id, '${a2}_output1'),
    ]) {
      expect(
        find.descendant(of: find.byKey(key), matching: find.text('confirmed')),
        findsOneWidget,
      );
    }
  });

  testApp('group mute mutes every member and shows the read-back', (h) async {
    final id = await groupFromSelection(h, [(a1, 2), (a1, 3)], name: 'Tops');
    // Top R starts muted, Top L not.
    expect(find.bySemanticsLabel('Tops group mute, some muted'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.groupMute(id)));
    await h.settle();
    expect(h.device(a1).outputMuted(2), isTrue);
    expect(h.device(a1).outputMuted(3), isTrue);
    expect(find.bySemanticsLabel('Tops group mute, on'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.groupMute(id)));
    await h.settle();
    expect(h.device(a1).outputMuted(3), isFalse);
  });

  testApp('a channel in another group moves only after asking', (h) async {
    await groupFromSelection(h, [(a1, 0), (a1, 1)], name: 'Subs');
    await h.tap(find.byKey(AppKeys.navOverview));
    await h.tap(find.byKey(AppKeys.overviewSelect));
    await h.tap(find.byKey(AppKeys.rowSelect(a1, 1)));
    await h.tap(find.byKey(AppKeys.rowSelect(a1, 2)));
    await h.tap(find.byKey(AppKeys.selectionGroup));
    await h.tester.enterText(find.byKey(AppKeys.groupNameField), 'Right');
    await h.tap(find.byKey(AppKeys.groupNameConfirm));
    expect(find.byKey(AppKeys.groupMoveConfirm), findsOneWidget);
    await h.tap(find.byKey(AppKeys.groupMoveCancel));
    expect(h.controller.groups.groups, hasLength(1));
    await h.tap(find.byKey(AppKeys.selectionGroup));
    await h.tester.enterText(find.byKey(AppKeys.groupNameField), 'Right');
    await h.tap(find.byKey(AppKeys.groupNameConfirm));
    await h.tap(find.byKey(AppKeys.groupMoveConfirm));
    await h.settle();
    final gs = h.controller.groups;
    expect(gs.groups, hasLength(2));
    expect(gs.groupOf(out(a1, 1))!.name, 'Right');
    expect(gs.groups.first.members, hasLength(1));
  });

  testApp('group EQ: reserves free bands, conflicts are shown, HP/LP untouched', (h) async {
    final id = await groupFromSelection(h, [(a1, 0), (a1, 2)], name: 'Front');
    final d = h.device(a1);
    FilterBand band(int ch, int s) =>
        d.value(DeviceParameter.filterBand(ch, ChannelIo.output, s)) as FilterBand;
    final hp = [band(0, 0), band(2, 0)];
    final lp = [band(0, 9), band(2, 9)];
    await h.tap(find.byKey(AppKeys.groupEqReserve(id)));
    await h.settle();
    final g = h.controller.groups.group(id)!;
    expect(g.peqSlots, [7, 8]);
    expect(find.byKey(AppKeys.groupBand(id, 7)), findsOneWidget);
    expect(find.byKey(AppKeys.groupEqInfo), findsOneWidget);
    // Switch band 8 on: both members get it.
    await h.tap(find.byKey(AppKeys.groupBandOn(id, 8)));
    await h.settle();
    expect(band(0, 8).enabled, isTrue);
    expect(band(2, 8).enabled, isTrue);
    expect([band(0, 0), band(2, 0)], hp);
    expect([band(0, 9), band(2, 9)], lp);
    // Pick band 3 instead of 7: Top L uses band 3 → conflict.
    await h.tap(find.byKey(AppKeys.groupEqChoose(id)));
    await h.tap(find.byKey(AppKeys.groupSlotOption(7)));
    await h.tap(find.byKey(AppKeys.groupSlotOption(3)));
    await h.tap(find.byKey(AppKeys.groupSlotConfirm));
    await h.settle();
    expect(g.peqSlots, [3, 8]);
    final c = '${a1}_output2_3';
    expect(find.byKey(AppKeys.groupConflict(id, c)), findsOneWidget);
    final top3 = band(2, 3);
    await h.tap(find.byKey(AppKeys.groupBandOn(id, 3)));
    await h.settle();
    expect(band(0, 3).enabled, isTrue);
    expect(band(2, 3), top3, reason: 'conflict band not written');
    // Take over after confirming (the dialog names the old value).
    await h.tap(find.byKey(AppKeys.groupConflictTakeOver(id, c)));
    expect(find.textContaining('High shelf'), findsWidgets);
    await h.tap(find.byKey(AppKeys.groupTakeOverConfirm));
    await h.settle();
    expect(band(2, 3), g.peqBands[3]);
    expect(find.byKey(AppKeys.groupConflict(id, c)), findsNothing);
  });

  testApp('inspector of a grouped channel shows its group and relative level', (h) async {
    final id = await groupFromSelection(h, [(a1, 0), (a1, 1)], name: 'Subs');
    await h.tap(find.byKey(AppKeys.groupMinus(id)));
    await h.settle();
    await h.tap(find.byKey(AppKeys.navOverview));
    await h.tap(find.byKey(AppKeys.channelRow(a1, 0)));
    expect(find.byKey(AppKeys.inspectorGroup), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(AppKeys.inspectorGroup),
        matching: find.text('−1.0 dB relative'),
      ),
      findsOneWidget,
    );
    // The tag opens the group.
    await h.tap(
      find.descendant(of: find.byKey(AppKeys.inspectorGroup), matching: find.text('Subs')),
    );
    final shell = h.tester.state<AppShellState>(find.byType(AppShell));
    expect(shell.groupId, id);
  });

  testApp('groups list offers groups from channel names', (h) async {
    await h.tap(find.byKey(AppKeys.navGroups));
    expect(find.byKey(AppKeys.groupsEmpty), findsOneWidget);
    await h.tap(find.byKey(AppKeys.groupSuggestion('Delays')));
    await h.settle();
    final g = h.controller.groups.groups.single;
    expect(g.name, 'Delays');
    expect(g.members.map((m) => m.channel), [1, 2]);
    // Deleting asks; member values stay.
    await h.tap(find.byKey(AppKeys.groupDelete));
    await h.tap(find.byKey(AppKeys.groupDeleteConfirm));
    expect(h.controller.groups.groups, isEmpty);
    expect(find.byKey(AppKeys.groupsEmpty), findsOneWidget);
  });

  testApp('offline member: shown offline, retry after it is back', (h) async {
    final id = await groupFromSelection(h, [(a1, 0), (a2, 1)], name: 'Mixed');
    h.demo.setScenario(a2, const DemoScenario(DemoScenarioKind.offline));
    await h.settle(const Duration(seconds: 5));
    await h.tap(find.byKey(AppKeys.groupMinus(id)));
    await h.settle();
    final m2 = '${a2}_output1';
    expect(
      find.descendant(
        of: find.byKey(AppKeys.groupMemberState(id, m2)),
        matching: find.textContaining('offline'),
      ),
      findsOneWidget,
    );
    h.demo.setScenario(a2, const DemoScenario(DemoScenarioKind.normal));
    await h.settle(const Duration(seconds: 5));
    expect(find.byKey(AppKeys.groupMemberRetry(id, m2)), findsOneWidget);
    await h.tap(find.byKey(AppKeys.groupRetryAll(id)));
    await h.settle();
    expect(h.device(a2).outputVolume(1), -4);
    expect(find.byKey(AppKeys.groupMemberRetry(id, m2)), findsNothing);
  });
}
