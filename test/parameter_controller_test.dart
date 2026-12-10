// Parameter controller against SIMULATED amps on a lossy virtual network
// (see test/support). Proves the controller's logic (verified writes, the
// state-import workaround, change detection) against our model of the
// device only. Change notices are modelled from static analysis of the
// newer platform and were never observed with two controllers.

import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'support/sim_network.dart';
import 'support/simulated_amp.dart';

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

  test('values without a single command go through a verified state import', () {
    fakeAsync((async) {
      final rig = Rig(async);
      final values = <DeviceParameter, Object>{
        DeviceParameter.source(1): 2,
        DeviceParameter.sourceName(1): 'AES 1',
        DeviceParameter.speakerName(3): 'Fill R',
        DeviceParameter.gainMatchingLevel(1, 2): -3.0,
        DeviceParameter.gainMatchingDelay(1, 2): 0.75,
        DeviceParameter.priorityFirst(1): 2,
        DeviceParameter.prioritySecond(1): 0,
        DeviceParameter.priorityBackup(1): 1,
        DeviceParameter.priorityThreshold(1): -40,
        DeviceParameter.rotaryLock: true,
        DeviceParameter.bridge(0): 1,
        DeviceParameter.sceneName: 'Show A',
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

  test('newer platform: state-import parameters go through its verified import', () {
    fakeAsync((async) {
      final net = SimNetwork(seed: 1, loss: 0.1);
      net.addAmp('10.0.9.99', newerPlatform: true);
      final router = DeviceRouter(net);
      final a = V119Adapter(
        router.session(const DeviceAddress('10.0.9.99')),
        DeviceIdentity.parse(SimulatedAmp.simNameNewer),
      );
      final c = ParameterController(a);
      ParameterWriteResult? r;
      c.set(DeviceParameter.speakerName(1), 'Top L').then((x) => r = x);
      async.elapse(const Duration(seconds: 60));
      expect(r!.ok, isTrue, reason: '$r');
      expect(r!.path, WritePath.stateImport);
      // Fields the platform's import does not take are refused, not sent.
      ParameterWriteResult? lock;
      c.set(DeviceParameter.rotaryLock, true).then((x) => lock = x);
      async.elapse(const Duration(seconds: 30));
      expect(lock!.ok, isFalse);
      expect(lock!.error, contains('rotaryLock'));
      c.close();
      router.close();
      async.flushMicrotasks();
    });
  });
}
