// Phase correction of the crossover by FIR, against the demo fleet's
// simulated amps. Proves the app against our own amp model, not the device.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FilledButton, FilterChip;
import 'package:open_dsp_controller/app/crossover_phase.dart';
import 'package:open_dsp_controller/app/undo_history.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

const host = '192.0.2.11';
const subL = 0, subR = 1, topL = 2, topR = 3;

double delayIn(List<int> image, int ch) =>
    DeviceParameter.delay(ch, ChannelIo.output).decode(Uint8List.fromList(image)) as double;

/// The tops without their demo FIR: a plain two-way system.
Future<void> plainTops(AppHarness h) async {
  for (final ch in [topL, topR]) {
    await h.run(h.controller.fleet!.removeFir(host, ch, mute: false), 3);
  }
}

/// Only the crossover filters stay on, and only this amp has any.
Future<void> bareCrossover(AppHarness h) async {
  final d = h.device(host);
  await h.run(
    h.controller.fleet!.setBands(host, {
      for (final ch in [subL, subR, topL, topR])
        for (var s = 0; s < filterSlotCount; s++)
          if (s != (ch < 2 ? lowPassSlot : highPassSlot))
            if (DeviceParameter.filterBand(ch, ChannelIo.output, s) case final p)
              if (d.value(p) case final FilterBand b when b.enabled)
                p: const FilterLimits().edit(b, s, enabled: false),
    }),
  );
  await h.run(
    h.controller.fleet!.setChannelValues(host, {
      for (final ch in [0, 1]) DeviceParameter.channelBypass(ch, ChannelIo.input): true,
    }),
  );
  // The outputs of the other amps would meet the subs uncorrected.
  for (final o in DemoFleet.hosts.skip(1)) {
    await h.run(
      h.controller.fleet!.setChannelValues(o, {
        for (var ch = 0; ch < 4; ch++) DeviceParameter.channelBypass(ch, ChannelIo.output): true,
      }),
    );
  }
}

Future<void> openDialog(AppHarness h, {int ch = topL}) async {
  await h.tap(find.byKey(AppKeys.openChannel(host, ch)));
  await h.tap(find.byKey(AppKeys.block('hplp')));
  await h.choose(find.byKey(AppKeys.xoMore), AppKeys.xoPhase);
  await h.settle(const Duration(seconds: 3)); // reads the FIRs
  expect(find.byKey(AppKeys.xoPhaseDialog), findsOneWidget);
}

bool chosen(AppHarness h, int ch, int slot) =>
    h.tester.widget<FilterChip>(find.byKey(AppKeys.xoPhaseFilter(host, ch, slot))).selected;

bool canLoad(AppHarness h) =>
    h.tester.widget<FilledButton>(find.byKey(AppKeys.xoPhaseConfirm)).onPressed != null;

Future<void> load(AppHarness h, {int seconds = 12}) async {
  await h.tester.ensureVisible(find.byKey(AppKeys.xoPhaseConfirm));
  await h.tap(find.byKey(AppKeys.xoPhaseConfirm));
  await h.settle(Duration(seconds: seconds));
  expect(find.byKey(AppKeys.xoPhaseDialog), findsNothing);
}

void main() {
  testApp('corrects all ways in one step: FIRs on, everything else delayed, filters stay', (
    h,
  ) async {
    await plainTops(h);
    final amp = h.demo.amp(host);
    final before = Uint8List.fromList(amp.image);
    final others = {
      for (final o in DemoFleet.hosts.skip(1)) o: Uint8List.fromList(h.demo.amp(o).image),
    };
    final steps = h.controller.fleet!.history.undoCount;
    await openDialog(h);
    // 100 Hz can be corrected; the 30 Hz protection of the subs cannot.
    for (final ch in [subL, subR]) {
      expect(chosen(h, ch, lowPassSlot), isTrue);
      expect(chosen(h, ch, highPassSlot), isFalse);
    }
    expect(chosen(h, topL, highPassSlot), isTrue);
    expect(chosen(h, topR, highPassSlot), isTrue);
    expect(
      find.text('The ways are in phase at the crossover (computed)'),
      findsNothing,
      reason: 'the sub also keeps the phase of its 30 Hz high-pass',
    );
    await load(h);

    for (var ch = 0; ch < 4; ch++) {
      expect(amp.firs[ch].isUnitImpulse, isFalse, reason: 'out ${ch + 1}');
      expect(DeviceParameter.firBypass(ch).decode(amp.image), isFalse);
      expect(delayIn(amp.image, ch), delayIn(before, ch), reason: 'same latency: no delay');
      for (final s in CrossoverPhaseFir.passSlots) {
        final p = DeviceParameter.filterBand(ch, ChannelIo.output, s);
        expect(p.decode(amp.image), p.decode(before), reason: 'the crossover stays');
      }
      final m = DeviceParameter.mute(ch, ChannelIo.output);
      expect(m.decode(amp.image), m.decode(before), reason: 'mute as before');
    }
    expect(amp.firs[topL].name, 'Phase Top L');
    expect(
      amp.firs[subL].sameAs(FirFilter(name: 'Phase Sub L', taps: amp.firs[topL].taps)),
      isTrue,
    );
    // Outputs of the other amps wait for the corrected ones.
    for (final o in others.keys) {
      for (var ch = 0; ch < 4; ch++) {
        expect(
          delayIn(h.demo.amp(o).image, ch),
          closeTo(delayIn(others[o]!, ch) + PhaseLatency.long.ms, 0.01),
        );
      }
    }
    expect(h.controller.fleet!.history.undoCount, steps + 1);

    expect(await h.run(h.controller.undo(), 20), UndoOutcome.done);
    for (var ch = 0; ch < 4; ch++) {
      expect(amp.firs[ch].isUnitImpulse, isTrue);
      expect(
        DeviceParameter.firBypass(ch).decode(amp.image),
        DeviceParameter.firBypass(ch).decode(before),
      );
    }
    for (final o in others.keys) {
      expect(delayIn(h.demo.amp(o).image, 0), delayIn(others[o]!, 0));
    }
  });

  testApp('a second correction does not delay the other outputs twice', (h) async {
    await plainTops(h);
    await openDialog(h);
    await load(h);
    final other = h.demo.amp(DemoFleet.hosts[1]);
    final after = delayIn(other.image, 0);
    await h.tap(find.byKey(AppKeys.block('hplp')));
    await h.choose(find.byKey(AppKeys.xoMore), AppKeys.xoPhase);
    await h.settle(const Duration(seconds: 1));
    expect(find.text('Keep the timing between all outputs'), findsOneWidget);
    await load(h);
    expect(delayIn(other.image, 0), after);
  });

  testApp('only one way corrected: says that the ways cancel', (h) async {
    await plainTops(h);
    await bareCrossover(h);
    await openDialog(h);
    expect(find.text('The ways are in phase at the crossover (computed)'), findsOneWidget);
    for (final ch in [subL, subR]) {
      await h.tap(find.byKey(AppKeys.xoPhaseFilter(host, ch, lowPassSlot)));
    }
    expect(find.textContaining('then work against each other at'), findsWidgets);
    expect(find.text('The ways are in phase at the crossover (computed)'), findsNothing);
    await h.tap(find.byKey(AppKeys.xoPhaseCancel));
    expect(h.demo.amp(host).firs[topL].isUnitImpulse, isTrue);
  });

  testApp('warnings stay in view, outputs of other amps are folded away', (h) async {
    // Top R keeps its own FIR and is left out: it cancels with the subs.
    await openDialog(h);
    // At 1280 x 800 the whole curve is in view beside the choices.
    final graph = h.tester.getRect(find.byKey(AppKeys.xoPhaseGraph));
    expect(find.byKey(AppKeys.xoPhaseGraph).hitTestable(), findsOneWidget);
    expect(graph.bottom, lessThan(h.tester.getRect(find.byKey(AppKeys.xoPhaseConfirm)).top));
    expect(
      graph.left,
      greaterThan(h.tester.getRect(find.byKey(AppKeys.xoPhaseWay(host, topL))).right),
    );
    final warning = find.textContaining('then work against each other at');
    expect(warning.hitTestable(), findsWidgets);
    final other = find.byKey(AppKeys.xoPhaseWay(DemoFleet.hosts[1], 0));
    expect(other, findsNothing);
    await h.tester.ensureVisible(find.byKey(AppKeys.xoPhaseOthers));
    await h.tap(find.byKey(AppKeys.xoPhaseOthers));
    expect(other, findsOneWidget);
    expect(warning.hitTestable(), findsWidgets);
  });

  test('louder counts only between ways that did not cancel before', () {
    PhasePair pair(double levelBefore, double lossBefore) => PhasePair(
      low: (host: host, channel: subL),
      high: (host: host, channel: topL),
      hz: 100,
      before: (levelDb: levelBefore, lossDb: lossBefore),
      after: (levelDb: 3, lossDb: 0),
    );
    expect(pair(0, -3).rises, isTrue, reason: 'Butterworth 18: a quarter circle apart');
    expect(pair(-36, -39).rises, isFalse, reason: 'a hole that closes is what one wants');
    expect(pair(3, 0).rises, isFalse);
  });

  testApp('Butterworth 18: says how much louder and where', (h) async {
    await plainTops(h);
    await bareCrossover(h);
    final d = h.device(host);
    await h.run(
      h.controller.fleet!.setBands(host, {
        for (final (ch, s) in [
          (subL, lowPassSlot),
          (subR, lowPassSlot),
          (topL, highPassSlot),
          (topR, highPassSlot),
        ])
          if (DeviceParameter.filterBand(ch, ChannelIo.output, s) case final p)
            p: const FilterLimits().edit(
              d.value(p) as FilterBand,
              s,
              type: 3, // Butterworth 18
              freqHz: 400, // at 100 Hz the high-pass is out of reach
            ),
      }),
    );
    await openDialog(h);
    expect(
      find.textContaining(RegExp(r'together get [1-9]\.\d dB louder at \d+(\.\d)? Hz')),
      findsOneWidget,
    );
  });

  testApp('an output with a FIR of its own is left out unless opened there', (h) async {
    await openDialog(h);
    expect(chosen(h, topL, highPassSlot), isTrue);
    expect(find.textContaining('replaces the loaded FIR “Top LinPhase v2”'), findsOneWidget);
    expect(chosen(h, topR, highPassSlot), isFalse);
    expect(canLoad(h), isTrue);
    await h.tap(find.byKey(AppKeys.xoPhaseCancel));
    expect(h.demo.amp(host).applied, isEmpty, reason: 'opening only reads');
  });

  testApp('one FIR is not confirmed: everything goes back, no undo step', (h) async {
    await plainTops(h);
    final amp = h.demo.amp(host);
    final before = Uint8List.fromList(amp.image);
    final other = h.demo.amp(DemoFleet.hosts[1]);
    final otherBefore = Uint8List.fromList(other.image);
    final steps = h.controller.fleet!.history.undoCount;
    await openDialog(h);
    amp.corruptNextFirLoads = 3; // every attempt of the first way
    await load(h, seconds: 5); // the message goes after 10 s
    expect(
      find.text('An amp did not confirm the change. Everything is back as it was.'),
      findsOneWidget,
    );
    for (var ch = 0; ch < 4; ch++) {
      expect(amp.firs[ch].isUnitImpulse, isTrue, reason: 'out ${ch + 1}');
      final m = DeviceParameter.mute(ch, ChannelIo.output);
      expect(m.decode(amp.image), m.decode(before));
    }
    expect(delayIn(other.image, 0), delayIn(otherBefore, 0));
    expect(h.controller.fleet!.history.undoCount, steps);
  });

  testApp('an output whose delay is not a number blocks loading', (h) async {
    await plainTops(h);
    final other = DemoFleet.hosts[1];
    h.demo
        .amp(other)
        .image
        .setAll(
          DeviceParameter.delay(0, ChannelIo.output).offset,
          Uint8List.sublistView(Float32List.fromList([double.nan])),
        );
    await h.run(h.controller.fleet!.refresh(other), 3);
    await openDialog(h);
    expect(find.textContaining('The delay does not fit any more: Front fill'), findsOneWidget);
    expect(canLoad(h), isFalse);
  });

  testApp('a delay that leaves the range blocks loading until the timing is given up', (h) async {
    await plainTops(h);
    await h.run(
      h.controller.fleet!.setParameter(
        DemoFleet.hosts[1],
        DeviceParameter.delay(0, ChannelIo.output),
        15.0,
      ),
    );
    await openDialog(h);
    expect(find.textContaining('The delay does not fit any more: Front fill'), findsOneWidget);
    expect(canLoad(h), isFalse);
    await h.tester.ensureVisible(find.byKey(AppKeys.xoPhaseTiming));
    await h.tap(find.byKey(AppKeys.xoPhaseTiming));
    expect(canLoad(h), isTrue);
  });
}
