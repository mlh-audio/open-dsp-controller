import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

/// R9b (DECISIONS 16): "Amp per IP" asks the address first; "Aus der Show
/// entfernen" names what the show loses and is one undo step.
void main() {
  Future<void> openAddIp(AppHarness h) async {
    final empty = find.byKey(AppKeys.emptyAddIp);
    await h.tap(empty.evaluate().isNotEmpty ? empty : find.byKey(AppKeys.overviewAddIp));
    expect(find.byKey(AppKeys.addIpField), findsOneWidget);
  }

  Future<void> check(AppHarness h, String ip) async {
    await h.tester.enterText(find.byKey(AppKeys.addIpField), ip);
    await h.tap(find.byKey(AppKeys.addIpCheck));
    await h.settle(const Duration(seconds: 2));
  }

  final net = discoveryNetwork();
  final removeNet = discoveryNetwork();

  testApp(
    'amp per IP: an answering amp is named before it is added, nothing is written',
    (h) async {
      await openAddIp(h);
      await check(h, '10.0.0.21');
      expect(find.byKey(AppKeys.addIpAnswer), findsOneWidget);
      expect(find.textContaining('Answers · firmware'), findsOneWidget);
      expect(find.text('The app only reads the amp. Nothing is sent.'), findsOneWidget);
      expect(h.controller.show!.hosts, isEmpty, reason: 'checking does not add');
      await h.tap(find.byKey(AppKeys.addIpConfirm));
      expect(h.controller.show!.hosts, ['10.0.0.21']);
      expect(net.amps['10.0.0.21']!.applied, isEmpty);

      // The same address again: refused before asking.
      await openAddIp(h);
      await h.tester.enterText(find.byKey(AppKeys.addIpField), '10.0.0.21');
      await h.tap(find.byKey(AppKeys.addIpCheck));
      expect(find.text('This address is already in the show.'), findsOneWidget);
    },
    mode: AppMode.live,
    liveNetwork: () => net,
  );

  testApp(
    'amp per IP: no answer, "Add anyway" adds it; editing the address asks again',
    (h) async {
      await openAddIp(h);
      await check(h, '10.0.0.99');
      expect(find.byKey(AppKeys.addIpNoAnswer), findsOneWidget);
      expect(find.text('No answer. Check cable, network and address.'), findsOneWidget);
      expect(find.byKey(AppKeys.addIpConfirm), findsNothing);
      await h.tester.enterText(find.byKey(AppKeys.addIpField), '10.0.0.98');
      await h.settle();
      expect(find.byKey(AppKeys.addIpNoAnswer), findsNothing, reason: 'new address, ask again');
      await check(h, '10.0.0.99');
      await h.tap(find.byKey(AppKeys.addIpAnyway));
      expect(h.controller.show!.hosts, ['10.0.0.99']);
    },
    mode: AppMode.live,
    liveNetwork: discoveryNetwork,
  );

  testApp(
    'remove from the show: names groups and scenes, undo brings it all back',
    (h) async {
      const host = '10.0.0.21';
      await openAddIp(h);
      await check(h, host);
      await h.tap(find.byKey(AppKeys.addIpConfirm));
      await h.settle(const Duration(seconds: 4));
      final c = h.controller;
      c.groups.create('Subs', [
        (host: host, io: ChannelIo.output, channel: 0),
        (host: host, io: ChannelIo.output, channel: 1),
      ]);
      final stored = c.scenes.store('Konzert');
      await h.settle(const Duration(seconds: 3));
      await stored;
      final ampId = c.show!.ampOf(host)!.id;
      final scene = c.show!.show.scenes.single;
      expect(scene.amps.containsKey(ampId), isTrue);

      final writesBefore = removeNet.amps[host]!.applied.length;
      await h.ampMenu(host, AppKeys.removeHost(host));
      expect(find.byKey(AppKeys.removeHostDialog), findsOneWidget);
      expect(
        find.text('Nothing changes on the amp, it keeps playing. The show loses:'),
        findsOneWidget,
      );
      expect(
        find.text('All 4 inputs and 4 outputs with their names and prepared values'),
        findsOneWidget,
      );
      expect(find.text('Groups: Subs loses 2 channels'), findsOneWidget);
      expect(find.textContaining('is then in no scene any more'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.removeHostConfirm));
      expect(c.show!.hosts, isEmpty);
      expect(c.show!.ampOf(host), isNull);
      expect(c.groups.groups.single.members, isEmpty);
      expect(scene.amps.containsKey(ampId), isFalse);
      expect(
        removeNet.amps[host]!.applied,
        hasLength(writesBefore),
        reason: 'nothing changes on the amp',
      );

      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 2));
      expect(c.show!.hosts, [host]);
      expect(c.show!.ampOf(host)?.id, ampId);
      expect(c.groups.groups.single.members, hasLength(2));
      expect(scene.amps.containsKey(ampId), isTrue);
      expect(scene.storedIn.contains(ampId), isTrue);
      expect(find.byKey(AppKeys.device(host)), findsOneWidget);
    },
    mode: AppMode.live,
    liveNetwork: () => removeNet,
  );
}
