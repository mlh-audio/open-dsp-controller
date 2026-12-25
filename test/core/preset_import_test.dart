// Preset import against SIMULATED amps: the import holds the device queue,
// is verified by a full sync read, and is repeated when the read-back shows
// it was dropped. This is a workaround for documented device behaviour, and
// the test proves our engine against our model of that behaviour only, not
// against real hardware.

import 'dart:async';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';

import '../support/preset_fixture.dart';

const int ampCount = 8;
const int seeds = 10;
String hostOf(int i) => '10.0.1.${11 + i}';

/// Frame signature (packetCount, lastLen) of a 2232-byte import.
final (int, int) importSignature = () {
  final d = Command(
    function: FunctionCode.sync,
    status: CommandStatus.write,
    body: Uint8List(PresetV118.length),
  ).encodeDatagrams();
  final nd = NetworkData.tryParse(d.first)!;
  return (nd.packetCount, nd.lastLen);
}();

bool isImportDatagram(Uint8List d) {
  final nd = NetworkData.tryParse(d);
  return nd != null && !nd.isAck && (nd.packetCount, nd.lastLen) == importSignature;
}

/// Data datagrams the client sent to one host in the middle of an import
/// attempt that were not part of it. Must be empty when the queue is locked.
List<int> interleavedDuringImport(List<Uint8List> log) {
  final out = <int>[];
  int? lastImport;
  for (var i = 0; i < log.length; i++) {
    final nd = NetworkData.tryParse(log[i])!;
    if (nd.isAck) continue;
    if (isImportDatagram(log[i])) {
      if (lastImport != null && nd.step != 1) {
        for (var k = lastImport + 1; k < i; k++) {
          final x = NetworkData.tryParse(log[k])!;
          if (!x.isAck && !isImportDatagram(log[k])) out.add(k);
        }
      }
      lastImport = i;
    }
  }
  return out;
}

T runFake<T>(T Function(FakeAsync async) body) {
  late T result;
  fakeAsync((async) => result = body(async));
  return result;
}

Uint8List expectedAfterImport(PresetV118 preset, Map<int, BandTarget> peq, double hpFreq) {
  final p = PresetV118Codec.decode(PresetV118Codec.encode(preset));
  for (final ch in [0, 1]) {
    final slots = p.channels[ch].inputEq.slots;
    peq.forEach((s, t) {
      final b = slots[s].band;
      slots[s].band = FilterBand(
        type: t.type ?? b.type,
        enabled: t.enabled ?? b.enabled,
        gainDb: t.gainDb ?? b.gainDb,
        freqHz: t.freqHz ?? b.freqHz,
        q: t.q ?? b.q,
      );
    });
  }
  final hp = p.channels[0].inputEq.slots[highPassSlot].band;
  p.channels[0].inputEq.slots[highPassSlot].band = FilterBand(
    type: hp.type,
    enabled: hp.enabled,
    gainDb: hp.gainDb,
    freqHz: hpFreq,
    q: hp.q,
  );
  final bytes = PresetV118Codec.encode(p);
  bytes.setRange(0, 32, SimulatedAmp.initialImage());
  return bytes;
}

void main() {
  test('locked import converges on 8 amps with 15 % loss while EQ changes queue up', () {
    var interruptsSeen = 0;
    var totalAttempts = 0;
    for (var seed = 1; seed <= seeds; seed++) {
      runFake((async) {
        final net = SimNetwork(seed: seed, loss: 0.15);
        for (var i = 0; i < ampCount; i++) {
          net.addAmp(hostOf(i));
        }
        final router = DeviceRouter(net);
        final sessions = [
          for (var i = 0; i < ampCount; i++) router.session(DeviceAddress(hostOf(i))),
        ];
        final preset = buildTestPreset();
        const importer = PresetImporter();
        const engine = FilterEngine();

        final imports = <ImportResult>[];
        final members = <MemberResult>[];
        for (final s in sessions) {
          importer.importPreset(s, preset).then(imports.add);
        }
        // Changes made while the imports run: they must wait, not interleave.
        const peq = {2: BandTarget(type: 0, enabled: true, gainDb: -4, freqHz: 180, q: 2)};
        Timer(const Duration(milliseconds: 5), () {
          for (final s in sessions) {
            expect(s.lockedBy, 'preset import', reason: 'seed $seed');
          }
          engine
              .applyGroupEq([
                for (final s in sessions)
                  for (final ch in [0, 1]) ChannelRef(s, ch),
              ], peq)
              .then((g) => members.addAll(g.members));
          for (final s in sessions) {
            engine
                .setChannelBands(ChannelRef(s, 0), {0: const BandTarget(freqHz: 42)})
                .then(members.add);
          }
        });

        async.elapse(const Duration(minutes: 5));
        expect(imports, hasLength(ampCount));
        for (final r in imports) {
          expect(r.ok, isTrue, reason: 'seed $seed: $r');
          totalAttempts += r.attempts;
        }
        expect(members, hasLength(3 * ampCount));
        expect(members.where((m) => !m.ok), isEmpty, reason: 'seed $seed');

        final want = expectedAfterImport(preset, peq, 42);
        for (var i = 0; i < ampCount; i++) {
          final amp = net.amps[hostOf(i)]!;
          expect(amp.image, want, reason: 'seed $seed amp${i + 1}');
          expect(sessions[i].lockedBy, isNull);
          // The engine itself never sent anything into an import.
          expect(interleavedDuringImport(net.clientLog[hostOf(i)]!), isEmpty);
          interruptsSeen += amp.importsInterrupted;
        }
        router.close();
        async.flushMicrotasks();
      });
    }
    // Late duplicates from the lossy network can still interrupt an import;
    // the read-back catches those. Printed for the record, not asserted.
    // ignore: avoid_print
    print('imports: ${seeds * ampCount}, attempts: $totalAttempts, interrupted: $interruptsSeen');
  });

  test('negative control: an interrupted import is ACKed but caught by the read-back', () {
    runFake((async) {
      final net = SimNetwork(seed: 7, loss: 0);
      final amp = net.addAmp(hostOf(0));
      final router = DeviceRouter(net);
      final s = router.session(DeviceAddress(hostOf(0)));
      final preset = buildTestPreset();

      // One interruption: the first attempt is dropped, the second verifies.
      amp.interruptNextImports = 1;
      ImportResult? r;
      const PresetImporter().importPreset(s, preset).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue);
      expect(r!.attempts, 2);
      expect(amp.importsInterrupted, 1);
      expect(amp.importsApplied, 1);
      expect(s.stats.retransmissions, 0, reason: 'every datagram was ACKed');

      // Interrupted every time: reported as failed with the fields that differ.
      final p2 = buildTestPreset()..channels[3].loadOhms = 4;
      amp.interruptNextImports = 3;
      r = null;
      const PresetImporter().importPreset(s, p2).then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isFalse);
      expect(r!.attempts, 3);
      expect(r!.mismatchedFields, ['channel[3].load']);
      router.close();
      async.flushMicrotasks();
    });
  });

  test('platform mismatch: nothing is sent', () {
    runFake((async) {
      final net = SimNetwork(seed: 1, loss: 0);
      final amp = net.addAmp(hostOf(0));
      final router = DeviceRouter(net);
      final s = router.session(DeviceAddress(hostOf(0)));

      // Preset from another platform: refused before anything is queued.
      expect(
        () => const PresetImporter().importPreset(s, buildTestPreset(name: 'SIM00B00-106000')),
        throwsA(isA<ValidationException>()),
      );
      expect(net.clientLog[hostOf(0)], isNull);

      // Device reports another platform: refused after reading, no import sent.
      amp.image.setRange(9, 12, '106'.codeUnits);
      ImportResult? r;
      const PresetImporter().importPreset(s, buildTestPreset()).then((x) => r = x);
      async.elapse(const Duration(seconds: 5));
      expect(r!.ok, isFalse);
      expect(r!.attempts, 0);
      expect(r!.error, contains('platform 106'));
      expect(net.clientLog[hostOf(0)]!.where(isImportDatagram), isEmpty);
      router.close();
      async.flushMicrotasks();
    });
  });

  test('invalid preset is refused before anything is queued', () {
    runFake((async) {
      final net = SimNetwork(seed: 1, loss: 0);
      net.addAmp(hostOf(0));
      final router = DeviceRouter(net);
      final s = router.session(DeviceAddress(hostOf(0)));
      final p = buildTestPreset()..channels[0].rmsLimiter.thresholdVrms = double.nan;
      expect(
        () => const PresetImporter().importPreset(s, p),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            contains('channel[0].rmsLimiter'),
          ),
        ),
      );
      expect(s.pendingJobs, 0);
      expect(net.clientLog[hostOf(0)], isNull);
      router.close();
      async.flushMicrotasks();
    });
  });
}
