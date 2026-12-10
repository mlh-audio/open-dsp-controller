import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show LicensePage;
import 'package:open_dsp_controller/app/app_version.dart';
import 'package:open_dsp_controller/app/licenses.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

void main() {
  test('About version matches pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.trim(), 'version: $appVersion+$appBuild');
  });

  test('font licences are registered', () async {
    registerFontLicenses();
    final packages = <String>{};
    await for (final e in LicenseRegistry.licenses) {
      packages.addAll(e.packages);
    }
    expect(packages, containsAll(['Inter', 'JetBrains Mono']));
  });

  testApp('About shows version, copyright and opens the licence page', (h) async {
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuAbout);
    expect(find.text('Version $appVersion (build $appBuild) · Pre-release'), findsOneWidget);
    expect(find.text('© $copyrightYear Marvin Luca Hannas. All rights reserved.'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.aboutLicences));
    await h.tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await h.settle();
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testApp('German copyright line', (h) async {
    await h.tap(find.byKey(AppKeys.navSettings));
    await h.tap(find.byKey(AppKeys.settingsAbout));
    expect(
      find.text('© $copyrightYear Marvin Luca Hannas. Alle Rechte vorbehalten.'),
      findsOneWidget,
    );
  }, settings: const AppSettings(language: AppLanguage.german));

  testApp('settings: language and theme switch the whole app', (h) async {
    await h.tap(find.byKey(AppKeys.navSettings));
    await h.choose(find.byKey(AppKeys.settingsLanguage), AppKeys.settingsLanguageItem('german'));
    expect(h.controller.settings.language, AppLanguage.german);
    expect(find.text('Einstellungen'), findsWidgets);
    await h.choose(find.byKey(AppKeys.settingsTheme), AppKeys.settingsThemeItem('light'));
    expect(h.controller.settings.theme, AppThemeChoice.light);
  });

  testApp('settings: switches change the stored settings', (h) async {
    await h.tap(find.byKey(AppKeys.navSettings));
    for (final key in [
      AppKeys.settingsShowUnconfirmed,
      AppKeys.settingsOutputLevel,
      AppKeys.settingsFirMute,
      AppKeys.settingsKeepAwake,
    ]) {
      await h.tap(find.byKey(key));
    }
    final s = await h.controller.settingsStore.load();
    expect(s.showUnconfirmedFunctions, isTrue);
    expect(s.overviewOutputLevel, isTrue);
    expect(s.muteDuringFirLoad, isFalse);
    expect(s.keepScreenAwake, isTrue);
    expect(AppSettings.fromJson(s.toJson()), s);
  });
}
