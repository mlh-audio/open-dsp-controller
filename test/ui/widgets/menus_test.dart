// Menus and shortcuts (DECISIONS 13): the bar in the window (Windows), the
// menus handed to macOS, and the shortcuts on both.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/app_menus.dart';
import 'package:open_dsp_controller/ui/app_shell.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/screens/channel_workspace_screen.dart';

import '../support/app_harness.dart';

final host = DemoFleet.hosts[0];

const _ctrl = LogicalKeyboardKey.controlLeft;
const _alt = LogicalKeyboardKey.altLeft;
const _shift = LogicalKeyboardKey.shiftLeft;
const _meta = LogicalKeyboardKey.metaLeft;

Future<void> _keys(AppHarness h, List<LogicalKeyboardKey> keys) async {
  for (final k in keys) {
    await h.tester.sendKeyDownEvent(k);
  }
  for (final k in keys.reversed) {
    await h.tester.sendKeyUpEvent(k);
  }
  await h.settle(const Duration(milliseconds: 400));
}

AppShellState _shell() => OpenDspApp.shellKey.currentState!;

Finder _item(String id) => find.byKey(AppKeys.menuBarItem(id));

Future<void> _open(AppHarness h, List<String> ids) async {
  for (final id in ids) {
    await h.tester.tap(_item(id));
    await h.settle(const Duration(milliseconds: 300));
  }
}

bool _enabled(AppHarness h, String id) =>
    h.tester.widget<MenuItemButton>(_item(id)).onPressed != null;

/// Takes the menus instead of macOS.
class _FakeMenus extends PlatformMenuDelegate {
  List<PlatformMenuItem> menus = const [];
  int updates = 0;

  @override
  void clearMenus() => menus = const [];
  @override
  bool debugLockDelegate(BuildContext context) => true;
  @override
  bool debugUnlockDelegate(BuildContext context) => true;
  @override
  void setMenus(List<PlatformMenuItem> topLevelMenus) {
    menus = topLevelMenus;
    updates++;
  }

  static Iterable<PlatformMenuItem> _all(List<PlatformMenuItem> list) sync* {
    for (final i in list) {
      yield i;
      if (i is PlatformMenu) yield* _all(i.menus);
      if (i is PlatformMenuItemGroup) yield* _all(i.members);
    }
  }

  PlatformMenuItem item(String label) => _all(menus).firstWhere((i) => i.label == label);
}

void main() {
  group('shortcuts', () {
    testApp('Ctrl+1/2/3 go to the pages; F2 renames; Ctrl+Alt+S hides the sidebar', (h) async {
      await _keys(h, [_ctrl, LogicalKeyboardKey.digit3]);
      expect(_shell().destination, ShellDestination.scenes);
      await _keys(h, [_ctrl, LogicalKeyboardKey.digit1]);
      expect(_shell().destination, ShellDestination.livePage);
      await _keys(h, [_ctrl, LogicalKeyboardKey.digit2]);
      expect(_shell().destination, ShellDestination.overview);

      await _keys(h, [_ctrl, _alt, LogicalKeyboardKey.keyS]);
      expect(find.byKey(AppKeys.navScenes), findsNothing);
      await h.tap(find.byKey(AppKeys.sidebarToggle));
      expect(find.byKey(AppKeys.navScenes), findsOneWidget);

      _shell().openDevice(host);
      await h.settle();
      await _keys(h, [LogicalKeyboardKey.f2]);
      expect(find.byKey(AppKeys.renameAmpField), findsOneWidget);
      // A dialog is open: the pages stay where they are.
      await _keys(h, [_ctrl, LogicalKeyboardKey.digit3]);
      expect(_shell().destination, ShellDestination.overview);
    });

    testApp('Ctrl+Alt+C / V copy a channel and open the paste preview', (h) async {
      _shell().openWorkspace(host, const WorkspaceChannel.output(2));
      await h.settle();
      await _keys(h, [_ctrl, _alt, LogicalKeyboardKey.keyC]);
      expect(h.controller.clipboard.copy?.channel, 2);
      _shell().openWorkspace(host, const WorkspaceChannel.output(1));
      await h.settle();
      await _keys(h, [_ctrl, _alt, LogicalKeyboardKey.keyV]);
      expect(find.byKey(AppKeys.channelPasteConfirm), findsOneWidget);
    });

    testApp('Ctrl+Alt+0 opens and closes the problem list, Ctrl+Shift+F the search', (h) async {
      await _keys(h, [_ctrl, _alt, LogicalKeyboardKey.digit0]);
      expect(find.byKey(AppKeys.problemList), findsOneWidget);
      await _keys(h, [_ctrl, _alt, LogicalKeyboardKey.digit0]);
      expect(find.byKey(AppKeys.problemList), findsNothing);
      await _keys(h, [_ctrl, _shift, LogicalKeyboardKey.keyF]);
      expect(h.controller.fleet!.discoveryOpen, isTrue);
    });

    testApp('typing in a text field keeps AltGr characters and its own undo', (h) async {
      await h.run(h.controller.fleet!.setOutputVolume(host, 0, -7), 2);
      await h.tap(find.byKey(AppKeys.volume(host, 1)));
      expect(editingText, isTrue);
      await _keys(h, [_ctrl, _alt, LogicalKeyboardKey.digit0]);
      expect(find.byKey(AppKeys.problemList), findsNothing);
      await _keys(h, [_ctrl, LogicalKeyboardKey.keyZ]);
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).value(DeviceParameter.volume(0, ChannelIo.output)), -7);
    });

    testApp('Betrieb: pages and mute all yes, channel copy and new show no', (h) async {
      _shell().openWorkspace(host, const WorkspaceChannel.output(2));
      h.controller.setLevel(OperatingLevel.operate);
      await h.settle();
      await _keys(h, [_ctrl, _alt, LogicalKeyboardKey.keyC]);
      expect(h.controller.clipboard.copy, isNull);
      await _keys(h, [_ctrl, LogicalKeyboardKey.keyN]);
      expect(find.byKey(AppKeys.newShowName), findsNothing);
      await _keys(h, [_ctrl, _shift, LogicalKeyboardKey.keyM]);
      expect(find.byKey(AppKeys.muteAllDialog), findsOneWidget);
    });

    testApp(
      'start screen: Ctrl+N asks for a new show, Ctrl+S saves it',
      (h) async {
        await _keys(h, [_ctrl, LogicalKeyboardKey.keyN]);
        expect(find.byKey(AppKeys.newShowName), findsOneWidget);
        await h.tap(find.byKey(AppKeys.newShowCreate));
        await h.settle(const Duration(seconds: 1));
        expect(h.controller.show, isNotNull);
        h.controller.renameShow('Club');
        await _keys(h, [_ctrl, LogicalKeyboardKey.keyS]);
        expect(find.byKey(AppKeys.showFileMessage), findsOneWidget);
        expect(h.controller.recentShows.single.name, 'Club');
        await _keys(h, [_ctrl, LogicalKeyboardKey.keyW]);
        await h.settle(const Duration(seconds: 1));
        expect(h.controller.show, isNull);
      },
      mode: null,
      library: MemoryShowLibrary.new,
    );
  });

  group('menu bar in the window (Windows)', () {
    testApp('what is not possible is grey, not hidden', (h) async {
      await _open(h, ['amp']);
      expect(_enabled(h, 'findAmps'), isTrue);
      expect(_enabled(h, 'standby'), isFalse, reason: 'no amp selected');
      await h.tester.tapAt(const Offset(700, 50));
      await h.settle();

      _shell().openDevice(host);
      await h.settle(const Duration(seconds: 1));
      await _open(h, ['amp']);
      for (final id in ['readAgain', 'location', 'standby', 'importSd', 'exportSd', 'slots']) {
        expect(_enabled(h, id), isTrue, reason: id);
      }
      await _open(h, ['slots']);
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.slotsDialog), findsOneWidget);
    }, menuBar: AppMenuBar.window);

    testApp('restore after mute all asks with a 2 s hold', (h) async {
      await _open(h, ['control']);
      expect(_enabled(h, 'restoreMutes'), isFalse);
      await _open(h, ['control']);
      await h.run(h.controller.muteAll(), 2);
      expect(h.device(host).outputMuted(0), isTrue);
      await _open(h, ['control', 'restoreMutes']);
      final hold = find.byKey(AppKeys.restoreMutesHold);
      await h.hold(hold, const Duration(seconds: 1));
      await h.settle(const Duration(seconds: 1));
      expect(h.device(host).outputMuted(0), isTrue, reason: 'too short');
      await h.hold(hold, const Duration(milliseconds: 2300));
      await h.settle(const Duration(seconds: 2));
      expect(h.device(host).outputMuted(0), isFalse);
      expect(find.byKey(AppKeys.restoreMutesDialog), findsNothing);
    }, menuBar: AppMenuBar.window);

    testApp('undo in the menu takes back the last change', (h) async {
      final p = DeviceParameter.volume(0, ChannelIo.output);
      final before = h.device(host).value(p);
      await h.run(h.controller.fleet!.setOutputVolume(host, 0, -9), 2);
      expect(h.device(host).value(p), -9);
      await _open(h, ['edit', 'undo']);
      await h.settle(const Duration(seconds: 2));
      expect(h.device(host).value(p), before);
    }, menuBar: AppMenuBar.window);
  });

  group('macOS', () {
    late _FakeMenus fake;
    late PlatformMenuDelegate real;
    setUp(() {
      real = TestWidgetsFlutterBinding.instance.platformMenuDelegate;
      TestWidgetsFlutterBinding.instance.platformMenuDelegate = fake = _FakeMenus();
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    });
    tearDown(() => TestWidgetsFlutterBinding.instance.platformMenuDelegate = real);

    testApp('gets the menus once, runs entries, greys them under a dialog', (h) async {
      try {
        expect(fake.menus.map((m) => m.label), [
          'Open DSP Controller',
          'Show',
          'Edit',
          'View',
          'Amp',
          'Control',
          'Window',
          'Help',
        ]);
        final updates = fake.updates;
        await h.settle(const Duration(seconds: 2));
        expect(fake.updates, updates, reason: 'polling must not rebuild the native menu');

        fake.item('Scenes').onSelected!();
        await h.settle();
        expect(_shell().destination, ShellDestination.scenes);
        expect(fake.item('✓ Scenes').onSelected, isNotNull);

        fake.item('Mute all …').onSelected!();
        await h.settle();
        expect(find.byKey(AppKeys.muteAllDialog), findsOneWidget);
        expect(fake.item('Overview').onSelected, isNull);
        expect(fake.item('Paste').onSelected, isNotNull);

        // Ctrl is not a shortcut here (Ctrl+N moves the cursor on a Mac).
        await h.tester.tapAt(const Offset(5, 5));
        await h.settle();
        await _keys(h, [_ctrl, LogicalKeyboardKey.digit2]);
        expect(_shell().destination, ShellDestination.scenes);
        await _keys(h, [_meta, LogicalKeyboardKey.digit2]);
        expect(_shell().destination, ShellDestination.overview);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }, menuBar: AppMenuBar.system);
  });

  group('iPad', () {
    final sent = <List<Object?>>[];
    setUp(() {
      sent.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        tabletMenuChannel,
        (call) async {
          sent.add(call.arguments as List<Object?>);
          return null;
        },
      );
    });

    testApp(
      'gives the menus to the system and runs what it chose',
      (h) async {
        final menus = sent.last.cast<Map<Object?, Object?>>();
        expect(menus.map((m) => m['id']), ['show', 'edit', 'view', 'amp', 'control', 'help']);
        final ids = [
          for (final m in menus)
            for (final g in m['groups']! as List<Object?>)
              for (final i in (g! as List<Object?>).cast<Map<Object?, Object?>>()) i['id'],
        ];
        expect(ids, containsAll(['newShow', 'undo', 'muteAll', 'levelLocked', 'about']));
        expect(ids, isNot(contains('quit')));
        expect(ids, isNot(contains('copy')), reason: "the system's own");
        final count = sent.length;
        await h.settle(const Duration(seconds: 2));
        expect(sent.length, count, reason: 'only sent when something changed');

        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              tabletMenuChannel.name,
              tabletMenuChannel.codec.encodeMethodCall(const MethodCall('run', 'scenes')),
              (_) {},
            );
        await h.settle();
        expect(_shell().destination, ShellDestination.scenes);
        expect(sent.length, greaterThan(count));
      },
      menuBar: AppMenuBar.tablet,
      size: TestSizes.ipadLandscape,
    );
  });
}
