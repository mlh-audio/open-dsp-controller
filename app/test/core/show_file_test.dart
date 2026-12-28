// Show file (M10): format, offline editing, groups, scenes, binding, and
// diff / send / take / backup against SIMULATED amps on a lossy virtual
// network (see lib/demo). The live part proves the show logic on top of
// the adapters against that model only, not against real hardware.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

import '../support/preset_fixture.dart';

// Made-up names in the documented scheme (class, 4 in / 4 out, flow B,
// platform, firmware). No vendor codes.
const String nameV118 = '37404B00-005118';
const String nameV119 = '37404B00-106119';
const String nameOtherClass = '44404B00-005118';

Uint8List v118State([String name = nameV118]) =>
    PresetV118Codec.encode(buildTestPreset(name: name));

Uint8List v119State([String name = nameV119]) =>
    PresetV119.fromV118(PresetV118Codec.encode(buildTestPreset(name: name)));

/// PEQ bands 1-8 of the test preset are all on; switch the upper ones off
/// so a group finds free bands.
Uint8List withFreeUpperBands(Uint8List state) {
  final s = Uint8List.fromList(state);
  for (var ch = 0; ch < 4; ch++) {
    for (final io in ChannelIo.values) {
      for (final slot in [5, 6, 7, 8]) {
        final p = DeviceParameter.filterBand(ch, io, slot);
        final b = p.decode(s) as FilterBand;
        p.writeInto(
          s,
          FilterBand(type: b.type, enabled: false, gainDb: b.gainDb, freqHz: b.freqHz, q: b.q),
        );
      }
    }
  }
  return s;
}

FirFilter testFir(int seed) {
  final r = Random(seed);
  return FirFilter(
    name: 'FIR $seed',
    taps: [for (var i = 0; i < 512; i++) (r.nextDouble() - 0.5) * exp(-i / 50)],
  );
}

SpeakerPreset samplePreset({bool withPeq = true, bool withFir = true}) => SpeakerPreset(
  id: 'sp1',
  name: 'Top 12/1',
  highPass: const FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 90, q: 0.7),
  lowPass: const FilterBand(type: 4, enabled: false, gainDb: 0, freqHz: 20000, q: 0.7),
  peq: withPeq
      ? [
          for (var i = 0; i < SpeakerPreset.peqSlotCount; i++)
            FilterBand(type: 0, enabled: i < 2, gainDb: -1.5 * i, freqHz: 250.0 * (i + 1), q: 1.4),
        ]
      : null,
  fir: withFir ? testFir(7) : null,
  note: 'from the data sheet',
  modified: DateTime.utc(2026, 12, 11, 8),
  limiter: const SpeakerLimiter(
    rmsThresholdVrms: 40,
    rmsAttackMs: 20,
    rmsRelease: 16,
    rmsBypass: false,
    peakThresholdVp: 80,
    peakHoldMs: 10,
    peakDecayMs: 200,
    peakBypass: false,
  ),
);

ShowFile sampleShow() {
  final show = ShowFile(
    name: 'Hall A',
    created: DateTime.utc(2026, 12, 10, 9),
    modified: DateTime.utc(2026, 12, 10, 9),
  );
  final e = ShowEditor(show, clock: () => DateTime.utc(2026, 12, 10, 10));
  e.addAmp(
    ShowAmp(
      id: 'a1',
      label: 'Left top',
      location: 'Rack 1',
      ratedVrms: 126.5,
      platform: ShowPlatform.v118,
      state: withFreeUpperBands(v118State()),
      firs: [for (var ch = 0; ch < 4; ch++) testFir(ch)],
      mac: '02:00:00:00:00:01',
      host: '10.0.9.11',
      outputPresets: {2: PresetBinding(presetId: 'sp1', locked: true)},
    ),
  );
  e.addAmp(
    ShowAmp(
      id: 'a2',
      label: 'Right top',
      platform: ShowPlatform.v119,
      state: withFreeUpperBands(v119State()),
      host: '10.0.9.12',
    ),
  );
  final g = e.addGroup('Tops', [outputMember('a1', 0), outputMember('a2', 0)]);
  e.reservePeq(g.id, e.proposePeqSlots(g.id));
  e.setGroupBands(g.id, {
    8: const FilterBand(type: 0, enabled: true, gainDb: -2, freqHz: 4000, q: 2),
  });
  e.storeScene('Soundcheck');
  show.speakerPresets.add(samplePreset());
  return show;
}

void main() {
  group('format', () {
    test('JSON round trip is exact', () {
      final show = sampleShow();
      final text = show.encode();
      final back = ShowFile.decode(text);
      expect(back.encode(), text);
      expect(back.amps.map((a) => a.id), ['a1', 'a2']);
      expect(back.amp('a1').stateView, show.amp('a1').stateView);
      expect(back.amp('a2').stateView, show.amp('a2').stateView);
      for (var ch = 0; ch < 4; ch++) {
        expect(
          back.amp('a1').firs![ch].compareTo(show.amp('a1').firs![ch], tolerance: 0).matches,
          isTrue,
        );
      }
      expect(back.amp('a2').firs, isNull);
      expect(back.groups.single.peqSlots, show.groups.single.peqSlots);
      expect(back.groups.single.peqBands[8], show.groups.single.peqBands[8]);
      expect(back.scenes.single.amps.keys, ['a1', 'a2']);
      expect(back.modified, DateTime.utc(2026, 12, 10, 10));
      final sp = back.speakerPreset('sp1')!;
      expect(sp.sameSettings(samplePreset()), isTrue);
      expect(sp.note, 'from the data sheet');
      expect(SpeakerPreset.sameFir(sp.fir!, testFir(7)), isTrue);
      expect(back.amp('a1').outputPresets[2]?.presetId, 'sp1');
      expect(back.amp('a1').outputPresets[2]?.locked, isTrue);
      expect(back.amp('a2').outputPresets, isEmpty);
    });

    test('speaker limits: per output and in speaker presets (DECISIONS 4f)', () {
      final show = sampleShow();
      expect(jsonDecode(show.encode()).toString(), isNot(contains('speakerLimit')));
      final calc = SpeakerLimit.fromPower(800, 8, PowerRating.continuous);
      expect(calc.rmsVrms, 80);
      expect(calc.peakVp, 112.8, reason: 'Vp = Vrms × 1.41 (decided 2026-12-14)');
      // Program and peak power count as 2× and 4× continuous power.
      expect(SpeakerLimit.fromPower(1600, 8, PowerRating.program).rmsVrms, 80);
      expect(SpeakerLimit.fromPower(3200, 8, PowerRating.peak).rmsVrms, 80);
      expect(SpeakerLimit.powerAt(80, 8), 800);
      show.amp('a1').speakerLimits[1] = calc;
      show.amp('a2').speakerLimits[0] = const SpeakerLimit(rmsVrms: 40, peakVp: 60);
      final back = ShowFile.decode(show.encode());
      expect(back.encode(), show.encode());
      expect(back.amp('a1').speakerLimits[1], calc);
      expect(back.amp('a2').speakerLimits[0], const SpeakerLimit(rmsVrms: 40, peakVp: 60));
      expect(back.amp('a1').copy().speakerLimits[1], calc);

      // A preset without its own limit stands for its thresholds.
      final p = samplePreset();
      expect(p.speakerLimit, isNull);
      expect(p.effectiveLimit.rmsVrms, p.limiter.rmsThresholdVrms);
      final withLimit = SpeakerPreset.fromJson({...p.toJson(), 'speakerLimit': calc.toJson()});
      expect(withLimit.speakerLimit, calc);
      expect(withLimit.sameSettings(p), isFalse);
      expect(SpeakerPreset.fromJson(withLimit.toJson()).speakerLimit, calc);

      final bad = jsonDecode(show.encode()) as Map<String, dynamic>;
      (bad['amps'] as List).first['speakerLimits'] = {
        '0': {'rmsVrms': -1, 'peakVp': 10},
      };
      expect(() => ShowFile.decode(jsonEncode(bad)), throwsA(isA<ShowFormatException>()));
      (bad['amps'] as List).first['speakerLimits'] = {
        '7': {'rmsVrms': 10, 'peakVp': 14},
      };
      expect(() => ShowFile.decode(jsonEncode(bad)), throwsA(isA<ShowFormatException>()));
    });

    test('mute all: the earlier mutes are kept with the show (DECISIONS 17)', () {
      final show = sampleShow();
      expect(show.muteAll, isNull);
      expect(jsonDecode(show.encode()), isNot(contains('muteAll')));
      show.muteAll = MuteAllRecord(
        since: DateTime.utc(2026, 12, 13, 20, 15),
        before: {
          'a1': [false, true, false, false],
          'a2': [false, false, false, false],
        },
      );
      final back = ShowFile.decode(show.encode());
      expect(back.muteAll!.since, DateTime.utc(2026, 12, 13, 20, 15));
      expect(back.muteAll!.before['a1'], [false, true, false, false]);
      expect(back.muteAll!.before['a2'], [false, false, false, false]);
      expect(back.encode(), show.encode());

      final bad = jsonDecode(show.encode()) as Map<String, Object?>;
      (bad['muteAll']! as Map<String, Object?>)['before'] = {
        'a1': [true, false],
      };
      expect(() => ShowFile.decode(jsonEncode(bad)), throwsA(isA<ShowFormatException>()));
    });

    test('active scene: set by store, update and recall, cleared by delete', () {
      final show = sampleShow();
      final s = show.scenes.single;
      // sampleShow stored "Soundcheck": it is the active scene.
      expect(show.activeSceneOrNull, same(s));
      final at = DateTime.utc(2026, 12, 13, 20, 14);
      show.activeScene = ActiveSceneRecord(sceneId: s.id, since: at);
      final back = ShowFile.decode(show.encode());
      expect(back.activeScene!.sceneId, s.id);
      expect(back.activeScene!.since, at);
      expect(back.encode(), show.encode());

      final e = ShowEditor(show, clock: () => DateTime.utc(2026, 12, 13, 21));
      final pause = e.storeScene('Pause');
      expect(show.activeScene!.sceneId, pause.id);
      e.recallScene(s.id);
      expect(show.activeScene!.sceneId, s.id);
      expect(show.activeScene!.since, DateTime.utc(2026, 12, 13, 21));
      e.updateScene(pause.id);
      expect(show.activeScene!.sceneId, pause.id);
      e.removeScene(pause.id);
      expect(show.activeScene, isNull);
      expect(jsonDecode(show.encode()), isNot(contains('activeScene')));

      final bad = jsonDecode(back.encode()) as Map<String, Object?>;
      (bad['activeScene']! as Map<String, Object?>)['sceneId'] = 'nope';
      expect(() => ShowFile.decode(jsonEncode(bad)), throwsA(isA<ShowFormatException>()));
    });

    test('speaker presets: PEQ and FIR are optional, unknown preset refused', () {
      final p = SpeakerPreset.fromJson(
        jsonDecode(jsonEncode(samplePreset(withPeq: false, withFir: false).toJson())),
      );
      expect(p.hasPeq, isFalse);
      expect(p.hasFir, isFalse);
      expect(p.bands.keys, [SpeakerPreset.highPassSlot, SpeakerPreset.lowPassSlot]);
      expect(samplePreset().bands.length, 10);
      final j = jsonDecode(sampleShow().encode()) as Map<String, Object?>;
      j.remove('speakerPresets');
      expect(
        () => ShowFile.fromJson(j),
        throwsA(
          isA<ShowFormatException>().having(
            (e) => e.message,
            'm',
            contains('unknown speaker preset'),
          ),
        ),
      );
    });

    test('header names the format and version, no vendor names', () {
      final json = jsonDecode(sampleShow().encode()) as Map<String, Object?>;
      expect(json['format'], 'open-dsp-show');
      expect(json['formatVersion'], 1);
      final amp = (json['amps'] as List).first as Map<String, Object?>;
      expect(amp['platform'], 'v118');
      expect(base64.decode(amp['state'] as String).length, 2232);
    });

    Map<String, Object?> json() => jsonDecode(sampleShow().encode()) as Map<String, Object?>;

    void refused(Map<String, Object?> j, Matcher message) => expect(
      () => ShowFile.fromJson(j),
      throwsA(isA<ShowFormatException>().having((e) => e.message, 'message', message)),
    );

    test('a newer format version is refused', () {
      refused(json()..['formatVersion'] = 2, contains('newer app'));
    });

    test('other JSON is refused', () {
      refused(json()..['format'] = 'something', contains('not a show file'));
      expect(() => ShowFile.decode('{nope'), throwsA(isA<ShowFormatException>()));
    });

    test('wrong state length or platform is refused', () {
      final j = json();
      final amp = (j['amps'] as List).first as Map<String, Object?>;
      amp['state'] = base64.encode(Uint8List(100));
      refused(j, contains('2232 bytes'));

      final k = json();
      final amp2 = (k['amps'] as List).first as Map<String, Object?>;
      amp2['state'] = base64.encode(v118State('37404B00-106119'));
      refused(k, contains('not v118'));
    });

    test('unknown references and duplicate MACs are refused', () {
      final j = json();
      final g = (j['groups'] as List).first as Map<String, Object?>;
      (g['members'] as List).add({'amp': 'zz', 'channel': 0, 'io': 'output'});
      refused(j, contains('unknown amp "zz"'));

      final k = json();
      ((k['amps'] as List)[1] as Map<String, Object?>)['mac'] = '02:00:00:00:00:01';
      refused(k, contains('duplicate MAC'));
    });
  });

  group('offline editing', () {
    test('values are checked with the platform limits before storing', () {
      final show = sampleShow();
      final e = ShowEditor(show);
      final vol = DeviceParameter.volume(1, ChannelIo.output);
      e.set('a1', vol, -6.0);
      expect(e.get('a1', vol), -6.0);

      final before = show.amp('a1').state;
      expect(() => e.set('a1', vol, 40.0), throwsA(isA<ValidationException>()));
      expect(
        () => e.set('a1', DeviceParameter.noiseGateThreshold(0), -40),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => e.setAll('a1', {
          DeviceParameter.delay(0, ChannelIo.output): 5.0,
          DeviceParameter.limiter(ParameterKind.peakHold, 0): -1,
        }),
        throwsA(isA<ValidationException>()),
      );
      expect(show.amp('a1').stateView, before, reason: 'nothing stored on refusal');

      // v119-only field and v119 ranges.
      e.set('a2', DeviceParameter.noiseGateThreshold(0), -40);
      expect(e.get('a2', DeviceParameter.noiseGateThreshold(0)), -40);
      expect(
        () => e.set('a2', DeviceParameter.limiter(ParameterKind.rmsRelease, 0), 40),
        throwsA(isA<ValidationException>()),
      );
    });

    test('filter bands, limiter fields and output mode can be prepared offline', () {
      final show = sampleShow();
      final e = ShowEditor(show);
      const hp = FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 80, q: 0.707);
      e.setAll('a1', {
        DeviceParameter.filterBand(0, ChannelIo.output, highPassSlot): hp,
        DeviceParameter.limiter(ParameterKind.peakThreshold, 0): 70.0,
        DeviceParameter.outputMode(0): 0,
      });
      expect(e.get('a1', DeviceParameter.filterBand(0, ChannelIo.output, 0)), hp);
      expect(
        () => e.set(
          'a1',
          DeviceParameter.filterBand(0, ChannelIo.output, 1),
          const FilterBand(type: 0, enabled: true, gainDb: 0, freqHz: 30000, q: 1),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('FIR per output', () {
      final show = sampleShow();
      final e = ShowEditor(show)..setFir('a2', 2, testFir(9));
      expect(show.amp('a2').firs![2].name, 'FIR 9');
      expect(show.amp('a2').firs![0].isUnitImpulse, isTrue);
      expect(
        () => e.setFir('a2', 1, FirFilter(name: 'bad', taps: List.filled(512, 200))),
        throwsA(isA<ValidationException>()),
      );
      e.clearFirs('a2');
      expect(show.amp('a2').firs, isNull);
    });

    test('removing an amp removes its group memberships, scenes keep it', () {
      final show = sampleShow();
      ShowEditor(show).removeAmp('a2');
      expect(show.groups.single.members, [outputMember('a1', 0)]);
      expect(show.scenes.single.amps.keys, contains('a2'));
      expect(ShowFile.decode(show.encode()).amps.length, 1);
    });
  });

  group('groups', () {
    test('volume is relative and keeps member differences; clamps are reported', () {
      final show = sampleShow();
      final e = ShowEditor(show);
      final g = show.groups.single;
      final v1 = DeviceParameter.volume(0, ChannelIo.output);
      e.set('a1', v1, -3.0);
      e.set('a2', v1, -10.0);
      final r = e.setGroupVolume(g.id, -4);
      expect(r.clamped, isEmpty);
      expect(e.get('a1', v1), -7.0);
      expect(e.get('a2', v1), -14.0);
      e.setGroupVolume(g.id, 0);
      expect(e.get('a1', v1), -3.0);
      expect(e.get('a2', v1), -10.0);

      final up = e.setGroupVolume(g.id, 20);
      expect(up.clamped, {outputMember('a1', 0): 12.0});
      expect(e.get('a1', v1), 12.0);
      expect(e.get('a2', v1), 10.0);
    });

    test('mute applies to every member', () {
      final show = sampleShow();
      final e = ShowEditor(show)..setGroupMute(show.groups.single.id, muted: true);
      expect(e.get('a1', DeviceParameter.mute(0, ChannelIo.output)), true);
      expect(e.get('a2', DeviceParameter.mute(0, ChannelIo.output)), true);
      expect(e.get('a1', DeviceParameter.mute(1, ChannelIo.output)), false);
    });

    test('PEQ reserves the highest free bands and writes only them', () {
      final show = sampleShow();
      final g = show.groups.single;
      expect(g.peqSlots, [7, 8]);
      final e = ShowEditor(show);
      for (final m in g.members) {
        final b = e.get(m.ampId, DeviceParameter.filterBand(m.channel, m.io, 8)) as FilterBand;
        expect(b.gainDb, -2);
        expect(b.enabled, isTrue);
      }
      // Nothing else in the member channels changed (HP/LP included).
      final ref = ShowAmp(
        id: 'x',
        label: '',
        platform: ShowPlatform.v118,
        state: withFreeUpperBands(v118State()),
      );
      for (var s = 0; s < filterSlotCount; s++) {
        if (s == 8) continue;
        final p = DeviceParameter.filterBand(0, ChannelIo.output, s);
        expect(p.decode(show.amp('a1').stateView), p.decode(ref.stateView), reason: 'slot $s');
      }
    });

    test('bands in use are never overwritten; the user decides', () {
      final show = sampleShow();
      final e = ShowEditor(show);
      // Amp a1 out 2 uses band 8 for itself.
      const own = FilterBand(type: 0, enabled: true, gainDb: 3, freqHz: 900, q: 4);
      final p8 = DeviceParameter.filterBand(1, ChannelIo.output, 8);
      e.set('a1', p8, own);
      final g = e.addGroup('Wide', [outputMember('a1', 1), outputMember('a2', 1)], peqBandCount: 1);
      expect(e.proposePeqSlots(g.id), [7], reason: 'highest band free on all members');
      final conflicts = e.reservePeq(g.id, [8]);
      expect(conflicts, {BandConflict(outputMember('a1', 1), 8, BandConflictReason.inUse)});
      final r = e.setGroupBands(g.id, {
        8: const FilterBand(type: 0, enabled: true, gainDb: -6, freqHz: 250, q: 1),
      });
      expect(r.written, [(outputMember('a2', 1), 8)]);
      expect(r.skipped, [(outputMember('a1', 1), 8)]);
      expect(e.get('a1', p8), own, reason: 'conflict band untouched');

      // Take over after seeing the old value.
      e.takeOverBand(g.id, outputMember('a1', 1), 8);
      expect((e.get('a1', p8) as FilterBand).gainDb, -6);

      // Leave a member out: its bands stay as they are.
      e.setPeqExcluded(g.id, outputMember('a2', 1), excluded: true);
      e.setGroupBands(g.id, {
        8: const FilterBand(type: 0, enabled: true, gainDb: -1, freqHz: 250, q: 1),
      });
      expect(
        (e.get('a2', DeviceParameter.filterBand(1, ChannelIo.output, 8)) as FilterBand).gainDb,
        -6,
      );
      expect((e.get('a1', p8) as FilterBand).gainDb, -1);
    });

    test('a band reserved by another group is a conflict', () {
      final show = sampleShow();
      final e = ShowEditor(show);
      final g2 = e.addGroup('Left', [outputMember('a1', 0)], peqBandCount: 1);
      expect(e.proposePeqSlots(g2.id), [6], reason: '7 and 8 belong to "Tops"');
      final c = e.reservePeq(g2.id, [8]);
      expect(c.single.reason, BandConflictReason.otherGroup);
      expect(() => e.reservePeq(g2.id, [0]), throwsA(isA<ValidationException>()));
      expect(() => e.reservePeq(g2.id, [6, 7]), throwsA(isA<ValidationException>()));
    });
  });

  group('scenes', () {
    test('store and recall restore amp states and groups offline', () {
      final show = sampleShow();
      final e = ShowEditor(show);
      final scene = show.scenes.single;
      final vol = DeviceParameter.volume(2, ChannelIo.input);
      final before = e.get('a1', vol);
      e.set('a1', vol, -20.0);
      e.setGroupVolume(show.groups.single.id, -5);
      e.addAmp(ShowAmp(id: 'a3', label: 'Sub', platform: ShowPlatform.v118, state: v118State()));
      final r = e.recallScene(scene.id);
      expect(r.recalled, ['a1', 'a2']);
      expect(r.notInScene, ['a3']);
      expect(e.get('a1', vol), before);
      expect(show.groups.single.volumeOffsetDb, 0);
    });

    test('device slot and stored amps survive the JSON round trip (U7)', () {
      final show = sampleShow();
      final s = show.scenes.single
        ..slot = 3
        ..storedIn.addAll(['a1', 'a2']);
      final back = ShowFile.decode(show.encode());
      expect(back.scenes.single.slot, 3);
      expect(back.scenes.single.storedIn, {'a1', 'a2'});
      expect(back.encode(), show.encode());
      // A scene without a slot writes neither key (older files read as is).
      s
        ..slot = null
        ..storedIn.clear();
      final json = jsonDecode(show.encode()) as Map<String, Object?>;
      final sj = (json['scenes'] as List).single as Map<String, Object?>;
      expect(sj.containsKey('slot'), isFalse);
      expect(sj.containsKey('storedIn'), isFalse);
    });

    test('two scenes in one slot are refused', () {
      final show = sampleShow();
      ShowEditor(show).storeScene('Pause');
      for (final s in show.scenes) {
        s.slot = 0;
      }
      expect(() => ShowFile.decode(show.encode()), throwsA(isA<ShowFormatException>()));
    });

    test('slots: prefer slots empty on every amp, never one another scene uses', () {
      final show = sampleShow();
      final e = ShowEditor(show);
      final first = show.scenes.single;
      expect(e.assignSlot(first.id, 24), 0);
      final second = e.storeScene('Pause');
      // Slot 1 holds a scene stored with other software: skipped.
      expect(e.assignSlot(second.id, 24, free: {0, 2, 3}), 2);
      // A scene keeps its slot.
      first.storedIn.add('a1');
      expect(e.assignSlot(first.id, 24), 0);
      expect(first.storedIn, {'a1'});
      // Updating clears where it is stored; removing an amp too.
      e.updateScene(first.id);
      expect(first.storedIn, isEmpty);
      second.storedIn.add('a2');
      e.removeAmp('a2');
      expect(second.storedIn, isEmpty);
      // Every slot used by the show: no slot.
      final third = e.storeScene('Rede');
      expect(e.assignSlot(third.id, 2), 1);
      final fourth = e.storeScene('Ende');
      expect(e.assignSlot(fourth.id, 2), isNull);
    });

    test('device slot names are printable ASCII and fit the slot', () {
      expect(ShowEditor.deviceSlotName('Übergang – Bühne', 0), 'Uebergang - Buehne');
      expect(ShowEditor.deviceSlotName('  Pause / DJ ', 0), 'Pause / DJ');
      expect(ShowEditor.deviceSlotName('x' * 40, 0), 'x' * 32);
      expect(ShowEditor.deviceSlotName('Null', 4), 'Scene 5');
      expect(ShowEditor.deviceSlotName('   ', 0), 'Scene 1');
      expect(ShowEditor.deviceSlotName('日本', 0), '--');
    });

    test('renaming needs a name', () {
      final show = sampleShow();
      final e = ShowEditor(show);
      final s = show.scenes.single;
      e.renameScene(s.id, ' Rede ');
      expect(s.name, 'Rede');
      expect(() => e.renameScene(s.id, ' '), throwsA(isA<ValidationException>()));
    });
  });

  group('binding', () {
    DiscoveredDevice device(String host, String name, List<int> mac) => DiscoveredDevice(
      host: host,
      manual: false,
      info: DiscoveryInfo.tryParse(
        DiscoveryInfo.encode(name, extra: DiscoveryInfo.encodeInfo(mac: mac)),
      ),
    );

    test('MAC first, then IP; checks platform and class', () {
      final show = sampleShow();
      // a1 moved to a new IP: found by MAC. a2 (no MAC) found by IP.
      final b = ShowBinder.bindAll(show, [
        device('10.0.9.50', nameV118, [2, 0, 0, 0, 0, 1]),
        device('10.0.9.12', nameV119, [2, 0, 0, 0, 0, 2]),
      ]);
      expect(b[0].status, BindingStatus.bound);
      expect(b[0].byMac, isTrue);
      expect(b[0].device!.host, '10.0.9.50');
      expect(b[1].status, BindingStatus.bound);
      expect(b[1].byMac, isFalse);
      ShowBinder.remember(show.amp('a2'), b[1].device!);
      expect(show.amp('a2').mac, '02:00:00:00:00:02');
    });

    test('another device at the IP, wrong platform or class is not bound', () {
      final show = sampleShow();
      final b = ShowBinder.bindAll(show, [
        device('10.0.9.11', nameV118, [2, 0, 0, 0, 0, 9]),
        device('10.0.9.12', nameV118, [2, 0, 0, 0, 0, 2]),
      ]);
      expect(b[0].status, BindingStatus.otherDeviceAtIp);
      expect(b[1].status, BindingStatus.platformMismatch);

      final c = ShowBinder.check(
        show.amp('a1'),
        device('10.0.9.11', nameOtherClass, [2, 0, 0, 0, 0, 1]),
      );
      expect(c.status, BindingStatus.classMismatch);
      final none = ShowBinder.bindAll(show, const []);
      expect(none.map((x) => x.status), everyElement(BindingStatus.notFound));
    });

    test('one device is bound to one amp only', () {
      final show = sampleShow();
      show.amp('a1').mac = null;
      show.amp('a2')
        ..mac = null
        ..host = '10.0.9.11';
      ShowEditor(show).removeAmp('a2');
      final e = ShowEditor(show)
        ..addAmp(
          ShowAmp(
            id: 'a3',
            label: '',
            platform: ShowPlatform.v118,
            state: v118State(),
            host: '10.0.9.11',
          ),
        );
      expect(e.show.amps.length, 2);
      final b = ShowBinder.bindAll(show, [
        device('10.0.9.11', nameV118, [2, 0, 0, 0, 0, 1]),
      ]);
      expect(b.map((x) => x.status), [BindingStatus.bound, BindingStatus.alreadyBound]);
    });
  });

  group('live (simulated amps)', () {
    const hostA = '10.0.9.21';
    const hostB = '10.0.9.22';

    T run<T>(FakeAsync async, Future<T> f, {Duration time = const Duration(seconds: 60)}) {
      T? out;
      Object? error;
      f.then(
        (v) => out = v,
        onError: (Object e) {
          error = e;
        },
      );
      async.elapse(time);
      if (error != null) throw error!;
      return out as T;
    }

    (SimNetwork, DeviceRouter, V118Adapter, V119Adapter) rig({int seed = 1, double loss = 0}) {
      final net = SimNetwork(seed: seed, loss: loss)
        ..addAmp(hostA, ampSeed: seed * 10)
        ..addAmp(hostB, ampSeed: seed * 10 + 1, newerPlatform: true);
      final router = DeviceRouter(net);
      return (
        net,
        router,
        V118Adapter(
          router.session(const DeviceAddress(hostA)),
          DeviceIdentity.parse(SimulatedAmp.simName),
        ),
        V119Adapter(
          router.session(const DeviceAddress(hostB)),
          DeviceIdentity.parse(SimulatedAmp.simNameNewer),
        ),
      );
    }

    test('backup, offline edit, diff, send, verify (with 15 % loss, 5 seeds)', () {
      for (var seed = 1; seed <= 5; seed++) {
        fakeAsync((async) {
          final (net, router, a, b) = rig(seed: seed, loss: 0.15);
          final (show, failures) = run(
            async,
            ShowSync.backup('Backup', [(a, null), (b, null)], includeFir: false),
          );
          expect(failures, isEmpty);
          expect(show.amps.map((x) => x.platform), [ShowPlatform.v118, ShowPlatform.v119]);
          final s = ShowFile.decode(show.encode());
          for (final amp in s.amps) {
            final d = run(async, ShowSync.diffWithDevice(amp, amp.id == 'a1' ? a : b));
            expect(d.identical, isTrue, reason: 'backup equals device ($d)');
          }

          // Offline: a group across both amps plus single changes.
          final e = ShowEditor(s);
          final g = e.addGroup('Subs', [outputMember('a1', 0), outputMember('a2', 0)]);
          e.setGroupVolume(g.id, -6);
          expect(e.reservePeq(g.id, e.proposePeqSlots(g.id)), isEmpty);
          e.setGroupBands(g.id, {
            8: const FilterBand(type: 0, enabled: true, gainDb: -3, freqHz: 60, q: 2),
          });
          e.set('a1', DeviceParameter.delay(1, ChannelIo.output), 2.5);
          e.set('a2', DeviceParameter.noiseGateThreshold(3), -50);

          final dA = run(async, ShowSync.diffWithDevice(s.amp('a1'), a));
          expect(
            dA.parameters.map((p) => p.parameter.name),
            unorderedEquals(['out1.volume', 'out1.filterBand[8]', 'out2.delay']),
          );
          final dB = run(async, ShowSync.diffWithDevice(s.amp('a2'), b));
          expect(dB.parameters.map((p) => p.parameter.name), contains('out4.noiseGateThreshold'));

          final results = run(async, ShowSync.sendAll(s, {'a1': a, 'a2': b}));
          for (final r in results) {
            expect(r.ok, isTrue, reason: 'seed $seed: $r ${r.report}');
          }
          expect(net.amps[hostA]!.importsApplied, greaterThanOrEqualTo(1));
          // Re-read: only fields the newer platform does not take remain.
          final after = run(async, ShowSync.diffWithDevice(s.amp('a2'), b));
          expect(after.hasSendableDifferences, isFalse, reason: '$after');
          expect(run(async, ShowSync.diffWithDevice(s.amp('a1'), a)).identical, isTrue);
          router.close();
          async.flushMicrotasks();
        });
      }
    });

    test('nothing is sent when the device changed since the diff', () {
      fakeAsync((async) {
        final (net, router, a, _) = rig();
        final amp = run(async, ShowSync.capture(a, id: 'a1', includeFir: false));
        ShowEditor(ShowFile(name: 'x', amps: [amp]))
            .set('a1', DeviceParameter.delay(0, ChannelIo.input), 1.0);
        final seen = run(async, a.session.read()).bytes;
        // Someone turns a knob on the amp after the diff was shown.
        DeviceParameter.volume(3, ChannelIo.input).writeInto(net.amps[hostA]!.image, -12.0);
        final r = run(async, ShowSync.send(amp, a, expectedDeviceState: seen));
        expect(r.sent, isFalse);
        expect(r.refused, contains('changed since the diff'));
        expect(net.amps[hostA]!.importsApplied, 0);
        router.close();
        async.flushMicrotasks();
      });
    });

    test('negative control: an import the device drops is not reported as sent ok', () {
      fakeAsync((async) {
        final (net, router, a, _) = rig();
        final amp = run(async, ShowSync.capture(a, id: 'a1', includeFir: false));
        ShowEditor(ShowFile(name: 'x', amps: [amp]))
            .set('a1', DeviceParameter.delay(0, ChannelIo.input), 1.0);
        net.amps[hostA]!.interruptNextImports = 100;
        final r = run(async, ShowSync.send(amp, a));
        expect(r.ok, isFalse);
        expect(r.remaining?.parameters.map((p) => p.parameter.name), ['in1.delay']);
        router.close();
        async.flushMicrotasks();
      });
    });

    test('a show amp of another class is refused before sending', () {
      fakeAsync((async) {
        final (net, router, a, _) = rig();
        final amp = ShowAmp(
          id: 'x',
          label: '',
          platform: ShowPlatform.v118,
          state: v118State(nameOtherClass),
        );
        final r = run(async, ShowSync.send(amp, a));
        expect(r.refused, contains('class'));
        expect(net.amps[hostA]!.importsApplied, 0);
        router.close();
        async.flushMicrotasks();
      });
    });

    test('FIR goes with the show and is verified; take from device', () {
      fakeAsync((async) {
        final (net, router, a, _) = rig();
        final amp = run(async, ShowSync.capture(a, id: 'a1'));
        expect(amp.firs, hasLength(4));
        final s = ShowFile(name: 'x', amps: [amp]);
        ShowEditor(s).setFir('a1', 1, testFir(5));
        final d = run(async, ShowSync.diffWithDevice(amp, a));
        expect(d.firChannels, [1]);
        final r = run(async, ShowSync.send(amp, a));
        expect(r.ok, isTrue, reason: '$r');
        expect(r.report!.firResults, hasLength(4));
        expect(net.amps[hostA]!.firs[1].name, 'FIR 5');

        // Device side change, then "take from device".
        DeviceParameter.delay(0, ChannelIo.output).writeInto(net.amps[hostA]!.image, 7.0);
        final taken = run(async, ShowSync.takeFromDevice(amp, a));
        expect(taken.parameters.map((p) => p.parameter.name), ['out1.delay']);
        expect(ShowEditor(s).get('a1', DeviceParameter.delay(0, ChannelIo.output)), 7.0);
        router.close();
        async.flushMicrotasks();
      });
    });
  });

  test('speaker preset: level, delay and polarity are optional and checked', () {
    final old = samplePreset().toJson();
    expect(old.keys, isNot(contains('levelDb')));
    expect(SpeakerPreset.fromJson(old).levelDb, isNull);
    final full = SpeakerPreset.fromJson({...old, 'levelDb': -3, 'delayMs': 2.5, 'inverted': true});
    expect((full.levelDb, full.delayMs, full.inverted), (-3, 2.5, true));
    expect(SpeakerPreset.fromJson(full.toJson()).sameSettings(full), isTrue);
    expect(full.sameSettings(samplePreset()), isFalse);
    for (final bad in [
      {'levelDb': 40},
      {'delayMs': -1},
      {'inverted': 'yes'},
    ]) {
      expect(
        () => SpeakerPreset.fromJson({...old, ...bad}),
        throwsA(isA<ShowFormatException>()),
        reason: '$bad',
      );
    }
  });
}
