// Golden pictures of the app screens: dark and light, English and German,
// desktop and iPad (UI spec 15). Regenerate after an intended UI change:
//   flutter test --update-goldens test/ui/golden
// and review the PNG diff in the pull request.
@Tags(['golden'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

void main() {
  final variants = [
    for (final theme in [AppThemeChoice.dark, AppThemeChoice.light])
      for (final lang in [AppLanguage.english, AppLanguage.german])
        for (final (sizeName, size) in [('desktop', TestSizes.desktop), ('ipad', TestSizes.ipad)])
          (theme, lang, sizeName, size),
  ];

  for (final (theme, lang, sizeName, size) in variants) {
    final tag = '${theme.name}_${lang == AppLanguage.german ? 'de' : 'en'}_$sizeName';
    final settings = AppSettings(language: lang, theme: theme);

    testApp(
      'overview $tag',
      (h) async {
        // One amp with a fault, one with an open-load hint and one offline,
        // so the states show.
        h.demo.setScenario(
          DemoFleet.hosts[1],
          const DemoScenario(DemoScenarioKind.channelStatus, 2),
        );
        h.demo.setScenario(
          DemoFleet.hosts[2],
          const DemoScenario(DemoScenarioKind.channelStatus, 3),
        );
        h.demo.setScenario(DemoFleet.hosts[3], const DemoScenario(DemoScenarioKind.offline));
        await h.settle(const Duration(milliseconds: 4500));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/overview_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'discovery $tag',
      (h) async {
        // Live on a simulated network: one normal amp, one with fault,
        // network offline and IP problem, one without MAC; one opened.
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.21')));
        await h.settle(const Duration(seconds: 2));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/discovery_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'workspace routing $tag',
      (h) async {
        await h.tap(find.byKey(AppKeys.openWorkspace(DemoFleet.hosts[0])));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_routing_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace matrix $tag',
      (h) async {
        // Output 2 of the first amp: its row is marked, the subs sum.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 1)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_matrix_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'settings $tag',
      (h) async {
        await h.tap(find.byKey(AppKeys.navSettings));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/settings_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'about $tag',
      (h) async {
        await h.tap(find.byKey(AppKeys.navSettings));
        await h.tap(find.byKey(AppKeys.settingsAbout));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/about_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );
  }
}
