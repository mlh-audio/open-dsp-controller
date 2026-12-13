// EQ editor (U4) against the demo fleet's simulated amps. Proves the UI and
// the app's write path against our own amp model, not the device.

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/screens/channel_workspace_screen.dart';
import 'package:open_dsp_controller/ui/widgets/block_chain.dart';
import 'package:open_dsp_controller/ui/widgets/eq/eq_graph.dart';

import '../flows/flows.dart' show typeValue;
import '../support/app_harness.dart';

const host = '192.0.2.11';

/// Out 3 of the first demo amp ("Top L"): HP LR24 100 Hz, band 1 peaking
/// 250 Hz −2.5 dB, band 2 3150 Hz −3 dB, band 3 high shelf 10 kHz.
const top = 2;

DeviceParameter band(int slot, [int ch = top, ChannelIo io = ChannelIo.output]) =>
    DeviceParameter.filterBand(ch, io, slot);

Future<void> openPeq(AppHarness h, {int ch = top}) async {
  await h.tap(find.byKey(AppKeys.openChannel(host, ch)));
  await h.tap(find.byKey(AppKeys.block('peq')));
  expect(find.byKey(AppKeys.eqEditor), findsOneWidget);
  // Channel bar and chain sit above the editor: bring the curve into view.
  await h.tester.ensureVisible(find.byKey(AppKeys.eqGraph));
  await h.settle(const Duration(milliseconds: 100));
}

/// Screen position of the handle of [slot] (handles are painted).
Offset handleOf(AppHarness h, int slot, {int ch = top}) {
  final graph = find.byKey(AppKeys.eqGraph);
  final box = h.tester.getRect(graph);
  final d = h.device(host);
  final b = d.value(band(slot, ch)) as FilterBand;
  final r = h.controller.eq.response(d, ChannelIo.output, ch);
  return box.topLeft + EqGeometry(box.size).handle(slot, b, r);
}

void main() {
  group('EQ editor (U4)', () {
    testApp('PEQ opens the editor with curve, bands and read-back values; nothing written', (
      h,
    ) async {
      await openPeq(h);
      expect(find.byKey(AppKeys.eqGraph), findsOneWidget);
      for (var s = 0; s < filterSlotCount; s++) {
        expect(find.byKey(AppKeys.eqBand(s)), findsOneWidget);
      }
      expect(find.byKey(AppKeys.eqComputed), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Band 1, on, Peaking, 250 Hz, −2\.5 dB, Q 1\.40, confirmed$'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp(r'^High-pass, on, Linkwitz-Riley 24 dB/oct, 100 Hz, confirmed$'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^EQ curve of Top L, computed, 3 bands active$')),
        findsOneWidget,
      );
      // Band 1 is selected first (first band that is on).
      expect(
        find.bySemanticsLabel(RegExp(r'^Top L Band 1 Gain, −2\.5 dB, confirmed$')),
        findsOneWidget,
      );
      expect(h.demo.amp(host).applied, isEmpty, reason: 'opening only reads');
    });

    testApp('HP/LP block selects the high-pass and offers only the documented slopes', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, top)));
      await h.tap(find.byKey(AppKeys.block('hplp')));
      expect(
        find.bySemanticsLabel(RegExp(r'^Top L High-pass Type, Linkwitz-Riley 24 dB/oct$')),
        findsOneWidget,
      );
      await h.choose(find.byKey(AppKeys.eqType), AppKeys.eqTypeItem(PassType.bw48.code));
      await h.settle(const Duration(seconds: 1));
      final b = band(highPassSlot).decode(h.demo.amp(host).image) as FilterBand;
      expect(b.type, PassType.bw48.code);
      expect(b.freqHz, 100);
      expect(h.device(host).stateOf(band(highPassSlot)), ParameterSyncState.confirmed);
      expect(find.byKey(AppKeys.eqGain), findsNothing, reason: 'no gain on HP/LP');
    });

    testApp('a band switch writes on/off, verified', (h) async {
      await openPeq(h);
      await h.tap(find.byKey(AppKeys.eqBandSwitch(5)));
      await h.settle(const Duration(seconds: 1));
      final b = band(5).decode(h.demo.amp(host).image) as FilterBand;
      expect(b.enabled, isTrue);
      expect(h.device(host).stateOf(band(5)), ParameterSyncState.confirmed);
      expect(
        find.bySemanticsLabel(RegExp(r'^EQ curve of Top L, computed, 4 bands active$')),
        findsOneWidget,
      );
    });

    testApp('dragging a handle sets frequency and gain; the drag is one undo step', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      final start = handleOf(h, 1);
      final g = await h.tester.startGesture(start, kind: PointerDeviceKind.mouse);
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(12, -6));
        await h.tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await h.settle(const Duration(seconds: 1));
      final b = band(1).decode(amp.image) as FilterBand;
      expect(b.freqHz, greaterThan(300));
      expect(b.gainDb, greaterThan(-2.5));
      expect(h.device(host).stateOf(band(1)), ParameterSyncState.confirmed);
      expect(h.controller.fleet!.history.undoCount, 1);
      // The response follows the read-back.
      final r = h.controller.eq.response(h.device(host), ChannelIo.output, top);
      expect(r.bands[1], b);

      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 1));
      expect(
        band(1).decode(amp.image),
        const FilterBand(type: 0, enabled: true, gainDb: -2.5, freqHz: 250, q: 1.4),
      );
    });

    testApp('scroll on a handle changes Q; double-click opens exact entry', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      final at = handleOf(h, 2);
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await h.tester.sendEventToBinding(pointer.hover(at));
      await h.tester.sendEventToBinding(pointer.scroll(const Offset(0, -20)));
      await h.settle(const Duration(seconds: 1));
      expect((band(2).decode(amp.image) as FilterBand).q, closeTo(2.24, 0.01));

      await h.tester.tapAt(handleOf(h, 2));
      await h.tester.pump(const Duration(milliseconds: 40));
      await h.tester.tapAt(handleOf(h, 2));
      await h.settle();
      expect(find.byKey(AppKeys.eqValuesDialog), findsOneWidget);
      await h.tester.enterText(find.byKey(AppKeys.eqValuesFreq), '2500');
      await h.tester.enterText(find.byKey(AppKeys.eqValuesGain), '-4,5');
      await h.tester.enterText(find.byKey(AppKeys.eqValuesQ), '3');
      await h.tap(find.byKey(AppKeys.eqValuesSave));
      await h.settle(const Duration(seconds: 1));
      expect(
        band(2).decode(amp.image),
        const FilterBand(type: 0, enabled: true, gainDb: -4.5, freqHz: 2500, q: 3),
      );
    });

    testApp('pinch on a handle changes Q (touch)', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      final at = handleOf(h, 1);
      final a = await h.tester.startGesture(at, pointer: 7);
      final b = await h.tester.startGesture(at + const Offset(30, 0), pointer: 8);
      for (var i = 0; i < 6; i++) {
        await a.moveBy(const Offset(-5, 0));
        await b.moveBy(const Offset(5, 0));
        await h.tester.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await h.settle(const Duration(seconds: 1));
      final band1 = band(1).decode(amp.image) as FilterBand;
      expect(band1.q, greaterThan(1.6), reason: 'fingers apart = higher Q');
      expect(band1.freqHz, 250, reason: 'pinch keeps the frequency');
    });

    testApp('numeric entry in the band detail; out of range is refused, nothing sent', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      await typeValue(h, AppKeys.eqGain, '-6');
      await h.settle(const Duration(seconds: 1));
      expect((band(1).decode(amp.image) as FilterBand).gainDb, -6);
      final writes = amp.applied.length;
      await typeValue(h, AppKeys.eqFreq, '50000');
      await h.settle(const Duration(seconds: 1));
      expect(amp.applied.length, writes);
      expect((band(1).decode(amp.image) as FilterBand).freqHz, 250);
    });

    testApp('a value the amp does not take: set vs amp, accept or send again', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      amp.clampFilterGainAboveDb = 6;
      await typeValue(h, AppKeys.eqGain, '12');
      await h.settle(const Duration(seconds: 2));
      expect(h.device(host).stateOf(band(1)), ParameterSyncState.deviating);
      expect(find.byKey(AppKeys.eqDeviation), findsOneWidget);
      expect(find.textContaining('Set Peaking · 250 Hz · 12.0 dB'), findsOneWidget);
      expect(find.textContaining('amp keeps Peaking · 250 Hz · 6.0 dB'), findsOneWidget);
      expect(h.controller.problems.count, greaterThan(0));

      amp.clampFilterGainAboveDb = null;
      await h.tap(find.byKey(AppKeys.eqRetry));
      await h.settle(const Duration(seconds: 1));
      expect((band(1).decode(amp.image) as FilterBand).gainDb, 12);
      expect(find.byKey(AppKeys.eqDeviation), findsNothing);

      amp.clampFilterGainAboveDb = 6;
      await typeValue(h, AppKeys.eqGain, '14');
      await h.settle(const Duration(seconds: 2));
      await h.tap(find.byKey(AppKeys.eqAccept));
      expect(h.device(host).stateOf(band(1)), ParameterSyncState.confirmed);
      expect(find.byKey(AppKeys.eqDeviation), findsNothing);
      h.controller.problems.refresh();
      expect(h.controller.problems.count, 0);
    });

    testApp('phase and group delay views; range and bypass', (h) async {
      await openPeq(h);
      expect(find.byKey(AppKeys.eqPhaseGraph), findsNothing);
      await h.tap(find.byKey(AppKeys.eqViewPhase));
      expect(find.byKey(AppKeys.eqPhaseGraph), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqViewGroupDelay));
      expect(find.bySemanticsLabel(RegExp(r'^Group delay, computed$')), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqViewGroupDelay));
      expect(find.byKey(AppKeys.eqPhaseGraph), findsNothing);
      await h.choose(find.byKey(AppKeys.eqRange), AppKeys.eqRangeItem(6));
      expect(find.text('Range ±6 dB'), findsWidgets);

      await h.tap(find.byKey(AppKeys.eqBypass));
      await h.settle(const Duration(seconds: 1));
      expect(
        DeviceParameter.channelBypass(top, ChannelIo.output).decode(h.demo.amp(host).image),
        isTrue,
      );
      final r = h.controller.eq.response(h.device(host), ChannelIo.output, top);
      expect(r.bypassed, isTrue);
      // Only the active FIR (demo tops) is left: it has its own switch.
      expect(r.total.magnitudeAt(3150), closeTo(r.fir!.magnitudeAt(3150), 1e-9));
    });

    testApp('the computed response is cached: rebuilds do not recompute', (h) async {
      await openPeq(h);
      final eq = h.controller.eq;
      final before = eq.computations;
      await h.settle(const Duration(seconds: 2)); // heartbeats, idle frames
      expect(eq.computations, before);
    });

    testApp('A/B: B starts as a copy; switching writes the other set', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      final a1 = band(1).decode(amp.image) as FilterBand;
      await h.tap(find.byKey(AppKeys.eqAb));
      expect(find.byKey(AppKeys.eqAbHint), findsOneWidget);
      // Switch to B (copy of A): nothing to write.
      final writes = amp.applied.length;
      await h.tap(find.byKey(AppKeys.eqAbSwitch));
      await h.settle(const Duration(seconds: 1));
      expect(amp.applied.length, writes);
      // Edit B.
      await typeValue(h, AppKeys.eqGain, '4');
      await h.settle(const Duration(seconds: 1));
      expect((band(1).decode(amp.image) as FilterBand).gainDb, 4);
      // Back to A.
      await h.tap(find.byKey(AppKeys.eqAbSwitch));
      await h.settle(const Duration(seconds: 1));
      expect(band(1).decode(amp.image), a1);
      // And to B again.
      await h.tap(find.byKey(AppKeys.eqAbSwitch));
      await h.settle(const Duration(seconds: 1));
      expect((band(1).decode(amp.image) as FilterBand).gainDb, 4);
      await h.tap(find.byKey(AppKeys.eqAbKeep));
      expect(find.byKey(AppKeys.eqAbHint), findsNothing);
      expect((band(1).decode(amp.image) as FilterBand).gainDb, 4);
    });

    testApp('copy and paste: bands only by default, crossover only when asked', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      await h.tap(find.byKey(AppKeys.eqCopy));
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
      await h.tap(find.byKey(AppKeys.eqPaste));
      expect(
        find.text('3 bands of Demo Amp 1 · Out 1 will be written and read back.'),
        findsOneWidget,
      );
      await h.tap(find.byKey(AppKeys.eqPasteConfirm));
      await h.settle(const Duration(seconds: 2));
      for (final s in peqSlots) {
        expect(band(s, 0).decode(amp.image), band(s).decode(amp.image), reason: 'slot $s');
      }
      // Sub crossover kept.
      expect((band(highPassSlot, 0).decode(amp.image) as FilterBand).freqHz, 30);
      expect((band(lowPassSlot, 0).decode(amp.image) as FilterBand).enabled, isTrue);

      await h.tap(find.byKey(AppKeys.eqPaste));
      expect(find.text('The bands are already the same.'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqPasteHpLp));
      await h.tap(find.byKey(AppKeys.eqPasteConfirm));
      await h.settle(const Duration(seconds: 2));
      expect((band(highPassSlot, 0).decode(amp.image) as FilterBand).freqHz, 100);
    });

    testApp('inspector: small computed curve opens the EQ', (h) async {
      await h.tap(find.byKey(AppKeys.channelRow(host, top)));
      expect(find.byKey(AppKeys.inspectorResponse), findsOneWidget);
      await h.tap(find.byKey(AppKeys.inspectorResponse));
      final ws = OpenDspApp.shellKey.currentState!.workspace!;
      expect(ws.channel, const WorkspaceChannel.output(top));
      expect(ws.block, ChainBlock.peq);
    });

    testApp('input EQ: same editor, inputs flat by default', (h) async {
      await h.tap(find.byKey(AppKeys.openWorkspace(host)));
      await h.tap(find.byKey(AppKeys.block('peq')));
      expect(
        find.bySemanticsLabel(RegExp(r'^EQ curve of Mix L, computed, 0 bands active$')),
        findsOneWidget,
      );
      await h.tap(find.byKey(AppKeys.eqBandSwitch(4)));
      await h.settle(const Duration(seconds: 1));
      expect(
        (band(4, 0, ChannelIo.input).decode(h.demo.amp(host).image) as FilterBand).enabled,
        isTrue,
      );
    });

    testApp('German texts and numbers', (h) async {
      await openPeq(h);
      expect(find.text('Parametrischer EQ'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Band 1, an, Glocke, 250 Hz, −2,5 dB, Q 1,40, bestätigt$')),
        findsOneWidget,
      );
      unawaited(Future<void>.value());
    }, settings: const AppSettings(language: AppLanguage.german));
  });
}
