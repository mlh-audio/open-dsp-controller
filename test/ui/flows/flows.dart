// User flows shared by the headless flow tests (test/ui/flows/) and the
// on-device run (integration_test/). They drive the app only through
// AppKeys and check the result in the controller, so they run in every
// language and on every platform.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/widgets/eq/eq_graph.dart';

import '../support/app_harness.dart';

/// The device state each demo scenario must produce (UI spec 7.2).
FleetHealth expectedHealth(DemoScenario s, PlatformGeneration g) => switch (s.kind) {
  DemoScenarioKind.normal => FleetHealth.inSync,
  DemoScenarioKind.deviating || DemoScenarioKind.unverifiedPeak => FleetHealth.deviating,
  DemoScenarioKind.foreignLock => FleetHealth.locked,
  DemoScenarioKind.telemetryStale => FleetHealth.telemetryStale,
  DemoScenarioKind.offline => FleetHealth.offline,
  DemoScenarioKind.channelStatus =>
    ChannelStatus.decode(g, s.statusCode!).isError ? FleetHealth.error : FleetHealth.inSync,
};

/// Picks every scenario of [hosts] in the demo picker and checks the
/// device state, the channel status chip, then returns to normal.
Future<void> demoScenariosFlow(AppHarness h, {List<String> hosts = DemoFleet.hosts}) async {
  expect(h.controller.mode, AppMode.demo);
  for (final host in hosts) {
    final g = h.controller.fleet!.device(host)!.generation!;
    for (final s in DemoScenario.available(g)) {
      await h.demoScenario(host, s.id);
      expect(h.demo.scenario(host), s);
      // Offline needs 3.5 s without any datagram.
      await h.settle(const Duration(milliseconds: 4500));
      expect(h.health(host), expectedHealth(s, g), reason: '$host ${s.id}');
      if (s.kind == DemoScenarioKind.foreignLock) {
        // The lock outlives the last notice by MonitorConfig.foreignLockTimeout.
        await h.demoScenario(host, DemoScenario.normal.id);
        await h.settle(const MonitorConfig().foreignLockTimeout);
        expect(h.health(host), FleetHealth.inSync, reason: '$host lock released');
      }
      if (s.kind == DemoScenarioKind.channelStatus) {
        final status = h.controller.fleet!.device(host)!.telemetry!.channels[1].status;
        expect(status.code, s.statusCode, reason: '$host ${s.id}');
        expect(find.byKey(AppKeys.channelStatus(host, 1)), findsOneWidget);
      }
    }
    await h.demoScenario(host, DemoScenario.normal.id);
    await h.settle(const Duration(seconds: 2));
    expect(h.health(host), FleetHealth.inSync, reason: '$host back to normal');
  }
}

/// Live mode with a manual IP (loopback allowed): invalid input is refused,
/// a valid IP is probed (read only), shows "connecting", then "no answer",
/// and can be removed.
Future<void> manualIpFlow(AppHarness h) async {
  if (h.controller.mode != AppMode.live) {
    // Leaving the demo show leads to the start screen; a new show starts
    // empty and "Netzwerk durchsuchen" opens the discovery list.
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.modeLive);
    expect(find.byKey(AppKeys.screenStart), findsOneWidget);
    await h.newShowFromStart();
    await h.tap(find.byKey(AppKeys.emptySearch));
  }
  await h.tester.enterText(find.byKey(AppKeys.manualIpField), '127.0.0');
  await h.tap(find.byKey(AppKeys.addHost));
  expect(h.controller.show!.hosts, isEmpty);

  const host = '127.0.0.2';
  await h.tester.enterText(find.byKey(AppKeys.manualIpField), host);
  await h.tap(find.byKey(AppKeys.addHost));
  expect(h.controller.show!.hosts, [host]);
  expect(find.byKey(AppKeys.device(host)), findsOneWidget);
  expect(h.health(host), FleetHealth.connecting);

  // Only discovery reads went out.
  final sent = h.factory.liveTransport!.sent.where((e) => e.$1.host == host).toList();
  expect(sent, isNotEmpty);
  expect(sent.every((e) => e.$2[11] == FunctionCode.discovery), isTrue);

  // "No answer" after 3.5 s, checked on the fleet's 1 s tick (in real time
  // on a device the tick can land up to 1 s later).
  await h.settle(const Duration(seconds: 5));
  expect(h.health(host), FleetHealth.noAnswer);

  await h.ampMenu(host, AppKeys.removeHost(host));
  await h.tap(find.byKey(AppKeys.removeHostConfirm));
  expect(find.byKey(AppKeys.device(host)), findsNothing);
  expect(h.controller.show!.hosts, isEmpty);
}

/// Lock, try a control, navigate, unlock by holding.
Future<void> uiLockFlow(AppHarness h) async {
  await h.choose(find.byKey(AppKeys.uiLock), AppKeys.lockLevel('operate'));
  expect(h.controller.uiLocked, isTrue);
  await h.tap(find.byKey(AppKeys.navSettings));
  expect(find.byKey(AppKeys.screenSettings), findsOneWidget);
  final g = await h.tester.startGesture(h.tester.getCenter(find.byKey(AppKeys.uiUnlock)));
  await h.settle(restoreHold);
  await g.up();
  await h.settle();
  expect(h.controller.uiLocked, isFalse);
}

/// Demo: mute and volume of one output, then standby with its confirm
/// dialog. Every value is checked against the simulated amp's memory
/// (read-back, principle 1).
Future<void> quickControlsFlow(AppHarness h, {String host = '192.0.2.11'}) async {
  final amp = h.demo.amp(host);
  final muteP = DeviceParameter.mute(0, ChannelIo.output);
  final volP = DeviceParameter.volume(0, ChannelIo.output);
  expect(h.device(host).outputMuted(0), isFalse);

  await h.tap(find.byKey(AppKeys.mute(host, 0)));
  await h.settle(const Duration(seconds: 1));
  expect(muteP.decode(amp.image), isTrue);
  expect(h.device(host).outputMuted(0), isTrue);
  expect(h.device(host).stateOf(muteP), ParameterSyncState.confirmed);

  await h.tap(find.byKey(AppKeys.mute(host, 0)));
  await h.settle(const Duration(seconds: 1));
  expect(muteP.decode(amp.image), isFalse);

  // Typed volume, German or English decimal separator.
  await h.tap(find.byKey(AppKeys.volume(host, 0)));
  await h.tester.enterText(
    find.descendant(of: find.byKey(AppKeys.volume(host, 0)), matching: find.byType(EditableText)),
    '-7,5',
  );
  await h.tester.testTextInput.receiveAction(TextInputAction.done);
  await h.settle(const Duration(seconds: 1));
  expect(volP.decode(amp.image), -7.5);
  expect(h.device(host).outputVolume(0), -7.5);

  // Standby asks with a 2 s hold (DECISIONS 2); cancel changes nothing.
  await h.tap(find.byKey(AppKeys.standby(host)));
  expect(find.byKey(AppKeys.standbyConfirm), findsOneWidget);
  await h.tap(find.byKey(AppKeys.standbyCancel));
  expect(DeviceParameter.standby.decode(amp.image), isFalse);
  await h.tap(find.byKey(AppKeys.standby(host)));
  await h.hold(find.byKey(AppKeys.standbyConfirm), const Duration(milliseconds: 2200));
  await h.settle(const Duration(seconds: 1));
  expect(DeviceParameter.standby.decode(amp.image), isTrue);
  expect(h.device(host).standby, isTrue);
  // Ending standby (the amp gets loud) asks the same way.
  await h.tap(find.byKey(AppKeys.standby(host)));
  await h.hold(find.byKey(AppKeys.standbyConfirm), const Duration(milliseconds: 2200));
  await h.settle(const Duration(seconds: 1));
  expect(DeviceParameter.standby.decode(amp.image), isFalse);
}

/// Demo: one output is muted on purpose; hold "mute all" for 1 s (a short
/// press or a half-second hold does nothing), every output of every amp is
/// muted and the red bar shows; then hold "Wiederherstellen" for 2 s: the
/// previous states come back, the output muted on purpose stays muted
/// (DECISIONS 17).
Future<void> muteAllFlow(AppHarness h) async {
  bool allMuted(bool muted) => DemoFleet.hosts.every(
    (host) => List.generate(
      4,
      (ch) => DeviceParameter.mute(ch, ChannelIo.output).decode(h.demo.amp(host).image) == muted,
    ).every((ok) => ok),
  );

  const host = '192.0.2.12';
  final kept = DeviceParameter.mute(2, ChannelIo.output);
  await h.tap(find.byKey(AppKeys.mute(host, 2)));
  await h.settle(const Duration(seconds: 1));
  expect(kept.decode(h.demo.amp(host).image), isTrue);
  // Demo amps start with their last output muted, too.
  Map<String, List<Object>> mutes() => {
    for (final amp in DemoFleet.hosts)
      amp: [
        for (var ch = 0; ch < 4; ch++)
          DeviceParameter.mute(ch, ChannelIo.output).decode(h.demo.amp(amp).image),
      ],
  };
  final before = mutes();
  expect(before.values.expand((m) => m), contains(false));

  await h.tap(find.byKey(AppKeys.muteAll));
  await h.settle(const Duration(seconds: 1));
  expect(allMuted(true), isFalse, reason: 'a tap is not a hold');
  await h.hold(find.byKey(AppKeys.muteAll), const Duration(milliseconds: 500));
  await h.settle(const Duration(seconds: 1));
  expect(allMuted(true), isFalse, reason: 'mute all needs 1 s');

  await h.hold(find.byKey(AppKeys.muteAll), muteAllHold);
  await h.settle(const Duration(seconds: 2));
  expect(allMuted(true), isTrue);
  expect(find.byKey(AppKeys.muteAllBar), findsOneWidget);
  expect(find.textContaining('4 of 4 reachable amps confirmed'), findsOneWidget);
  expect(find.byKey(AppKeys.unmuteAll), findsOneWidget);

  // A 1 s hold does not restore (2 s).
  await h.hold(find.byKey(AppKeys.unmuteAll), muteAllHold);
  await h.settle(const Duration(seconds: 1));
  expect(allMuted(true), isTrue, reason: 'restore needs 2 s');

  await h.hold(find.byKey(AppKeys.unmuteAll), restoreHold);
  await h.settle(const Duration(seconds: 2));
  expect(kept.decode(h.demo.amp(host).image), isTrue, reason: 'muted on purpose stays muted');
  expect(mutes(), before, reason: 'every output back to its state before mute all');
  expect(find.byKey(AppKeys.muteAllBar), findsNothing);
  expect(h.controller.fleet!.canRestoreMutes, isFalse);
}

/// Hold time of mute all plus a margin (DECISIONS 17: 1 s).
const muteAllHold = Duration(milliseconds: 1300);

/// Hold time of restore / "Alle wieder laut" plus a margin (2 s).
const restoreHold = Duration(milliseconds: 2300);

/// Live on a simulated network: the discovery list shows MAC, status,
/// network state and the IP problem flag; opening an amp only reads.
Future<void> discoveryFlow(AppHarness h, SimNetwork net) async {
  expect(h.controller.mode, AppMode.live);
  expect(find.byKey(AppKeys.discoveryPanel), findsOneWidget);
  await h.settle(const Duration(seconds: 1));
  for (final host in net.amps.keys) {
    expect(find.byKey(AppKeys.discoveryEntry(host)), findsOneWidget, reason: host);
  }
  expect(find.byKey(AppKeys.discoveryIpProblem('10.0.0.22')), findsOneWidget);
  expect(find.byKey(AppKeys.discoveryIpProblem('10.0.0.21')), findsNothing);

  await h.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.21')));
  // In a small window the amp row sits below the discovery panel.
  await h.reveal(find.byKey(AppKeys.device('10.0.0.21')));
  expect(find.byKey(AppKeys.device('10.0.0.21')), findsOneWidget);
  await h.settle(const Duration(seconds: 3));
  expect(h.health('10.0.0.21'), FleetHealth.inSync);
  expect(h.controller.show!.hosts, ['10.0.0.21']);
  // Connecting read the amp and wrote nothing (principle 6).
  expect(net.amps['10.0.0.21']!.applied, isEmpty);
  expect(net.amps['10.0.0.22']!.applied, isEmpty);

  await h.tap(find.byKey(AppKeys.discoveryClose));
  expect(find.byKey(AppKeys.discoveryPanel), findsNothing);
}

/// Types [text] into the numeric field with [key] and submits it.
Future<void> typeValue(AppHarness h, Key key, String text) async {
  await h.tap(find.byKey(key));
  await h.tester.enterText(
    find.descendant(of: find.byKey(key), matching: find.byType(EditableText)),
    text,
  );
  await h.tester.testTextInput.receiveAction(TextInputAction.done);
}

/// Demo: opens the channel workspace from the overview card, changes level,
/// mute and delay of In 1, renames it, changes source, priority chain and
/// gain matching (older platform: verified import), then polarity of Out 2.
/// Every value is checked in the simulated amp's memory (read-back,
/// principle 1). The newer platform writes names, source, gain matching and
/// the priority chain with its own single commands (M11).
Future<void> channelWorkspaceFlow(AppHarness h, {String host = '192.0.2.11'}) async {
  final amp = h.demo.amp(host);
  Object stored(DeviceParameter p) => p.decode(amp.image);

  await h.openAmpPage(host);
  expect(find.byKey(AppKeys.screenWorkspace), findsOneWidget);
  expect(
    find.byKey(AppKeys.routingPanel(host, 0)),
    findsOneWidget,
    reason: 'inputs open on Quelle',
  );

  // Single commands: level, mute, delay.
  await typeValue(h, AppKeys.channelVolume(host, 'in1'), '-4,5');
  await h.settle(const Duration(seconds: 1));
  expect(stored(DeviceParameter.volume(0, ChannelIo.input)), -4.5);
  expect(h.device(host).volume(0, ChannelIo.input), -4.5);

  await h.tap(find.byKey(AppKeys.channelMute(host, 'in1')));
  await h.settle(const Duration(seconds: 1));
  expect(stored(DeviceParameter.mute(0, ChannelIo.input)), isTrue);
  await h.tap(find.byKey(AppKeys.channelMute(host, 'in1')));
  await h.settle(const Duration(seconds: 1));
  expect(stored(DeviceParameter.mute(0, ChannelIo.input)), isFalse);

  await typeValue(h, AppKeys.channelDelay(host, 'in1'), '12.5');
  await h.settle(const Duration(seconds: 1));
  expect(stored(DeviceParameter.delay(0, ChannelIo.input)), 12.5);

  // Out of range is refused inline, nothing is sent.
  await typeValue(h, AppKeys.channelDelay(host, 'in1'), '5000');
  await h.settle(const Duration(milliseconds: 500));
  expect(stored(DeviceParameter.delay(0, ChannelIo.input)), 12.5);
  await h.tester.testTextInput.receiveAction(TextInputAction.done);
  await h.tap(find.byKey(AppKeys.channelSelect(host, 'in1')));

  // Name: dialog with counter, written by the verified import.
  await h.tap(find.byKey(AppKeys.channelName(host, 'in1')));
  await h.tester.enterText(find.byKey(AppKeys.nameField), 'Stage Mix');
  await h.tap(find.byKey(AppKeys.nameSave));
  await h.settle(const Duration(seconds: 3));
  expect(stored(DeviceParameter.sourceName(0)), 'Stage Mix');
  expect(h.device(host).sourceName(0), 'Stage Mix');

  // Source (DECISIONS 3a): "Automatic" switches by the failover chain.
  // The older platform collects these changes and sends them together
  // (one verified import); the newer one applies each at once.
  final older = h.device(host).generation == PlatformGeneration.v118;
  final digital = h.device(host).offeredSources.last;
  if (older) expect(h.device(host).offeredSources, [0, 2]);
  await h.tap(find.byKey(AppKeys.sourceItem(host, 0, 3)));
  await h.settle(older ? const Duration(milliseconds: 300) : const Duration(seconds: 3));
  if (older) {
    expect(stored(DeviceParameter.source(0)), 0, reason: 'collected, not sent');
    expect(find.byKey(AppKeys.pendingBar(host, 0)), findsOneWidget);
  } else {
    expect(stored(DeviceParameter.source(0)), 3);
    expect(find.byKey(AppKeys.pendingBar(host, 0)), findsNothing);
  }

  // Source matching of the digital source.
  await typeValue(h, AppKeys.gainMatchLevel(host, 0, digital), '-6');
  await h.settle(older ? const Duration(milliseconds: 300) : const Duration(seconds: 3));

  // The failover chain is active with "Automatic".
  expect(find.byKey(AppKeys.readOnlyHint), findsNothing);
  await h.choose(find.byKey(AppKeys.priority(host, 0, 1)), AppKeys.priorityItem(host, 0, 1, 0));
  await h.settle(older ? const Duration(milliseconds: 300) : const Duration(seconds: 3));
  await typeValue(h, AppKeys.priorityThreshold(host, 0), '-30');
  await h.settle(older ? const Duration(milliseconds: 300) : const Duration(seconds: 3));
  if (older) {
    expect(find.textContaining('4 changes not sent yet.'), findsOneWidget);
    expect(stored(DeviceParameter.priorityThreshold(0)), -40, reason: 'still collected');
    await h.tap(find.byKey(AppKeys.pendingSend));
    await h.settle(const Duration(seconds: 3));
    expect(find.byKey(AppKeys.pendingBar(host, 0)), findsNothing);
  }
  expect(stored(DeviceParameter.source(0)), 3);
  expect(stored(DeviceParameter.gainMatchingLevel(0, digital)), -6.0);
  expect(stored(DeviceParameter.prioritySecond(0)), 0);
  expect(stored(DeviceParameter.priorityThreshold(0)), -30);

  // Output 2: polarity (outputs only), then back to the overview.
  await h.tap(find.byKey(AppKeys.channelSelect(host, 'out2')));
  expect(
    find.byKey(AppKeys.routingPanel(host, 1)),
    findsNothing,
    reason: 'outputs open on the gate',
  );
  expect(find.byKey(AppKeys.blockDetail('noisegate')), findsOneWidget);
  await h.tap(find.byKey(AppKeys.polarity(host, 1)));
  await h.settle(const Duration(seconds: 1));
  expect(stored(DeviceParameter.polarity(1)), isTrue);

  await h.tap(find.byKey(AppKeys.workspaceBack));
  expect(find.byKey(AppKeys.screenOverview), findsOneWidget);
}

/// Demo: opens Out 2 from its row, goes to the central matrix page through
/// the chain's matrix junction, changes the cell In 1 → Out 2 by typing,
/// switches the route off with a double click and on again with the
/// switch, and checks the simulated amp.
Future<void> matrixFlow(AppHarness h, {String host = '192.0.2.11'}) async {
  final amp = h.demo.amp(host);
  final gainP = DeviceParameter.matrixGain(1, 0);
  final muteP = DeviceParameter.matrixMute(1, 0);

  await h.tap(find.byKey(AppKeys.openChannel(host, 1)));
  await h.tap(find.byKey(AppKeys.block('matrix')));
  await h.tap(find.byKey(AppKeys.matrixMenuOpen));
  expect(find.byKey(AppKeys.matrixMarked), findsOneWidget, reason: 'opened from Out 2');
  expect(
    find.byKey(AppKeys.matrixPanel),
    findsOneWidget,
    reason:
        'workspace ${OpenDspApp.shellKey.currentState?.workspace}, '
        'window ${h.tester.view.physicalSize / h.tester.view.devicePixelRatio}, '
        'workspace screen ${find.byKey(AppKeys.screenWorkspace).evaluate().length}, '
        'unavailable ${find.byKey(AppKeys.workspaceUnavailable).evaluate().length}',
  );
  for (var i = 0; i < 4; i++) {
    for (var o = 0; o < 4; o++) {
      expect(find.byKey(AppKeys.matrixCell(host, i, o)), findsOneWidget);
    }
  }

  await h.tap(find.byKey(AppKeys.matrixCell(host, 0, 1)));
  await h.settle(const Duration(milliseconds: 400));
  await typeValue(h, AppKeys.matrixGain, '-12');
  await h.settle(const Duration(seconds: 1));
  expect(gainP.decode(amp.image), -12.0);

  // Double click switches the route; the stored level stays.
  final wasMuted = muteP.decode(amp.image) as bool;
  await h.tester.tap(find.byKey(AppKeys.matrixCell(host, 0, 1)));
  await h.tester.pump(const Duration(milliseconds: 60));
  await h.tester.tap(find.byKey(AppKeys.matrixCell(host, 0, 1)));
  await h.settle(const Duration(seconds: 1));
  expect(muteP.decode(amp.image), !wasMuted);
  expect(gainP.decode(amp.image), -12.0, reason: 'switching the route keeps the level');

  // The route switch in the detail panel switches it back.
  await h.tap(find.byKey(AppKeys.matrixRouteSwitch));
  await h.settle(const Duration(seconds: 1));
  expect(muteP.decode(amp.image), wasMuted);
  expect(h.device(host).value(gainP), -12.0);
  expect(h.device(host).stateOf(gainP), ParameterSyncState.confirmed);
}

/// Demo: the EQ of Out 3 (U4). Switches a band on, types a gain, drags a
/// handle (one undo step), changes the high-pass slope, then undoes the
/// drag. Every value is checked in the simulated amp's memory.
Future<void> eqFlow(AppHarness h, {String host = '192.0.2.11'}) async {
  final amp = h.demo.amp(host);
  DeviceParameter p(int slot) => DeviceParameter.filterBand(2, ChannelIo.output, slot);
  FilterBand stored(int slot) => p(slot).decode(amp.image) as FilterBand;

  await h.tap(find.byKey(AppKeys.openChannel(host, 2)));
  await h.tap(find.byKey(AppKeys.block('peq')));
  expect(find.byKey(AppKeys.eqGraph), findsOneWidget);

  await h.tester.ensureVisible(find.byKey(AppKeys.eqBandSwitch(4)));
  await h.tap(find.byKey(AppKeys.eqBandSwitch(4)));
  await h.settle(const Duration(seconds: 1));
  expect(stored(4).enabled, isTrue);

  // Mac: the table row; iPad: the band strip and its detail.
  if (find.byKey(AppKeys.eqRowGain(4)).evaluate().isNotEmpty) {
    await h.tester.ensureVisible(find.byKey(AppKeys.eqRowGain(4)));
    await typeValue(h, AppKeys.eqRowGain(4), '3');
  } else {
    await h.tap(find.byKey(AppKeys.eqBand(4)));
    await typeValue(h, AppKeys.eqGain, '3');
  }
  await h.settle(const Duration(seconds: 1));
  expect(stored(4).gainDb, 3);

  // Drag band 4's handle to the right and up.
  final graph = find.byKey(AppKeys.eqGraph);
  await h.tester.ensureVisible(graph);
  await h.tester.pump();
  final box = h.tester.getRect(graph);
  final d = h.device(host);
  final r = h.controller.eq.response(d, ChannelIo.output, 2);
  final at = box.topLeft + EqGeometry(box.size).handle(4, stored(4), r);
  final undoBefore = h.controller.fleet!.history.undoCount;
  final g = await h.tester.startGesture(at, kind: PointerDeviceKind.mouse);
  for (var i = 0; i < 8; i++) {
    await g.moveBy(const Offset(10, -5));
    await h.tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await h.settle(const Duration(seconds: 1));
  expect(stored(4).freqHz, greaterThan(700));
  expect(stored(4).gainDb, greaterThan(3));
  expect(h.controller.fleet!.history.undoCount, undoBefore + 1);

  // Weiche page: Linkwitz-Riley 24 -> Butterworth keeps 24 dB/oct.
  await h.tap(find.byKey(AppKeys.block('hplp')));
  final family = AppKeys.eqPassFamilyItem(highPassSlot, 'butterworth');
  if (find.byKey(family).evaluate().isNotEmpty) {
    await h.tester.ensureVisible(find.byKey(family));
    await h.tap(find.byKey(family));
  } else {
    // iPad: one row per filter with menus (ipad_32).
    await h.tester.ensureVisible(find.byKey(AppKeys.eqPassFamily(highPassSlot)));
    await h.choose(find.byKey(AppKeys.eqPassFamily(highPassSlot)), family);
  }
  await h.settle(const Duration(seconds: 1));
  expect(stored(highPassSlot).type, PassType.bw24.code);

  // Undo the slope, then the drag.
  await h.tap(find.byKey(AppKeys.undo));
  await h.settle(const Duration(seconds: 1));
  expect(stored(highPassSlot).type, PassType.lr24.code);
  await h.tap(find.byKey(AppKeys.undo));
  await h.settle(const Duration(seconds: 1));
  expect(stored(4).gainDb, 3);
  expect(h.device(host).stateOf(p(4)), ParameterSyncState.confirmed);
}

/// FIR (U4 part 2): load a coefficient file into Out 1 with confirmation,
/// read-back, then switch it active; remove it again.
Future<void> firFlow(AppHarness h, {String host = '192.0.2.11'}) async {
  final amp = h.demo.amp(host);
  (h.controller.firFiles as MemoryFirFileSource).next = PickedFile(
    'Sub Align.csv',
    Uint8List.fromList(utf8.encode('0.25\n0.5\n0.25\n')),
  );
  await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
  await h.tap(find.byKey(AppKeys.block('fir')));
  await h.settle(const Duration(seconds: 1));
  expect(find.byKey(AppKeys.firPanel), findsOneWidget);

  await h.tap(find.byKey(AppKeys.firLoad));
  expect(find.byKey(AppKeys.firDialog), findsOneWidget);
  await h.tap(find.byKey(AppKeys.firConfirm));
  await h.settle(const Duration(seconds: 3));
  expect(amp.firs[0].name, 'Sub Align');
  expect(find.byKey(AppKeys.firResult), findsOneWidget);
  // Factory state is bypassed: the panel says so until it is switched on.
  expect(find.byKey(AppKeys.firBypassHint), findsOneWidget);

  await h.tap(find.byKey(AppKeys.firBypass));
  await h.settle(const Duration(seconds: 1));
  expect(DeviceParameter.firBypass(0).decode(amp.image), isFalse);
  expect(find.byKey(AppKeys.firBypassHint), findsNothing);

  // Removing an active FIR is a level 3 question (DECISIONS 4d).
  await h.tap(find.byKey(AppKeys.firRemove));
  await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
  await h.settle(const Duration(seconds: 3));
  expect(amp.firs[0].isUnitImpulse, isTrue);
}

/// Demo (U5): limiter thresholds, noise gate and load of Out 2, then the
/// device page: rotary lock and, on the newer platform, identify on and
/// off. Every value is checked in the simulated amp's memory.
Future<void> dynamicsFlow(AppHarness h, {String host = '192.0.2.11'}) async {
  final amp = h.demo.amp(host);
  Object stored(DeviceParameter p) => p.decode(amp.image);
  DeviceParameter lim(ParameterKind k) => DeviceParameter.limiter(k, 1);

  await h.tap(find.byKey(AppKeys.openChannel(host, 1)));
  await h.tap(find.byKey(AppKeys.block('limiter')));
  await typeValue(h, AppKeys.limiterRmsThreshold(host, 1), '30');
  await h.settle(const Duration(seconds: 1));
  expect(stored(lim(ParameterKind.rmsThreshold)), 30.0);
  await typeValue(h, AppKeys.limiterPeakThreshold(host, 1), '70');
  await h.settle(const Duration(seconds: 1));
  expect(stored(lim(ParameterKind.peakThreshold)), 70.0);

  await h.tap(find.byKey(AppKeys.block('noisegate')));
  final gate = DeviceParameter.noiseGate(1);
  final gateBefore = stored(gate) as bool;
  await h.tap(find.byKey(AppKeys.noiseGate(host, 1)));
  await h.settle(const Duration(seconds: 1));
  expect(stored(gate), !gateBefore);

  await h.tap(find.byKey(AppKeys.block('output')));
  await typeValue(h, AppKeys.outputLoad(host, 1), '16');
  await h.settle(const Duration(seconds: 1));
  expect(stored(DeviceParameter.load(1)), 16.0);

  await h.tap(find.byKey(AppKeys.deviceSelect(host)));
  expect(find.byKey(AppKeys.devicePanel(host)), findsOneWidget);
  // The older platform does not take the rotary lock (E2E-3): read only.
  if (h.device(host).canWrite(DeviceParameter.rotaryLock)) {
    final lockBefore = stored(DeviceParameter.rotaryLock) as bool;
    await h.tap(find.byKey(AppKeys.rotaryLock(host)));
    await h.settle(const Duration(seconds: 3));
    expect(stored(DeviceParameter.rotaryLock), !lockBefore);
  } else {
    expect(h.device(host).generation, PlatformGeneration.v118);
  }

  if (h.device(host).hasDeviceFunctions) {
    await h.tap(find.byKey(AppKeys.identify(host)));
    await h.settle(const Duration(seconds: 1));
    expect(amp.identify, isTrue);
    await h.tap(find.byKey(AppKeys.identify(host)));
    await h.settle(const Duration(seconds: 1));
    expect(amp.identify, isFalse);
  } else {
    // Older firmware: shown, but not available (only Firmware 1.19).
    await h.tap(find.byKey(AppKeys.identify(host)));
    await h.settle(const Duration(seconds: 1));
    expect(amp.identify, isFalse);
  }
}

/// Groups (U6): pick two outputs on the overview, group them, move the
/// group by −1 dB (both amps' channels follow), mute it, reserve the group
/// EQ and switch a band on; HP/LP stay untouched; undo is one step.
Future<void> groupsFlow(AppHarness h) async {
  final a1 = DemoFleet.hosts[0];
  final a2 = DemoFleet.hosts[1];
  await h.tap(find.byKey(AppKeys.navOverview));
  await h.tap(find.byKey(AppKeys.overviewSelect));
  await h.tap(find.byKey(AppKeys.rowSelect(a1, 0)));
  await h.tap(find.byKey(AppKeys.rowSelect(a2, 1)));
  await h.tap(find.byKey(AppKeys.selectionGroup));
  await h.tester.enterText(find.byKey(AppKeys.groupNameField), 'Flow');
  await h.tap(find.byKey(AppKeys.groupNameConfirm));
  await h.settle();
  final g = h.controller.groups.groups.single;
  expect(g.members, hasLength(2));
  final v1 = h.device(a1).outputVolume(0)!;
  final v2 = h.device(a2).outputVolume(1)!;
  await h.tap(find.byKey(AppKeys.groupMinus(g.id)));
  await h.settle(const Duration(seconds: 1));
  expect(h.device(a1).outputVolume(0), v1 - 1);
  expect(h.device(a2).outputVolume(1), v2 - 1);
  await h.tap(find.byKey(AppKeys.groupMute(g.id)));
  await h.settle(const Duration(seconds: 1));
  expect(h.device(a1).outputMuted(0), isTrue);
  expect(h.device(a2).outputMuted(1), isTrue);
  await h.tap(find.byKey(AppKeys.groupMute(g.id)));
  await h.settle(const Duration(seconds: 1));
  expect(h.device(a2).outputMuted(1), isFalse);

  Object? band(String host, int ch, int slot) =>
      h.device(host).value(DeviceParameter.filterBand(ch, ChannelIo.output, slot));
  final hp = band(a1, 0, highPassSlot);
  final lp = band(a1, 0, lowPassSlot);
  await h.tap(find.byKey(AppKeys.groupEqReserve(g.id)));
  await h.settle(const Duration(seconds: 1));
  expect(g.peqSlots, isNotEmpty);
  final slot = g.peqSlots.last;
  await h.tap(find.byKey(AppKeys.groupBandOn(g.id, slot)));
  await h.settle(const Duration(seconds: 1));
  expect((band(a1, 0, slot) as FilterBand?)?.enabled, isTrue);
  expect((band(a2, 1, slot) as FilterBand?)?.enabled, isTrue);
  expect(band(a1, 0, highPassSlot), hp);
  expect(band(a1, 0, lowPassSlot), lp);

  // Undo the band: one step over both amps.
  await h.tap(find.byKey(AppKeys.undo));
  await h.settle(const Duration(seconds: 1));
  expect((band(a1, 0, slot) as FilterBand?)?.enabled, isFalse);
  expect((band(a2, 1, slot) as FilterBand?)?.enabled, isFalse);
}

/// Live page (U6 part 2): a suggested group from the empty live page,
/// `−1 dB` on its column moves both amps' channels, mute, undo; then the
/// group band of a member's channel EQ changed for the whole group.
Future<void> livePageFlow(AppHarness h) async {
  final a1 = DemoFleet.hosts[0];
  await h.tap(find.byKey(AppKeys.navLivePage));
  expect(find.byKey(AppKeys.liveEmpty), findsOneWidget);
  await h.tap(find.byKey(AppKeys.groupSuggestion('Subs')));
  await h.settle();
  final g = h.controller.groups.groups.single;
  final v0 = h.device(a1).outputVolume(0)!;
  final v1 = h.device(a1).outputVolume(1)!;
  await h.tap(find.byKey(AppKeys.liveMinus(g.id)));
  await h.settle(const Duration(seconds: 1));
  expect(h.device(a1).outputVolume(0), v0 - 1);
  expect(h.device(a1).outputVolume(1), v1 - 1);
  await h.tap(find.byKey(AppKeys.liveMute(g.id)));
  await h.settle(const Duration(seconds: 1));
  expect(h.device(a1).outputMuted(0), isTrue);
  expect(h.device(a1).outputMuted(1), isTrue);
  await h.tap(find.byKey(AppKeys.undo));
  await h.settle(const Duration(seconds: 1));
  expect(h.device(a1).outputMuted(1), isFalse);

  // Group EQ on a free band, then changed from a member's channel EQ.
  final reserve = h.controller.groups.reserve(g.id);
  await h.settle(const Duration(seconds: 1));
  await reserve;
  final slot = g.peqSlots.first;
  await h.tap(find.byKey(AppKeys.navOverview));
  await h.tap(find.byKey(AppKeys.openChannel(a1, 1)));
  await h.tap(find.byKey(AppKeys.block('peq')));
  await h.settle(const Duration(seconds: 1));
  expect(find.byKey(AppKeys.eqGroupBanner), findsOneWidget);
  await h.tap(find.byKey(AppKeys.eqBand(slot)));
  await h.tap(find.byKey(AppKeys.eqBandSwitch(slot)));
  await h.tap(find.byKey(AppKeys.eqGroupAskGroup));
  await h.settle(const Duration(seconds: 1));
  for (final ch in [0, 1]) {
    final b = h.device(a1).value(DeviceParameter.filterBand(ch, ChannelIo.output, slot));
    expect((b as FilterBand?)?.enabled, isTrue, reason: 'out $ch');
  }
}

/// Network setup (U8) on the newer-platform demo amp: static address,
/// confirm, the amp answers at the new IP and the amp page follows it,
/// then back to the old address the same way.
Future<void> networkFlow(AppHarness h, {String host = '192.0.2.14'}) async {
  const moved = '192.0.2.44';
  Future<void> change(String from, String to) async {
    await h.tap(find.byKey(AppKeys.networkEdit(from)));
    await h.tester.enterText(find.byKey(AppKeys.networkIpField), to);
    await h.settle(const Duration(milliseconds: 200));
    await h.tap(find.byKey(AppKeys.networkNext));
    expect(find.byKey(AppKeys.networkConfirmSummary), findsOneWidget);
    await h.hold(find.byKey(AppKeys.networkApply), const Duration(milliseconds: 2100));
    for (var i = 0; i < 40 && find.byKey(AppKeys.networkResult).evaluate().isEmpty; i++) {
      await h.settle(const Duration(milliseconds: 500));
    }
    expect(find.byKey(AppKeys.networkResult), findsOneWidget);
    await h.tap(find.byKey(AppKeys.networkClose));
    await h.settle(const Duration(seconds: 1));
    expect(find.byKey(AppKeys.networkSection(to)), findsOneWidget);
    expect(h.demo.amp(to).address.host, to);
  }

  // The amp page opens once the amp is read (slower on a busy runner).
  for (var i = 0; i < 40 && !h.device(host).controllable; i++) {
    await h.settle(const Duration(milliseconds: 500));
  }
  expect(h.device(host).controllable, isTrue);
  // A short window can leave the card under the top bar.
  await h.settle(const Duration(milliseconds: 300));
  await h.openAmpPage(host);
  await h.tap(find.byKey(AppKeys.deviceSelect(host)));
  await h.settle(const Duration(seconds: 1));
  await change(host, moved);
  await change(moved, host);
}
