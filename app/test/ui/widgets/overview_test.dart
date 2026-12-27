import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MenuItemButton;
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

const host = '192.0.2.11';

void main() {
  group('fleet overview (demo)', () {
    testApp('amp rows show IP and PSU only, speaker names and read-back values', (h) async {
      final info = h.tester.widget<Text>(find.byKey(AppKeys.deviceInfo(host))).data!;
      // DECISIONS 2: no gain class, I/O count or scene in the amp row.
      expect(info, '$host · PSU 41 °C');
      expect(find.text('Sub L'), findsOneWidget);
      final d = h.device(host);
      expect(d.outputVolume(0), -3.0);
      expect(d.outputMuted(3), isTrue);
      expect(d.stateOf(DeviceParameter.volume(0, ChannelIo.output)), ParameterSyncState.confirmed);
      for (var ch = 0; ch < 4; ch++) {
        expect(find.byKey(AppKeys.channelRow(host, ch)), findsOneWidget);
        expect(find.byKey(AppKeys.volume(host, ch)), findsOneWidget);
        expect(find.byKey(AppKeys.mute(host, ch)), findsOneWidget);
      }
      Finder inCard(Finder f) => find.descendant(of: find.byKey(AppKeys.device(host)), matching: f);
      expect(
        inCard(find.bySemanticsLabel(RegExp(r'^Out 1 volume, −3\.0 dB, confirmed$'))),
        findsOneWidget,
      );
      expect(inCard(find.bySemanticsLabel(RegExp(r'^Out 4 mute, on, confirmed$'))), findsOneWidget);
    });

    testApp('German cards use German numbers and words', (h) async {
      final info = h.tester.widget<Text>(find.byKey(AppKeys.deviceInfo(host))).data!;
      expect(info, '$host · Netzteil 41 °C');
      expect(
        find.descendant(
          of: find.byKey(AppKeys.device(host)),
          matching: find.bySemanticsLabel(RegExp(r'^Aus 1 Pegel, −3,0 dB, bestätigt$')),
        ),
        findsOneWidget,
      );
    }, settings: const AppSettings(language: AppLanguage.german));

    for (final size in [TestSizes.desktop, TestSizes.narrow, TestSizes.ipad]) {
      testApp('the header row with units stays while scrolling ($size)', (h) async {
        // Design v4: never a table without labels (Marvin 2026-12-13).
        final header = find.byKey(AppKeys.overviewHeader);
        expect(header, findsOneWidget);
        expect(find.descendant(of: header, matching: find.text('dBFS')), findsOneWidget);
        expect(find.descendant(of: header, matching: find.text('Level dB')), findsOneWidget);
        final top = h.tester.getTopLeft(header).dy;
        await h.tester.drag(find.byKey(AppKeys.screenOverview), const Offset(0, -600));
        await h.settle();
        expect(header, findsOneWidget);
        expect(h.tester.getTopLeft(header).dy, top, reason: 'pinned');
      }, size: size);
    }

    testApp('amp menu: open the amp page, flash only on firmware 1.19', (h) async {
      await h.tap(find.byKey(AppKeys.ampMenu(host)));
      await h.settle(const Duration(milliseconds: 200));
      final older = h.device(host).hasDeviceFunctions;
      final identify = h.tester.widget<MenuItemButton>(find.byKey(AppKeys.ampMenuIdentify(host)));
      expect(identify.onPressed == null, !older);
      await h.tap(find.byKey(AppKeys.openWorkspace(host)));
      expect(OpenDspApp.shellKey.currentState!.workspace?.host, host);
    });

    testApp('connecting and watching only reads: no amp got a write', (h) async {
      await h.settle(const Duration(seconds: 12)); // past one idle re-read
      for (final host in DemoFleet.hosts) {
        expect(h.demo.amp(host).applied, isEmpty, reason: host);
      }
    });

    testApp('typed volume outside the range is refused and sends nothing', (h) async {
      final amp = h.demo.amp(host);
      await h.tap(find.byKey(AppKeys.volume(host, 1)));
      await h.tester.enterText(
        find.descendant(
          of: find.byKey(AppKeys.volume(host, 1)),
          matching: find.byType(EditableText),
        ),
        '20',
      );
      await h.tester.testTextInput.receiveAction(TextInputAction.done);
      await h.settle(const Duration(seconds: 1));
      expect(amp.applied, isEmpty);
      expect(h.device(host).outputVolume(1), -3.0);
    });

    testApp('dragging the volume sends one write when the drag ends', (h) async {
      final amp = h.demo.amp(host);
      final field = find.byKey(AppKeys.volume(host, 2));
      final g = await h.tester.startGesture(
        h.tester.getCenter(field),
        kind: PointerDeviceKind.mouse,
      );
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(8, 0));
        await h.tester.pump(const Duration(milliseconds: 16));
      }
      expect(amp.applied, isEmpty, reason: 'nothing is sent while dragging');
      await g.up();
      await h.settle(const Duration(seconds: 1));
      final volumeWrites = amp.applied.where((c) => c.header.function == FunctionCode.volume);
      expect(volumeWrites, hasLength(1));
      // 0 dB + about 10 steps of 0.5 dB (drag slop eats a few pixels).
      final v = h.device(host).outputVolume(2)!;
      expect(v, greaterThan(3.0));
      expect(v, lessThanOrEqualTo(5.0));
      expect(DeviceParameter.volume(2, ChannelIo.output).decode(amp.image), v);
    });

    testApp('standby asks with a 2 s hold both ways (DECISIONS 2)', (h) async {
      const quiet = '192.0.2.12';
      // Mute every output so nothing carries signal.
      for (var ch = 0; ch < 4; ch++) {
        if (h.device(quiet).outputMuted(ch) != true) {
          await h.tap(find.byKey(AppKeys.mute(quiet, ch)));
          await h.settle(const Duration(milliseconds: 600));
        }
      }
      await h.settle(const Duration(seconds: 1));
      expect(h.device(quiet).carriesSignal, isFalse);
      await h.tap(find.byKey(AppKeys.standby(quiet)));
      expect(find.byKey(AppKeys.standbyConfirm), findsOneWidget);
      expect(find.text('Standby silences all four outputs of this amp.'), findsOneWidget);
      // A short press does nothing.
      await h.hold(find.byKey(AppKeys.standbyConfirm), const Duration(milliseconds: 500));
      expect(h.device(quiet).standby, isFalse);
      await h.hold(find.byKey(AppKeys.standbyConfirm), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(quiet).standby, isTrue);
      // The demo heartbeat then reports standby on every channel.
      await h.settle(const Duration(seconds: 1));
      final codes = h.device(quiet).telemetry!.channels.map((c) => c.status.code).toSet();
      expect(codes, {1});
      // Ending standby (the amp gets loud) asks the same way.
      await h.ampMenu(quiet, AppKeys.ampMenuStandby(quiet));
      expect(find.text('All four outputs play again at their current level.'), findsOneWidget);
      await h.hold(find.byKey(AppKeys.standbyConfirm), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(quiet).standby, isFalse);
    });

    testApp('standby with signal names the outputs that go silent', (h) async {
      await h.settle(const Duration(seconds: 1));
      await h.tap(find.byKey(AppKeys.standby(host)));
      expect(find.textContaining('Affected: Sub L, Sub R, Top L'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.standbyCancel));
      expect(h.device(host).standby, isFalse);
    });

    testApp('offline: dimmed, offline since, controls disabled, re-read when back', (h) async {
      final amp = h.demo.amp(host);
      h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.offline));
      await h.settle(const Duration(milliseconds: 4500));
      expect(h.health(host), FleetHealth.offline);
      expect(find.byKey(AppKeys.offlineSince(host)), findsOneWidget);
      expect(find.byKey(AppKeys.retryHost(host)), findsOneWidget);
      expect(find.byKey(AppKeys.channelStatus(host, 0)), findsNothing, reason: 'not live');
      expect(h.device(host).controllable, isFalse);
      // Mockup mac_01: an offline amp is one row, its outputs are not shown.
      expect(find.byKey(AppKeys.mute(host, 0)), findsNothing);
      expect(amp.applied, isEmpty);

      // Someone turns the front-panel encoder while the app cannot see it.
      final vol = DeviceParameter.volume(0, ChannelIo.output);
      amp.image.setRange(vol.offset, vol.offset + vol.length, vol.encode(-10.0));
      await h.tap(find.byKey(AppKeys.retryHost(host)));
      h.demo.setScenario(host, DemoScenario.normal);
      await h.settle(const Duration(seconds: 2));
      expect(h.health(host), FleetHealth.inSync);
      expect(h.device(host).outputVolume(0), -10.0);
      expect(
        h.controller.eventLog.events.where((e) => e.kind == EventKind.changedOnDevice),
        isNotEmpty,
      );
      expect(amp.applied, isEmpty, reason: 'nothing re-sent after coming back');
    });

    testApp('mute all leaves out an offline amp and reports per amp', (h) async {
      const off = '192.0.2.13';
      h.demo.setScenario(off, const DemoScenario(DemoScenarioKind.offline));
      await h.settle(const Duration(milliseconds: 4500));
      await h.hold(find.byKey(AppKeys.muteAll), const Duration(milliseconds: 1300));
      await h.settle(const Duration(seconds: 2));
      expect(h.demo.amp(off).applied, isEmpty);
      final muteEvents = h.controller.eventLog.events.where((e) => e.kind == EventKind.muteAll);
      expect(muteEvents.map((e) => e.device).toSet(), {'Demo Amp 1', 'Demo Amp 2', 'Demo Amp 4'});
      expect(
        find.textContaining('3 of 3 reachable amps confirmed · Demo Amp 3 offline'),
        findsOneWidget,
      );
    });

    testApp('Gesperrt: mute all still works, restoring needs unlocking', (h) async {
      await h.choose(find.byKey(AppKeys.uiLock), AppKeys.lockLevel('locked'));
      expect(h.controller.level, OperatingLevel.locked);
      await h.hold(find.byKey(AppKeys.muteAll), const Duration(milliseconds: 1300));
      await h.settle(const Duration(seconds: 2));
      expect(h.device(host).outputMuted(0), isTrue);
      expect(find.byKey(AppKeys.muteAllBar), findsOneWidget);
      await h.hold(find.byKey(AppKeys.unmuteAll), const Duration(milliseconds: 2300));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputMuted(0), isTrue, reason: 'restore needs unlocking');
      expect(await h.controller.restoreMutes(), isEmpty);
      await h.hold(find.byKey(AppKeys.uiUnlock), const Duration(milliseconds: 2300));
      expect(h.controller.level, OperatingLevel.edit);
      await h.hold(find.byKey(AppKeys.unmuteAll), const Duration(milliseconds: 2300));
      await h.settle(const Duration(seconds: 2));
      expect(h.device(host).outputMuted(0), isFalse);
      expect(find.byKey(AppKeys.muteAllBar), findsNothing);
    });

    testApp('iPad portrait uses compact cards with the same controls', (h) async {
      for (var ch = 0; ch < 4; ch++) {
        expect(find.byKey(AppKeys.mute(host, ch)), findsOneWidget);
        expect(find.byKey(AppKeys.volume(host, ch)), findsOneWidget);
      }
      await h.tap(find.byKey(AppKeys.mute(host, 0)));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputMuted(0), isTrue);
    }, size: TestSizes.ipad);
  });

  group('discovery (live)', () {
    testApp(
      'list shows MAC, status and IP problem; refreshes every 4 s while open',
      (h) async {
        final net = h.factory.liveNetwork!;
        await h.settle(const Duration(seconds: 1));
        expect(find.text('02:00:00:00:00:21'), findsOneWidget);
        expect(h.tester.widget<Text>(find.byKey(AppKeys.discoveryMac('10.0.0.23'))).data, 'no MAC');
        final status = find.descendant(
          of: find.byKey(AppKeys.discoveryStatus('10.0.0.22')),
          matching: find.byType(Text),
        );
        expect(h.tester.widget<Text>(status).data, 'Fault');
        expect(find.byKey(AppKeys.discoveryIpProblem('10.0.0.22')), findsOneWidget);
        expect(
          find.byKey(AppKeys.discoveryNetwork('10.0.0.22')),
          findsNothing,
          reason: 'the older platform does not report its address mode',
        );

        final before = net.amps['10.0.0.21']!.discoveriesAnswered;
        await h.settle(const Duration(seconds: 8));
        expect(net.amps['10.0.0.21']!.discoveriesAnswered - before, 2);

        await h.tap(find.byKey(AppKeys.discoveryClose));
        final closed = net.amps['10.0.0.21']!.discoveriesAnswered;
        await h.settle(const Duration(seconds: 8));
        expect(net.amps['10.0.0.21']!.discoveriesAnswered, closed, reason: 'no probes when closed');

        await h.tap(find.byKey(AppKeys.discoveryToggle));
        expect(find.byKey(AppKeys.discoveryPanel), findsOneWidget);
      },
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'opening shows "connecting" with values hidden, then the amp',
      (h) async {
        await h.settle(const Duration(seconds: 1));
        await h.tester.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.21')));
        await h.tester.pump();
        expect(find.byKey(AppKeys.connecting('10.0.0.21')), findsOneWidget);
        expect(find.byKey(AppKeys.mute('10.0.0.21', 0)), findsNothing);
        await h.settle(const Duration(seconds: 2));
        expect(find.byKey(AppKeys.connecting('10.0.0.21')), findsNothing);
        expect(find.byKey(AppKeys.mute('10.0.0.21', 0)), findsOneWidget);
      },
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'same MAC at a new IP is offered as the same amp; label moves over',
      (h) async {
        final net = h.factory.liveNetwork!;
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.21')));
        await h.settle(const Duration(seconds: 2));
        expect(h.controller.renameAmp('10.0.0.21', 'Stage left'), isTrue);
        net.amps['10.0.0.21']!.online = false;
        net.addAmp('10.0.0.31', ampSeed: 31).discoveryMac = [0x02, 0, 0, 0, 0, 0x21];
        await h.tap(find.byKey(AppKeys.discoveryScan));
        await h.settle(const Duration(seconds: 1));
        expect(find.byKey(AppKeys.discoveryIpChanged('10.0.0.31')), findsOneWidget);
        await h.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.31')));
        await h.settle(const Duration(seconds: 2));
        expect(h.controller.fleet!.device('10.0.0.21'), isNull);
        expect(h.device('10.0.0.31').label, 'Stage left');
        expect(h.controller.show!.hosts, ['10.0.0.31']);
      },
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp('nothing answers: checklist after two probes', (h) async {
      expect(find.byKey(AppKeys.discoveryEmptyHelp), findsNothing);
      await h.settle(const Duration(seconds: 5));
      expect(find.byKey(AppKeys.discoveryEmptyHelp), findsOneWidget);
      expect(find.byKey(AppKeys.emptyTryDemo), findsOneWidget);
    }, mode: AppMode.live);

    testApp('no answer: retry gives the amp a new window', (h) async {
      await h.tester.enterText(find.byKey(AppKeys.manualIpField), '127.0.0.9');
      await h.tap(find.byKey(AppKeys.addHost));
      await h.settle(const Duration(seconds: 5));
      expect(h.health('127.0.0.9'), FleetHealth.noAnswer);
      await h.tap(find.byKey(AppKeys.retryHost('127.0.0.9')));
      expect(h.health('127.0.0.9'), FleetHealth.connecting);
    }, mode: AppMode.live);
  });
}
