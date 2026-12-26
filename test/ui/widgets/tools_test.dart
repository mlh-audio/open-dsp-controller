import 'dart:async';

// Tools package: channel copy/paste and the crossover view (compare + sum)
// against the demo fleet's simulated amps. Proves the UI and the app's
// write path against our own amp model, not the device.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons, InkWell;
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/widgets/block_chain.dart';

import '../flows/flows.dart' show typeValue;
import '../support/app_harness.dart';

const host = '192.0.2.11';
const host2 = '192.0.2.12';

/// First demo amp: Out 1 "Sub L", Out 2 "Sub R", Out 3 "Top L", Out 4 "Top R".
const subL = 0, subR = 1, topL = 2;

DeviceParameter band(int slot, int ch) => DeviceParameter.filterBand(ch, ChannelIo.output, slot);
DeviceParameter lim(ParameterKind k, int ch) => DeviceParameter.limiter(k, ch);

Future<void> openPeq(AppHarness h, int ch) async {
  await h.tap(find.byKey(AppKeys.openChannel(host, ch)));
  await h.tap(find.byKey(AppKeys.block('peq')));
  expect(find.byKey(AppKeys.eqEditor), findsOneWidget);
}

void main() {
  group('Channel copy/paste', () {
    testApp('paste into two channels on two Amps: preview, verified writes, level kept', (h) async {
      await openPeq(h, topL);
      final amp = h.demo.amp(host);
      final amp2 = h.demo.amp(host2);
      await h.tap(find.byKey(AppKeys.channelCopy));
      expect(find.text('Settings of Demo Amp 1 · Top L copied'), findsOneWidget);
      expect(h.controller.clipboard.copy?.source, 'Demo Amp 1 · Top L');
      // Paste onto Sub R; also tick Amp 2 · Out 1.
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out2')));
      await h.tap(find.byKey(AppKeys.channelPaste));
      expect(find.byKey(AppKeys.channelPasteDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.channelPasteTarget(host2, 'out1')));
      // The source itself is not offered as a target.
      final source = h.tester.widget(find.byKey(AppKeys.channelPasteTarget(host, 'out3')));
      expect((source as dynamic).onSelected, isNull);
      // Preview: limiters (3 values) and gate of Sub R change; level is not ticked.
      expect(find.textContaining('Demo Amp 1 · Sub R'), findsWidgets);
      expect(find.textContaining('Limiters RMS and peak: 3 values'), findsWidgets);
      expect(find.textContaining('Gate'), findsWidgets);
      // The level chip, but no preview row for the level.
      expect(
        find.descendant(
          of: find.byKey(AppKeys.channelPasteDialog),
          matching: find.textContaining('Level'),
        ),
        findsOneWidget,
      );
      h.demo.amp(host).applied.clear();
      await h.tap(find.byKey(AppKeys.channelPasteConfirm));
      await h.settle(const Duration(seconds: 4));
      expect(find.text('Pasted into 2 channels'), findsOneWidget);

      for (var s = 0; s < filterSlotCount; s++) {
        expect(band(s, subR).decode(amp.image), band(s, topL).decode(amp.image), reason: 'slot $s');
        expect(
          band(s, 0).decode(amp2.image),
          band(s, topL).decode(amp.image),
          reason: 'amp 2 slot $s',
        );
      }
      expect(lim(ParameterKind.rmsThreshold, subR).decode(amp.image), 28.0);
      expect(lim(ParameterKind.peakThreshold, subR).decode(amp.image), 56.0);
      expect(lim(ParameterKind.rmsAttack, subR).decode(amp.image), 20);
      expect(DeviceParameter.noiseGate(subR).decode(amp.image), isTrue);
      // Level is not pasted by default (Sub R stays at −3 dB).
      expect(DeviceParameter.volume(subR, ChannelIo.output).decode(amp.image), -3.0);
      expect(h.device(host).stateOf(band(highPassSlot, subR)), ParameterSyncState.confirmed);
      expect(
        h.device(host).stateOf(lim(ParameterKind.rmsThreshold, subR)),
        ParameterSyncState.confirmed,
      );

      // One undo step per Amp: the last one (Amp 2) first, then Sub R's
      // filters come back.
      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 2));
      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 2));
      expect((band(highPassSlot, subR).decode(amp.image) as FilterBand).freqHz, 30);
      expect((band(lowPassSlot, subR).decode(amp.image) as FilterBand).enabled, isTrue);
    });

    testApp('sections: only what is ticked; nothing to change disables Paste', (h) async {
      await openPeq(h, topL);
      final amp = h.demo.amp(host);
      await h.tap(find.byKey(AppKeys.channelCopy));
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
      await h.tap(find.byKey(AppKeys.channelPaste));
      // Only the level: Sub L −3 dB -> 0 dB.
      for (final s in ['eq', 'delay', 'polarity', 'noiseGate', 'limiters']) {
        await h.tap(find.byKey(AppKeys.channelPasteSection(s)));
      }
      await h.tap(find.byKey(AppKeys.channelPasteSection('level')));
      expect(find.textContaining('Level −3.0 dB → 0.0 dB'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.channelPasteConfirm));
      await h.settle(const Duration(seconds: 2));
      expect(DeviceParameter.volume(subL, ChannelIo.output).decode(amp.image), 0.0);
      expect((band(highPassSlot, subL).decode(amp.image) as FilterBand).freqHz, 30);

      await h.tap(find.byKey(AppKeys.channelPaste));
      for (final s in ['eq', 'delay', 'polarity', 'noiseGate', 'limiters']) {
        await h.tap(find.byKey(AppKeys.channelPasteSection(s)));
      }
      await h.tap(find.byKey(AppKeys.channelPasteSection('level')));
      expect(find.textContaining('Nothing to change'), findsWidgets);
      final confirm = h.tester.widget(find.byKey(AppKeys.channelPasteConfirm));
      expect((confirm as dynamic).onPressed, isNull);
      await h.tap(find.byKey(AppKeys.channelPasteCancel));
      expect(find.byKey(AppKeys.channelPasteDialog), findsNothing);
    });

    testApp('inputs paste only into inputs; Paste hides on outputs', (h) async {
      await h.openAmpPage(host);
      await h.tap(find.byKey(AppKeys.block('peq')));
      await h.tap(find.byKey(AppKeys.channelCopy));
      expect(h.controller.clipboard.copy?.io, ChannelIo.input);
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
      expect(find.byKey(AppKeys.channelPaste), findsNothing);
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'in2')));
      await h.tap(find.byKey(AppKeys.channelPaste));
      expect(find.byKey(AppKeys.channelPasteSection('limiters')), findsNothing);
      await h.tap(find.byKey(AppKeys.channelPasteCancel));
    });
  });

  group('Crossover view', () {
    testApp('compare Top L with Sub L: dashed curve, sum, legend; nothing written', (h) async {
      await openPeq(h, topL);
      h.demo.amp(host).applied.clear();
      await h.choose(find.byKey(AppKeys.eqCompare), AppKeys.eqCompareItem(host, 'out1'));
      await h.settle(const Duration(seconds: 1));
      final key = (host: host, io: ChannelIo.output, channel: topL);
      expect(h.controller.eq.compareOf(key)?.channel, subL);
      expect(h.controller.eq.sumOn(key), isTrue);
      expect(find.byKey(AppKeys.eqCompareLegend), findsOneWidget);
      // Same amp: the chip and the legend use the short name.
      expect(find.text('Sub L'), findsWidgets);
      expect(find.text('Sum'), findsOneWidget, reason: 'legend');

      final d = h.device(host);
      final view = h.controller.eq.compareView(
        d,
        topL,
        d,
        subL,
        own: h.controller.eq.response(d, ChannelIo.output, topL),
        withSum: true,
      )!;
      // Sub L sits 3 dB below Top L (−3 dB vs 0 dB output level).
      expect(view.otherLevelDb, -3);
      // Far from the crossover each side dominates the sum.
      final sum = view.sum!;
      // Whole paths (DECISIONS 4b): input Weiche/PEQ + matrix + output.
      final own = view.own.total;
      expect(sum.magnitudeAt(5000), closeTo(own.magnitudeAt(5000), 0.5));
      expect(sum.magnitudeAt(40), closeTo(view.other.total.magnitudeAt(40) - 3, 0.5));

      await h.tap(find.byKey(AppKeys.eqCompareSum));
      expect(h.controller.eq.sumOn(key), isFalse);
      expect(find.text('Sum'), findsNothing);
      await h.choose(find.byKey(AppKeys.eqCompare), AppKeys.eqCompareNone);
      expect(h.controller.eq.compareOf(key), isNull);
      expect(find.byKey(AppKeys.eqCompareLegend), findsNothing);
      expect(
        h.demo.amp(host).applied.where((c) => c.header.function != FunctionCode.fir),
        isEmpty,
        reason: 'the view only reads',
      );
    });
  });

  group('Power class and bridge', () {
    Future<void> openLimiter(AppHarness h, int ch) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, ch)));
      await h.tap(find.byKey(AppKeys.block(ChainBlock.limiter.id)));
    }

    testApp('limiter shows the Amp maximum and refuses a threshold above it', (h) async {
      await openLimiter(h, topL);
      // The simulated amp reports 90 Vrms / 130 Vp.
      expect(find.bySemanticsLabel(RegExp('90.0 Vrms · 130.0 Vp')), findsOneWidget);
      h.demo.amp(host).applied.clear();
      await typeValue(h, AppKeys.limiterRmsThreshold(host, topL), '95');
      await h.settle(const Duration(seconds: 1));
      expect(lim(ParameterKind.rmsThreshold, topL).decode(h.demo.amp(host).image), 28.0);
      expect(h.demo.amp(host).applied, isEmpty, reason: 'refused before sending');
      // Within the maximum it is written.
      await typeValue(h, AppKeys.limiterRmsThreshold(host, topL), '85');
      await h.settle(const Duration(seconds: 1));
      expect(lim(ParameterKind.rmsThreshold, topL).decode(h.demo.amp(host).image), 85.0);
      expect(find.byKey(AppKeys.limiterRealEstimate(host, topL)), findsNothing);
      expect(find.byKey(AppKeys.limiterBridged(host, topL)), findsNothing);
    });

    testApp('amp page: maximum, rated voltage mismatch, estimate on the limiter', (h) async {
      await h.openAmpPage(host);
      await h.tap(find.byKey(AppKeys.deviceSelect(host)));
      expect(find.byKey(AppKeys.classSection(host)), findsOneWidget);
      expect(find.text('90.0 Vrms · 130.0 Vp'), findsOneWidget);
      expect(find.byKey(AppKeys.bridgeState(host, 0)), findsOneWidget);
      expect(find.text('off (stereo)'), findsNWidgets(2));
      h.demo.amp(host).applied.clear();
      await h.tap(find.byKey(AppKeys.classRated(host)));
      await h.tester.enterText(find.byKey(AppKeys.classRatedField), '126,5');
      await h.tap(find.byKey(AppKeys.classRatedSave));
      expect(h.controller.ratedVrmsOf(host), 126.5);
      expect(find.byKey(AppKeys.classMismatch(host)), findsOneWidget);
      // 80 V set on a 90 V class with 126.5 V rated: about 112.4 V real.
      expect(find.textContaining('80.0 V set ≈ 112.4 V real'), findsOneWidget);
      expect(h.demo.amp(host).applied, isEmpty, reason: 'app-side only');

      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out3')));
      await h.tap(find.byKey(AppKeys.block(ChainBlock.limiter.id)));
      // Top L: 28 Vrms / 56 Vp set.
      expect(find.textContaining('real ≈ 39.4 Vrms · 78.7 Vp'), findsOneWidget);

      // A fitting rated voltage clears the warning.
      await h.tap(find.byKey(AppKeys.deviceSelect(host)));
      await h.tap(find.byKey(AppKeys.classRated(host)));
      await h.tester.enterText(find.byKey(AppKeys.classRatedField), '89');
      await h.tap(find.byKey(AppKeys.classRatedSave));
      expect(find.byKey(AppKeys.classMismatch(host)), findsNothing);
      expect(find.text('fits'), findsOneWidget);
    });

    testApp('a bridged pair shows on the device page and the output page (twice the voltage)', (
      h,
    ) async {
      Future<void> openOutput(int ch) async {
        await h.tap(find.byKey(AppKeys.openChannel(host, ch)));
        await h.tap(find.byKey(AppKeys.block(ChainBlock.output.id)));
      }

      // Set on the amp; opening the amp page again reads the state again.
      await openOutput(topL);
      expect(find.byKey(AppKeys.limiterBridged(host, topL)), findsNothing);
      DeviceParameter.bridge(1).writeInto(h.demo.amp(host).image, 0);
      await h.tap(find.byKey(AppKeys.navOverview));
      await openOutput(topL);
      await h.settle(const Duration(seconds: 2));
      expect(find.byKey(AppKeys.limiterBridged(host, topL)), findsOneWidget);
      expect(find.textContaining('Out 3+4 bridged'), findsOneWidget);
      expect(find.textContaining('≈ 56.0 Vrms (computed)'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
      await h.tap(find.byKey(AppKeys.block(ChainBlock.output.id)));
      expect(find.byKey(AppKeys.limiterBridged(host, subL)), findsNothing);
      await h.tap(find.byKey(AppKeys.deviceSelect(host)));
      expect(find.text('on (bridged)'), findsOneWidget);
      // 2 = parallel: neither bridged nor stereo.
      DeviceParameter.bridge(1).writeInto(h.demo.amp(host).image, 2);
      unawaited(h.controller.fleet!.refresh(host));
      await h.settle(const Duration(seconds: 2));
      expect(find.text('off (parallel)'), findsOneWidget);
    });
  });

  group('Speaker presets', () {
    Finder lockGlyph(ChainBlock b) => find.descendant(
      of: find.byKey(AppKeys.block(b.id)),
      matching: find.byIcon(Icons.lock_rounded),
    );

    Future<void> saveAs(AppHarness h, String name, {bool withPeq = false}) async {
      await h.tap(find.byKey(AppKeys.presetBar));
      await h.tap(find.byKey(AppKeys.presetSave));
      expect(find.byKey(AppKeys.presetSaveDialog), findsOneWidget);
      await h.tester.enterText(find.byKey(AppKeys.presetSaveName), name);
      if (withPeq) await h.tap(find.byKey(AppKeys.presetSaveWithPeq));
      await h.tap(find.byKey(AppKeys.presetSaveConfirm));
    }

    testApp('save an output as preset: bound, locked, unlock is logged, detach', (h) async {
      await openPeq(h, topL);
      expect(find.byKey(AppKeys.presetBar), findsOneWidget);
      expect(find.text('none'), findsOneWidget);
      h.demo.amp(host).applied.clear();
      await saveAs(h, 'Top 12/1');
      final presets = h.controller.speakerPresets;
      expect(presets.library.single.name, 'Top 12/1');
      expect(presets.library.single.hasPeq, isFalse);
      expect(h.demo.amp(host).applied, isEmpty, reason: 'saving sends nothing');
      expect(find.text('Saved "Top 12/1" in the library'), findsOneWidget);
      final lock = presets.lockOf(host, topL)!;
      expect(lock.locked, isTrue);
      expect(lock.slots, {highPassSlot, lowPassSlot});
      expect(h.controller.show!.show.speakerPresets.single.name, 'Top 12/1');
      expect(find.byKey(AppKeys.presetState), findsOneWidget);
      expect(find.byKey(AppKeys.presetDiff), findsNothing);
      // HP/LP and limiter are locked, the PEQ stays free.
      expect(lockGlyph(ChainBlock.hpLp), findsOneWidget);
      expect(lockGlyph(ChainBlock.limiter), findsOneWidget);
      expect(lockGlyph(ChainBlock.peq), findsNothing);
      expect(find.byKey(AppKeys.eqPresetLocked), findsOneWidget);
      await h.tap(find.byKey(AppKeys.block(ChainBlock.limiter.id)));
      expect(find.byKey(AppKeys.limiterPresetLocked(host, topL)), findsOneWidget);

      await h.tap(find.byKey(AppKeys.presetBar));
      await h.tap(find.byKey(AppKeys.presetLockToggle));
      expect(presets.lockOf(host, topL)!.locked, isFalse);
      expect(find.byKey(AppKeys.limiterPresetLocked(host, topL)), findsNothing);
      expect(lockGlyph(ChainBlock.limiter), findsNothing);
      expect(
        h.controller.eventLog.events.where((e) => e.kind == EventKind.speakerPresetUnlocked),
        hasLength(1),
      );
      // Unlocked: the limiter can be changed again. The preset is the
      // speaker limit (28 Vrms), so raising above it asks first (4f).
      await typeValue(h, AppKeys.limiterRmsThreshold(host, topL), '30');
      await h.settle(const Duration(milliseconds: 300));
      expect(find.byKey(AppKeys.limiterRaiseDialog), findsOneWidget);
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(lim(ParameterKind.rmsThreshold, topL).decode(h.demo.amp(host).image), 30.0);
      expect(find.text('1 value differs from the preset'), findsOneWidget);

      await h.tap(find.byKey(AppKeys.presetBar));
      await h.tap(find.byKey(AppKeys.presetDetach));
      expect(presets.lockOf(host, topL), isNull);
      expect(h.controller.show!.show.speakerPresets, isEmpty);
      expect(presets.library, hasLength(1), reason: 'the library keeps it');
      expect(find.text('none'), findsOneWidget);
    });

    testApp('apply from the library to another output, apply again, paste skips locked parts', (
      h,
    ) async {
      await openPeq(h, topL);
      await saveAs(h, 'Top 12/1', withPeq: true);
      final presets = h.controller.speakerPresets;
      final p = presets.library.single;
      expect(p.hasPeq, isTrue);
      final amp = h.demo.amp(host);

      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out2')));
      await h.tap(find.byKey(AppKeys.presetBar));
      await h.tap(find.byKey(AppKeys.presetLoad));
      expect(find.byKey(AppKeys.presetLibraryDialog), findsOneWidget);
      expect(find.textContaining('HP '), findsWidgets);
      await h.tap(find.byKey(AppKeys.presetItem(p.id)));
      await h.tap(find.byKey(AppKeys.presetApply));
      await h.settle(const Duration(seconds: 4));
      expect(find.text('"Top 12/1" applied and confirmed'), findsOneWidget);
      for (var s = 0; s < filterSlotCount; s++) {
        expect(band(s, subR).decode(amp.image), band(s, topL).decode(amp.image), reason: 'slot $s');
      }
      expect(lim(ParameterKind.rmsThreshold, subR).decode(amp.image), 28.0);
      expect(lim(ParameterKind.peakThreshold, subR).decode(amp.image), 56.0);
      expect(presets.lockOf(host, subR)!.locked, isTrue);
      expect(lockGlyph(ChainBlock.peq), findsOneWidget);
      expect(find.byKey(AppKeys.presetDiff), findsNothing);
      expect(
        h.controller.eventLog.events.where((e) => e.kind == EventKind.speakerPresetApplied),
        hasLength(1),
      );

      // Paste from Sub L onto the locked Sub R: the locked parts stay.
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
      await h.tap(find.byKey(AppKeys.channelCopy));
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out2')));
      await h.tap(find.byKey(AppKeys.channelPaste));
      expect(find.textContaining('parts locked by a speaker preset are skipped'), findsOneWidget);
      // Sub L differs from Sub R only in locked parts here: nothing to send.
      await h.tap(find.byKey(AppKeys.channelPasteCancel));
      expect(
        band(highPassSlot, subR).decode(amp.image),
        band(highPassSlot, topL).decode(amp.image),
      );
      expect(lim(ParameterKind.rmsThreshold, subR).decode(amp.image), 28.0);

      // Unlock, change, apply again: back to the preset and locked again.
      await h.tap(find.byKey(AppKeys.presetBar));
      await h.tap(find.byKey(AppKeys.presetLockToggle));
      expect(presets.lockOf(host, subR)!.locked, isFalse);
      await h.tap(find.byKey(AppKeys.block(ChainBlock.limiter.id)));
      expect(find.byKey(AppKeys.limiterRmsThreshold(host, subR)), findsOneWidget);
      await typeValue(h, AppKeys.limiterRmsThreshold(host, subR), '33');
      await h.settle(const Duration(milliseconds: 300));
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(find.text('1 value differs from the preset'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.presetBar));
      await h.tap(find.byKey(AppKeys.presetReapply));
      await h.settle(const Duration(seconds: 3));
      expect(lim(ParameterKind.rmsThreshold, subR).decode(amp.image), 28.0);
      expect(presets.lockOf(host, subR)!.locked, isTrue);
      expect(find.byKey(AppKeys.presetDiff), findsNothing);

      // Locked: the bar offers only "Entsperren" (design v4, mac_42d).
      expect(find.byKey(AppKeys.presetLoad), findsNothing);
      expect(find.byKey(AppKeys.presetSave), findsNothing);
      // Weiche of a locked preset: note, lock glyphs, no bypass (mac_42d).
      await h.tap(find.byKey(AppKeys.block(ChainBlock.hpLp.id)));
      expect(find.byKey(AppKeys.eqXoPresetLocked), findsOneWidget);
      expect(h.tester.widget<InkWell>(find.byKey(AppKeys.eqBypass)).onTap, isNull);
      // Delete from the library (asks first); the show keeps its copy.
      await h.tap(find.byKey(AppKeys.presetBar));
      await h.tap(find.byKey(AppKeys.presetLockToggle));
      await h.tap(find.byKey(AppKeys.presetBar));
      await h.tap(find.byKey(AppKeys.presetLoad));
      await h.tap(find.byKey(AppKeys.presetDelete(p.id)));
      await h.tap(find.byKey(AppKeys.presetDeleteConfirm));
      expect(presets.library, isEmpty);
      expect(find.byKey(AppKeys.presetItem(p.id)), findsOneWidget, reason: 'from the show');
      expect(h.controller.show!.show.speakerPreset(p.id), isNotNull);
    });
  });
}
