// Show scenes (U7): store in device slots, recall sheet with hold, slot
// fallback by import, live page scene buttons. Against the demo show's
// SIMULATED amps (a model written from the protocol documentation), so
// this proves the app's logic, not the real firmware.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/demo/simulated_amp.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/widgets/hold_button.dart';

import '../support/app_harness.dart';

final hosts = DemoFleet.hosts;

SimulatedAmp sim(AppHarness h, String host) => h.controller.demoFleet!.amp(host);

Future<void> openScenes(AppHarness h) async {
  await h.tap(find.byKey(AppKeys.navScenes));
  await h.settle(const Duration(seconds: 1));
  expect(find.byKey(AppKeys.screenScenes), findsOneWidget);
}

/// Stores the current state as a scene through the dialog.
Future<ShowScene> storeScene(AppHarness h, [String? name]) async {
  await h.tap(find.byKey(AppKeys.scenesStore));
  await h.settle();
  expect(find.byKey(AppKeys.sceneStoreDialog), findsOneWidget);
  if (name != null) await h.tester.enterText(find.byKey(AppKeys.sceneNameField), name);
  await h.tap(find.byKey(AppKeys.sceneStoreConfirm));
  await h.settle(const Duration(seconds: 3));
  return h.controller.scenes.scenes.last;
}

Future<void> recallWithHold(AppHarness h, String sceneId) async {
  await h.tap(find.byKey(AppKeys.sceneRecall(sceneId)));
  await h.settle();
  expect(find.byKey(AppKeys.sceneRecallSheet), findsOneWidget);
  await h.hold(find.byKey(AppKeys.sceneRecallHold), const Duration(milliseconds: 2200));
  await h.settle(const Duration(seconds: 6));
}

void main() {
  testApp('empty state; storing saves the scene in its slot on every amp', (h) async {
    await openScenes(h);
    expect(find.byKey(AppKeys.scenesEmpty), findsOneWidget);
    await h.tap(find.byKey(AppKeys.scenesStore));
    await h.settle();
    // Name suggested, slot and power warning named before anything is sent.
    expect(find.text('Saved in the show and in slot 1 of 4 amps.'), findsOneWidget);
    expect(find.text('Do not switch the amps off while saving.'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.sceneStoreCancel));
    expect(h.controller.scenes.scenes, isEmpty);

    final s = await storeScene(h, 'Konzert');
    expect(s.name, 'Konzert');
    expect(s.slot, 0);
    expect(s.storedIn, hasLength(4));
    for (final host in hosts) {
      expect(sim(h, host).presetNames[0], 'Konzert', reason: host);
      expect(sim(h, host).presetSlots[0], isNotNull);
    }
    expect(find.byKey(AppKeys.sceneOutcome), findsOneWidget);
    expect(find.text('“Konzert” saved in slot 1 of 4 amps'), findsOneWidget);
    expect(find.text('4 of 4'), findsOneWidget);
    // Stored last: the active scene, nothing changed since.
    expect(find.text('active'), findsOneWidget);
    expect(h.controller.scenes.active?.id, s.id);
    expect(h.tester.widget<Text>(find.byKey(AppKeys.sceneDiff(s.id))).data, 'none');
    expect(find.byKey(AppKeys.sceneUpdate(s.id)), findsOneWidget);
    expect(find.byKey(AppKeys.scenesFreeSlots), findsOneWidget);
    expect(h.controller.show!.dirty, isTrue);
  });

  testApp('recall: values from → to, slot recall, then the way back', (h) async {
    await openScenes(h);
    final s = await storeScene(h, 'Konzert');
    final f = h.controller.fleet!;
    final before = h.device(hosts[0]).outputVolume(0)!;
    final recallsBefore = sim(h, hosts[0]).recalls;
    unawaited(f.setOutputVolume(hosts[0], 0, before - 6));
    await h.settle(const Duration(seconds: 1));
    expect(
      h.tester.widget<Text>(find.byKey(AppKeys.sceneDiff(s.id))).data,
      '1 change since recall',
    );
    final pause = await storeScene(h, 'Pause');
    expect(h.controller.scenes.active?.id, pause.id);
    expect(h.tester.widget<Text>(find.byKey(AppKeys.sceneDiff(s.id))).data, '1 value in 1 amp');

    await h.tap(find.byKey(AppKeys.sceneRecall(s.id)));
    await h.settle();
    expect(find.text('Changes 1 value in 1 amp. Everything else stays as it is.'), findsOneWidget);
    expect(find.text('Sub L · Level'), findsOneWidget);
    expect(find.byKey(AppKeys.sceneRecallDanger), findsNothing);
    // A short press does nothing.
    await h.hold(find.byKey(AppKeys.sceneRecallHold), const Duration(milliseconds: 600));
    expect(find.byKey(AppKeys.sceneRecallSheet), findsOneWidget);
    expect(sim(h, hosts[0]).recalls, recallsBefore);
    await h.hold(find.byKey(AppKeys.sceneRecallHold), const Duration(milliseconds: 2200));
    await h.settle(const Duration(seconds: 6));

    expect(sim(h, hosts[0]).recalls, recallsBefore + 1);
    expect(h.device(hosts[0]).outputVolume(0), before);
    final o = h.controller.scenes.lastOutcome!;
    expect(o.operation, SceneOperation.recall);
    expect(
      o.ok,
      isTrue,
      reason: '${[for (final a in o.amps) '${a.label} ${a.remaining} ${a.problem}']}',
    );
    expect(o.amps.every((a) => a.method == SceneRecallMethod.slot && !a.corrected), isTrue);
    expect(find.text('“Konzert” recalled and checked in 4 amps'), findsOneWidget);
    expect(h.controller.scenes.active?.id, s.id);

    // Back to the state before the recall (same verified import); the
    // scene active before is active again.
    await h.tap(find.byKey(AppKeys.sceneRestorePrevious));
    await h.settle(const Duration(seconds: 6));
    expect(h.device(hosts[0]).outputVolume(0), before - 6);
    expect(h.controller.scenes.lastOutcome!.operation, SceneOperation.restore);
    expect(h.controller.scenes.active?.id, pause.id);
  });

  testApp('a scene that raises a limiter asks with the red hold and says why', (h) async {
    final f = h.controller.fleet!;
    final rms = DeviceParameter.limiter(ParameterKind.rmsThreshold, 0);
    final t0 = h.device(hosts[0]).value(rms)! as double;
    await openScenes(h);
    final laut = await storeScene(h, 'Laut');
    unawaited(f.setLimiter(hosts[0], 0, LimiterTarget(rmsThresholdVrms: t0 / 2)));
    await h.settle(const Duration(seconds: 2));
    expect(h.device(hosts[0]).value(rms), closeTo(t0 / 2, 0.2), reason: 't0 $t0');
    await storeScene(h, 'Leise');
    await h.tap(find.byKey(AppKeys.sceneRecall(laut.id)));
    await h.settle();
    expect(find.byKey(AppKeys.sceneRecallDanger), findsOneWidget);
    expect(find.textContaining('Demo Amp 1 · Out 1: the RMS limiter rises from'), findsOneWidget);
    final hold = h.tester.widget<HoldButton>(find.byKey(AppKeys.sceneRecallHold));
    expect(hold.level, HoldLevel.danger);
    await h.tap(find.byKey(AppKeys.sceneRecallCancel));
    expect(find.byKey(AppKeys.sceneRecallSheet), findsNothing);
  });

  testApp('an amp whose slot was cleared gets the scene by import, then its slot', (h) async {
    await openScenes(h);
    final s = await storeScene(h, 'Rede');
    // Someone cleared the scene names on amp 2 (the device's only delete).
    sim(h, hosts[1]).presetNames.clear();
    unawaited(h.controller.scenes.readDirectories());
    await h.settle(const Duration(seconds: 1));
    expect(find.text('3 of 4'), findsOneWidget);
    expect(find.text('Demo Amp 2 missing'), findsOneWidget);

    final importsBefore = sim(h, hosts[1]).importsApplied;
    unawaited(h.controller.fleet!.setOutputMute(hosts[1], 0, true));
    await h.settle(const Duration(seconds: 1));
    await storeScene(h, 'Andere');
    await h.tap(find.byKey(AppKeys.sceneRecall(s.id)));
    await h.settle();
    expect(find.textContaining('Demo Amp 2: complete transfer'), findsOneWidget);
    await h.hold(find.byKey(AppKeys.sceneRecallHold), const Duration(milliseconds: 2200));
    await h.settle(const Duration(seconds: 8));

    final o = h.controller.scenes.lastOutcome!;
    final a2 = o.amps.firstWhere((a) => a.label == 'Demo Amp 2');
    expect(a2.method, SceneRecallMethod.import);
    expect(a2.slotStored, isTrue);
    expect(sim(h, hosts[1]).importsApplied, greaterThan(importsBefore));
    expect(sim(h, hosts[1]).presetNames[0], 'Rede');
    expect(h.device(hosts[1]).outputMuted(0), isFalse);
    expect(
      find.descendant(of: find.byKey(AppKeys.sceneStatus(s.id)), matching: find.text('4 of 4')),
      findsOneWidget,
    );
  });

  testApp('a slot used by other software is not overwritten when a free one exists', (h) async {
    // Amp 1 holds a scene stored with other software in slot 1.
    final a = sim(h, hosts[0]);
    a.presetNames[0] = 'Vendor';
    a.presetSlots[0] = a.image;
    await openScenes(h);
    final s = await storeScene(h, 'Pause');
    expect(s.slot, 1);
    expect(a.presetNames[0], 'Vendor');
    expect(a.presetNames[1], 'Pause');
  });

  testApp('update the active scene; rename and delete from the scene menu', (h) async {
    await openScenes(h);
    final s = await storeScene(h, 'Konzert');
    unawaited(h.controller.fleet!.setOutputVolume(hosts[2], 1, -12));
    await h.settle(const Duration(seconds: 1));
    expect(find.text('1 change since recall'), findsOneWidget);

    await h.tap(find.byKey(AppKeys.sceneUpdate(s.id)));
    expect(find.text('Overwrite “Konzert” with the current state?'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.sceneUpdateConfirm));
    await h.settle(const Duration(seconds: 3));
    expect(h.tester.widget<Text>(find.byKey(AppKeys.sceneDiff(s.id))).data, 'none');
    expect(s.storedIn, hasLength(4));

    await h.choose(find.byKey(AppKeys.sceneMenu(s.id)), AppKeys.sceneRename(s.id));
    await h.tester.enterText(find.byKey(AppKeys.sceneNameField), 'Hauptset');
    await h.tap(find.byKey(AppKeys.sceneStoreConfirm));
    expect(s.name, 'Hauptset');
    // The slots keep the old name until stored again: recall imports.
    unawaited(h.controller.scenes.readDirectories());
    await h.settle(const Duration(seconds: 1));
    expect(find.text('0 of 4'), findsOneWidget);

    await h.choose(find.byKey(AppKeys.sceneMenu(s.id)), AppKeys.sceneDelete(s.id));
    await h.tap(find.byKey(AppKeys.sceneDeleteConfirm));
    expect(h.controller.scenes.scenes, isEmpty);
    expect(h.controller.scenes.active, isNull);
    expect(find.byKey(AppKeys.scenesEmpty), findsOneWidget);
    // The device keeps its slot (no single-slot delete).
    expect(sim(h, hosts[0]).presetNames[0], 'Konzert');
  });

  testApp('live page: `Szene wechseln` needs a scene', (h) async {
    await h.tap(find.byKey(AppKeys.navLivePage));
    final button = find.byKey(AppKeys.liveSceneSwitch);
    expect(h.tester.widget<ButtonStyleButton>(button).onPressed, isNull);
    await openScenes(h);
    await storeScene(h, 'Konzert');
    await h.tap(find.byKey(AppKeys.navLivePage));
    expect(h.tester.widget<ButtonStyleButton>(button).onPressed, isNotNull);
    await h.tap(find.byKey(AppKeys.liveSceneSwitch));
    await h.settle();
    expect(find.byKey(AppKeys.liveSwitchDialog), findsOneWidget);
    await h.tap(find.byKey(AppKeys.liveSwitchCancel));
    expect(find.byKey(AppKeys.liveSwitchDialog), findsNothing);
  });

  testApp('UI lock: no store, no recall', (h) async {
    await openScenes(h);
    final s = await storeScene(h, 'Konzert');
    await storeScene(h, 'Pause');
    h.controller.lockUi();
    await h.settle();
    final store = h.tester.widget<ButtonStyleButton>(find.byKey(AppKeys.scenesStore));
    expect(store.onPressed, isNull);
    final recall = h.tester.widget<ButtonStyleButton>(find.byKey(AppKeys.sceneRecall(s.id)));
    expect(recall.onPressed, isNull);
    // Refused before anything is sent: returns at once.
    final r = h.controller.scenes.recall(s.id);
    await h.settle();
    expect(await r, isNull);
  });

  testApp('German texts', (h) async {
    await openScenes(h);
    expect(find.text('Aktuellen Stand als neue Szene speichern'), findsOneWidget);
    await storeScene(h, 'Übergang');
    expect(find.text('4 von 4'), findsOneWidget);
    expect(find.text('Gespeichert'), findsOneWidget);
    expect(sim(h, hosts[0]).presetNames[0], 'Uebergang');
  }, settings: const AppSettings(language: AppLanguage.german));
}
