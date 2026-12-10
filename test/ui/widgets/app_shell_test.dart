import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

void main() {
  testApp('demo starts with four amps in sync and a DEMO banner', (h) async {
    expect(find.byKey(AppKeys.demoBanner), findsOneWidget);
    expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
    for (final host in DemoFleet.hosts) {
      expect(find.byKey(AppKeys.device(host)), findsOneWidget);
      expect(h.health(host), FleetHealth.inSync, reason: host);
    }
    expect(find.text('4/4 in sync'), findsOneWidget);
  });

  testApp('navigation reaches every destination', (h) async {
    await h.tap(find.byKey(AppKeys.navGroups));
    expect(find.byKey(AppKeys.screenGroups), findsOneWidget);
    await h.tap(find.byKey(AppKeys.navPresets));
    expect(find.byKey(AppKeys.screenPresets), findsOneWidget);
    await h.tap(find.byKey(AppKeys.navSettings));
    expect(find.byKey(AppKeys.screenSettings), findsOneWidget);
    await h.tap(find.byKey(AppKeys.navOverview));
    expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
  });

  testApp('narrow window uses the bottom navigation bar', (h) async {
    await h.tap(find.byKey(AppKeys.navSettings));
    expect(find.byKey(AppKeys.screenSettings), findsOneWidget);
  }, size: TestSizes.narrow);

  testApp('more menu opens settings and about', (h) async {
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuSettings);
    expect(find.byKey(AppKeys.screenSettings), findsOneWidget);
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuAbout);
    expect(find.byKey(AppKeys.screenAbout), findsOneWidget);
  });

  testApp('mode switch: demo to live shows the empty state and no banner', (h) async {
    await h.tap(find.byKey(AppKeys.modeLive));
    expect(h.controller.mode, AppMode.live);
    expect(find.byKey(AppKeys.demoBanner), findsNothing);
    expect(find.byKey(AppKeys.emptyTryDemo), findsOneWidget);
    await h.tap(find.byKey(AppKeys.emptyTryDemo));
    expect(h.controller.mode, AppMode.demo);
    expect(find.byKey(AppKeys.demoBanner), findsOneWidget);
  });

  testApp(
    'live mode that cannot open the network says so and logs an error',
    (h) async {
      expect(find.byKey(AppKeys.transportError), findsOneWidget);
      expect(h.controller.eventLog.events.last.kind.name, 'transportFailed');
    },
    mode: AppMode.live,
    liveFails: true,
  );

  testApp('German UI', (h) async {
    expect(find.text('Übersicht'), findsWidgets);
    expect(find.text('DEMO – kein echter Verstärker'), findsOneWidget);
    expect(find.text('4/4 synchron'), findsOneWidget);
  }, settings: const AppSettings(language: AppLanguage.german));
}
