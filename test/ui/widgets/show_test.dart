// U3a part 2: every session is a show (addendum decision 3), start screen
// (4.1), inline renaming (4.2) and the next-step hint (section 3).
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

const host = '192.0.2.11';

Future<void> _rename(AppHarness h, Finder name, Key field, String text) async {
  await h.tester.longPress(name);
  await h.settle(const Duration(milliseconds: 200));
  expect(find.byKey(field), findsOneWidget);
  await h.tester.enterText(find.byKey(field), text);
  await h.tester.testTextInput.receiveAction(TextInputAction.done);
  await h.settle(const Duration(milliseconds: 300));
}

void main() {
  group('start screen (addendum 4.1)', () {
    late MemoryShowLibrary library;
    setUp(() => library = MemoryShowLibrary());

    testApp(
      'first start: no shows; a new show is saved right away and listed after closing',
      (h) async {
        expect(find.byKey(AppKeys.screenStart), findsOneWidget);
        expect(find.byKey(AppKeys.startNoShows), findsOneWidget);
        await h.tap(find.byKey(AppKeys.startNewShow));
        final show = h.controller.show!;
        expect(show.name, 'Untitled show');
        expect(h.controller.mode, AppMode.live);
        expect(show.demo, isFalse);
        expect(library.saves, 1, reason: 'saved when created');
        expect(find.byKey(AppKeys.discoveryPanel), findsNothing, reason: 'new show: no search');

        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        expect(find.byKey(AppKeys.screenStart), findsOneWidget);
        expect(find.byKey(AppKeys.recentShow(show.id)), findsOneWidget);
        await h.tap(find.byKey(AppKeys.recentShow(show.id)));
        expect(h.controller.show!.name, 'Untitled show');
      },
      mode: null,
      library: () => library,
    );

    testApp(
      'find amps opens a new show with the discovery list; names are numbered',
      (h) async {
        await h.tap(find.byKey(AppKeys.startNewShow));
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        await h.tap(find.byKey(AppKeys.startFindAmps));
        expect(h.controller.show!.name, 'Untitled show 2');
        expect(find.byKey(AppKeys.discoveryPanel), findsOneWidget);
      },
      mode: null,
      library: () => library,
    );

    testApp(
      'demo show from the start screen; it is never saved',
      (h) async {
        await h.tap(find.byKey(AppKeys.startDemo));
        expect(h.controller.mode, AppMode.demo);
        await h.settle(const Duration(seconds: 31));
        expect(library.saves, 0);
        expect(find.text('Not saved'), findsOneWidget);
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.modeLive);
        expect(find.byKey(AppKeys.startNoShows), findsOneWidget);
      },
      mode: null,
      library: () => library,
    );

    testApp(
      'deleting a show asks first',
      (h) async {
        await h.tap(find.byKey(AppKeys.startNewShow));
        final id = h.controller.show!.id;
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        await h.tap(find.byKey(AppKeys.recentShowDelete(id)));
        await h.tap(find.byKey(AppKeys.recentShowDeleteConfirm));
        expect(find.byKey(AppKeys.recentShow(id)), findsNothing);
        expect(await library.entries(), isEmpty);
      },
      mode: null,
      library: () => library,
    );
  });

  group('show with autosave (addendum decision 3)', () {
    late MemoryShowLibrary library;
    setUp(() => library = MemoryShowLibrary());

    testApp(
      'an opened amp joins the show; autosave keeps it; reopening opens it read only',
      (h) async {
        await h.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.21')));
        await h.settle(const Duration(seconds: 3));
        expect(h.controller.show!.hosts, ['10.0.0.21']);
        final saves = library.saves;
        await h.settle(const Duration(seconds: 31));
        expect(library.saves, greaterThan(saves), reason: 'autosave after 30 s');
        final entry = (await library.entries()).single;
        expect(entry.ampCount, 1);
        expect(entry.hosts, ['10.0.0.21']);
        final file = (await library.load(entry.id))!;
        expect(file.amps.single.host, '10.0.0.21');
        expect(file.amps.single.mac, '02:00:00:00:00:21');
        expect(file.amps.single.state, h.device('10.0.0.21').parameters!.store.image);

        expect(h.controller.renameAmp('10.0.0.21', 'Stage left'), isTrue);
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        await h.tap(find.byKey(AppKeys.recentShow(entry.id)));
        await h.settle(const Duration(seconds: 3));
        expect(h.device('10.0.0.21').displayName, 'Stage left');
        expect(h.health('10.0.0.21'), FleetHealth.inSync);
      },
      mode: AppMode.live,
      library: () => library,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'removing an amp removes it from the show',
      (h) async {
        await h.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.21')));
        await h.settle(const Duration(seconds: 3));
        await h.tap(find.byKey(AppKeys.discoveryClose));
        await h.tap(find.byKey(AppKeys.removeHost('10.0.0.21')));
        expect(h.controller.show!.hosts, isEmpty);
        expect(h.controller.show!.show.amps, isEmpty);
      },
      mode: AppMode.live,
      library: () => library,
      liveNetwork: discoveryNetwork,
    );
  });

  group('inline renaming (addendum 4.2)', () {
    testApp('show name: long press, type, enter; escape keeps the old name', (h) async {
      await _rename(h, find.byKey(AppKeys.showName), AppKeys.showNameField, 'Stadtfest 2027');
      expect(h.controller.show!.name, 'Stadtfest 2027');
      expect(h.controller.show!.dirty, isTrue);

      await h.tester.longPress(find.byKey(AppKeys.showName));
      await h.settle(const Duration(milliseconds: 200));
      await h.tester.enterText(find.byKey(AppKeys.showNameField), 'Wrong');
      await h.tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await h.settle(const Duration(milliseconds: 300));
      expect(h.controller.show!.name, 'Stadtfest 2027');
      expect(find.byKey(AppKeys.showNameField), findsNothing);
    }, mode: AppMode.live);

    testApp('amp name and location in the overview', (h) async {
      await _rename(h, find.byKey(AppKeys.ampName(host)), AppKeys.ampNameField(host), 'FOH left');
      expect(h.device(host).displayName, 'FOH left');
      expect(h.controller.show!.ampOf(host)!.label, 'FOH left');
      expect(find.byKey(AppKeys.sidebarAmp(host)), findsOneWidget);
      expect(find.text('FOH left'), findsWidgets);

      await _rename(
        h,
        find.byKey(AppKeys.ampLocation(host)),
        AppKeys.ampLocationField(host),
        'Stage left',
      );
      expect(h.controller.locationOf(host), 'Stage left');
      // An empty name is not taken; an empty location is.
      await _rename(h, find.byKey(AppKeys.ampName(host)), AppKeys.ampNameField(host), '  ');
      expect(h.device(host).displayName, 'FOH left');
      await _rename(h, find.byKey(AppKeys.ampLocation(host)), AppKeys.ampLocationField(host), '');
      expect(h.controller.locationOf(host), '');
    });

    testApp('a channel name is written to the amp and confirmed', (h) async {
      final p = DeviceParameter.speakerName(0);
      await _rename(
        h,
        find.byKey(AppKeys.openChannel(host, 0)),
        AppKeys.channelNameField(host, 0),
        'Sub West',
      );
      await h.settle(const Duration(seconds: 3));
      expect(h.device(host).speakerName(0), 'Sub West');
      expect(h.device(host).stateOf(p), ParameterSyncState.confirmed);
      // A single tap still opens the channel.
      await h.tap(find.byKey(AppKeys.openChannel(host, 1)));
      await h.settle(const Duration(milliseconds: 400));
      expect(find.byKey(AppKeys.screenWorkspace), findsOneWidget);
    });

    testApp('UI lock: nothing can be renamed', (h) async {
      await h.choose(find.byKey(AppKeys.uiLock), AppKeys.lockLevel('operate'));
      expect(h.controller.renameAmp(host, 'X'), isFalse);
      h.controller.renameShow('X');
      expect(h.controller.show!.name, isNot('X'));
    });
  });

  group('next-step hint (addendum 3)', () {
    testApp(
      'a new show asks for amps and offers the search',
      (h) async {
        expect(find.byKey(AppKeys.nextStepHint), findsOneWidget);
        expect(h.controller.nextStep, NextStep.findAmps);
        await h.tap(find.byKey(AppKeys.nextStepAction));
        expect(find.byKey(AppKeys.discoveryPanel), findsOneWidget);
      },
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'an amp still named after the device asks for a name',
      (h) async {
        await h.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.21')));
        await h.settle(const Duration(seconds: 3));
        expect(h.controller.nextStep, NextStep.nameAmps);
        h.controller.renameAmp('10.0.0.21', 'Stage left');
        expect(h.controller.nextStep, NextStep.addLocations);
      },
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp('demo: locations first; hide moves on; done means no line', (h) async {
      expect(h.controller.nextStep, NextStep.addLocations);
      expect(find.bySemanticsLabel(RegExp(r'^Next step: note where each amp is')), findsOneWidget);
      await h.tap(find.byKey(AppKeys.nextStepDismiss));
      // Demo outputs all have names: groups are next (U6).
      expect(h.controller.nextStep, NextStep.buildGroups);
      await h.tap(find.byKey(AppKeys.nextStepDismiss));
      expect(h.controller.nextStep, isNull);
      expect(find.byKey(AppKeys.nextStepHint), findsNothing);
    });

    testApp('setting off: no hint', (h) async {
      expect(find.byKey(AppKeys.nextStepHint), findsNothing);
      expect(h.controller.nextStep, isNull);
    }, settings: const AppSettings(language: AppLanguage.english, showNextStepHints: false));
  });
}
