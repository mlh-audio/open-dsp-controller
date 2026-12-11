import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/group_controller.dart';
import 'package:open_dsp_controller/app/show_session.dart';
import 'package:open_dsp_controller/app/undo_history.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';

/// Group logic of U6 against the demo fleet (simulated amps, fake clock).
void main() {
  final a1 = DemoFleet.hosts[0]; // Sub L, Sub R, Top L, Top R
  final a2 = DemoFleet.hosts[1]; // Front fill, Delay L, Delay R, Spare
  GroupChannel out(String host, int ch) => (host: host, io: ChannelIo.output, channel: ch);

  void run(void Function(FakeAsync async, DemoFleet fleet, GroupController groups) body) {
    fakeAsync((async) {
      final fleet = DemoFleet.create(now: () => async.elapsed, animate: false);
      final session = ShowSession(
        id: 't',
        show: ShowFile(name: 'Test'),
      );
      final groups = GroupController(session: () => session, fleet: () => fleet);
      fleet.start();
      async.elapse(const Duration(seconds: 1));
      body(async, fleet, groups);
      fleet.shutdown();
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 1));
    });
  }

  T wait<T>(FakeAsync async, Future<T> f) {
    T? result;
    var done = false;
    f.then((v) {
      result = v;
      done = true;
    });
    async.elapse(const Duration(seconds: 2));
    expect(done, isTrue, reason: 'future did not complete');
    return result as T;
  }

  double vol(DemoFleet f, String host, int ch) => f.device(host)!.volume(ch, ChannelIo.output)!;

  test('relative volume moves every member by the same step; one undo step', () {
    run((async, fleet, groups) {
      // Out 1 and 2 of amp 1 are at -3 dB, Delay L of amp 2 at -3 dB, Top L at 0 dB.
      final g = groups.create('Mixed', [out(a1, 0), out(a1, 2), out(a2, 1)])!;
      expect(g.members, hasLength(3));
      expect(groups.ampCount(g), 2);
      wait(async, groups.setVolume(g.id, -2));
      expect(vol(fleet, a1, 0), -5);
      expect(vol(fleet, a1, 2), -2);
      expect(vol(fleet, a2, 1), -5);
      expect(g.volumeOffsetDb, -2);
      for (final m in g.members) {
        expect(groups.statusOf(g, m).state, MemberState.confirmed);
      }
      // One step over both amps.
      expect(fleet.history.undoCount, 1);
      expect(fleet.history.nextUndo!.isCompound, isTrue);
      expect(fleet.history.nextUndo!.deviceName, 'Mixed');
      expect(wait(async, fleet.undo()), UndoOutcome.done);
      expect(vol(fleet, a1, 0), -3);
      expect(vol(fleet, a2, 1), -3);
      expect(g.volumeOffsetDb, 0);
      expect(wait(async, fleet.redo()), UndoOutcome.done);
      expect(vol(fleet, a1, 2), -2);
      expect(g.volumeOffsetDb, -2);
    });
  });

  test('a fader drag is one undo step from where it started', () {
    run((async, fleet, groups) {
      final g = groups.create('Subs', [out(a1, 0), out(a1, 1)])!;
      groups.beginVolume(g.id);
      wait(async, groups.setVolume(g.id, -1, done: false));
      wait(async, groups.setVolume(g.id, -4, done: false));
      expect(vol(fleet, a1, 0), -7);
      expect(fleet.history.undoCount, 0);
      wait(async, groups.setVolume(g.id, -6));
      expect(vol(fleet, a1, 0), -9);
      expect(fleet.history.undoCount, 1);
      wait(async, fleet.undo());
      expect(vol(fleet, a1, 0), -3);
      expect(vol(fleet, a1, 1), -3);
    });
  });

  test('a member at the end of its range is clamped and flagged', () {
    run((async, fleet, groups) {
      final g = groups.create('Subs', [out(a1, 0), out(a1, 2)])!;
      wait(async, groups.setVolume(g.id, 10));
      expect(vol(fleet, a1, 0), 7);
      expect(vol(fleet, a1, 2), 10);
      wait(async, fleet.setOutputVolume(a1, 2, 11));
      // +2: Top L would be 13 dB, above the top of its range.
      wait(async, groups.nudge(g.id, 2));
      expect(vol(fleet, a1, 0), 9);
      expect(vol(fleet, a1, 2), 12);
      final top = g.members.firstWhere((m) => m.channel == 2);
      expect(groups.statusOf(g, top).clamped, isTrue);
    });
  });

  test('group mute writes every member; read-back mute of the group', () {
    run((async, fleet, groups) {
      final g = groups.create('Tops', [out(a1, 2), out(a1, 3)])!;
      // Top R starts muted (demo), Top L not: mixed.
      expect(groups.mutedNow(g), isNull);
      wait(async, groups.setMute(g.id, muted: true));
      expect(groups.mutedNow(g), isTrue);
      wait(async, groups.setMute(g.id, muted: false));
      expect(groups.mutedNow(g), isFalse);
      expect(fleet.device(a1)!.outputMuted(3), isFalse);
    });
  });

  test('at most one group per channel: a channel moves to the new group', () {
    run((async, fleet, groups) {
      final subs = groups.create('Subs', [out(a1, 0), out(a1, 1)])!;
      expect(groups.inOtherGroups([out(a1, 1), out(a1, 2)]).single.$2.id, subs.id);
      final g = groups.create('Left', [out(a1, 1), out(a1, 2)])!;
      expect(subs.members, hasLength(1));
      expect(groups.groupOf(out(a1, 1))!.id, g.id);
      groups.addMembers(subs.id, [out(a1, 2)]);
      expect(groups.groupOf(out(a1, 2))!.id, subs.id);
      expect(g.members, hasLength(1));
    });
  });

  test('group PEQ: free slots proposed, HP/LP and other bands never written', () {
    run((async, fleet, groups) {
      final d = fleet.device(a1)!;
      List<FilterBand?> bands(int ch) => [
        for (var s = 0; s < filterSlotCount; s++)
          d.value(DeviceParameter.filterBand(ch, ChannelIo.output, s)) as FilterBand?,
      ];
      final before0 = bands(0);
      final before1 = bands(1);
      final g = groups.create('Subs', [out(a1, 0), out(a1, 1)])!;
      expect(groups.proposeSlots(g.id), [7, 8]);
      final conflicts = wait(async, groups.reserve(g.id));
      expect(conflicts, isEmpty);
      expect(g.peqSlots, [7, 8]);
      const shelf = FilterBand(type: 1, enabled: true, gainDb: 3, freqHz: 80, q: 0.7);
      wait(async, groups.setBand(g.id, 8, shelf));
      for (final (ch, before) in [(0, before0), (1, before1)]) {
        final after = bands(ch);
        expect(after[8], shelf, reason: 'out $ch slot 8');
        for (var s = 0; s < filterSlotCount; s++) {
          if (s != 8) expect(after[s], before[s], reason: 'out $ch slot $s untouched');
        }
      }
      for (final m in g.members) {
        expect(groups.statusOf(g, m).state, MemberState.confirmed);
      }
      expect(fleet.history.nextUndo!.what, 'PEQ');
    });
  });

  test('group PEQ: a band in use is a conflict and is not written until taken over', () {
    run((async, fleet, groups) {
      final d = fleet.device(a1)!;
      FilterBand band(int ch, int s) =>
          d.value(DeviceParameter.filterBand(ch, ChannelIo.output, s)) as FilterBand;
      // Top L uses slots 1-3; Sub L uses slot 1.
      final g = groups.create('Front', [out(a1, 0), out(a1, 2)])!;
      final conflicts = wait(async, groups.reserve(g.id, [2, 3]));
      final topL = g.members.firstWhere((m) => m.channel == 2);
      expect(conflicts.map((c) => (c.member, c.slot)).toSet(), {(topL, 2), (topL, 3)});
      final oldTop2 = band(2, 2);
      const cut = FilterBand(type: 0, enabled: true, gainDb: -4, freqHz: 400, q: 2);
      wait(async, groups.setBand(g.id, 2, cut));
      expect(band(0, 2), cut);
      expect(band(2, 2), oldTop2, reason: 'conflict band untouched');
      wait(async, groups.takeOver(g.id, topL, 2));
      expect(band(2, 2), cut);
      // Leaving a member out: later changes do not reach it.
      wait(async, groups.setExcluded(g.id, topL, excluded: true));
      const cut2 = FilterBand(type: 0, enabled: true, gainDb: -6, freqHz: 400, q: 2);
      wait(async, groups.setBand(g.id, 2, cut2));
      expect(band(0, 2), cut2);
      expect(band(2, 2), cut);
    });
  });

  test('offline member: nothing sent, shown offline, retry sends later', () {
    run((async, fleet, groups) {
      final g = groups.create('Delays', [out(a2, 1), out(a2, 2)])!;
      fleet.setScenario(a2, const DemoScenario(DemoScenarioKind.offline));
      async.elapse(const Duration(seconds: 6));
      wait(async, groups.setVolume(g.id, -3));
      for (final m in g.members) {
        expect(groups.statusOf(g, m).state, MemberState.offline);
      }
      fleet.setScenario(a2, const DemoScenario(DemoScenarioKind.normal));
      async.elapse(const Duration(seconds: 6));
      final m = g.members.first;
      expect(groups.statusOf(g, m).state, MemberState.failed);
      expect(groups.failedCount(g), 2);
      wait(async, groups.retryFailed(g.id));
      expect(groups.failedCount(g), 0);
      expect(vol(fleet, a2, 1), -6);
    });
  });

  test('names: stems, plural and suggestions from channel names', () {
    expect(GroupController.stemOf('Sub L1'), 'Sub');
    expect(GroupController.stemOf('Monitor 3'), 'Monitor');
    expect(GroupController.stemOf('Front fill R'), 'Front fill');
    expect(GroupController.stemOf('Zone B'), 'Zone');
    expect(GroupController.stemOf('Spare'), 'Spare');
    expect(GroupController.suggestName(['Sub L1', 'Sub L2', 'Sub R']), 'Subs');
    expect(GroupController.suggestName(['Delay L', 'Delay R']), 'Delays');
    expect(GroupController.suggestName(['Bass', 'Bass']), 'Bass');
    expect(GroupController.suggestName(['Sub L', 'Top L']), isNull);
    run((async, fleet, groups) {
      final s = {for (final x in groups.suggestions()) x.name: x.members.length};
      expect(s, {'Subs': 2, 'Tops': 2, 'Delays': 2, 'Monitors': 4, 'Zones': 4});
      groups.create('Subs', [out(a1, 0), out(a1, 1)]);
      expect(groups.suggestions().map((x) => x.name), isNot(contains('Subs')));
      expect(groups.ungroupedOutputs(), hasLength(14));
    });
  });

  test('template groups: plural names match stems; a suggestion fills the empty group', () {
    expect(GroupController.sameStem('Subs', 'sub'), isTrue);
    expect(GroupController.sameStem('Monitore', 'Monitor'), isTrue);
    expect(GroupController.sameStem('Wedges', 'wedge'), isTrue);
    expect(GroupController.sameStem('Tops', 'sub'), isFalse);
    expect(GroupController.sameStem('Subs', ''), isFalse);
    run((async, fleet, groups) {
      groups.addEmptyGroups(['Subs', 'Tops', ' ']);
      expect([for (final g in groups.groups) g.name], ['Subs', 'Tops']);
      final subs = groups.groups.first;
      final s = groups.suggestions().firstWhere((x) => x.name == 'Subs');
      expect(s.groupId, subs.id);
      expect(groups.accept(s)?.id, subs.id);
      expect(subs.members, hasLength(2));
      expect(groups.groups, hasLength(2));
      // A stem with no empty group of its name is a new group (two or more).
      final m = groups.suggestions().firstWhere((x) => x.name == 'Monitors');
      expect(m.groupId, isNull);
      expect(groups.accept(m)?.members, hasLength(4));
    });
  });
}
