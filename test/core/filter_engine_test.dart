import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/sim_network.dart';

const off = FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 1000, q: 1.41);

void main() {
  group('validation', () {
    const limits = FilterLimits();
    for (final bad in [
      const BandTarget(freqHz: double.nan),
      const BandTarget(freqHz: double.infinity),
      const BandTarget(freqHz: 0),
      const BandTarget(freqHz: 30000),
      const BandTarget(gainDb: double.nan),
      const BandTarget(gainDb: 40),
      const BandTarget(q: 0),
      const BandTarget(q: -1),
      const BandTarget(type: -1),
    ]) {
      test('rejects $bad', () {
        expect(() => limits.validate(bad, slot: 1), throwsA(isA<ValidationException>()));
      });
    }
    test('accepts sane values', () {
      limits.validate(const BandTarget(freqHz: 80, gainDb: 6, q: 0.7, type: 1), slot: 1);
    });
  });

  group('delta planning', () {
    List<int> fns(List<Command> c) => c.map((x) => x.function).toList();

    test('a shelf never gets a Q that is too high for its gain on the way', () {
      List<int> plan(FilterBand from, BandTarget to) =>
          fns(planBandDelta(channel: 0, io: ChannelIo.input, slot: 3, current: from, target: to));
      const peak = FilterBand(type: 0, enabled: true, gainDb: 6, freqHz: 1000, q: 5);
      const shelf = FilterBand(type: 1, enabled: true, gainDb: 0, freqHz: 1000, q: 1);
      final type = FilterCommands.type(
        channel: 0,
        io: ChannelIo.input,
        slot: 3,
        rawType: 0,
      ).function;
      final q = FilterCommands.q(channel: 0, io: ChannelIo.input, slot: 3, q: 1).function;
      final gain = FilterCommands.boost(
        channel: 0,
        io: ChannelIo.input,
        slot: 3,
        gainDb: 1,
      ).function;
      expect(plan(peak, const BandTarget(type: 1, q: 1.25)), [q, type]);
      expect(plan(shelf, const BandTarget(type: 0, q: 5)), [type, q]);
      expect(plan(shelf, const BandTarget(gainDb: 6, q: 0.5)), [q, gain]);
      expect(plan(shelf, const BandTarget(gainDb: 6, q: 1.25)), [gain, q]);
    });

    test('no commands when nothing differs', () {
      final c = planBandDelta(
        channel: 0,
        io: ChannelIo.input,
        slot: 3,
        current: off,
        target: const BandTarget(freqHz: 1000, q: 1.41),
      );
      expect(c, isEmpty);
    });

    test('only gain -> boost command', () {
      final c = planBandDelta(
        channel: 0,
        io: ChannelIo.input,
        slot: 3,
        current: off,
        target: const BandTarget(gainDb: -2, freqHz: 1000),
      );
      expect(fns(c), [FunctionCode.filterBoost]);
      expect(c.single.segment, 3);
    });

    test('enable band: values first, type last', () {
      final c = planBandDelta(
        channel: 1,
        io: ChannelIo.output,
        slot: 2,
        current: off,
        target: const BandTarget(enabled: true, gainDb: 3, freqHz: 500, q: 2),
      );
      expect(fns(c), [FunctionCode.filterFreqBoost, FunctionCode.filterQ, FunctionCode.filterType]);
      expect(c.last.body, [0]);
      expect(c.every((x) => x.io == 1 && x.channel == 1), isTrue);
    });

    test('disable band: type first, encoded as -type-1', () {
      const on = FilterBand(type: 2, enabled: true, gainDb: 3, freqHz: 500, q: 2);
      final c = planBandDelta(
        channel: 0,
        io: ChannelIo.input,
        slot: 4,
        current: on,
        target: const BandTarget(enabled: false, gainDb: 0),
      );
      expect(fns(c), [FunctionCode.filterType, FunctionCode.filterBoost]);
      expect(ByteData.sublistView(c.first.body).getInt8(0), -3);
    });
  });

  group('group EQ guards', () {
    test('refuses HP and LP slots before sending anything', () {
      final net = SimNetwork(seed: 1)..addAmp('10.0.0.1');
      final router = DeviceRouter(net);
      final m = ChannelRef(router.session(const DeviceAddress('10.0.0.1')), 0);
      for (final slot in [highPassSlot, lowPassSlot]) {
        expect(
          () => const FilterEngine().applyGroupEq([m], {slot: const BandTarget(gainDb: 1)}),
          throwsA(isA<ValidationException>()),
        );
      }
      expect(net.sent, 0);
    });

    test('unreachable member is reported as failed, others succeed', () {
      fakeAsync((async) {
        final net = SimNetwork(seed: 3, loss: 0)..addAmp('10.0.0.1');
        final router = DeviceRouter(net);
        final ok = ChannelRef(router.session(const DeviceAddress('10.0.0.1')), 0);
        final gone = ChannelRef(router.session(const DeviceAddress('10.0.0.99')), 0);
        GroupResult? result;
        const FilterEngine()
            .applyGroupEq([ok, gone], {2: const BandTarget(gainDb: 2)})
            .then((r) => result = r);
        async.elapse(const Duration(minutes: 5));
        expect(result, isNotNull);
        expect(result!.allOk, isFalse);
        expect(result!.members[0].ok, isTrue);
        expect(result!.members[1].ok, isFalse);
        expect(result!.members[1].error, contains('10.0.0.99'));
        expect(net.amps['10.0.0.1']!.state.band(0, ChannelIo.input, 2).gainDb, 2);
      });
    });
  });

  group('session', () {
    test('sequence numbers are monotonic per device and independent across devices', () {
      fakeAsync((async) {
        final net = SimNetwork(seed: 5, loss: 0)
          ..addAmp('10.0.0.1')
          ..addAmp('10.0.0.2');
        final router = DeviceRouter(net);
        final a = router.session(const DeviceAddress('10.0.0.1'));
        final b = router.session(const DeviceAddress('10.0.0.2'));
        final seqs = <int>[];
        for (var i = 0; i < 3; i++) {
          a
              .sendUnverified(
                Command(function: 32, status: 1, segment: 1, body: float32Bytes(100.0 + i)),
              )
              .then(seqs.add);
        }
        b
            .sendUnverified(Command(function: 32, status: 1, segment: 1, body: float32Bytes(50)))
            .then(seqs.add);
        async.elapse(const Duration(seconds: 2));
        expect(seqs, containsAll([1, 2, 3]));
        expect(a.lastSequence, 3);
        expect(b.lastSequence, 1);
        expect(net.amps['10.0.0.1']!.state.band(0, ChannelIo.input, 1).freqHz, 102);
      });
    });
  });
}
