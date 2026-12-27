// Room on the EQ pages: the height of the curve (divider, large curve,
// default), the filter cards, and targets a finger can hit.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_fonts.dart';
import '../support/app_harness.dart';

/// Height of the status bar at the bottom.
const _statusBar = 34.0;

void main() {
  setUpAll(loadAppFonts);
  final host = DemoFleet.hosts[0];

  for (final lang in AppLanguage.values.where((l) => l != AppLanguage.system)) {
    final settings = AppSettings(language: lang);

    testApp('both filter cards are on the crossover page at 1280 x 800 (${lang.name})', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
      await h.tap(find.byKey(AppKeys.block('hplp')));
      await h.settle(const Duration(seconds: 1));
      for (final s in [highPassSlot, lowPassSlot]) {
        final r = h.tester.getRect(find.byKey(AppKeys.eqPassCard(s)));
        expect(r.bottom, lessThanOrEqualTo(800 - _statusBar), reason: 'slot $s');
      }
    }, settings: settings);

    testApp(
      'iPad portrait: eight bands side by side, 44 pt switches (${lang.name})',
      (h) async {
        await h.openAmpPage(host);
        await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
        await h.tap(find.byKey(AppKeys.block('peq')));
        await h.settle(const Duration(seconds: 1));
        for (final s in peqSlots) {
          final r = h.tester.getRect(find.byKey(AppKeys.eqBand(s)));
          expect(r.right, lessThanOrEqualTo(TestSizes.ipad.width), reason: 'band $s');
        }
        // The edge of the 44 pt area switches too, not only the small knob.
        final band = DeviceParameter.filterBand(0, ChannelIo.output, 2);
        bool on() => (h.device(host).value(band)! as FilterBand).enabled;
        expect(on(), isFalse);
        final tile = h.tester.getRect(find.byKey(AppKeys.eqBand(2)));
        await h.tester.tapAt(Offset(tile.right - 24, tile.top + 4));
        await h.settle(const Duration(seconds: 2));
        expect(on(), isTrue);
      },
      settings: settings,
      size: TestSizes.ipad,
    );
  }

  testApp('the whole number stays visible while typing', (h) async {
    await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
    await h.tap(find.byKey(AppKeys.block('peq')));
    final field = find.byKey(AppKeys.eqRowFreq(8));
    await h.tap(field);
    await h.settle();
    final text = find.descendant(of: field, matching: find.byType(EditableText));
    final editable = h.tester.state<EditableTextState>(text);
    expect(editable.textEditingValue.text.length, greaterThanOrEqualTo(5));
    expect(editable.renderEditable.maxScrollExtent, 0);
  });

  Future<void> openPeq(AppHarness h) async {
    await h.openAmpPage(host);
    await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
    await h.tap(find.byKey(AppKeys.block('peq')));
    await h.settle(const Duration(seconds: 1));
  }

  Rect rect(AppHarness h, Key k) => h.tester.getRect(find.byKey(k));
  double graph(AppHarness h) => rect(h, AppKeys.eqGraph).height;
  Future<void> drag(AppHarness h, double dy) async {
    await h.tester.drag(find.byKey(AppKeys.eqDivider), Offset(0, dy));
    await h.settle();
  }

  testApp('the divider sets the height of the curve for every channel', (h) async {
    await openPeq(h);
    final start = graph(h);
    expect(start, greaterThanOrEqualTo(250));
    await drag(h, 80);
    expect(graph(h), closeTo(start + 80, 1));
    expect(h.controller.settings.eqGraphShare, closeTo((start + 80) / 800, 0.01));

    await h.tap(find.byKey(AppKeys.channelSelect(host, 'out2')));
    await h.settle();
    expect(graph(h), closeTo(start + 80, 1));

    // It stops where the divider would leave the screen, and at a height
    // that can still be read.
    await drag(h, 900);
    expect(rect(h, AppKeys.eqDivider).bottom, lessThan(800 - _statusBar));
    await drag(h, -900);
    expect(graph(h), 160);

    await h.doubleTap(find.byKey(AppKeys.eqDivider));
    expect(graph(h), start);
    expect(h.controller.settings.eqGraphShare, 0);
  });

  for (final (name, size) in const [
    ('desktop', TestSizes.desktop),
    ('small window', Size(1024, 700)),
    ('iPad', TestSizes.ipad),
    ('iPad landscape', TestSizes.ipadLandscape),
  ]) {
    testApp('large curve: fills the page, one row edits the band ($name)', (h) async {
      await openPeq(h);
      final before = graph(h);
      await h.tap(find.byKey(AppKeys.eqLarge));
      await h.settle();
      expect(graph(h), greaterThan(before));
      expect(find.byKey(AppKeys.eqDivider), findsNothing);
      expect(find.byKey(AppKeys.eqPeqTable), findsNothing);
      // No gap at the bottom.
      final page = Scrollable.of(h.tester.element(find.byKey(AppKeys.eqEditor))).position;
      final view = h.tester.getRect(find.byKey(AppKeys.screenWorkspace));
      expect(graph(h), greaterThanOrEqualTo(280));
      if (size.height > 700) {
        expect(page.maxScrollExtent, lessThanOrEqualTo(1));
      } else {
        // Too low for all rows: the page has scrolled to the editor.
        expect(page.pixels, page.maxScrollExtent);
        expect(rect(h, AppKeys.eqGraph).top, greaterThan(view.top));
      }
      expect(view.bottom - rect(h, AppKeys.eqEditor).bottom, lessThan(40));

      // Pick band 3, and switch it on.
      final band = DeviceParameter.filterBand(0, ChannelIo.output, 3);
      FilterBand now() => h.device(host).value(band)! as FilterBand;
      expect(now().enabled, isFalse);
      await h.tap(find.byKey(AppKeys.eqBand(3)));
      await h.tap(find.byKey(AppKeys.eqBandSwitch(3)));
      await h.settle(const Duration(seconds: 2));
      expect(now().enabled, isTrue);

      // The crossover page follows, with both filters in reach.
      await h.tap(find.byKey(AppKeys.block('hplp')));
      await h.settle();
      if (size.height > 700) {
        expect(rect(h, AppKeys.eqPassRow(lowPassSlot)).bottom, lessThanOrEqualTo(view.bottom));
      }

      await h.tap(find.byKey(AppKeys.eqLarge));
      await h.settle();
      expect(find.byKey(AppKeys.eqDivider), findsOneWidget);
    }, size: size);
  }
}
