import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../flows/flows.dart' show typeValue;
import '../support/app_harness.dart';

final a1 = DemoFleet.hosts[0]; // Sub L, Sub R, Top L, Top R
final a2 = DemoFleet.hosts[1]; // Front fill, Delay L, Delay R, Spare
final a3 = DemoFleet.hosts[2]; // Monitor 1-4

GroupChannel out(String host, int ch) => (host: host, io: ChannelIo.output, channel: ch);

double? vol(AppHarness h, String host, int ch) => h.device(host).outputVolume(ch);

Future<void> openLive(AppHarness h) async {
  await h.tap(find.byKey(AppKeys.navLivePage));
  expect(find.byKey(AppKeys.screenLivePage), findsOneWidget);
}

void main() {
  testApp('no groups: empty state with suggestions; a suggestion makes a column', (h) async {
    await openLive(h);
    expect(find.byKey(AppKeys.liveEmpty), findsOneWidget);
    expect(find.byKey(AppKeys.liveStatus), findsOneWidget);
    expect(find.text('all 4 amps ok'), findsOneWidget);
    expect(find.textContaining('no scene active'), findsOneWidget);
    // Sub L + Sub R → Subs, Top L + Top R → Tops, Monitor 1-4 → Monitors …
    await h.tap(find.byKey(AppKeys.groupSuggestion('Subs')));
    await h.settle();
    final g = h.controller.groups.groups.single;
    expect(g.members, hasLength(2));
    expect(find.byKey(AppKeys.liveEmpty), findsNothing);
    expect(find.byKey(AppKeys.liveColumn(g.id)), findsOneWidget);
    // The new group is selected: the inspector shows it.
    expect(find.byKey(AppKeys.groupInspector), findsOneWidget);
    // 14 outputs are in no group: the hint says so and offers a group.
    expect(find.byKey(AppKeys.liveUngrouped), findsOneWidget);
    expect(find.text('14 channels are in no group and do not appear here.'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.liveCreateGroup));
    expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
    expect(find.byKey(AppKeys.selectionBar), findsOneWidget);
  });

  testApp('live column: −1/+1, exact entry, mute move every member; one undo step', (h) async {
    final g = h.controller.groups.create('Tops', [out(a1, 2), out(a1, 3), out(a2, 0)])!;
    await openLive(h);
    final before = [vol(h, a1, 2)!, vol(h, a1, 3)!, vol(h, a2, 0)!];

    await h.tap(find.byKey(AppKeys.liveMinus(g.id)));
    await h.settle(const Duration(seconds: 1));
    expect(vol(h, a1, 2), before[0] - 1);
    expect(vol(h, a2, 0), before[2] - 1);
    // Top R is muted in the demo: the state line says so.
    expect(find.text('1 of 3 muted'), findsOneWidget);

    await h.tap(find.byKey(AppKeys.livePlus(g.id)));
    await h.tap(find.byKey(AppKeys.livePlus(g.id)));
    await h.settle(const Duration(seconds: 1));
    expect(vol(h, a1, 3), before[1] + 1);

    await typeValue(h, AppKeys.liveValue(g.id), '-3');
    await h.settle(const Duration(seconds: 1));
    expect(g.volumeOffsetDb, -3);
    expect(vol(h, a1, 2), before[0] - 3);

    // Undo: back to +1, all three channels in one step.
    await h.tap(find.byKey(AppKeys.undo));
    await h.settle(const Duration(seconds: 1));
    expect(g.volumeOffsetDb, 1);
    expect(vol(h, a2, 0), before[2] + 1);

    // Tops is mixed (Top R is muted in the demo): mute mutes all.
    expect(h.controller.groups.mutedNow(g), isNull);
    await h.tap(find.byKey(AppKeys.liveMute(g.id)));
    await h.settle(const Duration(seconds: 1));
    for (final (host, ch) in [(a1, 2), (a1, 3), (a2, 0)]) {
      expect(h.device(host).outputMuted(ch), isTrue, reason: '$host $ch');
    }
  });

  testApp('fader drag moves the members relative, one write at the end', (h) async {
    final g = h.controller.groups.create('Monitors', [out(a3, 0), out(a3, 1)])!;
    await openLive(h);
    final before = [vol(h, a3, 0)!, vol(h, a3, 1)!];
    // Down a little: relative to where the drag starts, no jump.
    await h.tester.drag(find.byKey(AppKeys.liveFader(g.id)), const Offset(0, 40));
    await h.settle(const Duration(seconds: 1));
    final offset = g.volumeOffsetDb;
    expect(offset, lessThan(0));
    expect((offset * 2).roundToDouble(), offset * 2); // 0.5 dB steps
    expect(vol(h, a3, 0), closeTo(before[0] + offset, 0.01));
    expect(vol(h, a3, 1), closeTo(before[1] + offset, 0.01));
    // One undo step for the whole drag.
    await h.tap(find.byKey(AppKeys.undo));
    await h.settle(const Duration(seconds: 1));
    expect(vol(h, a3, 0), before[0]);
    expect(g.volumeOffsetDb, 0);
  });

  testApp('a limiting member is named in the state line', (h) async {
    final g = h.controller.groups.create('Subs', [out(a1, 0), out(a1, 1)])!;
    await openLive(h);
    await h.settle(const Duration(seconds: 2));
    final state = h.tester.widget<Text>(
      find.descendant(of: find.byKey(AppKeys.liveState(g.id)), matching: find.byType(Text)),
    );
    expect(state.data, startsWith('Limiter active · Sub L'));
    expect(find.byKey(AppKeys.liveMeter(g.id)), findsOneWidget);
    // GR bar under the name; the inspector names the channel's reduction.
    expect(find.byKey(AppKeys.liveGr(g.id)), findsOneWidget);
    await h.tap(find.byKey(AppKeys.liveColumnHeader(g.id)));
    expect(
      find.descendant(
        of: find.byKey(AppKeys.groupInspector),
        matching: find.textContaining('Limiter active · −'),
      ),
      findsOneWidget,
    );
  });

  testApp('scene line: active scene, changes since, switch with a 2 s hold', (h) async {
    final groups = h.controller.groups;
    final g = groups.create('Tops', [out(a1, 2), out(a1, 3)])!;
    final scenes = h.controller.scenes;
    final konzert = scenes.store('Konzert');
    await h.settle(const Duration(seconds: 2));
    await konzert;
    final nudge = groups.nudge(g.id, -3);
    await h.settle(const Duration(seconds: 1));
    await nudge;
    final rede = scenes.store('Rede');
    await h.settle(const Duration(seconds: 2));
    await rede;
    await openLive(h);
    // Rede was stored last: it is active, nothing changed since.
    expect(scenes.active?.name, 'Rede');
    expect(find.textContaining('no change since'), findsOneWidget);

    await h.tap(find.byKey(AppKeys.liveSceneSwitch));
    await h.settle();
    expect(find.byKey(AppKeys.liveSwitchDialog), findsOneWidget);
    final k = scenes.scenes.first;
    // Konzert differs by one group level only; Rede is active.
    expect(
      find.descendant(
        of: find.byKey(AppKeys.liveSwitchScene(k.id)),
        matching: find.text('1 group level differs'),
      ),
      findsOneWidget,
    );
    expect(find.text('active'), findsOneWidget);
    expect(find.text('Recalled from the memory slots in the amps.'), findsOneWidget);
    // Konzert is preselected (the first scene that is not active).
    expect(find.text('Hold 2 s: recall “Konzert”'), findsOneWidget);
    // A short tap does nothing.
    await h.tap(find.byKey(AppKeys.liveSwitchHold));
    expect(find.byKey(AppKeys.liveSwitchDialog), findsOneWidget);
    await h.hold(find.byKey(AppKeys.liveSwitchHold), const Duration(milliseconds: 2200));
    await h.settle(const Duration(seconds: 6));
    expect(find.byKey(AppKeys.liveSwitchDialog), findsNothing);
    expect(scenes.active?.id, k.id);
    expect(g.volumeOffsetDb, 0);
    expect(find.textContaining('no change since'), findsOneWidget);

    // A change after the recall is counted in the scene line.
    await h.tap(find.byKey(AppKeys.liveMinus(g.id)));
    await h.settle(const Duration(seconds: 1));
    expect(find.textContaining('1 change since'), findsOneWidget);

    // Cancel and Esc leave everything as it is.
    await h.tap(find.byKey(AppKeys.liveSceneSwitch));
    await h.settle();
    await h.tap(find.byKey(AppKeys.liveSwitchCancel));
    expect(find.byKey(AppKeys.liveSwitchDialog), findsNothing);
    expect(scenes.active?.id, k.id);
  });

  testApp('scene line: an offline amp is named and skipped', (h) async {
    h.controller.groups.create('Tops', [out(a1, 2), out(a1, 3)]);
    final stored = h.controller.scenes.store('Konzert');
    await h.settle(const Duration(seconds: 2));
    await stored;
    h.controller.demoFleet!.amp(DemoFleet.hosts[3]).online = false;
    await h.settle(const Duration(seconds: 8));
    await openLive(h);
    expect(find.textContaining('3 of 4 amps ok'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.liveSceneSwitch));
    await h.settle();
    expect(find.textContaining('is offline and is skipped.'), findsOneWidget);
  });

  testApp('the inspector mutes one channel of the group', (h) async {
    final g = h.controller.groups.create('Subs', [out(a1, 0), out(a1, 1)])!;
    await openLive(h);
    await h.tap(find.byKey(AppKeys.liveColumnHeader(g.id)));
    expect(find.byKey(AppKeys.groupInspector), findsOneWidget);
    expect(find.text('relative · the channels keep their spacing'), findsOneWidget);
    final ampId = g.members.first.ampId;
    await h.tap(find.byKey(AppKeys.liveMemberMute(ampId, 0)));
    await h.settle(const Duration(seconds: 1));
    expect(h.device(a1).outputMuted(0), isTrue);
    expect(h.device(a1).outputMuted(1), isFalse);
    expect(find.text('1 of 2 muted'), findsOneWidget);
  });

  testApp('more groups than fit: paged', (h) async {
    final groups = h.controller.groups;
    for (var i = 0; i < 10; i++) {
      groups.create('G${i + 1}', [out(DemoFleet.hosts[i ~/ 4], i % 4)]);
    }
    await openLive(h);
    String page() => h.tester.widget<Text>(find.byKey(AppKeys.livePageIndicator)).data!;
    expect(page(), startsWith('1 / '));
    final pages = int.parse(page().split(' / ').last);
    expect(pages, greaterThan(1));
    expect(find.byKey(AppKeys.liveColumn(groups.groups.first.id)), findsOneWidget);
    expect(find.byKey(AppKeys.liveColumn(groups.groups.last.id)), findsNothing);
    for (var i = 1; i < pages; i++) {
      await h.tap(find.byKey(AppKeys.liveNextPage));
    }
    expect(page(), '$pages / $pages');
    expect(find.byKey(AppKeys.liveColumn(groups.groups.last.id)), findsOneWidget);
  });

  testApp('iPad: columns keep 44 pt controls and a 48 pt wide fader cap', (h) async {
    final g = h.controller.groups.create('Subs', [out(a1, 0), out(a1, 1)])!;
    await openLive(h);
    expect(h.tester.getSize(find.byKey(AppKeys.liveMute(g.id))).height, greaterThanOrEqualTo(44));
    expect(h.tester.getSize(find.byKey(AppKeys.liveMinus(g.id))).height, greaterThanOrEqualTo(44));
    // Selecting a column keeps the faders in view (no sheet).
    await h.tap(find.byKey(AppKeys.liveColumnHeader(g.id)));
    expect(find.byKey(AppKeys.liveFader(g.id)).hitTestable(), findsOneWidget);
  }, size: TestSizes.ipad);

  testApp('template Top/Sub: empty groups that fill from the channel names', (h) async {
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.modeLive);
    expect(find.byKey(AppKeys.screenStart), findsOneWidget);
    await h.newShowFromStart(name: 'Stadtfest', template: AppKeys.newShowGroupsTopSub);
    expect(h.controller.show?.name, 'Stadtfest');
    expect([for (final g in h.controller.groups.groups) g.name], ['Subs', 'Tops']);
    expect(h.controller.groups.groups.every((g) => g.members.isEmpty), isTrue);
  });

  testApp('a template group takes matching channels from a suggestion', (h) async {
    final groups = h.controller.groups;
    groups.addEmptyGroups(['Subs']);
    await openLive(h);
    final subs = groups.groups.single;
    expect(find.text('No channels yet'), findsOneWidget);
    // Offered right on the live page: `Add` fills the template group.
    expect(find.text('Add'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.groupSuggestion('Subs')));
    await h.settle();
    expect(groups.groups, hasLength(1));
    expect(subs.members, hasLength(2));
  });

  group('group bands in the channel EQ', () {
    Future<ShowGroup> tops(AppHarness h) async {
      final groups = h.controller.groups;
      final g = groups.create('Tops', [out(a1, 2), out(a2, 0)])!;
      // Band 8 is free on both: the group owns it.
      final r = groups.reserve(g.id, [8]);
      await h.settle(const Duration(seconds: 1));
      await r;
      return g;
    }

    Future<void> openEq(AppHarness h) async {
      await h.tap(find.byKey(AppKeys.navOverview));
      await h.tap(find.byKey(AppKeys.openChannel(a1, 2)));
      await h.tap(find.byKey(AppKeys.block('peq')));
      await h.settle(const Duration(seconds: 1));
    }

    FilterBand? band(AppHarness h, String host, int ch, int slot) =>
        h.device(host).value(DeviceParameter.filterBand(ch, ChannelIo.output, slot)) as FilterBand?;

    testApp('banner, group colour and `whole group` writes every member', (h) async {
      final g = await tops(h);
      await openEq(h);
      expect(find.byKey(AppKeys.eqGroupBanner), findsOneWidget);
      expect(find.textContaining('Band 8 of this channel belongs to group Tops'), findsOneWidget);
      expect(find.byKey(AppKeys.eqGroupTag(8)), findsOneWidget);
      expect(find.byKey(AppKeys.eqGroupTag(3)), findsNothing);
      // Output PEQ table: `Belongs to` column with the group (mockup mac_43).
      expect(find.text('Group Tops'), findsOneWidget);

      await h.tester.ensureVisible(find.byKey(AppKeys.eqBandSwitch(8)));
      await h.tap(find.byKey(AppKeys.eqBandSwitch(8)));
      expect(find.byKey(AppKeys.eqGroupAsk), findsOneWidget);
      expect(find.textContaining('takes all group bands of Top L out'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqGroupAskGroup));
      await h.settle(const Duration(seconds: 1));
      expect(band(h, a1, 2, 8)?.enabled, isTrue);
      expect(band(h, a2, 0, 8)?.enabled, isTrue);
      expect(g.peqBands[8]?.enabled, isTrue);
    });

    testApp('`only this channel` leaves the group EQ and writes here only', (h) async {
      final g = await tops(h);
      // The group switches band 8 on (both members).
      final on = h.controller.groups.setBand(
        g.id,
        8,
        const FilterBand(type: 0, enabled: true, gainDb: -3, freqHz: 4000, q: 2),
      );
      await h.settle(const Duration(seconds: 1));
      await on;
      await openEq(h);
      await h.tap(find.byKey(AppKeys.eqBandSwitch(8)));
      await h.tap(find.byKey(AppKeys.eqGroupAskDetach));
      await h.settle(const Duration(seconds: 1));
      expect(band(h, a1, 2, 8)?.enabled, isFalse);
      expect(band(h, a2, 0, 8)?.enabled, isTrue);
      expect(g.peqExcluded, hasLength(1));
      expect(find.textContaining('left out of the EQ of group Tops'), findsOneWidget);
      expect(find.byKey(AppKeys.eqGroupTag(8)), findsNothing);
      // Take back in: the group's value is written again.
      await h.tap(find.byKey(AppKeys.eqGroupDetach));
      await h.settle(const Duration(seconds: 1));
      expect(g.peqExcluded, isEmpty);
      expect(band(h, a1, 2, 8)?.enabled, isTrue);
      expect(band(h, a1, 2, 8)?.gainDb, -3);
    });

    testApp('cancel changes nothing', (h) async {
      await tops(h);
      await openEq(h);
      await h.tap(find.byKey(AppKeys.eqBandSwitch(8)));
      await h.tap(find.text('Cancel'));
      await h.settle(const Duration(seconds: 1));
      expect(band(h, a1, 2, 8)?.enabled, isFalse);
    });
  });
}
