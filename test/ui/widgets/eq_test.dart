// EQ editor (U4) against the demo fleet's simulated amps. Proves the UI and
// the app's write path against our own amp model, not the device.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show InkWell;
import 'package:open_dsp_controller/app/fir_files.dart' show PickedFile;
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/app/show_files.dart' show MemoryShowFileSource;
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
    testApp('PEQ opens the editor with curve, table and read-back values; nothing written', (
      h,
    ) async {
      await openPeq(h);
      expect(find.byKey(AppKeys.eqGraph), findsOneWidget);
      expect(find.byKey(AppKeys.eqPeqTable), findsOneWidget);
      for (final s in peqSlots) {
        expect(find.byKey(AppKeys.eqBand(s)), findsOneWidget);
      }
      expect(find.byKey(AppKeys.eqPassCard(highPassSlot)), findsNothing, reason: 'own page');
      expect(find.byKey(AppKeys.eqView), findsOneWidget, reason: 'outputs: views');
      expect(find.byKey(AppKeys.eqCompare), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^EQ curve of Top L, computed, 3 bands active$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Top L Band 1 Gain, −2\.5 dB, confirmed$')),
        findsOneWidget,
      );
      expect(h.demo.amp(host).applied, isEmpty, reason: 'opening only reads');
    });

    testApp('output Weiche: own page, pass cards, only the documented slopes', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, top)));
      await h.tap(find.byKey(AppKeys.block('hplp')));
      expect(find.byKey(AppKeys.eqPassCard(highPassSlot)), findsOneWidget);
      expect(find.byKey(AppKeys.eqPeqTable), findsNothing);
      expect(find.byKey(AppKeys.eqView), findsOneWidget);
      await h.tester.ensureVisible(
        find.byKey(AppKeys.eqPassFamilyItem(highPassSlot, 'butterworth')),
      );
      await h.tap(find.byKey(AppKeys.eqPassFamilyItem(highPassSlot, 'butterworth')));
      await h.settle(const Duration(seconds: 1));
      await h.tap(find.byKey(AppKeys.eqPassSlopeItem(highPassSlot, 48)));
      await h.settle(const Duration(seconds: 1));
      final b = band(highPassSlot).decode(h.demo.amp(host).image) as FilterBand;
      expect(b.type, PassType.bw48.code);
      expect(b.freqHz, 100);
      expect(h.device(host).stateOf(band(highPassSlot)), ParameterSyncState.confirmed);
      // Bessel: no 48 dB/oct.
      await h.tap(find.byKey(AppKeys.eqPassFamilyItem(highPassSlot, 'bessel')));
      await h.settle(const Duration(seconds: 1));
      final slope48 = h.tester.widget<InkWell>(
        find.byKey(AppKeys.eqPassSlopeItem(highPassSlot, 48)),
      );
      expect(slope48.onTap, isNull);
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

    testApp('numeric entry in the table; out of range is refused, nothing sent', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      await h.tester.ensureVisible(find.byKey(AppKeys.eqRowGain(1)));
      await typeValue(h, AppKeys.eqRowGain(1), '-6');
      await h.settle(const Duration(seconds: 1));
      expect((band(1).decode(amp.image) as FilterBand).gainDb, -6);
      final writes = amp.applied.length;
      await typeValue(h, AppKeys.eqRowFreq(1), '50000');
      await h.settle(const Duration(seconds: 1));
      expect(amp.applied.length, writes);
      expect((band(1).decode(amp.image) as FilterBand).freqHz, 250);
    });

    testApp('a band turned into a shelf gets a Q that does not ring', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      // Band 2 is a bell with Q 2.
      await h.tap(find.byKey(AppKeys.eqRowType(2)));
      await h.settle();
      await h.tester.tap(find.byKey(AppKeys.eqRowTypeItem(2, PeqType.lowShelf.code)).last);
      await h.settle(const Duration(seconds: 1));
      final b = band(2).decode(amp.image) as FilterBand;
      expect((b.type, b.q), (PeqType.lowShelf.code, 1.25));
      // More is refused for a shelf, nothing is sent.
      await typeValue(h, AppKeys.eqRowQ(2), '4');
      await h.settle(const Duration(seconds: 1));
      expect((band(2).decode(amp.image) as FilterBand).q, 1.25);
      // The range of the gain field is the one the core checks: +24 dB.
      await typeValue(h, AppKeys.eqRowGain(1), '18');
      await h.settle(const Duration(seconds: 1));
      expect((band(1).decode(amp.image) as FilterBand).gainDb, 18);
    });

    testApp('a value the amp does not take: set vs amp, accept or send again (iPad detail)', (
      h,
    ) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      amp.clampFilterGainAboveDb = 6;
      await typeValue(h, AppKeys.eqGain, '12');
      await h.settle(const Duration(seconds: 2));
      expect(h.device(host).stateOf(band(1)), ParameterSyncState.deviating);
      expect(find.byKey(AppKeys.eqDeviation), findsOneWidget);
      expect(find.textContaining('Sent Peaking · 250 Hz · 12.0 dB'), findsOneWidget);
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
    }, size: TestSizes.ipad);

    testApp('phase and group delay views of the whole path; range and bypass', (h) async {
      await openPeq(h);
      expect(find.byKey(AppKeys.eqPhaseGraph), findsNothing);
      await h.tap(find.byKey(AppKeys.eqViewPhase));
      expect(find.byKey(AppKeys.eqPhaseGraph), findsOneWidget);
      expect(find.byKey(AppKeys.eqGraph), findsNothing);
      expect(find.byKey(AppKeys.eqRange), findsNothing, reason: 'phase has its own range');
      expect(find.text('±180°'), findsOneWidget);
      // Top L is fed by Mix L (and Mix R): the path names the loudest input.
      expect(find.textContaining('Mix L'), findsWidgets);
      expect(find.byKey(AppKeys.eqPathCaption), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqViewGroupDelay));
      expect(find.bySemanticsLabel(RegExp(r'^Group delay of Top L')), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqViewResponse));
      expect(find.byKey(AppKeys.eqPhaseGraph), findsNothing);
      await h.choose(find.byKey(AppKeys.eqRange), AppKeys.eqRangeItem(6));
      expect(find.text('Range ±6 dB'), findsWidgets);

      // The tops have an active high-pass: bypassing asks first (level 3,
      // DECISIONS 3c); a short hold does nothing, Cancel does nothing.
      await h.tap(find.byKey(AppKeys.eqBypass));
      expect(find.byKey(AppKeys.eqBypassDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqDangerCancel));
      expect(
        DeviceParameter.channelBypass(top, ChannelIo.output).decode(h.demo.amp(host).image),
        isFalse,
      );
      await h.tap(find.byKey(AppKeys.eqBypass));
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 600));
      expect(find.byKey(AppKeys.eqBypassDialog), findsOneWidget);
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.eqBypassDialog), findsNothing);
      expect(
        DeviceParameter.channelBypass(top, ChannelIo.output).decode(h.demo.amp(host).image),
        isTrue,
      );
      final r = h.controller.eq.response(h.device(host), ChannelIo.output, top);
      expect(r.bypassed, isTrue);
      // Only the active FIR (demo tops) is left: it has its own switch.
      expect(r.total.magnitudeAt(3150), closeTo(r.fir!.magnitudeAt(3150), 1e-9));
    });

    testApp('phase overlay: right axis, read-out, kept across pages; nothing written', (h) async {
      await openPeq(h);
      EqGraph graph() => h.tester.widget<EqGraph>(find.byKey(AppKeys.eqGraph));
      expect(graph().phase, isNull, reason: 'off by default');
      expect(find.byKey(AppKeys.eqPhaseOverlay), findsNothing, reason: 'offered in the menu');
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqPhaseOverlayItem);
      final d = h.device(host);
      final peq = h.controller.eq.partial(d, ChannelIo.output, top, peqSlots.toSet());
      expect(graph().phase, same(peq.total), reason: 'phase of the drawn curve');
      expect(find.text('Phase (right axis)'), findsOneWidget);

      // The handles keep working on the narrower plot.
      final box = h.tester.getRect(find.byKey(AppKeys.eqGraph));
      final at =
          box.topLeft +
          EqGeometry(
            box.size,
            padding: EqGeometry.phasePadding,
          ).handle(2, d.value(band(2)) as FilterBand, peq);
      final mouse = TestPointer(3, PointerDeviceKind.mouse);
      await h.tester.sendEventToBinding(mouse.hover(at));
      await h.tester.pump();
      final chip = find.descendant(
        of: find.byKey(AppKeys.eqCursor),
        matching: find.textContaining('°'),
      );
      expect(chip, findsOneWidget);
      await h.tester.tapAt(at);
      await h.settle(const Duration(milliseconds: 400));
      expect(graph().selected, 2);
      expect(h.demo.amp(host).applied, isEmpty, reason: 'display only');

      // The crossover page shows the phase of its own curve.
      await h.tap(find.byKey(AppKeys.block('hplp')));
      final xo = h.controller.eq.partial(d, ChannelIo.output, top, {highPassSlot, lowPassSlot});
      expect(graph().phase, same(xo.total));
      await h.tap(find.byKey(AppKeys.eqPhaseOverlay));
      expect(graph().phase, isNull);

      // Only in the response view: the phase view has its own graph.
      await h.tap(find.byKey(AppKeys.eqViewPhase));
      expect(find.byKey(AppKeys.eqPhaseOverlay), findsNothing);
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
      await h.tester.ensureVisible(find.byKey(AppKeys.eqRowGain(1)));
      await typeValue(h, AppKeys.eqRowGain(1), '4');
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
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqCopy);
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqPaste);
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

      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqPaste);
      expect(find.text('The bands are already the same.'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqPasteHpLp));
      await h.tap(find.byKey(AppKeys.eqPasteConfirm));
      await h.settle(const Duration(seconds: 2));
      expect((band(highPassSlot, 0).decode(amp.image) as FilterBand).freqHz, 100);
    });

    testApp('reset: bands flat and off, crossover stays, one undo step', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      final before = Uint8List.fromList(amp.image);
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqReset);
      await h.settle(const Duration(seconds: 2));
      for (final s in peqSlots) {
        expect(band(s).decode(amp.image), neutralPeqBand(s));
      }
      for (final s in [highPassSlot, lowPassSlot]) {
        expect(band(s).decode(amp.image), band(s).decode(before));
      }
      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 2));
      for (final s in peqSlots) {
        expect(band(s).decode(amp.image), band(s).decode(before));
      }
    });

    testApp('EQ file: save, reset, open; a wrong file is refused', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      final before = Uint8List.fromList(amp.image);
      final files = h.controller.showFiles as MemoryShowFileSource;
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqFileSave);
      final name = files.saved.keys.single;
      expect(name, endsWith('.dspeq'));
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqReset);
      await h.settle(const Duration(seconds: 2));
      files.nextEq = PickedFile(name, files.saved[name]!);
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqFileOpen);
      await h.tap(find.byKey(AppKeys.eqPasteConfirm));
      await h.settle(const Duration(seconds: 2));
      for (final s in peqSlots) {
        expect(band(s).decode(amp.image), band(s).decode(before));
      }
      final now = Uint8List.fromList(amp.image);
      files.nextEq = PickedFile('x.dspeq', Uint8List.fromList('{"format":"x"}'.codeUnits));
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqFileOpen);
      expect(find.byKey(AppKeys.eqFileResult), findsOneWidget);
      expect(find.byKey(AppKeys.eqPasteConfirm), findsNothing);
      expect(amp.image, now);
    });

    testApp('an EQ file that switches the high-pass off asks with a red hold', (h) async {
      await openPeq(h);
      final amp = h.demo.amp(host);
      final files = h.controller.showFiles as MemoryShowFileSource;
      final bands = [
        for (var s = 0; s < filterSlotCount; s++) band(s).decode(amp.image) as FilterBand,
      ];
      final hp = bands[highPassSlot];
      expect(hp.enabled, isTrue);
      bands[highPassSlot] = FilterBand(
        type: hp.type,
        enabled: false,
        gainDb: hp.gainDb,
        freqHz: hp.freqHz,
        q: hp.q,
      );
      files.nextEq = PickedFile(
        'x.dspeq',
        Uint8List.fromList(EqFile(name: 'x', bands: bands).encode().codeUnits),
      );
      await h.choose(find.byKey(AppKeys.eqMore), AppKeys.eqFileOpen);
      await h.tap(find.byKey(AppKeys.eqPasteHpLp));
      await h.tap(find.byKey(AppKeys.eqPasteConfirm));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.eqHpOffDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqDangerCancel));
      await h.settle(const Duration(seconds: 1));
      expect((band(highPassSlot).decode(amp.image) as FilterBand).enabled, isTrue);
    });

    testApp('inspector: small computed curve opens the EQ', (h) async {
      await h.tap(find.byKey(AppKeys.channelRow(host, top)));
      expect(find.byKey(AppKeys.inspectorResponse), findsOneWidget);
      await h.tap(find.byKey(AppKeys.inspectorResponse));
      final ws = OpenDspApp.shellKey.currentState!.workspace!;
      expect(ws.channel, const WorkspaceChannel.output(top));
      expect(ws.block, ChainBlock.peq);
    });

    testApp('input Weiche and PEQ are pages of their own (DECISIONS 3b/3c)', (h) async {
      // Mix L of the first amp: HP 25 Hz, bands 1 and 2 on (demo).
      await h.openAmpPage(host);
      await h.tap(find.byKey(AppKeys.block('peq')));
      expect(
        find.bySemanticsLabel(RegExp(r'^EQ curve of Mix L, computed, 2 bands active$')),
        findsOneWidget,
      );
      expect(find.byKey(AppKeys.eqPeqTable), findsOneWidget);
      expect(find.byKey(AppKeys.eqViewPhase), findsNothing, reason: 'inputs: no phase view');
      expect(find.byKey(AppKeys.eqPhaseOverlay), findsNothing);
      expect(find.byKey(AppKeys.eqPassCard(highPassSlot)), findsNothing);
      await h.tester.ensureVisible(find.byKey(AppKeys.eqBandSwitch(4)));
      await h.tap(find.byKey(AppKeys.eqBandSwitch(4)));
      await h.settle(const Duration(seconds: 1));
      expect(
        (band(4, 0, ChannelIo.input).decode(h.demo.amp(host).image) as FilterBand).enabled,
        isTrue,
      );
      // Table: typed gain goes to the amp.
      await h.tester.ensureVisible(find.byKey(AppKeys.eqRowGain(4)));
      await typeValue(h, AppKeys.eqRowGain(4), '-3');
      await h.settle(const Duration(seconds: 1));
      expect((band(4, 0, ChannelIo.input).decode(h.demo.amp(host).image) as FilterBand).gainDb, -3);

      // Weiche: HP/LP cards; Bessel has no 18 dB/oct.
      await h.tap(find.byKey(AppKeys.block('hplp')));
      expect(find.byKey(AppKeys.eqPassCard(highPassSlot)), findsOneWidget);
      expect(find.byKey(AppKeys.eqPeqTable), findsNothing);
      await h.tester.ensureVisible(find.byKey(AppKeys.eqPassFamilyItem(highPassSlot, 'bessel')));
      await h.tap(find.byKey(AppKeys.eqPassFamilyItem(highPassSlot, 'bessel')));
      await h.settle(const Duration(seconds: 1));
      final hp =
          band(highPassSlot, 0, ChannelIo.input).decode(h.demo.amp(host).image) as FilterBand;
      expect(PassType.fromCode(hp.type), PassType.be24, reason: 'BW24 -> Bessel keeps 24');
      final slope18 = h.tester.widget<InkWell>(
        find.byKey(AppKeys.eqPassSlopeItem(highPassSlot, 18)),
      );
      expect(slope18.onTap, isNull);
    });

    testApp('input high-pass off asks first; the outputs it feeds are named', (h) async {
      await h.openAmpPage(host);
      await h.tap(find.byKey(AppKeys.block('hplp')));
      await h.tester.ensureVisible(find.byKey(AppKeys.eqBandSwitch(highPassSlot)));
      await h.tap(find.byKey(AppKeys.eqBandSwitch(highPassSlot)));
      expect(find.byKey(AppKeys.eqHpOffDialog), findsOneWidget);
      expect(find.textContaining('Sub L and Sub R'), findsWidgets);
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      final hp =
          band(highPassSlot, 0, ChannelIo.input).decode(h.demo.amp(host).image) as FilterBand;
      expect(hp.enabled, isFalse);
      // Back on (safer): instant, no question.
      await h.tap(find.byKey(AppKeys.eqBandSwitch(highPassSlot)));
      expect(find.byKey(AppKeys.eqHpOffDialog), findsNothing);
      await h.settle(const Duration(seconds: 1));
      expect(
        (band(
          highPassSlot,
          0,
          ChannelIo.input,
        ).decode(h.demo.amp(host).image) as FilterBand).enabled,
        isTrue,
      );
    });

    testApp('an input that feeds no output switches its high-pass off at once', (h) async {
      // In 4 with its only matrix route (to Out 4) switched off.
      unawaited(h.controller.fleet!.setParameter(host, DeviceParameter.matrixMute(3, 3), true));
      await h.settle(const Duration(seconds: 1));
      await h.openAmpPage(host);
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'in4')));
      await h.tap(find.byKey(AppKeys.block('hplp')));
      await h.tester.ensureVisible(find.byKey(AppKeys.eqBandSwitch(highPassSlot)));
      await h.tap(find.byKey(AppKeys.eqBandSwitch(highPassSlot)));
      await h.settle(const Duration(seconds: 1));
      expect(
        (band(
          highPassSlot,
          3,
          ChannelIo.input,
        ).decode(h.demo.amp(host).image) as FilterBand).enabled,
        isTrue,
      );
      await h.tap(find.byKey(AppKeys.eqBandSwitch(highPassSlot)));
      expect(find.byKey(AppKeys.eqHpOffDialog), findsNothing);
    });

    testApp('Filter überbrücken: banner and bypassed chain, back on at once', (h) async {
      await h.openAmpPage(host);
      await h.tap(find.byKey(AppKeys.block('peq')));
      await h.tap(find.byKey(AppKeys.eqBypass));
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.eqBypassBanner), findsOneWidget);
      expect(find.text('bypassed'), findsNWidgets(2), reason: 'Weiche and PEQ blocks');
      await h.tap(find.byKey(AppKeys.eqBypassReenable));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.eqBypassBanner), findsNothing);
      expect(
        DeviceParameter.channelBypass(0, ChannelIo.input).decode(h.demo.amp(host).image),
        isFalse,
      );
    });

    testApp('German texts and numbers', (h) async {
      await openPeq(h);
      expect(find.text('Frequenzgang'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Top L Band 1 Gain, −2,5 dB, bestätigt$')),
        findsOneWidget,
      );
      unawaited(Future<void>.value());
    }, settings: const AppSettings(language: AppLanguage.german));
  });
}
