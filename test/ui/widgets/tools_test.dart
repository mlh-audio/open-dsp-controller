// Tools package: channel copy/paste and the crossover view (compare + sum)
// against the demo fleet's simulated amps. Proves the UI and the app's
// write path against our own amp model, not the device.

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';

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
      expect(find.textContaining('Limiters: 3 values'), findsWidgets);
      expect(find.textContaining('Noise gate'), findsWidgets);
      expect(find.textContaining('Level'), findsOneWidget, reason: 'only the section chip');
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
      // filters come back (limiters are not undo steps).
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
    });

    testApp('inputs paste only into inputs; Paste hides on outputs', (h) async {
      await h.tap(find.byKey(AppKeys.openWorkspace(host)));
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
      expect(find.textContaining('Demo Amp 1 · Sub L (computed)'), findsOneWidget);
      expect(find.textContaining('Sum (computed, electrical only'), findsOneWidget);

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
      final own = h.controller.eq.response(d, ChannelIo.output, topL).total;
      expect(sum.magnitudeAt(5000), closeTo(own.magnitudeAt(5000), 0.5));
      expect(sum.magnitudeAt(40), closeTo(view.other.total.magnitudeAt(40) - 3, 0.5));

      await h.tap(find.byKey(AppKeys.eqCompareSum));
      expect(h.controller.eq.sumOn(key), isFalse);
      expect(find.textContaining('Sum (computed'), findsNothing);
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
}
