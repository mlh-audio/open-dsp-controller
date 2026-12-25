// Regressions found in the bug hunt of Dec 2026: undo must bring back
// exactly what the step changed (group EQ values, groups made since),
// a scene's "previous state" includes the groups, mute all keeps the
// remembered mutes of amps it could not reach.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';

import '../ui/support/app_harness.dart';

final _a1 = DemoFleet.hosts[0];
final _a4 = DemoFleet.hosts[3];

GroupChannel _out(String host, int ch) => (host: host, io: ChannelIo.output, channel: ch);

Future<T> _wait<T>(AppHarness h, Future<T> f, [int seconds = 6]) async {
  T? r;
  unawaited(f.then((v) => r = v));
  await h.settle(Duration(seconds: seconds));
  return r as T;
}

/// A library whose saves take a moment, like a slow disk.
class _SlowLibrary extends MemoryShowLibrary {
  @override
  Future<void> save(ShowEntry entry, ShowFile show) async {
    final copy = ShowFile.decode(show.encode());
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await super.save(entry, copy);
  }
}

void main() {
  testApp('undo of a group EQ change brings the group value back too', (h) async {
    final g = h.controller.groups;
    final group = g.create('Subs', [_out(_a1, 0), _out(_a1, 1)])!;
    await _wait(h, g.reserve(group.id));
    final slot = group.peqSlots.first;
    const first = FilterBand(type: 0, enabled: true, gainDb: 2, freqHz: 60, q: 1);
    const second = FilterBand(type: 0, enabled: true, gainDb: -4, freqHz: 60, q: 1);
    await _wait(h, g.setBand(group.id, slot, first));
    await _wait(h, g.setBand(group.id, slot, second));
    expect(await _wait(h, h.controller.undo()), UndoOutcome.done);
    expect(g.memberBand(group.members.first, slot)!.gainDb, 2);
    expect(g.group(group.id)!.peqBands[slot]!.gainDb, 2);
    expect(await _wait(h, h.controller.redo()), UndoOutcome.done);
    expect(g.group(group.id)!.peqBands[slot]!.gainDb, -4);
  });

  testApp('undo of "delete group" keeps groups made since', (h) async {
    final g = h.controller.groups;
    final subs = g.create('Subs', [_out(_a1, 0)])!;
    g.delete(subs.id);
    final tops = g.create('Tops', [_out(_a1, 2)])!;
    g.rename(tops.id, 'Main');
    await _wait(h, h.controller.undo(), 1);
    expect(g.groups.map((x) => x.name), containsAll(['Subs', 'Main']));
  });

  testApp('undo of "remove amp" keeps groups made since', (h) async {
    final g = h.controller.groups;
    final subs = g.create('Subs', [_out(_a4, 0), _out(_a1, 0)])!;
    h.controller.removeManualHost(_a4);
    g.create('Tops', [_out(_a1, 2)]);
    await _wait(h, h.controller.undo(), 1);
    expect(g.groups.map((x) => x.name), containsAll(['Subs', 'Tops']));
    expect(g.group(subs.id)!.members, hasLength(2));
  });

  testApp('back to the state before a scene recall includes the groups', (h) async {
    final c = h.controller;
    final group = c.groups.create('Subs', [_out(_a1, 0), _out(_a1, 1)])!;
    await _wait(h, c.scenes.store('Quiet'));
    final id = c.scenes.scenes.single.id;
    await _wait(h, c.groups.setVolume(group.id, -6));
    await _wait(h, c.scenes.recall(id), 10);
    expect(c.groups.group(group.id)!.volumeOffsetDb, 0);
    await _wait(h, c.scenes.restorePrevious(), 10);
    expect(h.device(_a1).outputVolume(0), -9);
    expect(c.groups.group(group.id)!.volumeOffsetDb, -6);
  });

  testApp('restoring mutes while no amp answers keeps the way back', (h) async {
    final c = h.controller;
    final before = List.generate(4, h.device(_a1).outputMuted);
    expect(before, contains(false));
    await _wait(h, c.muteAll());
    for (final host in DemoFleet.hosts) {
      h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.offline));
    }
    await h.settle(const Duration(seconds: 5));
    await _wait(h, c.restoreMutes());
    expect(c.fleet!.muteAllActive, isTrue);
    for (final host in DemoFleet.hosts) {
      h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.normal));
    }
    await h.settle(const Duration(seconds: 6));
    expect(List.generate(4, h.device(_a1).outputMuted), [true, true, true, true]);
    await _wait(h, c.restoreMutes());
    expect(List.generate(4, h.device(_a1).outputMuted), before);
    expect(c.fleet!.muteAllActive, isFalse);
  });

  testApp('a single unmute during mute all stays', (h) async {
    final c = h.controller;
    await _wait(h, c.muteAll());
    await _wait(h, c.fleet!.setOutputMute(_a1, 0, false));
    expect(h.device(_a1).outputMuted(0), isFalse);
  });

  testApp(
    'closing a show during a save keeps the last edit',
    (h) async {
      final c = h.controller;
      c.renameShow('First');
      final saving = c.saveShow();
      await h.settle(const Duration(milliseconds: 100));
      c.renameShow('Second');
      unawaited(c.closeShow());
      await h.settle(const Duration(seconds: 3));
      await saving;
      expect(c.recentShows.single.name, 'Second');
    },
    mode: AppMode.live,
    library: _SlowLibrary.new,
  );

  testApp('a scene that bridges the filters of a high-passed output is named', (h) async {
    final c = h.controller;
    final p = DeviceParameter.channelBypass(0, ChannelIo.output);
    await _wait(h, c.fleet!.setParameter(_a1, p, true));
    await _wait(h, c.scenes.store('No filters'));
    await _wait(h, c.fleet!.setParameter(_a1, p, false));
    final d = c.scenes.dangers(c.scenes.scenes.single);
    expect(d.any((x) => x.channel == 0 && x.highPassOff), isTrue);
  });

  testApp('a recalled scene brings its group bands along, the show still opens', (h) async {
    final c = h.controller;
    final group = c.groups.create('Subs', [_out(_a1, 0), _out(_a1, 1)])!;
    await _wait(h, c.groups.chooseSlots(group.id, [7]));
    const band = FilterBand(type: 0, enabled: true, gainDb: 2, freqHz: 60, q: 1);
    await _wait(h, c.groups.setBand(group.id, 7, band));
    await _wait(h, c.scenes.store('A'));
    await _wait(h, c.groups.chooseSlots(group.id, [6, 8]));
    await _wait(h, c.scenes.recall(c.scenes.scenes.single.id), 10);
    final now = c.groups.group(group.id)!;
    expect(now.peqSlots, [7]);
    expect(now.peqBands.keys, [7]);
    expect(now.peqBandCount, 1);
    expect(ShowFile.decode(c.show!.show.encode()).groups, hasLength(1));
  });

  testApp('a scene does not put a deleted group on a new one', (h) async {
    final c = h.controller;
    final subs = c.groups.create('Subs', [_out(_a1, 0)])!;
    await _wait(h, c.groups.setVolume(subs.id, -6));
    await _wait(h, c.scenes.store('A'));
    c.groups.delete(subs.id);
    final tops = c.groups.create('Tops', [_out(_a1, 2)])!;
    await _wait(h, c.scenes.recall(c.scenes.scenes.single.id), 10);
    expect(c.groups.group(tops.id)!.volumeOffsetDb, 0);
  });

  testApp('waiting source changes wait again when the amp cannot take them', (h) async {
    final c = h.controller;
    final p = DeviceParameter.source(0);
    final now = h.device(_a1).value(p)! as int;
    c.pendingImports.collect(h.device(_a1), p, now == 0 ? 1 : 0);
    expect(c.pendingImports.count(_a1, 0), 1);
    h.demo.setScenario(_a1, const DemoScenario(DemoScenarioKind.offline));
    await h.settle(const Duration(seconds: 5));
    expect(await _wait(h, c.pendingImports.send(c.fleet!, _a1, 0)), isNull);
    expect(c.pendingImports.count(_a1, 0), 1);
  });

  testApp('the mute bar counts outputs that are loud again', (h) async {
    final c = h.controller;
    await _wait(h, c.muteAll());
    expect(find.textContaining('loud again'), findsNothing);
    await _wait(h, c.fleet!.setOutputMute(_a1, 0, false));
    expect(find.textContaining('1 output loud again'), findsOneWidget);
  });
}
