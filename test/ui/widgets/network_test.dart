import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show FilledButton, OutlinedButton, SelectableText, TextField;
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/core/core.dart' show NetworkMode;
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

const older = '192.0.2.11';
const newer = '192.0.2.14';

/// A live network with one newer-platform amp that reports an IP problem
/// and follows a static setup at once.
SimNetwork ipProblemNetwork() {
  final net = SimNetwork(
    seed: 4,
    loss: 0,
    duplicate: 0,
    minLatency: const Duration(milliseconds: 1),
    maxLatency: const Duration(milliseconds: 3),
  );
  net.addAmp('10.0.0.41', ampSeed: 41, newerPlatform: true, followNetworkSetup: true)
    ..discoveryMac = [0x02, 0, 0, 0, 0, 0x41]
    ..discoveryIpProblem = true
    ..setName('44404B00-106119');
  net.addAmp('10.0.0.42', ampSeed: 42).discoveryMac = [0x02, 0, 0, 0, 0, 0x42];
  return net;
}

void main() {
  Future<void> openDevicePage(AppHarness h, String host) async {
    await h.openAmpPage(host);
    await h.tap(find.byKey(AppKeys.deviceSelect(host)));
    await h.settle(const Duration(seconds: 1));
  }

  String text(AppHarness h, Key key) => h.tester.widget<SelectableText>(find.byKey(key)).data!;

  Future<void> type(AppHarness h, Key key, String value) async {
    await h.tester.enterText(find.byKey(key), value);
    await h.settle(const Duration(milliseconds: 100));
  }

  String? errorOf(AppHarness h, Key key) =>
      h.tester.widget<TextField>(find.byKey(key)).decoration?.errorText;

  group('device page: network (U8)', () {
    testApp('newer platform shows the read setup; older platform the address only', (h) async {
      await openDevicePage(h, newer);
      expect(find.byKey(AppKeys.networkSection(newer)), findsOneWidget);
      expect(text(h, AppKeys.networkMode(newer)), 'Static');
      expect(text(h, AppKeys.networkIp(newer)), newer);
      expect(text(h, AppKeys.networkMask(newer)), '255.255.255.0');
      expect(text(h, AppKeys.networkGateway(newer)), '192.0.2.1');
      expect(find.bySemanticsLabel('IP address, $newer'), findsOneWidget);
      expect(h.demo.amp(newer).networkWrites, 0, reason: 'opening only reads');

      await h.tap(find.byKey(AppKeys.navOverview));
      await openDevicePage(h, older);
      expect(find.byKey(AppKeys.devicePanel(older)), findsOneWidget);
      // Firmware 1.18 reports no network setup: the address only, no change.
      expect(text(h, AppKeys.networkIp(older)), older);
      expect(find.byKey(AppKeys.networkMode(older)), findsNothing);
      expect(
        h.tester.widget<OutlinedButton>(find.byKey(AppKeys.networkEdit(older))).enabled,
        isFalse,
      );
    });

    testApp('static change: confirm, amp found at the new IP, page follows it', (h) async {
      await openDevicePage(h, newer);
      await h.tap(find.byKey(AppKeys.networkEdit(newer)));
      expect(find.byKey(AppKeys.networkDialog), findsOneWidget);
      // Prefilled with the current setup, which cannot be sent as "new".
      expect(
        h.tester.widget<TextField>(find.byKey(AppKeys.networkIpField)).controller!.text,
        newer,
      );
      expect(h.tester.widget<FilledButton>(find.byKey(AppKeys.networkNext)).enabled, isFalse);

      await type(h, AppKeys.networkIpField, '192.0.2.40');
      await h.tap(find.byKey(AppKeys.networkNext));
      expect(find.byKey(AppKeys.networkConfirmSummary), findsOneWidget);
      expect(find.byKey(AppKeys.networkNoWayBack), findsNothing);
      expect(h.demo.amp(newer).networkWrites, 0, reason: 'nothing sent before confirming');

      await h.hold(find.byKey(AppKeys.networkApply), const Duration(milliseconds: 2100));
      expect(find.byKey(AppKeys.networkProgress), findsOneWidget);
      await h.settle(const Duration(seconds: 6));
      expect(find.byKey(AppKeys.networkResult), findsOneWidget);
      expect(find.text('Network changed'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.networkClose));

      const moved = '192.0.2.40';
      expect(h.controller.fleet!.device(newer), isNull);
      expect(h.device(moved).label, 'Demo Amp 4');
      expect(h.controller.show!.hosts, contains(moved));
      expect(OpenDspApp.shellKey.currentState!.devicePage, isTrue);
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.networkSection(moved)), findsOneWidget);
      expect(text(h, AppKeys.networkIp(moved)), moved);
      final kinds = h.controller.eventLog.events.map((e) => e.kind);
      expect(kinds, containsAll([EventKind.networkChanged, EventKind.hostMoved]));
    });

    testApp('form checks: invalid, in use, subnet, gateway; DHCP needs no fields', (h) async {
      h.controller.fleet!.localAddresses = () async => ['10.1.1.5'];
      await openDevicePage(h, newer);
      await h.tap(find.byKey(AppKeys.networkEdit(newer)));
      FilledButton next() => h.tester.widget<FilledButton>(find.byKey(AppKeys.networkNext));

      await type(h, AppKeys.networkIpField, '192.0.2.300');
      expect(errorOf(h, AppKeys.networkIpField), isNotNull);
      expect(next().enabled, isFalse);

      // Another amp (other MAC) answers there.
      await type(h, AppKeys.networkIpField, older);
      expect(errorOf(h, AppKeys.networkIpField), 'Already used by Demo Amp 1');
      expect(next().enabled, isFalse);

      await type(h, AppKeys.networkIpField, '192.0.2.255');
      expect(errorOf(h, AppKeys.networkIpField), isNotNull, reason: 'broadcast address');

      await type(h, AppKeys.networkIpField, '192.0.2.50');
      await type(h, AppKeys.networkMaskField, '255.0.255.0');
      expect(errorOf(h, AppKeys.networkMaskField), isNotNull);
      await type(h, AppKeys.networkMaskField, '255.255.255.0');
      await type(h, AppKeys.networkGatewayField, '192.0.3.1');
      expect(errorOf(h, AppKeys.networkGatewayField), isNotNull);
      await type(h, AppKeys.networkGatewayField, '0.0.0.0');
      expect(errorOf(h, AppKeys.networkGatewayField), isNull);
      expect(next().enabled, isTrue);
      // This computer is in 10.1.1.x only: warned, not blocked.
      expect(find.byKey(AppKeys.networkSubnetWarning), findsOneWidget);

      await h.tap(find.byKey(AppKeys.networkModeDhcp));
      expect(find.byKey(AppKeys.networkIpField), findsNothing);
      expect(next().enabled, isTrue);
      await h.tap(find.byKey(AppKeys.networkNext));
      await h.tap(find.byKey(AppKeys.networkBack));
      expect(find.byKey(AppKeys.networkModeDhcp), findsOneWidget);
      await h.tap(find.byKey(AppKeys.networkCancel));
      expect(find.byKey(AppKeys.networkDialog), findsNothing);
      expect(h.demo.amp(newer).networkWrites, 0);
    });
  });

  group('discovery list: amp with an IP problem (U8)', () {
    testApp(
      '"Set up network" without a known setup: warned, found, opened',
      (h) async {
        await h.settle(const Duration(seconds: 1));
        expect(find.byKey(AppKeys.discoverySetupNetwork('10.0.0.41')), findsOneWidget);
        // Older platform and amps without a problem get no button.
        expect(find.byKey(AppKeys.discoverySetupNetwork('10.0.0.42')), findsNothing);

        await h.tap(find.byKey(AppKeys.discoverySetupNetwork('10.0.0.41')));
        await type(h, AppKeys.networkIpField, '10.0.0.61');
        await type(h, AppKeys.networkMaskField, '255.255.255.0');
        await h.tap(find.byKey(AppKeys.networkNext));
        expect(find.byKey(AppKeys.networkNoWayBack), findsOneWidget);
        await h.hold(find.byKey(AppKeys.networkApply), const Duration(milliseconds: 2100));
        await h.settle(const Duration(seconds: 6));
        expect(find.text('Amp found at its new address'), findsOneWidget);
        await h.tap(find.byKey(AppKeys.networkOpenAmp));
        await h.settle(const Duration(seconds: 2));
        expect(h.device('10.0.0.61').controllable, isTrue);
        // Its name announces no audio card (interface digit 0).
        expect(h.device('10.0.0.61').offeredSources, [0]);
        expect(h.device('10.0.0.61').hasFailover, isFalse);
        expect(h.factory.liveNetwork!.amps['10.0.0.61']!.discoveryIpProblem, isFalse);
      },
      mode: AppMode.live,
      liveNetwork: ipProblemNetwork,
    );

    testApp(
      'list: name given to the amp, address mode, IP warning while it blinks',
      (h) async {
        await h.settle(const Duration(seconds: 1));
        final amp = h.factory.liveNetwork!.amps['10.0.0.41']!;
        expect(find.byKey(AppKeys.discoveryCustomerName('10.0.0.41')), findsNothing);
        amp
          ..customerName.setRange(0, 7, 'Rack A\u0000'.codeUnits)
          ..networkMode = NetworkMode.staticIp.code
          ..identify = true;
        await h.settle(const Duration(seconds: 5));
        expect(
          h.tester.widget<Text>(find.byKey(AppKeys.discoveryCustomerName('10.0.0.41'))).data,
          'Rack A',
        );
        expect(
          find.descendant(
            of: find.byKey(AppKeys.discoveryNetwork('10.0.0.41')),
            matching: find.text('static IP'),
          ),
          findsOneWidget,
        );
        expect(find.byKey(AppKeys.discoveryIpProblem('10.0.0.41')), findsOneWidget);
        expect(find.byKey(AppKeys.discoverySetupNetwork('10.0.0.41')), findsOneWidget);
      },
      mode: AppMode.live,
      liveNetwork: ipProblemNetwork,
    );
  });
}
