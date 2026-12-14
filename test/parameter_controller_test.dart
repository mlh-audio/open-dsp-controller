// Parameter controller against SIMULATED amps on a lossy virtual network
// (see test/support). Proves the controller's logic (verified writes, the
// state-import workaround, change detection) against our model of the
// device only. Change notices are modelled from static analysis of the
// newer platform and were never observed with two controllers.

import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

const int ampCount = 8;
const int seeds = 10;
String hostOf(int i) => '10.0.9.${11 + i}';

final DeviceIdentity simIdentity = DeviceIdentity.parse(SimulatedAmp.simName);

class Rig {
  Rig(this.async, {int seed = 1, double loss = 0, int amps = 1})
    : net = SimNetwork(seed: seed, loss: loss) {
    for (var i = 0; i < amps; i++) {
      net.addAmp(hostOf(i), ampSeed: seed * 100 + i);
    }
    router = DeviceRouter(net);
    controllers = [
      for (var i = 0; i < amps; i++)
        ParameterController(
          V118Adapter(router.session(DeviceAddress(hostOf(i))), simIdentity),
          store: ParameterStore(now: () => async.elapsed),
        ),
    ];
  }

  final FakeAsync async;
  final SimNetwork net;
  late final DeviceRouter router;
  late final List<ParameterController> controllers;

  SimulatedAmp amp([int i = 0]) => net.amps[hostOf(i)]!;
  ParameterController get ctl => controllers.first;
  ParameterStore get store => ctl.store;

  int sentWithFunction(int fn, [int i = 0]) => (net.clientLog[hostOf(i)] ?? const [])
      .where((d) => d.length > 11 && d[10] == 0x55 && d[11] == fn)
      .length;

  T run<T>(Future<T> f, {Duration time = const Duration(seconds: 2)}) {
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

  void close() {
    for (final c in controllers) {
      c.close();
    }
    router.close();
    async.flushMicrotasks();
  }
}

/// One value for every single-command parameter kind of channel [ch].
Map<DeviceParameter, Object> singleValues(int ch, int salt) => {
  DeviceParameter.volume(ch, ChannelIo.output): -6.0 - salt,
  DeviceParameter.volume(ch, ChannelIo.input): -1.5,
  DeviceParameter.mute(ch, ChannelIo.output): salt.isEven,
  DeviceParameter.mute(ch, ChannelIo.input): salt.isOdd,
  DeviceParameter.delay(ch, ChannelIo.output): 2.25 + ch,
  DeviceParameter.delay(ch, ChannelIo.input): 0.5,
  DeviceParameter.polarity(ch): true,
  DeviceParameter.channelBypass(ch, ChannelIo.input): true,
  DeviceParameter.noiseGate(ch): true,
  DeviceParameter.load(ch): 4.0,
  DeviceParameter.matrixGain(ch, (ch + 1) % 4): -9.0,
  DeviceParameter.matrixMute(ch, (ch + 1) % 4): false,
};

void main() {
  group('filter bands', bandWriteTests);

  test('single-command writes converge on 8 amps with 15 % loss and jitter', () {
    for (var seed = 1; seed <= seeds; seed++) {
      fakeAsync((async) {
        final rig = Rig(async, seed: seed, loss: 0.15, amps: ampCount);
        final results = <ParameterWriteResult>[];
        for (var i = 0; i < ampCount; i++) {
          for (var ch = 0; ch < 4; ch++) {
            rig.controllers[i].setAll(singleValues(ch, i)).then(results.add);
          }
          rig.controllers[i].set(DeviceParameter.standby, true).then(results.add);
        }
        async.elapse(const Duration(minutes: 5));
        expect(results, hasLength(ampCount * 5), reason: 'seed $seed');
        for (final r in results) {
          expect(r.ok, isTrue, reason: 'seed $seed: $r');
          expect(r.verified, isTrue);
          expect(r.externalChanges, isEmpty, reason: 'own writes are never external');
        }
        for (var i = 0; i < ampCount; i++) {
          final img = rig.amp(i).image;
          for (var ch = 0; ch < 4; ch++) {
            for (final e in singleValues(ch, i).entries) {
              expect(e.key.holds(img, e.value), isTrue, reason: 'seed $seed amp $i ${e.key}');
              expect(rig.controllers[i].store.stateOf(e.key), ParameterSyncState.confirmed);
            }
            // Filters were never part of these writes.
            for (final io in ChannelIo.values) {
              expect(rig.amp(i).state.band(ch, io, highPassSlot), SimulatedAmp.initialBand(0));
              expect(rig.amp(i).state.band(ch, io, lowPassSlot), SimulatedAmp.initialBand(9));
            }
          }
          expect(DeviceParameter.standby.decode(img), isTrue);
          expect(rig.amp(i).importsApplied, 0, reason: 'no import for single commands');
        }
        rig.close();
      });
    }
  });

  test('gain and mute of one matrix cell go out as one command', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final r = rig.run(
        rig.ctl.setAll({
          DeviceParameter.matrixGain(2, 0): -4.0,
          DeviceParameter.matrixMute(2, 0): true,
        }),
      );
      expect(r.ok, isTrue);
      expect(rig.sentWithFunction(FunctionCode.matrix), 1);
      expect(DeviceParameter.matrixGain(2, 0).decode(rig.amp().image), -4.0);
      expect(DeviceParameter.matrixMute(2, 0).decode(rig.amp().image), isTrue);
      // Unchanged values are not sent again.
      final again = rig.run(rig.ctl.set(DeviceParameter.matrixGain(2, 0), -4.0));
      expect(again.ok, isTrue);
      expect(rig.sentWithFunction(FunctionCode.matrix), 1);
      rig.close();
    });
  });

  test('a value the device does not take is reported as deviating, never as ok', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.amp().rejectMatrixBelowDb = -40;
      final p = DeviceParameter.matrixGain(0, 1);
      final before = p.decode(rig.amp().image);
      final r = rig.run(rig.ctl.set(p, -60.0), time: const Duration(minutes: 1));
      expect(r.ok, isFalse);
      expect(r.verified, isFalse);
      expect(r.deviating[p], before);
      expect(rig.store.stateOf(p), ParameterSyncState.deviating);
      expect(rig.store.entry(p).target, -60.0);
      rig.store.acceptDeviceValue(p);
      expect(rig.store.stateOf(p), ParameterSyncState.confirmed);
      expect(rig.store.entry(p).target, isNull);
      rig.close();
    });
  });

  test('older platform: priorities (no single command) go through a verified state import', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final values = <DeviceParameter, Object>{
        DeviceParameter.priorityFirst(1): 2,
        DeviceParameter.prioritySecond(1): 0,
        DeviceParameter.priorityBackup(1): 1,
        DeviceParameter.priorityThreshold(1): -40,
      };
      final before = Uint8List.fromList(rig.amp().image);
      final r = rig.run(rig.ctl.setAll(values), time: const Duration(minutes: 1));
      expect(r.ok, isTrue, reason: '$r');
      expect(r.verified, isTrue);
      expect(r.path, WritePath.stateImport);
      expect(rig.amp().importsApplied, 1);
      expect(rig.amp().outputModeCommands, 0);
      final img = rig.amp().image;
      for (final e in values.entries) {
        expect(e.key.holds(img, e.value), isTrue, reason: '${e.key}');
        expect(rig.store.stateOf(e.key), ParameterSyncState.confirmed);
      }
      // Nothing else changed.
      for (final p in DeviceParameter.all.where((p) => !values.containsKey(p))) {
        expect(p.differs(before, img), isFalse, reason: '$p');
      }
      // The import rewrote the peak limiters: active ones are unverified.
      expect(r.apply!.limiters!.peakUnverifiedChannels, [0, 1, 2, 3]);
      for (var ch = 0; ch < 4; ch++) {
        expect(
          rig.store.stateOf(DeviceParameter.limiter(ParameterKind.peakThreshold, ch)),
          ParameterSyncState.unverified,
        );
      }
      expect(r.externalChanges, isEmpty);
      rig.close();
    });
  });

  test(
    'older platform: source, names, gain matching, rotary lock and bridge by single command',
    () {
      fakeAsync((async) {
        final rig = Rig(async);
        final values = <DeviceParameter, Object>{
          DeviceParameter.source(1): 2,
          DeviceParameter.sourceName(1): 'AES 1',
          DeviceParameter.speakerName(3): 'Fill R',
          DeviceParameter.gainMatchingLevel(1, 2): -3.0,
          DeviceParameter.gainMatchingDelay(1, 2): 0.75,
          DeviceParameter.analogInput(1): 3,
          DeviceParameter.rotaryLock: true,
          DeviceParameter.bridge(0): 1,
        };
        for (final p in values.keys) {
          expect(rig.ctl.writePathOf(p), WritePath.singleCommand, reason: '$p');
        }
        final r = rig.run(rig.ctl.setAll(values), time: const Duration(minutes: 1));
        expect(r.ok, isTrue, reason: '$r');
        expect(r.verified, isTrue);
        expect(r.path, WritePath.singleCommand);
        expect(rig.amp().importsApplied, 0);
        final img = rig.amp().image;
        for (final e in values.entries) {
          expect(e.key.holds(img, e.value), isTrue, reason: '${e.key}');
          expect(rig.store.stateOf(e.key), ParameterSyncState.confirmed);
        }
        expect(() => rig.ctl.set(DeviceParameter.sceneName, 'x'), throwsArgumentError);
        rig.close();
      });
    },
  );
  test('state import with nothing to change sends nothing', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final r = rig.run(rig.ctl.set(DeviceParameter.source(0), 0));
      expect(r.ok, isTrue);
      expect(rig.amp().importsApplied, 0);
      expect(rig.sentWithFunction(FunctionCode.sync), greaterThan(0)); // reads only
      expect(rig.amp().applied.where((a) => a.header.function == FunctionCode.sync), isEmpty);
      rig.close();
    });
  });

  test('changes made on the device are detected by the next read', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final changes = <ExternalChange>[];
      rig.store.externalChanges.listen(changes.add);
      expect(rig.run(rig.ctl.refresh()), isEmpty, reason: 'first read only fills the model');
      // Front-panel encoder turns output 2 down and unmutes input 4.
      final vol = DeviceParameter.volume(1, ChannelIo.output);
      final mute = DeviceParameter.mute(3, ChannelIo.input);
      vol.writeInto(rig.amp().image, -18.0);
      mute.writeInto(rig.amp().image, false);
      final found = rig.run(rig.ctl.refresh());
      expect(found.map((c) => c.parameter), unorderedEquals([vol, mute]));
      expect(changes, hasLength(2));
      final c = found.firstWhere((c) => c.parameter == vol);
      expect((c.oldValue, c.newValue, c.origin), (0.0, -18.0, ChangeOrigin.readBack));
      expect(rig.store.stateOf(vol), ParameterSyncState.changedOnDevice);
      expect(rig.store.valueOf(vol), -18.0);
      // Highlight only; then it counts as confirmed. Nothing is written back.
      async.elapse(const Duration(seconds: 5));
      expect(rig.store.stateOf(vol), ParameterSyncState.confirmed);
      expect(rig.amp().applied, isEmpty);
      rig.close();
    });
  });

  test('a change on the device just before an own write is reported, not hidden', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.run(rig.ctl.refresh());
      final other = DeviceParameter.delay(0, ChannelIo.output);
      other.writeInto(rig.amp().image, 7.5);
      final r = rig.run(rig.ctl.set(DeviceParameter.volume(0, ChannelIo.output), -3.0));
      expect(r.ok, isTrue);
      expect(r.externalChanges.map((c) => c.parameter), [other]);
      expect(rig.store.stateOf(other), ParameterSyncState.changedOnDevice);
      rig.close();
    });
  });

  test('idle re-read every 10 s finds external changes', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final changes = <ExternalChange>[];
      rig.store.externalChanges.listen(changes.add);
      rig.ctl.startIdleRefresh();
      async.elapse(const Duration(seconds: 11));
      expect(rig.store.image, isNotNull);
      DeviceParameter.polarity(2).writeInto(rig.amp().image, true);
      async.elapse(const Duration(seconds: 10));
      expect(changes.map((c) => c.parameter), [DeviceParameter.polarity(2)]);
      rig.ctl.stopIdleRefresh();
      rig.close();
    });
  });

  test('change notices update the model at once and are confirmed by a re-read', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.run(rig.ctl.refresh());
      final changes = <ExternalChange>[];
      rig.store.externalChanges.listen(changes.add);
      // Another controller sets output 2 volume (link mask: outputs 2 and 3).
      final cmd = const ParameterCommands().volume(1, ChannelIo.output, -12.0);
      final notice = Command(
        function: cmd.function,
        status: cmd.status,
        channel: 1,
        link: 0x6,
        io: cmd.io,
        body: cmd.body,
      );
      DeviceParameter.volume(1, ChannelIo.output).writeInto(rig.amp().image, -12.0);
      DeviceParameter.volume(2, ChannelIo.output).writeInto(rig.amp().image, -12.0);
      rig.amp().sendUnsolicited(notice);
      async.elapse(const Duration(milliseconds: 100));
      expect(changes.map((c) => c.parameter), [
        DeviceParameter.volume(1, ChannelIo.output),
        DeviceParameter.volume(2, ChannelIo.output),
      ]);
      expect(changes.every((c) => c.origin == ChangeOrigin.notice), isTrue);
      expect(rig.store.valueOf(DeviceParameter.volume(2, ChannelIo.output)), -12.0);
      final reads = rig.sentWithFunction(FunctionCode.sync);
      async.elapse(const Duration(seconds: 2));
      expect(rig.sentWithFunction(FunctionCode.sync), greaterThan(reads));
      expect(changes, hasLength(2), reason: 'the re-read finds nothing new');
      rig.close();
    });
  });

  test("another controller's import notice triggers a re-read", () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.run(rig.ctl.refresh());
      final changes = <ExternalChange>[];
      rig.store.externalChanges.listen(changes.add);
      DeviceParameter.speakerName(0).writeInto(rig.amp().image, 'Top L');
      rig.amp().sendUnsolicited(
        Command(function: FunctionCode.promptMessage, status: CommandStatus.write),
      );
      async.elapse(const Duration(seconds: 3));
      expect(changes.map((c) => c.parameter), [DeviceParameter.speakerName(0)]);
      rig.close();
    });
  });

  test('decodeNotice covers every single-command code', () {
    const c = ParameterCommands();
    final cases = <(Command, DeviceParameter, Object)>[
      (c.volume(0, ChannelIo.input, -2), DeviceParameter.volume(0, ChannelIo.input), -2.0),
      (c.mute(1, ChannelIo.output, muted: true), DeviceParameter.mute(1, ChannelIo.output), true),
      (c.delay(2, ChannelIo.output, 3), DeviceParameter.delay(2, ChannelIo.output), 3.0),
      (c.polarity(3, inverted: true), DeviceParameter.polarity(3), true),
      (
        c.channelBypass(0, ChannelIo.output, bypassed: true),
        DeviceParameter.channelBypass(0, ChannelIo.output),
        true,
      ),
      (c.noiseGate(1, enabled: false), DeviceParameter.noiseGate(1), false),
      (c.load(2, 16), DeviceParameter.load(2), 16.0),
      (c.standby(standby: true), DeviceParameter.standby, true),
      (c.rotaryLock(locked: true), DeviceParameter.rotaryLock, true),
      (c.source(2, 1), DeviceParameter.source(2), 1),
      (c.analogInput(3, 2), DeviceParameter.analogInput(3), 2),
      (c.sourceName(0, 'Mic'), DeviceParameter.sourceName(0), 'Mic'),
      (c.speakerName(1, 'Top'), DeviceParameter.speakerName(1), 'Top'),
    ];
    for (final (cmd, p, v) in cases) {
      final d = ParameterController.decodeNotice(cmd.header, cmd.body);
      expect(d, [(p, v)], reason: '$p');
    }
    final m = c.matrix(1, 3, gainDb: -5, muted: true);
    expect(ParameterController.decodeNotice(m.header, m.body), [
      (DeviceParameter.matrixGain(1, 3), -5.0),
      (DeviceParameter.matrixMute(1, 3), true),
    ]);
    final pr = c.priorities(2, first: 0, second: 1, backup: 2, threshold: -30);
    expect(ParameterController.decodeNotice(pr.header, pr.body), [
      (DeviceParameter.priorityFirst(2), 0),
      (DeviceParameter.prioritySecond(2), 1),
      (DeviceParameter.priorityBackup(2), 2),
      (DeviceParameter.priorityThreshold(2), -30),
    ]);
    final gm = c.gainMatching(1, 2, levelDb: -4, delayMs: 0.5);
    expect(ParameterController.decodeNotice(gm.header, gm.body), [
      (DeviceParameter.gainMatchingLevel(1, 2), -4.0),
      (DeviceParameter.gainMatchingDelay(1, 2), 0.5),
    ]);
  });

  test('invalid or unsupported writes are refused before anything is sent', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final ctl = rig.ctl;
      expect(
        () => ctl.set(DeviceParameter.volume(0, ChannelIo.output), double.nan),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ctl.set(DeviceParameter.delay(0, ChannelIo.output), 5000.0),
        throwsA(isA<ValidationException>()),
      );
      expect(() => ctl.set(DeviceParameter.source(0), 7), throwsA(isA<ValidationException>()));
      expect(
        () => ctl.set(DeviceParameter.sourceName(0), 'Ünicode'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ctl.set(DeviceParameter.mute(0, ChannelIo.input), 1),
        throwsA(isA<ValidationException>()),
      );
      expect(() => ctl.set(DeviceParameter.outputMode(0), 1), throwsArgumentError);
      expect(
        () => ctl.setAll({
          DeviceParameter.volume(0, ChannelIo.output): -1.0,
          DeviceParameter.source(0): 1,
        }),
        throwsArgumentError,
      );
      async.elapse(const Duration(seconds: 1));
      expect(rig.net.clientLog, isEmpty);
      rig.close();
    });
  });

  test('preset save and clearing the names are verified by the slot directory', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final s = rig.run(rig.ctl.savePreset(4, 'Show A'));
      expect((s.acknowledged, s.verified, s.ok), (true, true, true));
      expect(s.directory![4].name, 'Show A');
      expect(rig.amp().presetSlots.keys, [4]);
      final d = rig.run(rig.ctl.clearPresetNames());
      expect((d.acknowledged, d.verified), (true, true));
      expect(d.directory!.used, isEmpty);
      // Like the emulator: names go, slot data stays.
      expect(rig.amp().presetSlots.keys, [4]);
      expect(() => rig.ctl.savePreset(1, 'x' * 40), throwsA(isA<ValidationException>()));
      expect(() => rig.ctl.savePreset(24, 'x'), throwsA(isA<ValidationException>()));
      rig.close();
    });
  });

  test('newer platform: own single commands, verified; fields without one are refused', () {
    fakeAsync((async) {
      final net = SimNetwork(seed: 1, loss: 0.1);
      final amp = net.addAmp('10.0.9.99', newerPlatform: true);
      final router = DeviceRouter(net);
      final a = V119Adapter(
        router.session(const DeviceAddress('10.0.9.99')),
        DeviceIdentity.parse(SimulatedAmp.simNameNewer),
      );
      final c = ParameterController(a);
      final results = <ParameterWriteResult>[];
      Future<void> run(Map<DeviceParameter, Object> v) async => results.add(await c.setAll(v));
      run({DeviceParameter.speakerName(1): 'Top L'});
      run({DeviceParameter.sourceName(2): 'Mic 3'});
      run({DeviceParameter.rotaryLock: true});
      run({DeviceParameter.source(0): 3});
      run({DeviceParameter.analogInput(1): 2});
      run({DeviceParameter.prioritySecond(3): 1, DeviceParameter.priorityThreshold(3): -40});
      run({
        DeviceParameter.gainMatchingLevel(0, 1): -3.5,
        DeviceParameter.gainMatchingDelay(0, 1): 1.25,
      });
      run({DeviceParameter.deq(ParameterKind.deqAttack, 2, 3): 50});
      run({
        DeviceParameter.deq(ParameterKind.deqPoints, 2, 1): [-10.0, -20.0, -30.0, -40.0],
      });
      run({DeviceParameter.deq(ParameterKind.deqBypass, 2): false});
      async.elapse(const Duration(seconds: 60));
      expect(results, hasLength(10));
      for (final r in results) {
        expect(r.ok, isTrue, reason: '$r');
        expect(r.path, WritePath.singleCommand);
      }
      final img = amp.image;
      expect(DeviceParameter.speakerName(1).decode(img), 'Top L');
      expect(DeviceParameter.rotaryLock.decode(img), isTrue);
      expect(DeviceParameter.source(0).decode(img), 3);
      expect(DeviceParameter.analogInput(1).decode(img), 2);
      expect(DeviceParameter.prioritySecond(3).decode(img), 1);
      expect(DeviceParameter.priorityThreshold(3).decode(img), -40);
      expect(DeviceParameter.gainMatchingDelay(0, 1).decode(img), 1.25);
      expect(DeviceParameter.deq(ParameterKind.deqAttack, 2, 3).decode(img), 50);
      // Band 3 of channel 2 only; channel 3's block is untouched.
      expect(DeviceParameter.deq(ParameterKind.deqAttack, 3, 0).decode(img), 0);
      expect(amp.importsApplied, 0, reason: 'no import for single-command fields');
      // Priority bytes and gain matching halves travel in one command each.
      final sent = [for (final x in amp.applied) x.header.function];
      expect(sent.where((f) => f == FunctionCode.priorities), hasLength(1));
      expect(sent.where((f) => f == FunctionCode.gainMatching), hasLength(1));
      // Fields the platform's import does not take and that have no single
      // command are refused, not sent.
      ParameterWriteResult? scene;
      c.set(DeviceParameter.sceneName, 'x').then((x) => scene = x);
      async.elapse(const Duration(seconds: 30));
      expect(scene!.ok, isFalse);
      expect(scene!.error, contains('sceneName'));
      // The analog input, DEQ band and priority values are checked first.
      expect(() => c.set(DeviceParameter.analogInput(0), 4), throwsA(isA<ValidationException>()));
      expect(
        () => c.set(DeviceParameter.deq(ParameterKind.deqHold, 0, 0), 501),
        throwsA(isA<ValidationException>()),
      );
      expect(() => DeviceParameter.deq(ParameterKind.deqHold, 0, 4), throwsRangeError);
      // Read-only on every platform.
      expect(() => c.set(DeviceParameter.amplifierGain(0), 30.0), throwsArgumentError);
      expect(
        () => c.set(DeviceParameter.deq(ParameterKind.deqCrossover, 0, 0), 100.0),
        throwsArgumentError,
      );
      c.close();
      router.close();
      async.flushMicrotasks();
    });
  });

  test('older platform keeps the import path for priorities and never sends newer commands', () {
    fakeAsync((async) {
      final rig = Rig(async);
      expect(rig.ctl.writePathOf(DeviceParameter.prioritySecond(0)), WritePath.stateImport);
      expect(rig.ctl.writePathOf(DeviceParameter.analogInput(0)), WritePath.singleCommand);
      expect(
        () => rig.ctl.set(DeviceParameter.deq(ParameterKind.deqAttack, 0, 0), 10),
        throwsArgumentError,
      );
      rig.close();
      async.flushMicrotasks();
    });
  });
}

void bandWriteTests() {
  const peak = FilterBand(type: 0, enabled: true, gainDb: 4.5, freqHz: 250, q: 1.4);

  test('filter bands: only differing fields are sent, values before the type', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final p = DeviceParameter.filterBand(1, ChannelIo.output, 3);
      final r = rig.run(rig.ctl.set(p, peak));
      expect(r.ok, isTrue, reason: '$r');
      expect(p.decode(rig.amp().image), peak);
      expect(rig.store.stateOf(p), ParameterSyncState.confirmed);
      // freq + boost (33), Q (34), then the type (30) switching it on.
      final sent = (rig.net.clientLog[hostOf(0)] ?? const [])
          .where((d) => d.length > 11 && d[10] == 0x55 && d[11] >= 30 && d[11] <= 34)
          .map((d) => d[11])
          .toList();
      expect(sent, [FunctionCode.filterFreqBoost, FunctionCode.filterQ, FunctionCode.filterType]);
      // Gain only.
      final g = rig.run(
        rig.ctl.set(p, const FilterBand(type: 0, enabled: true, gainDb: -2, freqHz: 250, q: 1.4)),
      );
      expect(g.ok, isTrue);
      expect(rig.sentWithFunction(FunctionCode.filterBoost), 1);
      expect(rig.sentWithFunction(FunctionCode.filterType), 1);
      // Other slots untouched.
      expect(rig.amp().state.band(1, ChannelIo.output, highPassSlot), SimulatedAmp.initialBand(0));
      rig.close();
    });
  });

  test('filter bands: a drag sends at most one waiting write, the last value wins', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final p = DeviceParameter.filterBand(0, ChannelIo.input, 2);
      final results = <ParameterWriteResult>[];
      for (var i = 0; i < 40; i++) {
        rig.ctl
            .set(p, FilterBand(type: 0, enabled: true, gainDb: i / 4, freqHz: 200.0 + i * 10, q: 1))
            .then(results.add);
      }
      async.elapse(const Duration(seconds: 3));
      expect(results, hasLength(40));
      expect(results.every((r) => r.ok), isTrue);
      expect(rig.ctl.coalescedWrites, greaterThanOrEqualTo(38));
      expect(
        p.decode(rig.amp().image),
        const FilterBand(type: 0, enabled: true, gainDb: 39 / 4, freqHz: 590, q: 1),
      );
      rig.close();
    });
  });

  test('filter bands: a clamped gain is deviating with both values', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.amp().clampFilterGainAboveDb = 6;
      final p = DeviceParameter.filterBand(2, ChannelIo.output, 5);
      final want = const FilterBand(type: 0, enabled: true, gainDb: 12, freqHz: 1000, q: 2);
      final r = rig.run(rig.ctl.set(p, want), time: const Duration(minutes: 1));
      expect(r.ok, isFalse);
      expect((r.deviating[p] as FilterBand).gainDb, 6);
      expect(rig.store.stateOf(p), ParameterSyncState.deviating);
      expect(rig.store.entry(p).target, want);
      rig.close();
    });
  });

  test('HP/LP slots keep the stored Q: no Q command, no false difference (E2E-1)', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.run(rig.ctl.refresh());
      final hp = DeviceParameter.filterBand(1, ChannelIo.output, highPassSlot);
      SdImageV118.writeBand(
        rig.amp().image,
        1,
        ChannelIo.output,
        highPassSlot,
        const FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 20, q: 0),
      );
      rig.run(rig.ctl.refresh());
      final r = rig.run(
        rig.ctl.set(hp, const FilterBand(type: 1, enabled: true, gainDb: 0, freqHz: 45, q: 0.707)),
      );
      expect(r.ok, isTrue, reason: '$r');
      expect(rig.sentWithFunction(FunctionCode.filterQ), 0);
      final b = rig.ctl.store.valueOf(hp)! as FilterBand;
      expect((b.type, b.enabled, b.freqHz, b.q), (1, true, 45.0, 0.0));
      rig.close();
    });
  });

  test('filter bands: limits checked on changed fields only', () {
    fakeAsync((async) {
      final rig = Rig(async);
      rig.run(rig.ctl.refresh());
      final hp = DeviceParameter.filterBand(0, ChannelIo.output, highPassSlot);
      // The device state may hold Q = 0 on HP/LP; a frequency change keeps it.
      SdImageV118.writeBand(
        rig.amp().image,
        0,
        ChannelIo.output,
        highPassSlot,
        const FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 38, q: 0),
      );
      rig.run(rig.ctl.refresh());
      final ok = rig.run(
        rig.ctl.set(hp, const FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 45, q: 0)),
      );
      expect(ok.ok, isTrue, reason: '$ok');
      expect(rig.sentWithFunction(FunctionCode.filterQ), 0);
      expect(
        () => rig.ctl.set(hp, const FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 5, q: 0)),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () =>
            rig.ctl.set(hp, const FilterBand(type: 11, enabled: true, gainDb: 0, freqHz: 45, q: 0)),
        throwsA(isA<ValidationException>()),
      );
      rig.close();
    });
  });
}
