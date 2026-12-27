// The EQ pages show what they are for without scrolling: all eight bands
// (DECISIONS 3c) or both filter cards, and targets a finger can hit.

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

    testApp('all eight bands are on the page at 1280 x 800 (${lang.name})', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
      await h.tap(find.byKey(AppKeys.block('peq')));
      await h.settle(const Duration(seconds: 1));
      for (final s in peqSlots) {
        final r = h.tester.getRect(find.byKey(AppKeys.eqBand(s)));
        expect(r.bottom, lessThanOrEqualTo(800 - _statusBar), reason: 'band $s');
        expect(r.height, 28);
      }
      expect(h.tester.getTopLeft(find.byKey(AppKeys.eqGraph)).dy, greaterThan(60));
    }, settings: settings);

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
}
