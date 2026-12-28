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
  testApp('quick controls: mute, volume, standby', quickControlsFlow);
  testApp(
    'quick controls on the newer platform, in German',
    (h) => quickControlsFlow(h, host: '192.0.2.14'),
    settings: const AppSettings(language: AppLanguage.german),
  );
  testApp('mute all and unmute all by holding', muteAllFlow);
  testApp('channel workspace: levels, names, routing, polarity', channelWorkspaceFlow);
  testApp(
    'channel workspace on the newer platform, in German',
    (h) => channelWorkspaceFlow(h, host: '192.0.2.14'),
    settings: const AppSettings(language: AppLanguage.german),
  );
  testApp('matrix page: type, double click, route switch', matrixFlow);
  testApp('EQ: band on, gain, drag, slope, undo', eqFlow);
  testApp('EQ on an iPad-sized window', eqFlow, size: TestSizes.ipad);
  testApp('FIR: load, activate, remove', firFlow);
  testApp('FIR on an iPad-sized window', firFlow, size: TestSizes.ipad);
  testApp(
    'matrix on an iPad-sized window',
    (h) => matrixFlow(h, host: '192.0.2.14'),
    size: TestSizes.ipad,
  );
  testApp('dynamics, output and device page (U5)', dynamicsFlow);
  testApp('groups: select, relative level, mute, group EQ, undo (U6)', groupsFlow);
  testApp('live page: group from suggestion, fader buttons, mute, EQ band (U6)', livePageFlow);
  testApp('live page on an iPad-sized window', livePageFlow, size: TestSizes.ipad);
  testApp(
    'dynamics and device page on the newer platform, in German',
    (h) => dynamicsFlow(h, host: '192.0.2.14'),
    settings: const AppSettings(language: AppLanguage.german),
  );
  testApp('network setup: static address and back (U8)', networkFlow);
  final net = discoveryNetwork();
  testApp(
    'live: discovery list, open an amp read-only',
    (h) => discoveryFlow(h, net),
    mode: AppMode.live,
    liveNetwork: () => net,
  );
}
