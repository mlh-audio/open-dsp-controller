// Design v4 R4b: operating levels (DECISIONS 10) and "mute all" with its
// memory in the show (DECISIONS 17), against the simulated amps.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

const host = '192.0.2.11';
const _muteHold = Duration(milliseconds: 1300);
const _restoreHold = Duration(milliseconds: 2300);

Future<void> _keys(AppHarness h, List<LogicalKeyboardKey> keys) async {
  for (final k in keys) {
    await h.tester.sendKeyDownEvent(k);
  }
  for (final k in keys.reversed) {
    await h.tester.sendKeyUpEvent(k);
  }
  await h.settle(const Duration(milliseconds: 300));
}

void main() {
  group('operating levels (DECISIONS 10)', () {
    testApp('Betrieb: level and mute work, other controls are view only', (h) async {
      await h.choose(find.byKey(AppKeys.uiLock), AppKeys.lockLevel('operate'));
      expect(h.controller.level, OperatingLevel.operate);
      expect(find.byKey(AppKeys.uiLockedBanner), findsOneWidget);

      // Mute and level stay usable.
      await h.tap(find.byKey(AppKeys.mute(host, 0)));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputMuted(0), isTrue);
      await h.tap(find.byKey(AppKeys.volume(host, 1)));
      await h.tester.enterText(
        find.descendant(
          of: find.byKey(AppKeys.volume(host, 1)),
          matching: find.byType(EditableText),
        ),
        '-6',
      );
      await h.tester.testTextInput.receiveAction(TextInputAction.done);
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputVolume(1), -6);

      // Anything else does nothing, and says why.
      await h.centre(find.byKey(AppKeys.ampMenu(host)));
      await h.tester.tap(find.byKey(AppKeys.ampMenu(host)), warnIfMissed: false);
      await h.settle();
      expect(find.byKey(AppKeys.scenario(host)), findsNothing);
      expect(find.byKey(AppKeys.lockedHint), findsOneWidget);

      // Only stricter levels are offered in the menu.
      await h.tap(find.byKey(AppKeys.uiLock));
      await h.settle(const Duration(milliseconds: 400));
      bool enabled(String level) => h.tester
          .widget<PopupMenuItem<OperatingLevel>>(find.byKey(AppKeys.lockLevel(level)))
          .enabled;
      expect(enabled('edit'), isFalse);
      expect(enabled('locked'), isTrue);
    });

    testApp('Gesperrt: mute is view only too', (h) async {
      await h.choose(find.byKey(AppKeys.uiLock), AppKeys.lockLevel('locked'));
      await h.tester.tap(find.byKey(AppKeys.mute(host, 0)), warnIfMissed: false);
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputMuted(0), isFalse);
      expect(find.byKey(AppKeys.lockedHint), findsOneWidget);
    });

    testApp('shortcuts: Ctrl+L Betrieb, Ctrl+Alt+L Gesperrt, never back by key', (h) async {
      await _keys(h, [LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyL]);
      expect(h.controller.level, OperatingLevel.operate);
      await _keys(h, [
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.altLeft,
        LogicalKeyboardKey.keyL,
      ]);
      expect(h.controller.level, OperatingLevel.locked);
      await _keys(h, [LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyL]);
      expect(h.controller.level, OperatingLevel.locked, reason: 'only stricter by key');
      expect(
        h.controller.eventLog.events.map((e) => e.kind),
        containsAllInOrder([EventKind.uiOperate, EventKind.uiLocked]),
      );
    });
  });

  group('mute all (DECISIONS 17)', () {
    testApp('Ctrl+Shift+M opens the hold dialog; holding 1 s mutes all', (h) async {
      await _keys(h, [
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.shiftLeft,
        LogicalKeyboardKey.keyM,
      ]);
      expect(find.byKey(AppKeys.muteAllDialog), findsOneWidget);
      await h.hold(find.byKey(AppKeys.muteAllDialogHold), _muteHold);
      await h.settle(const Duration(seconds: 2));
      expect(find.byKey(AppKeys.muteAllDialog), findsNothing);
      for (final x in DemoFleet.hosts) {
        expect(h.device(x).outputMuted(0), isTrue, reason: x);
      }
      expect(find.byKey(AppKeys.muteAllBar), findsOneWidget);
    });

    testApp('an amp that comes back while all are muted is muted at once', (h) async {
      final away = DemoFleet.hosts[2];
      h.demo.setScenario(away, const DemoScenario(DemoScenarioKind.offline));
      await h.settle(const Duration(seconds: 6));
      expect(h.controller.fleet!.device(away)!.controllable, isFalse);

      await h.hold(find.byKey(AppKeys.muteAll), _muteHold);
      await h.settle(const Duration(seconds: 2));
      expect(h.device(away).outputMuted(0), isFalse);

      h.demo.setScenario(away, DemoScenario.normal);
      await h.settle(const Duration(seconds: 6));
      for (var c = 0; c < 4; c++) {
        expect(h.device(away).outputMuted(c), isTrue, reason: 'out $c');
      }
      expect(h.controller.eventLog.events.any((e) => e.kind == EventKind.muteAllJoined), isTrue);

      // Restoring brings it back to its own state from before.
      await h.hold(find.byKey(AppKeys.unmuteAll), _restoreHold);
      await h.settle(const Duration(seconds: 2));
      expect(h.device(away).outputMuted(0), isFalse);
      expect(find.byKey(AppKeys.muteAllBar), findsNothing);
    });

    late MemoryShowLibrary library;
    setUp(() => library = MemoryShowLibrary());

    testApp(
      'the state from before is saved with the show and carries on after reopening',
      (h) async {
        const amp = '10.0.0.21';
        await h.tap(find.byKey(AppKeys.discoveryOpen(amp)));
        await h.settle(const Duration(seconds: 3));
        await h.tap(find.byKey(AppKeys.discoveryClose));
        // This simulated amp starts with every output muted; open three.
        for (final c in [0, 1, 3]) {
          await h.tap(find.byKey(AppKeys.mute(amp, c)));
          await h.settle(const Duration(seconds: 1));
        }
        List<bool?> mutes() => [for (var c = 0; c < 4; c++) h.device(amp).outputMuted(c)];
        final before = mutes();
        expect(before[2], isTrue);
        expect(before.every((m) => m == true), isFalse);

        await h.hold(find.byKey(AppKeys.muteAll), _muteHold);
        await h.settle(const Duration(seconds: 2));
        final entry = (await library.entries()).single;
        final saved = (await library.load(entry.id))!;
        expect(saved.muteAll, isNotNull, reason: 'saved at once, no autosave wait');
        expect(saved.muteAll!.before[saved.amps.single.id], before);

        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        await h.openRecent(entry.id);
        await h.settle(const Duration(seconds: 3));
        expect(h.controller.fleet!.muteAllActive, isTrue);
        expect(find.byKey(AppKeys.muteAllBar), findsOneWidget);

        await h.hold(find.byKey(AppKeys.unmuteAll), _restoreHold);
        await h.settle(const Duration(seconds: 2));
        expect(mutes(), before);
        expect((await library.load(entry.id))!.muteAll, isNull);
      },
      mode: AppMode.live,
      library: () => library,
      liveNetwork: discoveryNetwork,
    );
  });
}
