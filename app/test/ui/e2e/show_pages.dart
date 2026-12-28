// The pages that work on several amps at once: overview, groups, live page
// and scenes, operated control by control. See stage.dart for how every
// step is checked.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import 'stage.dart';

const _out = ChannelIo.output;

typedef Out = (String host, int ch);

DeviceParameter _volume(int ch) => DeviceParameter.volume(ch, _out);
DeviceParameter _mute(int ch) => DeviceParameter.mute(ch, _out);

/// Overview: level (typed, dragged) and mute of an output in its row.
Future<void> overviewPage(Stage s, List<Out> rows) async {
  await s.tap(AppKeys.navOverview);
  for (final (host, ch) in rows) {
    await s.writes('row level', () => s.type(AppKeys.volume(host, ch), '-9.5'), {
      (host, _volume(ch)): -9.5,
    });
    await s.writes('row level dragged', () => s.dragField(AppKeys.volume(host, ch), -5), {
      (host, _volume(ch)): -12.0,
    });
    final muted = await s.stored(host, _mute(ch)) as bool;
    for (final on in [!muted, muted]) {
      await s.writes('row mute $on', () => s.tap(AppKeys.mute(host, ch)), {(host, _mute(ch)): on});
    }
  }
}

/// Builds a group of [members] on the overview and opens its page.
Future<String> makeGroup(Stage s, String name, List<Out> members) async {
  await s.tap(AppKeys.navOverview);
  await s.tap(AppKeys.overviewSelect);
  for (final (host, ch) in members) {
    await s.tap(AppKeys.rowSelect(host, ch));
  }
  await s.tap(AppKeys.selectionGroup);
  await s.fill(AppKeys.groupNameField, name);
  await s.tap(AppKeys.groupNameConfirm);
  await s.h.settle();
  return s.h.controller.groups.groups.last.id;
}

/// What every member's level becomes when the group moves by [delta].
Future<Map<(String, DeviceParameter), Object>> _moved(
  Stage s,
  List<Out> members,
  double delta,
) async => {
  for (final (host, ch) in members)
    (host, _volume(ch)): (await s.stored(host, _volume(ch)) as double) + delta,
};

/// Group page: level by buttons, entry and fader, mute, the mute of one
/// member, and the group EQ with every field and type.
Future<void> groupPage(Stage s, List<Out> members) async {
  final id = await makeGroup(s, 'Front', members);
  await s.writes('−1 dB', () => s.tap(AppKeys.groupMinus(id)), await _moved(s, members, -1));
  await s.writes('+1 dB', () => s.tap(AppKeys.groupPlus(id)), await _moved(s, members, 1));
  await s.writes('group level typed', () async {
    await s.tap(AppKeys.groupOffset(id));
    await s.tester.enterText(find.byType(EditableText).last, '-4.5');
    await s.tester.testTextInput.receiveAction(TextInputAction.done);
  }, await _moved(s, members, -4.5));
  await s.writes(
    'group fader',
    () => s.dragSlider(AppKeys.groupFader(id), -12),
    await _moved(s, members, -7.5),
  );
  // All loud, then all muted (a mixed group mutes first).
  for (final (host, ch) in members) {
    if (await s.stored(host, _mute(ch)) == true) {
      final (h0, c0) = (host, ch);
      await s.writes('member mute', () => s.tap(AppKeys.mute(h0, c0)), {(h0, _mute(c0)): false});
    }
  }
  for (final on in [true, false]) {
    await s.writes('group mute $on', () => s.tap(AppKeys.groupMute(id)), {
      for (final (host, ch) in members) (host, _mute(ch)): on,
    });
  }

  await s.tap(AppKeys.groupEqReserve(id));
  await s.h.settle(const Duration(seconds: 1));
  final g = s.h.controller.groups.group(id)!;
  final slot = g.peqSlots.last;
  // A member that uses the band itself is only written after "take over".
  for (final (host, ch) in members) {
    final own = '${host}_output${ch}_$slot';
    if (find.byKey(AppKeys.groupConflict(id, own)).evaluate().isEmpty) continue;
    await s.writesNothing('band taken over', () async {
      await s.tap(AppKeys.groupConflictTakeOver(id, own));
      await s.tap(AppKeys.groupTakeOverConfirm);
    });
  }
  DeviceParameter band(int ch) => DeviceParameter.filterBand(ch, _out, slot);
  Future<Map<(String, DeviceParameter), Object>> eq(FilterBand Function(FilterBand b) f) async {
    final now = s.h.controller.groups.bandOf(g, slot);
    return {for (final (host, ch) in members) (host, band(ch)): f(now)};
  }

  await s.writes(
    'group band on',
    () => s.tap(AppKeys.groupBandOn(id, slot)),
    await eq((b) => bandWith(b, on: true)),
  );
  await s.writes(
    'group band frequency',
    () => s.type(AppKeys.groupBandFreq(id, slot), '1250'),
    await eq((b) => bandWith(b, freq: 1250)),
  );
  await s.writes(
    'group band gain',
    () => s.type(AppKeys.groupBandGain(id, slot), '3,5'),
    await eq((b) => bandWith(b, gain: 3.5)),
  );
  await s.writes(
    'group band Q',
    () => s.type(AppKeys.groupBandQ(id, slot), '0.9'),
    await eq((b) => bandWith(b, q: 0.9)),
  );
  for (final type in [PeqType.lowShelf, PeqType.highShelf, PeqType.peaking]) {
    await s.writes(
      'group band ${type.name}',
      () =>
          s.choose(AppKeys.groupBandType(id, slot), AppKeys.groupBandTypeItem(id, slot, type.code)),
      await eq((b) => bandWith(b, type: type.code)),
    );
  }
  await s.writes(
    'group band off',
    () => s.tap(AppKeys.groupBandOn(id, slot)),
    await eq((b) => bandWith(b, on: false)),
  );
}

/// Live page: buttons, entry, fader, mute, and the mute of one member in
/// the inspector.
Future<void> livePage(Stage s, List<Out> members) async {
  final id = await makeGroup(s, 'Tops', members);
  await s.tap(AppKeys.navLivePage);
  await s.writes('−1 dB', () => s.tap(AppKeys.liveMinus(id)), await _moved(s, members, -1));
  await s.writes('+1 dB', () => s.tap(AppKeys.livePlus(id)), await _moved(s, members, 1));
  await s.writes(
    'level typed',
    () => s.type(AppKeys.liveValue(id), '-6'),
    await _moved(s, members, -6),
  );

  // The strip fader moves relative to where the drag starts.
  final before = await s.snapshot();
  final g = s.h.controller.groups.group(id)!;
  final after = await s.snapshotAfter(
    () => s.tester.drag(find.byKey(AppKeys.liveFader(id)), const Offset(0, 60)),
  );
  expect(g.volumeOffsetDb, lessThan(-6));
  for (final (host, ch) in members) {
    expect(
      after[host]![_volume(ch)],
      closeTo((before[host]![_volume(ch)] as double) + g.volumeOffsetDb + 6, 0.01),
    );
  }
  for (final host in s.hosts) {
    expect(after[host]!.changedSince(before[host]!), {
      for (final (h, ch) in members)
        if (h == host) _volume(ch),
    }, reason: 'the fader moves the levels of the members only');
  }

  // Only the Mac has the inspector with the members beside the strips.
  await s.tap(AppKeys.liveColumnHeader(id));
  await s.h.settle();
  final inspector = find.byKey(AppKeys.groupInspector).evaluate().isNotEmpty;
  var allMuted = true;
  for (final (host, ch) in members) {
    final muted = await s.stored(host, _mute(ch)) as bool;
    if (inspector && muted) {
      final m = g.members.firstWhere(
        (m) => m.channel == ch && s.h.controller.groups.deviceOf(m)?.host == host,
      );
      await s.writes('member loud', () => s.tap(AppKeys.liveMemberMute(m.ampId, ch)), {
        (host, _mute(ch)): false,
      });
    }
    allMuted = allMuted && muted && !inspector;
  }
  // A group with loud members mutes first.
  for (final on in [!allMuted, allMuted]) {
    await s.writes('live mute $on', () => s.tap(AppKeys.liveMute(id)), {
      for (final (host, ch) in members) (host, _mute(ch)): on,
    });
  }
}

/// Mute all: hold, every output of every amp muted; the way back restores
/// each output.
Future<void> muteAll(Stage s) async {
  final before = await s.snapshot();
  await s.writes(
    'mute all',
    () => s.h.hold(find.byKey(AppKeys.muteAll), const Duration(milliseconds: 1300)),
    {
      for (final host in s.hosts)
        for (var ch = 0; ch < 4; ch++) (host, _mute(ch)): true,
    },
    undo: false,
    wait: const Duration(seconds: 2),
  );
  await s.writes(
    'restore',
    () => s.hold(AppKeys.unmuteAll),
    {
      for (final host in s.hosts)
        for (var ch = 0; ch < 4; ch++) (host, _mute(ch)): before[host]![_mute(ch)],
    },
    undo: false,
    wait: const Duration(seconds: 2),
  );
}

/// Scenes page: store two scenes, recall both, rename, update, delete. The
/// recall must bring back every parameter, not only the changed one.
Future<void> scenesPage(Stage s, Out changed) async {
  final (host, ch) = changed;
  Future<String> store(String name) async {
    await s.tap(AppKeys.navScenes);
    await s.tap(AppKeys.scenesStore);
    await s.h.settle();
    await s.fill(AppKeys.sceneNameField, name);
    await s.tap(AppKeys.sceneStoreConfirm);
    await s.h.settle(const Duration(seconds: 4));
    final scene = s.h.controller.scenes.scenes.last;
    expect(scene.name, name);
    await s.tap(AppKeys.sceneOutcomeDismiss);
    expect(find.byKey(AppKeys.sceneOutcome), findsNothing);
    return scene.id;
  }

  Future<void> recall(String id) async {
    await s.tap(AppKeys.sceneRecall(id));
    await s.h.settle();
    await s.hold(AppKeys.sceneRecallHold);
    await s.h.settle(const Duration(seconds: 6));
  }

  final loud = await store('Loud');
  final loudMemory = await s.snapshot();
  await s.tap(AppKeys.navOverview);
  await s.type(AppKeys.volume(host, ch), '-31');
  await s.h.settle(const Duration(seconds: 1));
  final quiet = await store('Quiet');
  final v = loudMemory[host]![_volume(ch)];
  await s.writesNothing('recall, cancelled', () async {
    await s.tap(AppKeys.sceneRecall(loud));
    await s.h.settle();
    await s.tap(AppKeys.sceneRecallCancel);
  });
  // The scene name in the amps follows; everything else is as stored.
  await s.writes('recall Loud', () => recall(loud), {
    (host, _volume(ch)): v,
    for (final h in s.hosts) (h, DeviceParameter.sceneName): 'Loud',
  }, undo: false);
  await s.tap(AppKeys.sceneRewritePeaks);
  await s.h.settle(const Duration(seconds: 3));
  await s.writes('recall Quiet', () => recall(quiet), {
    (host, _volume(ch)): -31.0,
    for (final h in s.hosts) (h, DeviceParameter.sceneName): 'Quiet',
  }, undo: false);
  await s.tap(AppKeys.sceneMenu(quiet));
  await s.tap(AppKeys.sceneRename(quiet));
  await s.h.settle();
  await s.fill(AppKeys.sceneNameField, 'Whisper');
  await s.tap(AppKeys.sceneStoreConfirm);
  await s.h.settle(const Duration(seconds: 3));
  expect(s.h.controller.scenes.scenes.last.name, 'Whisper');
  await s.tap(AppKeys.sceneMenu(loud));
  await s.tap(AppKeys.sceneDelete(loud));
  await s.tap(AppKeys.sceneDeleteConfirm);
  await s.h.settle(const Duration(seconds: 3));
  expect(s.h.controller.scenes.scenes.map((e) => e.id), [quiet]);
}
