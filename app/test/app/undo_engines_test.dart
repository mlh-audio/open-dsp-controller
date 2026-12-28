// Undo for values with an engine of their own (limiter, output mode, FIR)
// and for actions of several writes (speaker preset, paste): one step back
// brings everything back, verified on the simulated amps.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/channel_clipboard.dart';
import 'package:open_dsp_controller/app/undo_danger.dart';
import 'package:open_dsp_controller/app/undo_history.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../ui/support/app_harness.dart';

final _older = DemoFleet.hosts[0];

Future<T> _wait<T>(AppHarness h, Future<T> f, [int seconds = 10]) async {
  T? r;
  unawaited(f.then((v) => r = v));
  await h.settle(Duration(seconds: seconds));
  return r as T;
}

String _newer(AppHarness h) =>
    DemoFleet.hosts.firstWhere((x) => h.controller.fleet!.device(x)!.supportsRmsAuto);

FirFilter _fir(String name) => FirFilter(
  name: name,
  taps: [for (var i = 0; i < FirFilter.tapCount; i++) i < 8 ? 0.3 / (i + 3) : 0],
);

const _preset = SpeakerLimiter(
  rmsThresholdVrms: 21,
  rmsAttackMs: 25,
  rmsRelease: 8,
  rmsBypass: false,
  peakThresholdVp: 33,
  peakHoldMs: 12,
  peakDecayMs: 150,
  peakBypass: false,
);

SpeakerPreset _speaker(String id) => SpeakerPreset(
  id: id,
  name: 'Top $id',
  highPass: const FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 95, q: 0.7),
  lowPass: const FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 15000, q: 0.7),
  fir: _fir('TOP $id'),
  levelDb: -4.5,
  delayMs: 1.25,
  inverted: true,
  modified: DateTime.utc(2026, 12, 25),
  limiter: _preset,
);

void main() {
  for (final newer in [false, true]) {
    final name = newer ? 'newer' : 'older';
    testApp('$name amp: limiter goes back and forward', (h) async {
      final host = newer ? _newer(h) : _older;
      final amp = h.demo.amp(host);
      final before = h.controller.fleet!
          .device(host)!
          .value(DeviceParameter.limiter(ParameterKind.rmsThreshold, 1))!;
      final p = DeviceParameter.limiter(ParameterKind.rmsThreshold, 1);
      final r = await _wait(
        h,
        h.controller.fleet!.setLimiter(
          host,
          1,
          const LimiterTarget(rmsThresholdVrms: 17, rmsAttackMs: 33),
        ),
      );
      expect(r!.ok, isTrue);
      expect(h.controller.fleet!.history.undoCount, 1);
      expect(await _wait(h, h.controller.undo()), UndoOutcome.done);
      expect(p.decode(amp.image), before);
      expect(await _wait(h, h.controller.redo()), UndoOutcome.done);
      expect(p.decode(amp.image), 17);
    });

    testApp('$name amp: output mode goes back with everything it moved', (h) async {
      final host = newer ? _newer(h) : DemoFleet.hosts[0];
      final amp = h.demo.amp(host);
      final d = h.controller.fleet!.device(host)!;
      final ch = [0, 1, 2, 3].firstWhere((c) => d.offersOutputMode(c, OutputMode.line70V));
      final hp = DeviceParameter.filterBand(ch, ChannelIo.output, highPassSlot);
      final band = hp.decode(amp.image);
      final r = await _wait(h, h.controller.fleet!.setOutputMode(host, ch, OutputMode.line70V));
      expect(r!.error, isNull);
      expect(h.controller.fleet!.history.undoCount, 1);
      final dangers = undoDangers(h.controller.fleet!, undo: true, limitOf: (_, _) => null);
      expect(dangers.map((x) => x.kind), contains(UndoDangerKind.outputMode));
      expect(await _wait(h, h.controller.undo()), UndoOutcome.done);
      expect(DeviceParameter.outputMode(ch).decode(amp.image), OutputMode.lowZ.code);
      expect(hp.decode(amp.image), band);
    });
  }

  testApp('RMS auto: undo brings the own attack and release back', (h) async {
    final host = _newer(h);
    final amp = h.demo.amp(host);
    DeviceParameter p(ParameterKind k) => DeviceParameter.limiter(k, 0);
    await _wait(
      h,
      h.controller.fleet!.setLimiter(
        host,
        0,
        const LimiterTarget(rmsAuto: false, rmsAttackMs: 40, rmsRelease: 9),
      ),
    );
    await _wait(h, h.controller.fleet!.setLimiter(host, 0, const LimiterTarget(rmsAuto: true)));
    expect(p(ParameterKind.rmsAttack).decode(amp.image), LimiterTarget.autoAttackMs);
    expect(await _wait(h, h.controller.undo()), UndoOutcome.done);
    expect(p(ParameterKind.rmsAuto).decode(amp.image), isFalse);
    expect(p(ParameterKind.rmsAttack).decode(amp.image), 40);
    expect(p(ParameterKind.rmsRelease).decode(amp.image), 9);
    expect(await _wait(h, h.controller.redo()), UndoOutcome.done);
    expect(p(ParameterKind.rmsAuto).decode(amp.image), isTrue);
  });

  testApp('a value outside the ranges of the app does not block undo', (h) async {
    final amp = h.demo.amp(_older);
    final fleet = h.controller.fleet!;
    final mute = DeviceParameter.mute(0, ChannelIo.output);
    final volume = DeviceParameter.volume(1, ChannelIo.output);
    final peak = DeviceParameter.limiter(ParameterKind.peakHold, 2);
    final muted = mute.decode(amp.image) as bool;
    // Another program set values the app does not send.
    volume.writeInto(amp.image, 15.0);
    peak.writeInto(amp.image, 32000);
    await h.settle(const Duration(seconds: 1));
    await _wait(h, fleet.refresh(_older));

    await _wait(h, fleet.setParameter(_older, mute, !muted));
    await _wait(h, fleet.setParameter(_older, volume, 0.0));
    await _wait(h, fleet.setLimiter(_older, 2, const LimiterTarget(peakHoldMs: 20)));
    expect(fleet.history.undoCount, 3);

    // Both steps are skipped with their own message, nothing is sent.
    for (final (p, now) in [(peak, 20), (volume, 0.0)]) {
      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 1));
      final text = h.tester.widget<Text>(find.byKey(AppKeys.undoResult)).data!;
      expect(text, contains('outside the range'));
      expect(p.decode(amp.image), now);
    }
    // The step below is within reach again.
    expect(await _wait(h, h.controller.undo()), UndoOutcome.done);
    expect(mute.decode(amp.image), muted);
    expect(fleet.history.canUndo, isFalse);
  });

  testApp('FIR: undo loads the one before; a FIR loaded from outside asks', (h) async {
    final host = _older;
    final first = (await _wait(h, h.controller.fleet!.readFir(host, 2)))!.filter!;
    expect((await _wait(h, h.controller.fleet!.loadFir(host, 2, _fir('A'))))!.verified, isTrue);
    expect((await _wait(h, h.controller.fleet!.loadFir(host, 2, _fir('B'))))!.verified, isTrue);
    expect(await _wait(h, h.controller.undo()), UndoOutcome.done);
    expect((await _wait(h, h.controller.fleet!.readFir(host, 2)))!.filter!.name, 'A');
    // Another controller loads its own: not overwritten without asking.
    final amp = h.demo.amp(host);
    amp.firs[2] = _fir('OTHER');
    expect(await _wait(h, h.controller.undo()), UndoOutcome.conflict);
    expect(h.controller.fleet!.conflictsOf(undo: true), [DeviceParameter.firBypass(2)]);
    expect((await _wait(h, h.controller.fleet!.readFir(host, 2)))!.filter!.name, 'OTHER');
    expect(await _wait(h, h.controller.undo(force: true)), UndoOutcome.done);
    expect((await _wait(h, h.controller.fleet!.readFir(host, 2)))!.filter!.sameAs(first), isTrue);
  });

  testApp('speaker preset: one step takes back filters, limiters, FIR and binding', (h) async {
    final host = _older;
    final c = h.controller;
    final amp = h.demo.amp(host);
    final before = Uint8List.fromList(amp.image);
    final sp = c.speakerPresets;
    final wasBound = sp.bindingOf(host, 0)?.presetId;
    final limit = sp.speakerLimitOf(host, 0);
    final fir = (await _wait(h, h.controller.fleet!.readFir(host, 0)))!.filter!;
    final steps = h.controller.fleet!.history.undoCount;
    final r = await _wait(h, sp.apply(host, 0, _speaker('x1')), 20);
    expect(r!.ok, isTrue, reason: '${r.error}');
    expect(sp.bindingOf(host, 0)!.presetId, 'x1');
    expect(h.controller.fleet!.history.undoCount, steps + 1);

    final level = DeviceParameter.volume(0, ChannelIo.output);
    final delay = DeviceParameter.delay(0, ChannelIo.output);
    final polarity = DeviceParameter.polarity(0);
    expect(level.decode(amp.image), -4.5);
    expect(delay.decode(amp.image), 1.25);
    expect(polarity.decode(amp.image), isTrue);
    // Starting values: a trim on site is no difference from the preset.
    final d = h.controller.fleet!.device(host)!;
    await _wait(h, h.controller.fleet!.setOutputVolume(host, 0, -6));
    expect(sp.differences(d, 0, _speaker('x1')), isEmpty);
    expect(await _wait(h, c.undo(), 20), UndoOutcome.done);

    expect(await _wait(h, c.undo(), 20), UndoOutcome.done);
    final diff = [
      level,
      delay,
      polarity,
      for (final k in DeviceParameter.limiterKinds) DeviceParameter.limiter(k, 0),
      for (var i = 0; i < filterSlotCount; i++) DeviceParameter.filterBand(0, ChannelIo.output, i),
    ].where((p) => p.decode(amp.image) != p.decode(before));
    expect(diff, isEmpty);
    expect((await _wait(h, h.controller.fleet!.readFir(host, 0)))!.filter!.sameAs(fir), isTrue);
    expect(sp.bindingOf(host, 0)?.presetId, wasBound);
    expect(sp.speakerLimitOf(host, 0), limit);

    expect(await _wait(h, c.redo(), 20), UndoOutcome.done);
    expect(sp.bindingOf(host, 0)!.presetId, 'x1');
    expect(sp.bindingOf(host, 0)!.locked, isTrue);
  });

  testApp('paste into two channels with limiters is one step', (h) async {
    final host = _older;
    final c = h.controller;
    final d = h.controller.fleet!.device(host)!;
    final amp = h.demo.amp(host);
    await _wait(
      h,
      h.controller.fleet!.setLimiter(
        host,
        0,
        const LimiterTarget(rmsThresholdVrms: 19, peakThresholdVp: 31),
      ),
    );
    final before = Uint8List.fromList(amp.image);
    final steps = h.controller.fleet!.history.undoCount;
    c.clipboard.copyFrom(d, ChannelIo.output, 0, 'src');
    final all = ChannelSection.of(ChannelIo.output).toSet();
    final r = await _wait(
      h,
      ChannelClipboard.paste(h.controller.fleet!, [
        for (final ch in [2, 3]) c.clipboard.plan(d, ch, all),
      ]),
    );
    expect(r.every((x) => x!.ok), isTrue);
    final rms = DeviceParameter.limiter(ParameterKind.rmsThreshold, 3);
    expect(rms.decode(amp.image), 19);
    expect(h.controller.fleet!.history.undoCount, steps + 1);
    expect(await _wait(h, c.undo()), UndoOutcome.done);
    for (final ch in [2, 3]) {
      for (final k in [ParameterKind.rmsThreshold, ParameterKind.peakThreshold]) {
        final p = DeviceParameter.limiter(k, ch);
        expect(p.decode(amp.image), p.decode(before));
      }
    }
  });

  testApp('undo that switches a limiter off asks with a red 2 s hold', (h) async {
    final host = _older;
    final amp = h.demo.amp(host);
    final p = DeviceParameter.limiter(ParameterKind.rmsBypass, 0);
    await _wait(h, h.controller.fleet!.setLimiter(host, 0, const LimiterTarget(rmsBypass: true)));
    await _wait(h, h.controller.fleet!.setLimiter(host, 0, const LimiterTarget(rmsBypass: false)));
    await h.tap(find.byKey(AppKeys.undo));
    await h.settle(const Duration(seconds: 1));
    expect(find.byKey(AppKeys.undoDangerDialog), findsOneWidget);
    expect(p.decode(amp.image), isFalse);
    await h.tap(find.byKey(AppKeys.eqDangerCancel));
    await h.settle(const Duration(seconds: 1));
    expect(h.controller.fleet!.history.canRedo, isFalse);
    await h.tap(find.byKey(AppKeys.undo));
    await h.settle(const Duration(seconds: 1));
    await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2300));
    await h.settle(const Duration(seconds: 3));
    expect(p.decode(amp.image), isTrue);
    // Redo switches it on: safer, so without a question.
    await h.tap(find.byKey(AppKeys.redo));
    await h.settle(const Duration(seconds: 3));
    expect(find.byKey(AppKeys.undoDangerDialog), findsNothing);
    expect(p.decode(amp.image), isFalse);
  });

  testApp('only a raise above the speaker limit asks', (h) async {
    final host = _older;
    await _wait(
      h,
      h.controller.fleet!.setLimiter(host, 0, const LimiterTarget(rmsThresholdVrms: 24)),
    );
    await _wait(
      h,
      h.controller.fleet!.setLimiter(host, 0, const LimiterTarget(rmsThresholdVrms: 12)),
    );
    List<UndoDanger> ask(double? rms) => undoDangers(
      h.controller.fleet!,
      undo: true,
      limitOf: (_, _) => rms == null ? null : SpeakerLimit(rmsVrms: rms, peakVp: 200),
    );
    expect(ask(null), isEmpty);
    expect(ask(30), isEmpty);
    expect(ask(20).single.kind, UndoDangerKind.limiterRaise);
  });
}
