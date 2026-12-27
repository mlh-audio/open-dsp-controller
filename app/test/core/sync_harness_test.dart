// Sync harness: proves that the core engine converges against SIMULATED amps
// under packet loss, jitter, reordering and duplication, and that group EQ
// never overwrites the high-pass / low-pass filters of its members.
//
// What this does NOT prove: behaviour of real hardware or of the vendor
// firmware. The simulated amp is written from our protocol documentation.

import 'dart:async';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

const int ampCount = 8;
const double packetLoss = 0.15;
const int seeds = 25;

String hostOf(int i) => '10.0.0.${11 + i}';

/// Expected bands per (amp, channel, slot), on top of the initial image.
typedef Expectation = Map<(int, int, int), FilterBand>;

class ScenarioOutcome {
  ScenarioOutcome(this.results, this.network, this.expectation, this.routerSessions);
  final List<MemberResult> results;
  final SimNetwork network;
  final Expectation expectation;
  final List<DeviceSession> routerSessions;
}

FilterBand _with(FilterBand b, BandTarget t) => FilterBand(
  type: t.type ?? b.type,
  enabled: t.enabled ?? b.enabled,
  gainDb: t.gainDb ?? b.gainDb,
  freqHz: t.freqHz ?? b.freqHz,
  q: t.q ?? b.q,
);

ScenarioOutcome runScenario(int seed, {Duration maxLatency = const Duration(milliseconds: 40)}) {
  late ScenarioOutcome outcome;
  fakeAsync((async) {
    final net = SimNetwork(seed: seed, loss: packetLoss, maxLatency: maxLatency);
    for (var i = 0; i < ampCount; i++) {
      net.addAmp(hostOf(i));
    }
    final router = DeviceRouter(net);
    final sessions = [for (var i = 0; i < ampCount; i++) router.session(DeviceAddress(hostOf(i)))];
    const engine = FilterEngine();

    final groupA = [
      for (var i = 0; i < ampCount; i++)
        for (final ch in [0, 1]) ChannelRef(sessions[i], ch),
    ];
    final groupB = [
      for (var i = 0; i < 4; i++)
        for (final ch in [2, 3]) ChannelRef(sessions[i], ch),
    ];

    final expectation = <(int, int, int), FilterBand>{};
    void expectBands(Iterable<(int, int)> members, Map<int, BandTarget> bands) {
      for (final (amp, ch) in members) {
        bands.forEach((slot, t) {
          final cur = expectation[(amp, ch, slot)] ?? SimulatedAmp.initialBand(slot);
          expectation[(amp, ch, slot)] = _with(cur, t);
        });
      }
    }

    final results = <MemberResult>[];
    final pending = <Future<void>>[];
    void track(Future<Object> f) => pending.add(
      f.then((r) {
        if (r is GroupResult) results.addAll(r.members);
        if (r is MemberResult) results.add(r);
      }),
    );

    // 1) Group EQ on all 8 amps, channels 1+2: low shelf + a dip.
    final eqA1 = {
      1: const BandTarget(type: 1, enabled: true, gainDb: 6, freqHz: 80, q: 0.7),
      3: const BandTarget(type: 0, enabled: true, gainDb: -3, freqHz: 250, q: 2),
    };
    track(engine.applyGroupEq(groupA, eqA1));
    expectBands([
      for (var i = 0; i < ampCount; i++)
        for (final c in [0, 1]) (i, c),
    ], eqA1);

    // 2) At the same time: per-channel high-pass change on channel 1 of every amp.
    for (var i = 0; i < ampCount; i++) {
      final hp = {0: BandTarget(freqHz: 30.0 + i)};
      track(engine.setChannelBands(ChannelRef(sessions[i], 0), hp));
      expectBands([(i, 0)], hp);
    }

    // 3) 3 ms later: a second group on amps 1-4, channels 3+4.
    final eqB = {2: const BandTarget(type: 0, enabled: true, gainDb: 4.5, freqHz: 1000, q: 1.2)};
    Timer(const Duration(milliseconds: 3), () => track(engine.applyGroupEq(groupB, eqB)));
    expectBands([
      for (var i = 0; i < 4; i++)
        for (final c in [2, 3]) (i, c),
    ], eqB);

    // 4) 7 ms later: group A changes the low-shelf gain again (same slot as 1).
    final eqA2 = {1: const BandTarget(gainDb: 4)};
    Timer(const Duration(milliseconds: 7), () => track(engine.applyGroupEq(groupA, eqA2)));
    expectBands([
      for (var i = 0; i < ampCount; i++)
        for (final c in [0, 1]) (i, c),
    ], eqA2);

    // 5) 10 ms later: high-pass change on channel 3 of amps 1-4 (group B members).
    Timer(const Duration(milliseconds: 10), () {
      for (var i = 0; i < 4; i++) {
        track(
          engine.setChannelBands(ChannelRef(sessions[i], 2), {0: const BandTarget(freqHz: 45)}),
        );
      }
    });
    expectBands([for (var i = 0; i < 4; i++) (i, 2)], {0: const BandTarget(freqHz: 45)});

    async.elapse(const Duration(minutes: 10));
    var allDone = false;
    Future.wait(pending).then((_) => allDone = true);
    async.flushMicrotasks();
    expect(allDone, isTrue, reason: 'seed $seed: operations still pending');

    outcome = ScenarioOutcome(results, net, expectation, sessions);
    router.close();
    async.flushMicrotasks();
  });
  return outcome;
}

/// List of mismatches between the amp states and the expectation.
List<String> mismatches(ScenarioOutcome o) {
  final out = <String>[];
  for (var i = 0; i < ampCount; i++) {
    final state = o.network.amps[hostOf(i)]!.state;
    for (var ch = 0; ch < SdImageV118.channelCount; ch++) {
      for (final io in ChannelIo.values) {
        for (var s = 0; s < filterSlotCount; s++) {
          final want = io == ChannelIo.input
              ? (o.expectation[(i, ch, s)] ?? SimulatedAmp.initialBand(s))
              : SimulatedAmp.initialBand(s);
          final got = state.band(ch, io, s);
          if (got != want) out.add('amp${i + 1} ch${ch + 1} ${io.name} slot $s: $got != $want');
        }
      }
    }
  }
  return out;
}

void main() {
  void checkConvergence(String name, Duration maxLatency, {bool expectRepairs = false}) {
    test(name, () {
      var converged = 0;
      var retrans = 0;
      var repaired = 0;
      var unmatchedAcks = 0;
      for (var seed = 1; seed <= seeds; seed++) {
        final o = runScenario(seed, maxLatency: maxLatency);

        // The network really was lossy (guards against a vacuous pass).
        final lossRate = o.network.dropped / o.network.sent;
        expect(lossRate, inInclusiveRange(0.10, 0.20), reason: 'seed $seed loss $lossRate');

        // 16 + 8 + 16 group members + 8 + 4 channel writes.
        expect(o.results, hasLength(52));
        final failed = o.results.where((r) => !r.ok).toList();
        expect(failed, isEmpty, reason: 'seed $seed: $failed');

        final diff = mismatches(o);
        expect(diff, isEmpty, reason: 'seed $seed:\n${diff.join('\n')}');

        // Group EQ never sent a full EQ block, and nothing ever wrote LP (slot 9).
        // HP (slot 0) was written only by the explicit per-channel operations.
        for (var i = 0; i < ampCount; i++) {
          for (final c in o.network.amps[hostOf(i)]!.applied) {
            final h = c.header;
            expect(h.function, isNot(FunctionCode.eqBlock));
            expect(h.segment, isNot(lowPassSlot), reason: 'seed $seed amp${i + 1}: LP written');
            if (h.segment == highPassSlot) {
              final allowed = h.channel == 0 || (h.channel == 2 && i < 4);
              expect(
                allowed,
                isTrue,
                reason: 'seed $seed amp${i + 1}: unexpected HP write ch${h.channel + 1}',
              );
            }
          }
        }

        for (final r in o.results) {
          expect(r.transaction.lastSeq, greaterThanOrEqualTo(r.transaction.firstSeq));
        }
        for (final s in o.routerSessions) {
          retrans += s.stats.retransmissions;
          repaired += s.stats.verifyMismatches;
          unmatchedAcks += s.stats.acksUnmatched;
        }
        converged++;
      }
      expect(converged, seeds);
      if (expectRepairs) {
        // Late ACKs were wrongly accepted for other commands at least once,
        // and read-back caught and repaired it.
        expect(repaired, greaterThan(0));
      }
      // ignore: avoid_print
      print(
        '$name: converged $converged/$seeds seeds; retransmissions=$retrans '
        'unmatched ACKs=$unmatchedAcks read-back repairs=$repaired',
      );
    });
  }

  group('sync harness: 8 simulated amps, 15% loss, concurrent group EQ + HPF', () {
    checkConvergence(
      'jitter 1-40 ms: 100% convergence, HP/LP never overwritten',
      const Duration(milliseconds: 40),
    );
    checkConvergence(
      'jitter 1-400 ms (late ACKs beyond timeout): read-back repairs, still 100%',
      const Duration(milliseconds: 400),
      expectRepairs: true,
    );
  });

  group('negative control: naive fire-and-forget client', () {
    // Sends the group EQ the way the analysed vendor client does: one full
    // 10-band block per member (HP/LP disabled, as in a fresh group), once,
    // no ACK matching, no read-back. The harness must catch both failures.
    test('loses writes and destroys HP/LP, and the harness detects it', () {
      fakeAsync((async) {
        final net = SimNetwork(seed: 7, loss: packetLoss);
        for (var i = 0; i < ampCount; i++) {
          net.addAmp(hostOf(i));
        }
        final body = BytesBuilder();
        for (var s = 0; s < filterSlotCount; s++) {
          final init = SimulatedAmp.initialBand(s);
          final band = s == 1
              ? const FilterBand(type: 1, enabled: true, gainDb: 6, freqHz: 80, q: 0.7)
              : FilterBand(
                  type: s == highPassSlot || s == lowPassSlot ? 0 : init.type,
                  enabled: false,
                  gainDb: 0,
                  freqHz: init.freqHz,
                  q: 1.41,
                );
          final b = ByteData(14)
            ..setInt8(0, band.rawType)
            ..setFloat32(1, band.gainDb, Endian.little)
            ..setFloat32(5, band.freqHz, Endian.little)
            ..setFloat32(9, band.q, Endian.little);
          body.add(b.buffer.asUint8List());
        }
        body.addByte(0);
        final block = body.takeBytes();
        for (var i = 0; i < ampCount; i++) {
          for (final ch in [0, 1]) {
            final cmd = Command(
              function: FunctionCode.eqBlock,
              status: CommandStatus.write,
              channel: ch,
              body: block,
            );
            for (final d in cmd.encodeDatagrams()) {
              net.send(DeviceAddress(hostOf(i)), d);
            }
          }
        }
        async.elapse(const Duration(seconds: 5));

        var missed = 0;
        var crossoverLost = 0;
        for (var i = 0; i < ampCount; i++) {
          final st = net.amps[hostOf(i)]!.state;
          for (final ch in [0, 1]) {
            final b1 = st.band(ch, ChannelIo.input, 1);
            if (b1.gainDb != 6) missed++;
            if (!st.band(ch, ChannelIo.input, highPassSlot).enabled) crossoverLost++;
          }
        }
        expect(missed, greaterThan(0), reason: 'expected silent loss at 15%');
        expect(crossoverLost, greaterThan(0), reason: 'expected HP overwrite');
        expect(crossoverLost + missed, 16, reason: 'every member is either lost or stripped of HP');
      });
    });
  });
}
