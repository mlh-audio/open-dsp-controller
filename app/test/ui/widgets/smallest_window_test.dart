// The smallest window the desktop runners allow (1024 x 700, see
// MainFlutterWindow.swift and win32_window.cpp): nothing overflows and no
// value is cut. An overflow fails a widget test by itself.

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_fonts.dart';
import '../support/app_harness.dart';

const _smallest = Size(1024, 700);

/// Texts under [root] that are cut, broken inside a word or have no room.
List<String> cutTexts(WidgetTester tester, Finder root) => [
  for (final e in find.descendant(of: root, matching: find.byType(RichText)).evaluate())
    if (e.renderObject case final RenderParagraph p
        when p.didExceedMaxLines ||
            (p.softWrap
                    ? p.getMinIntrinsicWidth(double.infinity)
                    : p.getMaxIntrinsicWidth(double.infinity)) >
                p.size.width + 0.6)
      '${p.text.toPlainText()} (${p.size.width.round()} px)',
];

void main() {
  setUpAll(loadAppFonts);

  final host = DemoFleet.hosts[0];
  for (final lang in [AppLanguage.english, AppLanguage.german]) {
    testApp(
      'levels stay on one line in the overview (${lang.name})',
      (h) async {
        final write = h.controller.fleet!.setOutputVolume(host, 0, -72.5);
        await h.settle(const Duration(seconds: 1));
        await write;
        final field = find.byKey(AppKeys.volume(host, 0));
        expect(field, findsOneWidget);
        expect(cutTexts(h.tester, field), isEmpty);
      },
      settings: AppSettings(language: lang),
      size: _smallest,
    );

    testApp(
      'crossover with a compared output fits (${lang.name})',
      (h) async {
        await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
        await h.tap(find.byKey(AppKeys.block('hplp')));
        await h.choose(find.byKey(AppKeys.eqCompare), AppKeys.eqCompareItem(host, 'out3'));
        await h.settle(const Duration(seconds: 1));
        expect(find.byKey(AppKeys.eqCompareLegend), findsOneWidget);
        expect(cutTexts(h.tester, find.byKey(AppKeys.eqEditor)), isEmpty);
      },
      settings: AppSettings(language: lang),
      size: _smallest,
    );
  }
}
