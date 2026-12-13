// FIR load / read-back / remove, preset files with FIR and the scene
// directory through the v118 adapter, against SIMULATED amps on a lossy
// virtual network (see test/support). The simulation follows our v118
// emulator probes (8.24 rounding and wrap, status 6 ignored, "Null" names,
// operation 3 clears every name). Proves the adapter's logic against that
// model only, not against real hardware.

import 'dart:math';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

import 'support/preset_fixture.dart';

const int ampCount = 4;
const int seeds = 10;
String hostOf(int i) => '10.0.8.${11 + i}';

final DeviceIdentity simIdentity = DeviceIdentity.parse(SimulatedAmp.simName);

class Rig {
  Rig(this.async, {int seed = 1, double loss = 0, int amps = 1})
    : net = SimNetwork(seed: seed, loss: loss) {
    for (var i = 0; i < amps; i++) {
      net.addAmp(hostOf(i), ampSeed: seed * 100 + i);
    }
    router = DeviceRouter(net);
    adapters = [
      for (var i = 0; i < amps; i++)
        V118Adapter(router.session(DeviceAddress(hostOf(i))), simIdentity),
    ];
  }

  final FakeAsync async;
  final SimNetwork net;
  late final DeviceRouter router;
  late final List<V118Adapter> adapters;

  SimulatedAmp amp([int i = 0]) => net.amps[hostOf(i)]!;
  V118Adapter get adapter => adapters.first;

  int sent(int fn, {int? status, int i = 0}) => (net.clientLog[hostOf(i)] ?? const [])
      .where(
        (d) => d.length > 12 && d[10] == 0x55 && d[11] == fn && (status == null || d[12] == status),
      )
      .length;

  T run<T>(Future<T> f, {Duration time = const Duration(seconds: 30)}) {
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
    router.close();
    async.flushMicrotasks();
  }
}

FirFilter testFir(int seed, [String? name]) {
  final r = Random(seed);
  return FirFilter(
    name: name ?? 'FIR $seed',
    taps: [for (var i = 0; i < 512; i++) (r.nextDouble() - 0.5) * exp(-i / 50)],
  );
}

int outMuteOffset(int ch) => SdImageV118.channelBase + ch * SdImageV118.channelStride + 48;

void unmuteAll(SimulatedAmp amp) {
  for (var ch = 0; ch < 4; ch++) {
    amp.image[outMuteOffset(ch)] = 1;
  }
}

void main() {
  group('FIR', () {
    test('loads verify on 4 amps with 15 % loss and jitter (10 seeds)', () {
      for (var seed = 1; seed <= seeds; seed++) {
        fakeAsync((async) {
          final rig = Rig(async, seed: seed, loss: 0.15, amps: ampCount);
          final results = <FirWriteResult>[];
          for (var i = 0; i < ampCount; i++) {
            unmuteAll(rig.amp(i));
            rig.adapters[i].loadFir(i % 4, testFir(seed * 10 + i)).then(results.add);
          }
          async.elapse(const Duration(seconds: 60));
          expect(results.length, ampCount, reason: 'seed $seed');
          for (var i = 0; i < ampCount; i++) {
            final r = results.firstWhere((x) => x.channel == i % 4);
            expect(r.ok, isTrue, reason: 'seed $seed amp $i: $r');
            expect(r.comparison!.maxError, lessThan(1e-7));
            expect(r.mutedForTransfer, isTrue);
            final amp = rig.amp(i);
            expect(amp.firs[i % 4].name, 'FIR ${seed * 10 + i}');
            expect(amp.image[outMuteOffset(i % 4)], 1, reason: 'mute restored');
            // Loading never touches the bypass (factory: bypassed).
            expect(amp.image[outMuteOffset(i % 4) - 48 + 368], 0);
          }
          rig.close();
        });
      }
    });

    test('mute order: mute, load, read back, unmute', () {
      fakeAsync((async) {
        final rig = Rig(async);
        unmuteAll(rig.amp());
        final r = rig.run(rig.adapter.loadFir(2, testFir(1)));
        expect(r.ok, isTrue, reason: '$r');
        final cmds = rig.amp().applied.map((a) => (a.header.function, a.body.length)).toList();
        expect(cmds, [
          (FunctionCode.mute, 1),
          (FunctionCode.fir, FirFilter.blockSize),
          (FunctionCode.mute, 1),
        ]);
        expect(rig.amp().applied.first.body.single, 0, reason: 'muted');
        expect(rig.amp().applied.last.body.single, 1, reason: 'unmuted');
        rig.close();
      });
    });

    test('an output that is already muted stays muted and is not touched', () {
      fakeAsync((async) {
        final rig = Rig(async);
        rig.amp().image[outMuteOffset(1)] = 0;
        final r = rig.run(rig.adapter.loadFir(1, testFir(2)));
        expect((r.ok, r.mutedForTransfer), (true, false));
        expect(rig.sent(FunctionCode.mute), 0);
        rig.close();
      });
    });

    test('muting can be switched off', () {
      fakeAsync((async) {
        final rig = Rig(async);
        unmuteAll(rig.amp());
        final r = rig.run(rig.adapter.loadFir(0, testFir(3), muteDuringTransfer: false));
        expect((r.ok, r.mutedForTransfer), (true, false));
        expect(rig.sent(FunctionCode.mute), 0);
        rig.close();
      });
    });

    test('a wrong read-back is sent again; a lasting one is reported, never ok', () {
      fakeAsync((async) {
        final rig = Rig(async);
        rig.amp().corruptNextFirLoads = 1;
        final r = rig.run(rig.adapter.loadFir(0, testFir(4)));
        expect((r.ok, r.attempts), (true, 2));

        rig.amp().corruptNextFirLoads = 99;
        final bad = rig.run(rig.adapter.loadFir(0, testFir(5)));
        expect(bad.ok, isFalse);
        expect(bad.attempts, 3);
        expect(bad.comparison!.differingTaps, [100]);
        expect(bad.error, contains('differs'));
        rig.close();
      });
    });

    test('remove loads the unit impulse (workaround, no status 6 on v118)', () {
      fakeAsync((async) {
        final rig = Rig(async);
        rig.run(rig.adapter.loadFir(3, testFir(6)));
        final r = rig.run(rig.adapter.removeFir(3));
        expect(r.ok, isTrue, reason: '$r');
        expect(r.workaround, isNotNull);
        expect(rig.amp().firs[3].isUnitImpulse, isTrue);
        expect(rig.amp().firs[3].name, '---');
        expect(rig.amp().firRemoveRequests, 0);
        rig.close();
      });
    });

    test('read returns name, taps and bypass; bypass is a verified parameter', () {
      fakeAsync((async) {
        final rig = Rig(async);
        rig.amp().image[SdImageV118.channelBase + 368] = 1;
        final before = rig.run(rig.adapter.readFir(0));
        expect(before.ok, isTrue);
        expect(
          (before.filter!.name, before.filter!.isUnitImpulse, before.bypassed),
          ('---', true, true),
        );

        final ctl = ParameterController(
          rig.adapter,
          store: ParameterStore(now: () => async.elapsed),
        );
        final p = DeviceParameter.firBypass(0);
        expect(p.writePath, WritePath.singleCommand);
        final w = rig.run(ctl.set(p, false));
        expect(w.ok, isTrue, reason: '$w');
        expect(rig.amp().image[SdImageV118.channelBase + 368], 0);
        expect(rig.run(rig.adapter.readFir(0)).bypassed, isFalse);
        ctl.close();
        rig.close();
      });
    });

    test('invalid filters and channels send nothing', () {
      fakeAsync((async) {
        final rig = Rig(async);
        final bad = FirFilter(name: 'x', taps: [200, ...List.filled(511, 0.0)]);
        expect(() => rig.adapter.loadFir(0, bad), throwsA(isA<ValidationException>()));
        expect(() => rig.adapter.loadFir(4, testFir(1)), throwsA(isA<ValidationException>()));
        async.elapse(const Duration(seconds: 1));
        expect(rig.net.clientLog, isEmpty);
        rig.close();
      });
    });
  });

  group('preset files', () {
    test('export with FIR, import into another amp with FIR, all verified', () {
      fakeAsync((async) {
        final rig = Rig(async, amps: 2, loss: 0.15, seed: 4);
        final src = rig.adapters[0];
        for (var ch = 0; ch < 4; ch++) {
          rig.run(src.loadFir(ch, testFir(20 + ch)));
        }
        final file = rig.run(src.exportPresetFile());
        expect((file.form, file.hasFir), (PresetFileForm.stateWithFir, true));
        final bytes = file.encode();
        expect(bytes.length, 2232 + 4 * 2080 + 16);

        unmuteAll(rig.amp(1));
        final r = rig.run(
          rig.adapters[1].importPreset(bytes, applyFir: true),
          time: const Duration(seconds: 90),
        );
        expect(r.ok, isTrue, reason: '$r');
        expect(r.firResults!.length, 4);
        for (var ch = 0; ch < 4; ch++) {
          expect(rig.amp(1).firs[ch].name, 'FIR ${20 + ch}');
        }
        rig.close();
      });
    });

    test('FIR blocks are only applied when asked', () {
      fakeAsync((async) {
        final rig = Rig(async);
        final state = PresetV118Codec.encode(buildTestPreset());
        final bytes = PresetFile(
          state: state,
          firs: [for (var ch = 0; ch < 4; ch++) testFir(ch)],
        ).encode();
        final r = rig.run(rig.adapter.importPreset(bytes));
        expect(r.ok, isTrue, reason: '$r');
        expect(r.firResults, isNull);
        expect(rig.amp().firLoads, 0);
        expect(
          () => rig.adapter.importPreset(state, applyFir: true),
          throwsA(isA<ValidationException>()),
        );
        rig.close();
      });
    });

    test('a newer-platform state is refused before anything is sent', () {
      fakeAsync((async) {
        final rig = Rig(async);
        final v119 = Uint8List(2687)..setRange(0, 2232, PresetV118Codec.encode(buildTestPreset()));
        expect(() => rig.adapter.importPreset(v119), throwsA(isA<ValidationException>()));
        final badFir = PresetFile(
          state: PresetV118Codec.encode(buildTestPreset()),
          firs: [
            for (var ch = 0; ch < 4; ch++)
              FirFilter(name: 'x', taps: [ch == 2 ? double.nan : 1.0, ...List.filled(511, 0.0)]),
          ],
        ).encode();
        expect(
          () => rig.adapter.importPreset(badFir, applyFir: true),
          throwsA(isA<ValidationException>()),
        );
        async.elapse(const Duration(seconds: 1));
        expect(rig.net.clientLog, isEmpty);
        rig.close();
      });
    });
  });

  group('scenes', () {
    test('directory, save and clear names, verified under 15 % loss', () {
      for (var seed = 1; seed <= seeds; seed++) {
        fakeAsync((async) {
          final rig = Rig(async, seed: seed, loss: 0.15);
          expect(rig.run(rig.adapter.readSceneDirectory()).used, isEmpty);
          final s = rig.run(rig.adapter.savePreset(5, 'Show $seed'));
          expect(s.ok, isTrue, reason: 'seed $seed: $s');
          final d = rig.run(rig.adapter.readSceneDirectory());
          expect(d.used.map((x) => (x.index, x.name)), [(5, 'Show $seed')]);
          final c = rig.run(rig.adapter.clearPresetNames());
          expect(c.ok, isTrue, reason: 'seed $seed: $c');
          rig.close();
        });
      }
    });

    test('directory reads always carry the operation byte', () {
      fakeAsync((async) {
        final rig = Rig(async);
        rig.run(rig.adapter.readSceneDirectory());
        final reads = rig.net.clientLog[hostOf(0)]!
            .where((d) => d.length > 12 && d[11] == FunctionCode.preset && d[12] == 2)
            .toList();
        expect(reads, isNotEmpty);
        // 10 transport + 10 header + 34 body + 3 checksum
        expect(reads.every((d) => d.length == 57 && d[20] == 0), isTrue);
        rig.close();
      });
    });

    test('recall of an empty slot is refused without sending the recall', () {
      fakeAsync((async) {
        final rig = Rig(async);
        final r = rig.run(rig.adapter.recallPreset(3));
        expect(r.ok, isFalse);
        expect(r.recallSent, isFalse);
        expect(r.error, contains('empty'));
        expect(rig.amp().recalls, 0);
        expect(() => rig.adapter.recallPreset(24), throwsA(isA<ValidationException>()));
        rig.close();
      });
    });

    test('save, change, recall restores the saved state and the scene name', () {
      fakeAsync((async) {
        final rig = Rig(async);
        final amp = rig.amp();
        final vol = SdImageV118.channelBase + 44;
        ByteData.sublistView(amp.image).setFloat32(vol, -3, Endian.little);
        expect(rig.run(rig.adapter.savePreset(1, 'Main')).ok, isTrue);
        ByteData.sublistView(amp.image).setFloat32(vol, -20, Endian.little);
        final r = rig.run(rig.adapter.recallPreset(1));
        expect(r.recallSent, isTrue);
        expect(r.error, isNull, reason: '$r');
        expect(ByteData.sublistView(amp.image).getFloat32(vol, Endian.little), -3);
        expect(String.fromCharCodes(amp.image.sublist(2160, 2164)), 'Main');
        rig.close();
      });
    });
  });
}
