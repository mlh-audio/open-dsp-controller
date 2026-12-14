// Show files and offline mode (U7 part 2): save / open with the file
// dialog, work offline on stand-ins, connect, compare, send or take.
// Against SIMULATED amps on a simulated network (a model written from the
// protocol documentation), so this proves the app's logic only.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FilledButton;
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/widgets/hold_button.dart';

import '../support/app_harness.dart';

const a1 = '10.0.0.21';
final vol0 = DeviceParameter.volume(0, ChannelIo.output);

MemoryShowFileSource files(AppHarness h) => h.controller.showFiles as MemoryShowFileSource;

/// A live show with amp .21 read into it.
Future<void> openLiveAmp(AppHarness h) async {
  h.controller.addManualHost(a1);
  await h.settle(const Duration(seconds: 2));
  expect(h.controller.show!.ampOf(a1), isNotNull);
}

double? deviceVolume(SimNetwork net) => vol0.decode(net.amps[a1]!.image) as double;

/// Work offline, change the level of output 1 on the stand-in, connect.
Future<void> prepareOffline(AppHarness h, double db) async {
  await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuWorkOffline);
  await h.settle(const Duration(seconds: 2));
  expect(h.controller.mode, AppMode.offline);
  expect(find.byKey(AppKeys.offlineBanner), findsOneWidget);
  unawaited(h.controller.fleet!.setOutputVolume(a1, 0, db));
  await h.settle(const Duration(seconds: 1));
  await h.controller.saveShow();
  expect(vol0.decode(h.controller.show!.ampOf(a1)!.stateView), db);
  await h.tap(find.byKey(AppKeys.offlineConnect));
  await h.settle(const Duration(seconds: 3));
  expect(h.controller.mode, AppMode.live);
}

void main() {
  testApp('offline frame: OFFLINE label, bar, status bar and "Only in the show" (R4)', (h) async {
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuSaveShowFile);
    await h.settle();
    files(h).next = PickedFile('Demo show.dspshow', files(h).saved['Demo show.dspshow']!);
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuOpenShowFile);
    await h.settle(const Duration(seconds: 2));
    expect(h.controller.mode, AppMode.offline);
    expect(find.byKey(AppKeys.offlineBadge), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);
    expect(
      find.text('Nothing is sent. Changes only go into the show. The amps keep playing as before.'),
      findsOneWidget,
    );
    expect(find.text('Connect to amps …'), findsOneWidget);
    expect(find.text('Offline mode: nothing is sent'), findsOneWidget);
    expect(
      h.tester.widget<Text>(find.byKey(AppKeys.statusBarSummary)).data,
      '4 amps in the show · not connected',
    );
    final host = h.controller.show!.show.amps.first.host!;
    await h.openAmpPage(host);
    await h.settle();
    expect(
      find.descendant(
        of: find.byKey(AppKeys.confirmationLine(host)),
        matching: find.text('Only in the show'),
      ),
      findsOneWidget,
    );
  });

  testApp(
    'offline: no live values, prepared changes per amp and page, kept until connected (R11c)',
    (h) async {
      final net = h.factory.liveNetwork!;
      await openLiveAmp(h);
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuWorkOffline);
      await h.settle(const Duration(seconds: 2));
      String info() => h.tester.widget<Text>(find.byKey(AppKeys.deviceInfo(a1))).data!;
      expect(info(), a1);
      expect(find.byKey(AppKeys.overviewFindAmps), findsNothing);
      expect(find.text('Adding amps only works when the amps are connected.'), findsOneWidget);
      unawaited(h.controller.fleet!.setOutputVolume(a1, 0, -7));
      unawaited(h.controller.fleet!.setOutputVolume(a1, 1, -8));
      await h.settle(const Duration(seconds: 1));
      expect(info(), '$a1 · 2 changes prepared');
      expect(h.controller.preparedChanges(a1), 2);

      // The page counts only its own values; live values say "not connected".
      // Outputs open on the gate page.
      await h.tap(find.byKey(AppKeys.openChannel(a1, 0)));
      await h.settle();
      expect(find.text('not connected'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(AppKeys.confirmationLine(a1)),
          matching: find.text('Only in the show'),
        ),
        findsOneWidget,
      );
      await h.tap(find.byKey(AppKeys.block('output')));
      await h.settle();
      expect(
        find.descendant(
          of: find.byKey(AppKeys.confirmationLine(a1)),
          matching: find.text('Only in the show · 1 change on this page, not sent yet'),
        ),
        findsOneWidget,
      );

      // Closing and opening the show keeps the count.
      final id = h.controller.show!.id;
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
      await h.openRecent(id);
      await h.settle(const Duration(seconds: 2));
      expect(h.controller.mode, AppMode.offline);
      expect(h.controller.preparedChanges(a1), 2);

      // Connected: the count is gone (the dialog compares with the amp).
      await h.tap(find.byKey(AppKeys.offlineConnect));
      await h.settle(const Duration(seconds: 3));
      expect(h.controller.preparedChanges(a1), 0);
      expect(h.controller.show!.offlineBase, isEmpty);
      expect(deviceVolume(net), isNot(-7.0));
    },
    mode: AppMode.live,
    library: MemoryShowLibrary.new,
    liveNetwork: discoveryNetwork,
  );

  testApp(
    'offline output pages: no questions here, changed values marked "prepared" (R8)',
    (h) async {
      await openLiveAmp(h);
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuWorkOffline);
      await h.settle(const Duration(seconds: 2));
      expect(h.controller.mode, AppMode.offline);
      await h.tap(find.byKey(AppKeys.openChannel(a1, 0)));
      await h.settle();

      // Limiter: the hint replaces the live gain reduction; turning the
      // peak limiter off asks nothing (the comparison asks when sending).
      await h.tap(find.byKey(AppKeys.block('limiter')));
      await h.settle();
      expect(find.byKey(AppKeys.limiterOfflineHint(a1, 0)), findsOneWidget);
      expect(find.byKey(AppKeys.fieldPrepared(a1, 0, 'peakBypass')), findsNothing);
      await h.tap(find.byKey(AppKeys.limiterPeakActive(a1, 0)));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.limiterOffDialog), findsNothing);
      expect(find.byKey(AppKeys.fieldPrepared(a1, 0, 'peakBypass')), findsOneWidget);
      expect(find.text('prepared, not yet sent'), findsOneWidget);

      // Ausgang: no mode question, no live load / status, mode marked.
      await h.tap(find.byKey(AppKeys.block('output')));
      await h.settle();
      expect(find.byKey(AppKeys.outputOfflineHint(a1, 0)), findsOneWidget);
      expect(find.byKey(AppKeys.outputMeasured(a1, 0)), findsNothing);
      await h.tap(find.byKey(AppKeys.outputModeItem(a1, 0, OutputMode.line70V.code)));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.outputModeDialog), findsNothing);
      expect(find.byKey(AppKeys.fieldPrepared(a1, 0, 'outputMode')), findsOneWidget);
      expect(h.controller.preparedChanges(a1), 2);
    },
    mode: AppMode.live,
    library: MemoryShowLibrary.new,
    liveNetwork: discoveryNetwork,
  );

  testApp('save show file: the file is the show; opening it adds it offline', (h) async {
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuSaveShowFile);
    await h.settle();
    final saved = files(h).saved;
    expect(saved.keys, ['Demo show.dspshow']);
    expect(find.text('Show file saved: Demo show.dspshow'), findsOneWidget);
    final file = ShowFile.decode(files(h).text('Demo show.dspshow'));
    expect(file.amps, hasLength(4));

    // Open it again: a new show of the library, offline.
    files(h).next = PickedFile('Demo show.dspshow', saved['Demo show.dspshow']!);
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuOpenShowFile);
    await h.settle(const Duration(seconds: 2));
    expect(h.controller.mode, AppMode.offline);
    expect(h.controller.show!.demo, isFalse);
    expect(h.controller.show!.preparedOffline, isTrue);
    expect(find.byKey(AppKeys.offlineBanner), findsOneWidget);
    // The stand-ins hold the file's states.
    final amp = h.controller.show!.show.amps.first;
    expect(h.device(amp.host!).parameters!.store.image, amp.stateView);
    expect(h.controller.recentShows.single.offline, isTrue);
  });

  testApp('a file that is not a show, or from a newer app, is refused with a message', (h) async {
    files(h).next = PickedFile('notes.txt', Uint8List.fromList(utf8.encode('hello')));
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuOpenShowFile);
    expect(find.text('This file is not a show file this app can read.'), findsOneWidget);
    expect(h.controller.mode, AppMode.demo);
    expect(h.controller.problems.current.map((p) => p.code), contains(ProblemCode.fileShowInvalid));
    final json = jsonDecode(ShowFile(name: 'X').encode()) as Map<String, Object?>;
    json['formatVersion'] = 99;
    files(h).next = PickedFile('x.dspshow', Uint8List.fromList(utf8.encode(jsonEncode(json))));
    await h.settle(const Duration(seconds: 5));
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuOpenShowFile);
    expect(find.text('This show file was written by a newer version of the app.'), findsOneWidget);
  });

  testApp(
    'offline edits reach the amp only after the choice "An Amp senden" and a hold (R11)',
    (h) async {
      final net = h.factory.liveNetwork!;
      await openLiveAmp(h);
      final before = deviceVolume(net)!;
      await prepareOffline(h, -12);
      // Connected: nothing sent, the show keeps its prepared state, and the
      // dialog asks once by itself.
      expect(deviceVolume(net), before);
      expect(vol0.decode(h.controller.show!.ampOf(a1)!.stateView), -12.0);
      expect(find.byKey(AppKeys.syncDialog), findsOneWidget);
      expect(find.text('Show and amps differ'), findsOneWidget);
      final id = h.controller.show!.ampOf(a1)!.id;
      expect(find.byKey(AppKeys.syncRow(id)), findsOneWidget);
      // One row per value, in user words: in the show -> in the amp.
      expect(find.text('−12.0 dB'), findsOneWidget);
      expect(find.text('Hold 2 s: Apply (1 send)'), findsOneWidget);

      // "Later": nothing sent, the bar reminds; the dialog does not come back.
      await h.tap(find.byKey(AppKeys.syncLater));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.syncDialog), findsNothing);
      expect(
        find.text('1 amp has different values than the show. Nothing was sent.'),
        findsOneWidget,
      );
      expect(deviceVolume(net), before);

      await h.tap(find.byKey(AppKeys.syncReview));
      await h.hold(find.byKey(AppKeys.syncApply), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 5));
      expect(deviceVolume(net), -12.0);
      expect(h.controller.show!.pendingSend, isEmpty);
      expect(find.byKey(AppKeys.syncAllDone), findsOneWidget);
      expect(find.byKey(AppKeys.syncResult(id)), findsOneWidget);
      expect(find.textContaining('sent and checked on the amp'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.syncClose));
      expect(find.byKey(AppKeys.syncBanner), findsNothing);
    },
    mode: AppMode.live,
    liveNetwork: discoveryNetwork,
  );

  testApp(
    'take from amp drops the prepared state with a normal button',
    (h) async {
      final net = h.factory.liveNetwork!;
      await openLiveAmp(h);
      final before = deviceVolume(net)!;
      await prepareOffline(h, -20);
      final id = h.controller.show!.ampOf(a1)!.id;
      expect(find.byKey(AppKeys.syncDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.syncTake(id)));
      expect(
        find.text('The show takes the amp\'s state. The sound does not change.'),
        findsOneWidget,
      );
      expect(find.text('Apply (1 from amp)'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.syncApply));
      await h.settle();
      expect(h.controller.show!.pendingSend, isEmpty);
      expect(vol0.decode(h.controller.show!.ampOf(a1)!.stateView), before);
      expect(deviceVolume(net), before);
      expect(find.text("show took the amp's state"), findsOneWidget);
    },
    mode: AppMode.live,
    liveNetwork: discoveryNetwork,
  );

  testApp(
    'sending a higher limiter is a red hold with a consequence sentence (R11)',
    (h) async {
      await openLiveAmp(h);
      final net = h.factory.liveNetwork!;
      final thr = DeviceParameter.limiter(ParameterKind.rmsThreshold, 0);
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuWorkOffline);
      await h.settle(const Duration(seconds: 2));
      // Meanwhile someone lowered the limiter on the amp itself: sending
      // the show raises it again.
      final inShow = thr.decode(h.controller.show!.ampOf(a1)!.stateView) as double;
      thr.writeInto(net.amps[a1]!.image, inShow - 10);
      await h.tap(find.byKey(AppKeys.offlineConnect));
      await h.settle(const Duration(seconds: 3));
      expect(find.byKey(AppKeys.syncDialog), findsOneWidget);
      final hold = h.tester.widget<HoldButton>(find.byKey(AppKeys.syncApply));
      expect(hold.level, HoldLevel.danger);
      expect(find.textContaining('the limiter rises'), findsOneWidget);
      // Taking from the amp changes no sound: no red, no hold.
      final id = h.controller.show!.ampOf(a1)!.id;
      await h.tap(find.byKey(AppKeys.syncTake(id)));
      expect(find.textContaining('the limiter rises'), findsNothing);
      expect(h.tester.widget(find.byKey(AppKeys.syncApply)), isA<FilledButton>());
    },
    mode: AppMode.live,
    liveNetwork: discoveryNetwork,
  );

  testApp(
    'another amp at the IP: nothing sent until it is assigned (R11, A1)',
    (h) async {
      final net = h.factory.liveNetwork!;
      await openLiveAmp(h);
      final before = deviceVolume(net)!;
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuWorkOffline);
      await h.settle(const Duration(seconds: 2));
      unawaited(h.controller.fleet!.setOutputVolume(a1, 0, -15));
      await h.settle(const Duration(seconds: 1));
      // Meanwhile the amp at this IP was swapped for another one.
      net.amps[a1]!.discoveryMac = [0x02, 0, 0, 0, 0, 0x99];
      await h.tap(find.byKey(AppKeys.offlineConnect));
      await h.settle(const Duration(seconds: 3));
      final amp = h.controller.show!.ampOf(a1)!;
      expect(find.byKey(AppKeys.syncDialog), findsOneWidget);
      expect(find.byKey(AppKeys.syncAssign(amp.id)), findsOneWidget);
      expect(find.byKey(AppKeys.syncChoice(amp.id)), findsNothing);
      await h.tap(find.byKey(AppKeys.syncAssign(amp.id)));
      expect(find.byKey(AppKeys.syncAssignDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.syncAssignTo(a1)));
      await h.settle();
      // Assigned: compared, a choice per value, still nothing sent.
      expect(amp.mac, '02:00:00:00:00:99');
      expect(find.byKey(AppKeys.syncChoice(amp.id)), findsOneWidget);
      expect(deviceVolume(net), before);
    },
    mode: AppMode.live,
    liveNetwork: discoveryNetwork,
  );

  testApp(
    'prepared states survive closing: the show opens offline again, pending amps stay',
    (h) async {
      await openLiveAmp(h);
      await prepareOffline(h, -9);
      await h.tap(find.byKey(AppKeys.syncLater));
      final id = h.controller.show!.id;
      expect(h.controller.show!.pendingSend, hasLength(1));
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
      expect(h.controller.recentShows.single.pendingSend, hasLength(1));
      await h.openRecent(id);
      await h.settle(const Duration(seconds: 2));
      // Still compared, never overwritten by the device.
      expect(h.controller.show!.pendingSend, hasLength(1));
      expect(vol0.decode(h.controller.show!.ampOf(a1)!.stateView), -9.0);
      // Asked again for the reopened show; "Later" leaves the bar.
      await h.tap(find.byKey(AppKeys.syncLater));
      expect(find.byKey(AppKeys.syncBanner), findsOneWidget);

      // Work offline and close: opens offline.
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuWorkOffline);
      await h.settle(const Duration(seconds: 1));
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
      await h.openRecent(id);
      await h.settle(const Duration(seconds: 1));
      expect(h.controller.mode, AppMode.offline);
    },
    mode: AppMode.live,
    library: MemoryShowLibrary.new,
    liveNetwork: discoveryNetwork,
  );

  testApp('start screen: open show file', (h) async {
    final show = ShowFile(name: 'Halle B');
    files(h).next = PickedFile('Halle B.dspshow', Uint8List.fromList(utf8.encode(show.encode())));
    await h.tap(find.byKey(AppKeys.startOpenShowFile));
    await h.settle();
    expect(h.controller.show!.name, 'Halle B');
    expect(h.controller.mode, AppMode.offline);
  }, mode: null);

  testApp('offline scenes live in the show only; recall changes the show', (h) async {
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuSaveShowFile);
    files(h).next = PickedFile('d.dspshow', files(h).saved.values.first);
    await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuOpenShowFile);
    await h.settle(const Duration(seconds: 2));
    expect(h.controller.mode, AppMode.offline);
    final scenes = h.controller.scenes;
    final stored = scenes.store('Probe');
    await h.settle(const Duration(seconds: 2));
    final s = (await stored)!.sceneId;
    final scene = scenes.scene(s)!;
    expect(scene.slot, isNull);
    expect(scene.storedIn, isEmpty);
    final amp = h.controller.show!.show.amps.first;
    final host = amp.host!;
    final before = vol0.decode(amp.stateView) as double;
    unawaited(h.controller.fleet!.setOutputVolume(host, 0, before - 10));
    await h.settle(const Duration(seconds: 1));
    final recalled = scenes.recall(s);
    await h.settle(const Duration(seconds: 6));
    final o = (await recalled)!;
    expect(o.ok, isTrue);
    expect(scene.storedIn, isEmpty, reason: 'stand-ins are no device slots');
    await h.controller.saveShow();
    expect(vol0.decode(h.controller.show!.show.amps.first.stateView), before);
  });
}
