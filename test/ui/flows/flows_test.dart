import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/settings.dart';

import '../support/app_harness.dart';
import 'flows.dart';

void main() {
  testApp('demo: every scenario of every amp gives its device state', demoScenariosFlow);
  testApp(
    'demo scenarios in German',
    (h) => demoScenariosFlow(h, hosts: const ['192.0.2.14']),
    settings: const AppSettings(language: AppLanguage.german),
  );
  testApp('live: manual IP add, no answer, remove', manualIpFlow, mode: AppMode.live);
  testApp('UI lock and unlock', uiLockFlow);
}
