// U3a part 2: every session is a show (addendum decision 3), start screen
// (4.1), inline renaming (4.2) and the next-step hint (section 3).
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FilledButton;
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/widgets/app_dialog.dart';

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

/// Two shows an hour apart (A older, B newer).
MemoryShowLibrary seeded(MemoryShowLibrary library) {
  for (final (id, name, hour) in [('show-a', 'A', 10), ('show-b', 'B', 11)]) {
    library.save(
      ShowEntry(id: id, name: name, modified: DateTime(2026, 12, 9, hour)),
      ShowFile(name: name),
    );
  }
  return library;
}

void main() {
  group('start screen (design v4 section 1)', () {
    late MemoryShowLibrary library;
    setUp(() => library = MemoryShowLibrary());

    testApp(
      'first start: no shows; "New show…" asks for name and groups, saves at once',
      (h) async {
        expect(find.byKey(AppKeys.screenStart), findsOneWidget);
        expect(find.byKey(AppKeys.startNoShows), findsOneWidget);
        // Finding amps and templates are no longer on the start screen.
        expect(find.text('Find amps'), findsNothing);
        await h.tap(find.byKey(AppKeys.startNewShow));
        expect(find.text('New show 12/10/2026'), findsOneWidget, reason: 'today in the name');
        expect(
          find.text(
            'The show starts without groups. You can create groups at any time. '
            'Nothing changes on the amps.',
          ),
          findsOneWidget,
        );
        await h.tap(find.byKey(AppKeys.newShowGroupsMonitor));
        expect(find.textContaining('Creates the empty groups'), findsOneWidget);
        await h.tester.enterText(find.byKey(AppKeys.newShowName), '');
        await h.settle(const Duration(milliseconds: 100));
        final create = h.tester.widget<FilledButton>(find.byKey(AppKeys.newShowCreate));
        expect(create.onPressed, isNull, reason: 'a show needs a name');
        await h.tester.enterText(find.byKey(AppKeys.newShowName), 'Club Monitor');
        await h.tap(find.byKey(AppKeys.newShowCreate));

        final show = h.controller.show!;
        expect(show.name, 'Club Monitor');
        expect(h.controller.mode, AppMode.live);
        expect(show.demo, isFalse);
        expect([for (final g in h.controller.groups.groups) g.name], ['Wedges', 'Sidefills']);
        expect(library.saves, 1, reason: 'saved when created');
        // An empty show says what to do next; nothing searches yet.
        expect(find.byKey(AppKeys.emptyLive), findsOneWidget);
        expect(find.byKey(AppKeys.discoveryPanel), findsNothing);

        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        expect(find.byKey(AppKeys.screenStart), findsOneWidget);
        expect(find.byKey(AppKeys.recentShow(show.id)), findsOneWidget);
        await h.openRecent(show.id);
        expect(h.controller.show!.name, 'Club Monitor');
      },
      mode: null,
      library: () => library,
    );

    testApp(
      'cancelling "New show" creates nothing; a taken name is numbered',
      (h) async {
        await h.tap(find.byKey(AppKeys.startNewShow));
        await h.tap(find.text('Cancel'));
        expect(h.controller.show, isNull);
        await h.newShowFromStart(name: 'Gig');
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        await h.newShowFromStart(name: 'Gig');
        expect(h.controller.show!.name, 'Gig 2');
      },
      mode: null,
      library: () => library,
    );

    testApp(
      'empty overview: "Search network" opens the discovery list, "Add by IP" a dialog',
      (h) async {
        await h.newShowFromStart();
        await h.tap(find.byKey(AppKeys.emptyAddIp));
        await h.tester.enterText(find.byKey(AppKeys.addIpField), '10.0.0');
        await h.tap(find.byKey(AppKeys.addIpCheck));
        expect(find.text('Not a valid IPv4 address'), findsOneWidget);
        await h.tester.enterText(find.byKey(AppKeys.addIpField), '10.0.0.21');
        await h.tap(find.byKey(AppKeys.addIpCheck));
        await h.settle(const Duration(seconds: 2));
        final answered = find.byKey(AppKeys.addIpConfirm).evaluate().isNotEmpty;
        await h.tap(find.byKey(answered ? AppKeys.addIpConfirm : AppKeys.addIpAnyway));
        expect(h.controller.show!.hosts, ['10.0.0.21']);
        expect(find.byKey(AppKeys.emptyLive), findsNothing);
      },
      mode: null,
      library: () => library,
    );

    testApp(
      'desktop: a click selects, Return or a double click opens',
      (h) async {
        expect(h.controller.recentShows.map((e) => e.name), ['B', 'A'], reason: 'newest first');
        expect(find.byKey(AppKeys.startHint), findsOneWidget);
        await h.tap(find.byKey(AppKeys.recentShow('show-a')));
        expect(h.controller.show, isNull, reason: 'a single click only selects');
        await h.tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await h.tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await h.tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await h.settle();
        expect(h.controller.show!.name, 'A');
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        await h.openRecent('show-b');
        expect(h.controller.show!.name, 'B');
      },
      mode: null,
      library: () => seeded(library),
    );

    testApp(
      'iPad: a tap opens',
      (h) async {
        await h.newShowFromStart(name: 'A');
        final id = h.controller.show!.id;
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        expect(find.byKey(AppKeys.startHint), findsNothing, reason: 'no keyboard/drag hint');
        await h.tap(find.byKey(AppKeys.recentShow(id)));
        expect(h.controller.show!.name, 'A');
      },
      mode: null,
      library: () => library,
      size: TestSizes.ipad,
    );

    testApp(
      'row menu: rename, duplicate, show in Finder',
      (h) async {
        await h.newShowFromStart(name: 'Stadtfest');
        final id = h.controller.show!.id;
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        expect(find.byKey(AppKeys.startHint), findsOneWidget);

        await h.choose(find.byKey(AppKeys.recentShowMenu(id)), AppKeys.recentShowRename(id));
        await h.tester.enterText(find.byKey(AppKeys.renameShowField), 'Stadtfest 2027');
        await h.tap(find.byKey(AppKeys.renameShowConfirm));
        expect(h.controller.recentShows.single.name, 'Stadtfest 2027');
        expect((await library.load(id))!.name, 'Stadtfest 2027', reason: 'the file follows');

        await h.choose(find.byKey(AppKeys.recentShowMenu(id)), AppKeys.recentShowDuplicate(id));
        expect(h.controller.recentShows.map((e) => e.name), contains('Stadtfest 2027 copy'));
        final copy = h.controller.recentShows.firstWhere((e) => e.id != id);
        expect((await library.load(copy.id))!.name, 'Stadtfest 2027 copy');

        await h.choose(find.byKey(AppKeys.recentShowMenu(id)), AppKeys.recentShowReveal(id));
        final files = h.controller.showFiles as MemoryShowFileSource;
        expect(files.revealed, ['/memory/shows/Stadtfest 2027.dspshow']);
      },
      mode: null,
      library: () => library,
    );

    testApp(
      'a show whose file is gone says so; "Find…" takes the picked file',
      (h) async {
        await h.newShowFromStart(name: 'Hochzeit');
        final id = h.controller.show!.id;
        final file = h.controller.show!.show.encode();
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        library.dropFile(id);
        // Leaving a show reads the list again.
        await h.tap(find.byKey(AppKeys.startDemo));
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.modeLive);
        expect(h.controller.recentShows.single.missing, isTrue);
        expect(find.text('File missing'), findsOneWidget);
        await h.openRecent(id);
        expect(h.controller.show, isNull, reason: 'nothing to open');

        final files = h.controller.showFiles as MemoryShowFileSource;
        files.next = PickedFile('Hochzeit.dspshow', Uint8List.fromList(utf8.encode(file)));
        await h.tap(find.byKey(AppKeys.recentShowFind(id)));
        expect(h.controller.recentShows.single.missing, isFalse);
        expect(find.text('File missing'), findsNothing);
        await h.openRecent(id);
        expect(h.controller.show!.name, 'Hochzeit');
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
      'deleting a show asks first (red button, no hold)',
      (h) async {
        await h.newShowFromStart();
        final id = h.controller.show!.id;
        await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuCloseShow);
        await h.choose(find.byKey(AppKeys.recentShowMenu(id)), AppKeys.recentShowDelete(id));
        expect(find.byType(DangerButton), findsOneWidget);
        await h.tap(find.byKey(AppKeys.recentShowDeleteConfirm));
        expect(find.byKey(AppKeys.recentShow(id)), findsNothing);
        expect(await library.entries(), isEmpty);
      },
      mode: null,
      library: () => library,
    );

    testApp(
      'a show file dropped into the window opens offline like "Open show file…"',
      (h) async {
        final file = ShowFile(name: 'Dropped');
        await h.dropFiles([
          {'name': 'notes.txt', 'bytes': Uint8List.fromList(utf8.encode('hello'))},
        ]);
        expect(h.controller.show, isNull);
        expect(find.byKey(AppKeys.showFileMessage), findsOneWidget);
        await h.dropFiles([
          {'name': 'Dropped.dspshow', 'bytes': Uint8List.fromList(utf8.encode(file.encode()))},
        ]);
        expect(h.controller.show!.name, 'Dropped');
        expect(h.controller.recentShows.single.name, 'Dropped');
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
        await h.openRecent(entry.id);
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
        await h.ampMenu('10.0.0.21', AppKeys.removeHost('10.0.0.21'));
        await h.tap(find.byKey(AppKeys.removeHostConfirm));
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

      // The location goes through the amp menu (mockup mac_01g) and shows
      // only when set.
      expect(find.byKey(AppKeys.ampLocation(host)), findsNothing);
      await h.ampMenu(host, AppKeys.ampMenuLocation(host));
      await h.tester.enterText(find.byKey(AppKeys.locationField), 'Stage left');
      await h.tap(find.byKey(AppKeys.locationConfirm));
      expect(h.controller.locationOf(host), 'Stage left');
      expect(find.text('Stage left'), findsOneWidget);
      // An empty name is not taken; an empty location is.
      await _rename(h, find.byKey(AppKeys.ampName(host)), AppKeys.ampNameField(host), '  ');
      expect(h.device(host).displayName, 'FOH left');
      await h.ampMenu(host, AppKeys.ampMenuRename(host));
      await h.tester.enterText(find.byKey(AppKeys.renameAmpField), '   ');
      await h.tester.pump();
      expect(h.tester.widget<FilledButton>(find.byKey(AppKeys.renameAmpConfirm)).onPressed, isNull);
      await h.tester.enterText(find.byKey(AppKeys.renameAmpField), 'FOH right');
      await h.tap(find.byKey(AppKeys.renameAmpConfirm));
      expect(h.device(host).displayName, 'FOH right');
      await h.ampMenu(host, AppKeys.ampMenuLocation(host));
      await h.tester.enterText(find.byKey(AppKeys.locationField), '');
      await h.tap(find.byKey(AppKeys.locationConfirm));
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
      expect(
        find.bySemanticsLabel(RegExp(r'^Next step: Enter where each amp stands')),
        findsOneWidget,
      );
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
