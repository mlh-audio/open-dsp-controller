// Device › Tools (U7 part 3): the amp's own scene slots and preset (.sd)
// files. Against SIMULATED amps (a model written from the protocol
// documentation), so this proves the app's logic only.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FilledButton, OutlinedButton;
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

const older = '192.0.2.11';
const newer = '192.0.2.14';

MemoryShowFileSource files(AppHarness h) => h.controller.showFiles as MemoryShowFileSource;

/// The state of [host] as a preset file, read without the UI.
Future<Uint8List> stateFile(AppHarness h, String host) async {
  late PresetFile f;
  unawaited(h.controller.fleet!.exportPresetFile(host, includeFir: false).then((x) => f = x!));
  await h.settle(const Duration(seconds: 2));
  return f.encode();
}

Future<void> openDevicePage(AppHarness h, String host) async {
  await h.tap(find.byKey(AppKeys.openWorkspace(host)));
  await h.tap(find.byKey(AppKeys.deviceSelect(host)));
  await h.settle(const Duration(seconds: 1));
}

Future<void> openSlots(AppHarness h, String host) async {
  await openDevicePage(h, host);
  await h.tap(find.byKey(AppKeys.toolsSlots(host)));
  await h.settle(const Duration(seconds: 1));
  expect(find.byKey(AppKeys.slotsDialog), findsOneWidget);
}

/// Exports [host] through the dialog and returns the saved bytes.
Future<Uint8List> export(AppHarness h, String host, {bool withFir = true}) async {
  await h.tap(find.byKey(AppKeys.toolsExport(host)));
  expect(find.byKey(AppKeys.exportDialog), findsOneWidget);
  if (!withFir) await h.tap(find.byKey(AppKeys.exportWithFir));
  await h.tap(find.byKey(AppKeys.exportConfirm));
  await h.settle(const Duration(seconds: 3));
  expect(files(h).saved, hasLength(1));
  return files(h).saved.values.single;
}

void main() {
  testApp('slot list: names from the amp, empty slots cannot be recalled', (h) async {
    h.demo.amp(older).presetNames
      ..[0] = 'Main'
      ..[4] = 'Band';
    await openSlots(h, older);
    expect(h.controller.fleet!.devices.first.sceneDirectory!.slotCount, 24);
    expect(
      find.text('24 slots as the amp reports them; not yet confirmed on real hardware.'),
      findsOneWidget,
    );
    expect(find.text('Main'), findsOneWidget);
    expect(find.byKey(AppKeys.slotRecall(0)), findsOneWidget);
    expect(find.byKey(AppKeys.slotRecall(1)), findsNothing, reason: 'empty slot');
    expect(find.byKey(AppKeys.slotSave(1)), findsOneWidget);
  });

  testApp('save here, then recall: verified by the slot list and read-back', (h) async {
    final amp = h.demo.amp(older);
    await openSlots(h, older);
    await h.tap(find.byKey(AppKeys.slotSave(2)));
    expect(find.byKey(AppKeys.slotSaveDialog), findsOneWidget);
    expect(find.text('Do not switch the amps off while saving.'), findsOneWidget);
    await h.tester.enterText(find.byKey(AppKeys.slotNameField), 'Bühne');
    await h.tap(find.byKey(AppKeys.slotSaveConfirm));
    await h.settle(const Duration(seconds: 3));
    expect(amp.presetNames[2], 'Buehne', reason: 'ASCII name in the amp');
    expect(find.text('Saved in slot 3.'), findsOneWidget);
    expect(h.controller.eventLog.events.map((e) => e.kind), contains(EventKind.sceneStored));

    final before = amp.recalls;
    await h.tap(find.byKey(AppKeys.slotRecall(2)));
    expect(find.byKey(AppKeys.slotRecallDialog), findsOneWidget);
    await h.tap(find.byKey(AppKeys.slotRecallConfirm));
    await h.settle(const Duration(seconds: 4));
    expect(amp.recalls, before + 1);
    expect(find.text('Slot 3 recalled and checked.'), findsOneWidget);
    expect(h.controller.eventLog.events.map((e) => e.kind), contains(EventKind.sceneRecalled));
  });

  testApp('clear all names lists what goes; cancel sends nothing', (h) async {
    final amp = h.demo.amp(older);
    amp.presetNames
      ..[0] = 'Main'
      ..[1] = 'Band';
    await openSlots(h, older);
    await h.tap(find.byKey(AppKeys.slotClearAll));
    expect(find.byKey(AppKeys.slotClearDialog), findsOneWidget);
    expect(find.text('1  Main'), findsOneWidget);
    expect(find.text('2  Band'), findsOneWidget);
    await h.tap(find.text('Cancel').last);
    expect(amp.presetNames, hasLength(2));

    await h.tap(find.byKey(AppKeys.slotClearAll));
    await h.tap(find.byKey(AppKeys.slotClearConfirm));
    await h.settle(const Duration(seconds: 3));
    expect(amp.presetNames, isEmpty);
    expect(find.text('All scene names cleared.'), findsOneWidget);
    expect(find.byKey(AppKeys.slotRecall(0)), findsNothing);
  });

  testApp('export with FIR writes the vendor form; without FIR the state only', (h) async {
    await openDevicePage(h, older);
    final bytes = await export(h, older);
    final name = files(h).saved.keys.single;
    expect(name, endsWith('.sd'));
    expect(bytes.length, 10568, reason: 'v118 state + 4 FIR blocks + trailer');
    final file = PresetFile.parse(bytes);
    expect(file.hasFir, isTrue);
    expect(find.byKey(AppKeys.toolsMessage), findsOneWidget);
    expect(h.controller.eventLog.events.map((e) => e.kind), contains(EventKind.presetExported));

    files(h).saved.clear();
    final plain = await export(h, older, withFir: false);
    expect(plain.length, PresetV118.length);
  });

  testApp('import shows the file first; the import is verified', (h) async {
    await openDevicePage(h, older);
    final bytes = await export(h, older, withFir: false);
    final amp = h.demo.amp(older);
    final before = amp.importsApplied;
    files(h).nextPreset = PickedFile('Amp 1.sd', bytes);
    await h.tap(find.byKey(AppKeys.toolsImport(older)));
    await h.settle();
    expect(find.byKey(AppKeys.importDialog), findsOneWidget);
    expect(find.text('Import Amp 1.sd?'), findsOneWidget);
    expect(find.text('older (2232 bytes)'), findsOneWidget);
    expect(find.byKey(AppKeys.importApplyFir), findsNothing, reason: 'no FIR in the file');
    expect(amp.importsApplied, before, reason: 'nothing sent before confirming');
    await h.tap(find.byKey(AppKeys.importConfirm));
    await h.settle(const Duration(seconds: 6));
    expect(amp.importsApplied, before + 1);
    expect(find.text('Imported and checked.'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.importClose));
    expect(find.byKey(AppKeys.importDialog), findsNothing);
    expect(h.controller.eventLog.events.map((e) => e.kind), contains(EventKind.presetImported));
  });

  testApp('a newer-platform file is refused on an older amp', (h) async {
    final bytes = await stateFile(h, newer);
    expect(bytes.length, 2687);
    await openDevicePage(h, older);
    files(h).nextPreset = PickedFile('new.sd', bytes);
    await h.tap(find.byKey(AppKeys.toolsImport(older)));
    await h.settle();
    expect(find.byKey(AppKeys.importRefused), findsOneWidget);
    expect(find.byKey(AppKeys.importConfirm), findsNothing);
  });

  testApp('older file on a newer amp: conversion note; other class needs a tick', (h) async {
    final bytes = await stateFile(h, older);
    final cls = h.controller.fleet!.devices.firstWhere((d) => d.host == newer).identity!.gainClass;
    final fileCls = DeviceIdentity.parse(PresetFile.parse(bytes).deviceName).gainClass;
    await openDevicePage(h, newer);
    files(h).nextPreset = PickedFile('old.sd', bytes);
    await h.tap(find.byKey(AppKeys.toolsImport(newer)));
    await h.settle();
    expect(find.textContaining('Older file: converted'), findsOneWidget);
    expect(find.textContaining('does not take scene name'), findsOneWidget);
    if (cls != fileCls) {
      final confirm = find.byKey(AppKeys.importConfirm);
      expect(h.tester.widget<FilledButton>(confirm).onPressed, isNull);
      await h.tap(find.byKey(AppKeys.importClassConfirm));
      expect(h.tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    }
    await h.tap(find.byKey(AppKeys.importCancel));
  });

  testApp('a file of unknown form is refused unsent', (h) async {
    await openDevicePage(h, older);
    files(h).nextPreset = PickedFile('junk.sd', Uint8List(100));
    await h.tap(find.byKey(AppKeys.toolsImport(older)));
    await h.settle();
    expect(find.byKey(AppKeys.importDialog), findsNothing);
    expect(
      find.text('junk.sd is not a preset file of a known form. Nothing was sent.'),
      findsOneWidget,
    );
  });

  testApp(
    'offline: the tools send nothing and say so',
    (h) async {
      h.controller.addManualHost('10.0.0.21');
      await h.settle(const Duration(seconds: 2));
      await h.choose(find.byKey(AppKeys.moreMenu), AppKeys.menuWorkOffline);
      await h.settle(const Duration(seconds: 2));
      expect(h.controller.mode, AppMode.offline);
      await openDevicePage(h, '10.0.0.21');
      final b = h.tester.widget<OutlinedButton>(find.byKey(AppKeys.toolsImport('10.0.0.21')));
      expect(b.onPressed, isNull);
      expect(find.text('Not available offline: nothing is sent to amps.'), findsOneWidget);
    },
    mode: AppMode.live,
    liveNetwork: discoveryNetwork,
  );
}
