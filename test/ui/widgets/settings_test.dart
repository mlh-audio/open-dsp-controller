import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show OutlinedButton;
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/app/host_system.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../../core/show_file_test.dart' show samplePreset;
import '../support/app_harness.dart';

const _eth = HostInterface(
  id: 'en0',
  name: 'Ethernet',
  address: '192.168.1.10',
  prefix: 24,
  kind: HostInterfaceKind.ethernet,
);
const _wifi = HostInterface(
  id: 'en1',
  address: '10.0.0.23',
  prefix: 16,
  kind: HostInterfaceKind.wifi,
);

FakeHostSystem _host({bool ipad = false}) =>
    FakeHostSystem(interfaces: [_eth, _wifi], canKeepScreenOn: ipad);

SpeakerPresetController _presets(SpeakerPresetStore store) => SpeakerPresetController(
  store: store,
  session: () => null,
  fleet: () => null,
  log: EventLog(),
  uiLocked: () => false,
);

void main() {
  group('host interfaces', () {
    test('directed broadcast and subnet from address and prefix', () {
      expect(_eth.broadcast, '192.168.1.255');
      expect(_wifi.broadcast, '10.0.255.255');
      expect(
        const HostInterface(id: 'x', address: '172.16.5.9', prefix: 20).broadcast,
        '172.16.15.255',
      );
      expect(const HostInterface(id: 'x', address: '10.1.2.3').broadcast, isNull);
      expect(const HostInterface(id: 'x', address: '10.1.2.3', prefix: 32).broadcast, isNull);
      expect(_eth.contains('192.168.1.200'), isTrue);
      expect(_eth.contains('192.168.2.1'), isFalse);
    });

    test('native answer is parsed; broken entries are skipped', () {
      final list = NativeHostSystem.parse([
        {
          'id': 'en0',
          'name': 'Ethernet',
          'address': '192.168.1.10',
          'prefix': 24,
          'kind': 'ethernet',
        },
        {'id': 'en1', 'address': '10.0.0.23', 'kind': 'wifi'},
        {'name': 'no id'},
        'junk',
      ]);
      expect(list, [
        _eth,
        const HostInterface(id: 'en1', address: '10.0.0.23', kind: HostInterfaceKind.wifi),
      ]);
    });
  });

  test('settings keep the network choice and screen setting', () {
    const s = AppSettings(
      ampNetwork: 'en0',
      ampNetworkName: 'Ethernet',
      keepScreenOn: false,
      eqGraphShare: 0.4,
    );
    expect(AppSettings.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>), s);
    expect(AppSettings.fromJson(const {}).ampNetwork, '');
    expect(AppSettings.fromJson(const {}).keepScreenOn, isTrue);
    // A height outside the window is not taken over.
    expect(AppSettings.fromJson(const {'eqGraphShare': 7}).eqGraphShare, 0);
  });

  group('speaker preset library export and import', () {
    test('export, then import elsewhere: new ids, known ones skipped, names kept unique', () async {
      final mac = _presets(MemorySpeakerPresetStore([samplePreset()]));
      await mac.load();
      final file = mac.exportLibrary();

      final other = samplePreset(withFir: false).copyWith(id: 'sp1', name: 'Top 12/1');
      final ipadStore = MemorySpeakerPresetStore([other]);
      final ipad = _presets(ipadStore);
      await ipad.load();
      final r = await ipad.importLibrary(file);
      expect((r.added, r.known, r.renamed), (1, 0, 1));
      expect(ipad.library.map((p) => p.name), ['Top 12/1', 'Top 12/1 (2)']);
      expect(ipad.library.map((p) => p.id).toSet(), hasLength(2));
      expect(ipadStore.saves, 1);

      // The same file again: nothing new.
      final again = await ipad.importLibrary(file);
      expect((again.added, again.known), (0, 1));
      expect(ipadStore.saves, 1);
    });

    test('a file that is not a preset library is refused', () async {
      final c = _presets(MemorySpeakerPresetStore());
      await c.load();
      for (final text in ['{"format":"other","presets":[]}', 'not json', '[]']) {
        await expectLater(
          c.importLibrary(Uint8List.fromList(utf8.encode(text))),
          throwsA(isA<ShowFormatException>()),
        );
      }
      expect(c.library, isEmpty);
    });
  });

  testApp(
    'network for the amps: all connections by default, one when chosen, none when it is gone',
    (h) async {
      final fleet = h.controller.fleet!;
      expect(fleet.broadcastAddresses, ['255.255.255.255', '192.168.1.255', '10.0.255.255']);
      expect(fleet.networkSetupTargets.first, '255.255.255.255');

      await h.tap(find.byKey(AppKeys.navSettings));
      expect(find.text('Found: Ethernet 192.168.1.10 · Wi-Fi 10.0.0.23'), findsOneWidget);
      await h.choose(find.byKey(AppKeys.settingsAmpNetwork), AppKeys.settingsAmpNetworkItem('en1'));
      expect(h.controller.settings.ampNetwork, 'en1');
      expect(h.controller.settings.ampNetworkName, 'Wi-Fi');
      expect(fleet.broadcastAddresses, ['10.0.255.255']);
      // The network setup still reaches amps outside every subnet.
      expect(fleet.networkSetupTargets, containsAll(['255.255.255.255', '10.0.255.255']));
      expect(find.text('Wi-Fi · 10.0.0.23'), findsWidgets);

      // WLAN off: no broadcast goes out, the page says so.
      (h.controller.hostSystem! as FakeHostSystem).list = [_eth];
      await h.controller.refreshInterfaces();
      await h.settle();
      expect(fleet.broadcastAddresses, isEmpty);
      expect(
        find.text('Wi-Fi is not connected. Only manual IP addresses are asked.'),
        findsOneWidget,
      );

      await h.choose(
        find.byKey(AppKeys.settingsAmpNetwork),
        AppKeys.settingsAmpNetworkItem('auto'),
      );
      expect(h.controller.settings.ampNetwork, '');
      expect(fleet.broadcastAddresses, ['255.255.255.255', '192.168.1.255']);
      final stored = await h.controller.settingsStore.load();
      expect(stored.ampNetwork, '');
    },
    mode: AppMode.live,
    hostSystem: _host,
  );

  testApp(
    'iPad: the screen stays on while a show is open, unless turned off',
    (h) async {
      final host = h.controller.hostSystem! as FakeHostSystem;
      expect(host.screenOn, isTrue);
      await h.tap(find.byKey(AppKeys.navSettings));
      await h.tap(find.byKey(AppKeys.settingsKeepScreenOn));
      expect(h.controller.settings.keepScreenOn, isFalse);
      expect(host.screenOn, isFalse);
      await h.tap(find.byKey(AppKeys.settingsKeepScreenOn));
      expect(host.screenOn, isTrue);
    },
    size: TestSizes.ipad,
    hostSystem: () => _host(ipad: true),
  );

  testApp('desktop: no keep-screen-on row', (h) async {
    await h.tap(find.byKey(AppKeys.navSettings));
    expect(find.byKey(AppKeys.settingsKeepScreenOn), findsNothing);
  }, hostSystem: _host);

  testApp('unchecked functions ask once before they are shown', (h) async {
    await h.tap(find.byKey(AppKeys.navSettings));
    await h.tap(find.byKey(AppKeys.settingsShowUnconfirmed));
    expect(find.byKey(AppKeys.settingsUnconfirmedDialog), findsOneWidget);
    await h.tap(find.text('Cancel'));
    expect(h.controller.settings.showUnconfirmedFunctions, isFalse);
    await h.tap(find.byKey(AppKeys.settingsShowUnconfirmed));
    await h.tap(find.byKey(AppKeys.settingsUnconfirmedConfirm));
    expect(h.controller.settings.showUnconfirmedFunctions, isTrue);
    // Off again without a question.
    await h.tap(find.byKey(AppKeys.settingsShowUnconfirmed));
    expect(find.byKey(AppKeys.settingsUnconfirmedDialog), findsNothing);
    expect(h.controller.settings.showUnconfirmedFunctions, isFalse);
  });

  testApp('speaker presets: library count, export and import from the settings', (h) async {
    final files = h.controller.showFiles as MemoryShowFileSource;
    final presets = h.controller.speakerPresets;
    await h.tap(find.byKey(AppKeys.navSettings));
    expect(find.text('0 presets'), findsOneWidget);
    final export = h.tester.widget<OutlinedButton>(find.byKey(AppKeys.settingsPresetExport));
    expect(export.onPressed, isNull);

    files.nextSpeakerPresets = PickedFile(
      'Speaker presets.dspspeakers',
      Uint8List.fromList(utf8.encode(encodeSpeakerPresets([samplePreset()]))),
    );
    await h.tap(find.byKey(AppKeys.settingsPresetImport));
    expect(find.text('1 preset imported'), findsOneWidget);
    expect(presets.library.single.name, 'Top 12/1');
    expect(find.text('1 preset'), findsOneWidget);

    await h.tap(find.byKey(AppKeys.settingsPresetExport));
    final saved = decodeSpeakerPresets(files.text('Speaker presets.dspspeakers'));
    expect(saved.single.name, 'Top 12/1');

    // Library opens for looking and deleting, without applying.
    await h.tap(find.byKey(AppKeys.settingsLibrary));
    expect(find.byKey(AppKeys.presetLibraryDialog), findsOneWidget);
    expect(find.byKey(AppKeys.presetApply), findsNothing);
    await h.tap(find.text('Close'));
    expect(find.byKey(AppKeys.presetLibraryDialog), findsNothing);

    files.nextSpeakerPresets = PickedFile('x.json', Uint8List.fromList(utf8.encode('{}')));
    await h.tap(find.byKey(AppKeys.settingsPresetImport));
    // The previous message slides out first.
    await h.settle(const Duration(seconds: 1));
    expect(find.text('This file is not a preset library.'), findsOneWidget);
  });
}
