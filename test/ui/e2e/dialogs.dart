// Actions that go through dialogs and menus and write several values at
// once: group members and band conflicts, channel paste, speaker presets,
// EQ as FIR. Every step is checked against the memory of all amps.

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import 'channel_pages.dart';
import 'show_pages.dart';
import 'stage.dart';

const _out = ChannelIo.output;

DeviceParameter _band(int ch, int slot) => DeviceParameter.filterBand(ch, _out, slot);

/// Every value of [p]'s kind on output [from] that differs on [to].
Future<Map<(String, DeviceParameter), Object>> _copied(
  Stage s,
  String fromHost,
  int from,
  String toHost,
  int to,
  Set<ParameterKind> kinds,
) async {
  final now = await s.snapshot();
  return {
    for (final p in now[toHost]!.parameters)
      if (p.io == _out && p.channel == to && kinds.contains(p.kind))
        (toHost, p): now[fromHost]![p.onChannel(from)],
  };
}

/// Group bands: a member that uses the band itself is left alone until the
/// user takes it over; one that is left out is never written.
Future<void> groupConflicts(Stage s, String host) async {
  // Out 3 of the demo amp uses band 3 itself, out 1 does not.
  final id = await makeGroup(s, 'Front', [(host, 0), (host, 2)]);
  await s.writes('bands reserved', () => s.tap(AppKeys.groupEqReserve(id)), const {}, undo: false);
  final g = s.h.controller.groups.group(id)!;
  await s.writesNothing('bands chosen', () async {
    await s.tap(AppKeys.groupEqChoose(id));
    await s.tap(AppKeys.groupSlotOption(7));
    await s.tap(AppKeys.groupSlotOption(3));
    await s.tap(AppKeys.groupSlotConfirm);
  });
  final own = '${host}_output2_3';
  expect(find.byKey(AppKeys.groupConflict(id, own)), findsOneWidget);
  final band = s.h.controller.groups.bandOf(g, 3);
  await s.writes('group band on, one member uses it', () => s.tap(AppKeys.groupBandOn(id, 3)), {
    (host, _band(0, 3)): bandWith(band, on: true),
  });
  await s.writesNothing('take over, cancelled', () async {
    await s.tap(AppKeys.groupConflictTakeOver(id, own));
    await s.tap(AppKeys.groupTakeOverCancel);
  });
  await s.writes('take over', () async {
    await s.tap(AppKeys.groupConflictTakeOver(id, own));
    await s.tap(AppKeys.groupTakeOverConfirm);
  }, {(host, _band(2, 3)): bandWith(band, on: true)});
  final member = '${host}_output2';
  await s.writesNothing('left out of the group EQ', () async {
    await s.tap(AppKeys.groupMemberMenu(id, member));
    await s.tap(AppKeys.groupMemberLeaveOut(id, member));
  });
  await s.writes('group gain without the one left out', () async {
    await s.type(AppKeys.groupBandGain(id, 3), '-2.5');
  }, {(host, _band(0, 3)): bandWith(band, on: true, gain: -2.5)});
  // Members and the group itself: only the show changes.
  await s.writesNothing('member removed', () async {
    await s.tap(AppKeys.groupMemberMenu(id, member));
    await s.tap(AppKeys.groupMemberRemove(id, member));
  });
  expect(g.members, hasLength(1));
}

/// Copy an output, paste it into outputs of two amps.
Future<void> pasteChannel(Stage s, String host, int from, List<(String, int)> to) async {
  await s.openChannel(host, output(from), 'peq');
  await s.tap(AppKeys.channelCopy);
  await s.tap(AppKeys.channelSelect(to.first.$1, 'out${to.first.$2 + 1}'));
  final want = <(String, DeviceParameter), Object>{
    for (final (h, ch) in to)
      ...await _copied(s, host, from, h, ch, {
        ParameterKind.filterBand,
        ParameterKind.noiseGate,
        ParameterKind.noiseGateThreshold,
        ...DeviceParameter.limiterKinds,
      }),
  };
  await s.writes('paste', () async {
    await s.tap(AppKeys.channelPaste);
    for (final (h, ch) in to.skip(1)) {
      await s.tap(AppKeys.channelPasteTarget(h, 'out${ch + 1}'));
    }
    await s.tap(AppKeys.channelPasteConfirm);
  }, want);
}

/// Save an output as speaker preset with everything, apply it elsewhere.
Future<void> speakerPreset(Stage s, String host, int from, int to) async {
  await s.openChannel(host, output(from), 'peq');
  await s.writesNothing('preset saved', () async {
    await s.tap(AppKeys.presetBar);
    await s.tap(AppKeys.presetSave);
    await s.fill(AppKeys.presetSaveName, 'Top 12');
    for (final part in [
      AppKeys.presetSaveWithPeq,
      AppKeys.presetSaveWithLevel,
      AppKeys.presetSaveWithDelay,
      AppKeys.presetSaveWithPolarity,
    ]) {
      await s.tap(part);
    }
    await s.tap(AppKeys.presetSaveConfirm);
  });
  final p = s.h.controller.speakerPresets.library.single;
  await s.openChannel(host, output(to), 'peq');
  final want = await _copied(s, host, from, host, to, {
    ParameterKind.filterBand,
    ParameterKind.volume,
    ParameterKind.delay,
    ParameterKind.polarity,
    ...DeviceParameter.limiterKinds,
  });
  await s.writes('preset applied', () async {
    await s.tap(AppKeys.presetBar);
    await s.tap(AppKeys.presetLoad);
    await s.tap(AppKeys.presetItem(p.id));
    await s.tap(AppKeys.presetApply);
  }, want);
}

/// EQ as FIR: the FIR is loaded and the bands it replaces are off; undo
/// brings both back.
Future<void> eqBecomesFir(Stage s, String host, int ch) async {
  final amp = s.h.demo.amp(host);
  await s.openChannel(host, output(ch), 'peq');
  final firs = List.of(amp.firs);
  final peq = [
    for (final slot in peqSlots)
      if ((await s.stored(host, _band(ch, slot)) as FilterBand).enabled) slot,
  ];
  expect(peq, isNotEmpty);
  await s.writes(
    'EQ as FIR',
    () async {
      await s.tap(AppKeys.eqMore);
      await s.tap(AppKeys.eqAsFir);
      await s.h.settle();
      if (s.key(AppKeys.eqAsFirHold).evaluate().isNotEmpty) {
        await s.hold(AppKeys.eqAsFirHold);
      } else {
        await s.tap(AppKeys.eqAsFirConfirm);
      }
      await s.h.settle(const Duration(seconds: 6));
    },
    {
      for (final slot in peq)
        (host, _band(ch, slot)): bandWith(
          await s.stored(host, _band(ch, slot)) as FilterBand,
          on: false,
        ),
      (host, DeviceParameter.firBypass(ch)): false,
    },
  );
  for (var i = 0; i < 4; i++) {
    expect(amp.firs[i].sameAs(firs[i]), i != ch, reason: 'only the FIR of this output');
  }
}

/// Matrix: "open output" leads to the page of that output.
Future<void> matrixToOutput(Stage s, String host) async {
  await s.openChannel(host, output(0), 'noisegate');
  await s.tap(AppKeys.matrixSelect(host));
  await s.tap(AppKeys.matrixCell(host, 1, 3));
  await s.writesNothing('open output', () => s.tap(AppKeys.matrixOpenOutput));
  expect(OpenDspApp.shellKey.currentState!.workspace!.channel, output(3));
}
