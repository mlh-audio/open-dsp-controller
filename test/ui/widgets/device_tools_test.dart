// Amp page › "Speicherplätze und Dateien im Amp" (design v4, R9): the
// amp's own memory slots and preset (.sd) files. Against SIMULATED amps (a
// model written from the protocol documentation), so this proves the
// app's logic only.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Key, OutlinedButton;
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/widgets/hold_button.dart';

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
  await h.tester.ensureVisible(find.byKey(AppKeys.toolsSlots(host)));
  await h.tap(find.byKey(AppKeys.toolsSlots(host)));
  await h.settle(const Duration(seconds: 1));
  expect(find.byKey(AppKeys.slotsDialog), findsOneWidget);
}

Future<void> openImport(AppHarness h, String host, String name, Uint8List bytes) async {
  files(h).nextPreset = PickedFile(name, bytes);
  await h.tester.ensureVisible(find.byKey(AppKeys.toolsImport(host)));
  await h.tap(find.byKey(AppKeys.toolsImport(host)));
  await h.settle();
}

/// Exports [host] through the dialog and returns the saved bytes.
Future<Uint8List> export(AppHarness h, String host) async {
  await h.tester.ensureVisible(find.byKey(AppKeys.toolsExport(host)));
  await h.tap(find.byKey(AppKeys.toolsExport(host)));
  expect(find.byKey(AppKeys.exportDialog), findsOneWidget);
  expect(find.text('The FIR filters of the 4 outputs go into the file too.'), findsOneWidget);
  await h.tap(find.byKey(AppKeys.exportConfirm));
  await h.settle(const Duration(seconds: 3));
  expect(files(h).saved, hasLength(1));
  return files(h).saved.values.single;
}

HoldButton holdOf(AppHarness h, Key key) => h.tester.widget<HoldButton>(find.byKey(key));

final rms0 = DeviceParameter.limiter(ParameterKind.rmsThreshold, 0);

void main() {
  testApp('slot list: names, show scene tag, empty slots cannot be recalled', (h) async {
    unawaited(h.controller.scenes.store('Konzert'));
    await h.settle(const Duration(seconds: 3));
    h.demo.amp(older).presetNames[4] = 'Band';
    await openSlots(h, older);
    expect(h.controller.fleet!.device(older)!.sceneDirectory!.slotCount, 24);
    expect(
      find.text('24 memory slots, as the amp reports them. Not yet checked on a real amp.'),
      findsOneWidget,
    );
    expect(find.text('Konzert'), findsOneWidget);
    expect(find.byKey(AppKeys.slotShowTag(0)), findsOneWidget, reason: 'show scene in slot 1');
    expect(find.byKey(AppKeys.slotShowTag(4)), findsNothing, reason: 'slot of the amp only');
    final empty = h.tester.widget<OutlinedButton>(find.byKey(AppKeys.slotRecall(1)));
    expect(empty.onPressed, isNull, reason: 'empty slot');
    expect(find.byKey(AppKeys.slotSave(1)), findsOneWidget);
  });

  testApp('save here, then recall with a 2 s hold, verified by read-back', (h) async {
    final amp = h.demo.amp(older);
    await openSlots(h, older);
    await h.tap(find.byKey(AppKeys.slotSave(2)));
    expect(find.byKey(AppKeys.slotSaveDialog), findsOneWidget);
    expect(find.text('Do not switch the amps off while saving.'), findsOneWidget);
    await h.tester.enterText(find.byKey(AppKeys.slotNameField), 'Bühne');
    await h.tap(find.byKey(AppKeys.slotSaveConfirm));
    await h.settle(const Duration(seconds: 3));
    expect(amp.presetNames[2], 'Buehne', reason: 'ASCII name in the amp');
    expect(find.text('Saved in memory slot 3.'), findsOneWidget);
    expect(h.controller.eventLog.events.map((e) => e.kind), contains(EventKind.sceneStored));

    final before = amp.recalls;
    await h.tap(find.byKey(AppKeys.slotRecall(2)));
    expect(find.byKey(AppKeys.slotRecallDialog), findsOneWidget);
    expect(holdOf(h, AppKeys.slotRecallConfirm).level, HoldLevel.confirm);
    // A short press does nothing.
    await h.hold(find.byKey(AppKeys.slotRecallConfirm), const Duration(milliseconds: 600));
    expect(amp.recalls, before);
    await h.hold(find.byKey(AppKeys.slotRecallConfirm), const Duration(milliseconds: 2200));
    await h.settle(const Duration(seconds: 4));
    expect(amp.recalls, before + 1);
    expect(find.text('Slot 3 recalled and checked.'), findsOneWidget);
    expect(find.byKey(AppKeys.slotRestore), findsNothing, reason: 'nothing got riskier');
    expect(h.controller.eventLog.events.map((e) => e.kind), contains(EventKind.sceneRecalled));
  });

  testApp('a recall that raises a limiter offers the previous state back', (h) async {
    final amp = h.demo.amp(older);
    final device = h.controller.fleet!.device(older)!;
    final now = device.parameters!.store.image!;
    final low = rms0.decode(now) as double;
    final loud = Uint8List.fromList(amp.image);
    rms0.writeInto(loud, low + 20);
    amp.presetSlots[5] = loud;
    amp.presetNames[5] = 'Loud';
    await openSlots(h, older);
    await h.tap(find.byKey(AppKeys.slotRecall(5)));
    await h.hold(find.byKey(AppKeys.slotRecallConfirm), const Duration(milliseconds: 2200));
    await h.settle(const Duration(seconds: 4));
    expect(rms0.decode(amp.image), closeTo(low + 20, 0.01));
    expect(find.textContaining('Limiters are raised: Sub L'), findsOneWidget);
    expect(find.byKey(AppKeys.slotRestore), findsOneWidget);

    await h.tap(find.byKey(AppKeys.slotRestore));
    await h.settle(const Duration(seconds: 6));
    expect(rms0.decode(amp.image), closeTo(low, 0.01), reason: 'state from before is back');
    expect(find.text('Previous state back in the amp and verified.'), findsOneWidget);
  });

  testApp('overwriting a show scene slot asks first and keeps its name', (h) async {
    unawaited(h.controller.scenes.store('Konzert'));
    await h.settle(const Duration(seconds: 3));
    final amp = h.demo.amp(older);
    final name = amp.presetNames[0];
    await openSlots(h, older);
    await h.tap(find.byKey(AppKeys.slotSave(0)));
    expect(find.byKey(AppKeys.slotOverwriteDialog), findsOneWidget);
    expect(find.byKey(AppKeys.slotSaveDialog), findsNothing, reason: 'no name entry');
    expect(find.textContaining('belongs to the show scene "Konzert"'), findsOneWidget);
    await h.tap(find.text('Cancel').last);
    await h.tap(find.byKey(AppKeys.slotSave(0)));
    await h.tap(find.byKey(AppKeys.slotOverwriteConfirm));
    await h.settle(const Duration(seconds: 3));
    expect(amp.presetNames[0], name);
    expect(find.text('Saved in memory slot 1.'), findsOneWidget);
  });

  testApp('delete all names lists what goes and saves the show scenes again', (h) async {
    unawaited(h.controller.scenes.store('Konzert'));
    await h.settle(const Duration(seconds: 3));
    final amp = h.demo.amp(older);
    amp.presetNames[1] = 'Band';
    await openSlots(h, older);
    await h.tap(find.byKey(AppKeys.slotClearAll));
    expect(find.byKey(AppKeys.slotClearDialog), findsOneWidget);
    expect(find.text('Gone: Konzert, Band'), findsOneWidget);
    expect(find.text('The show scene Konzert is then missing in this amp.'), findsOneWidget);
    await h.tap(find.text('Cancel').last);
    expect(amp.presetNames, hasLength(2));

    await h.tap(find.byKey(AppKeys.slotClearAll));
    await h.tap(find.byKey(AppKeys.slotClearConfirm));
    await h.settle(const Duration(seconds: 5));
    expect(find.text('All names deleted.'), findsOneWidget);
    expect(find.text('Saved again: Konzert.'), findsOneWidget);
    expect(amp.presetNames.values, ['Konzert'], reason: 'the show scene is back, Band is gone');
  });

  testApp('delete all names without saving again leaves every slot empty', (h) async {
    unawaited(h.controller.scenes.store('Konzert'));
    await h.settle(const Duration(seconds: 3));
    final amp = h.demo.amp(older);
    await openSlots(h, older);
    await h.tap(find.byKey(AppKeys.slotClearAll));
    await h.tap(find.byKey(AppKeys.slotClearResave));
    await h.tap(find.byKey(AppKeys.slotClearConfirm));
    await h.settle(const Duration(seconds: 3));
    expect(amp.presetNames, isEmpty);
    expect(find.text('All names deleted.'), findsOneWidget);
  });

  testApp('export always carries the FIR filters (vendor form)', (h) async {
    await openDevicePage(h, older);
    final bytes = await export(h, older);
    final name = files(h).saved.keys.single;
    expect(name, endsWith('.sd'));
    expect(bytes.length, 10568, reason: 'v118 state + 4 FIR blocks + trailer');
    expect(PresetFile.parse(bytes).hasFir, isTrue);
    expect(find.byKey(AppKeys.toolsMessage), findsOneWidget);
    expect(h.controller.eventLog.events.map((e) => e.kind), contains(EventKind.presetExported));
  });

  testApp('import lists the changes; blue hold; FIR from the file loaded too', (h) async {
    await openDevicePage(h, older);
    final bytes = await export(h, older);
    final amp = h.demo.amp(older);
    final before = amp.importsApplied;
    await openImport(h, older, 'Amp 1.sd', bytes);
    expect(find.byKey(AppKeys.importDialog), findsOneWidget);
    expect(find.text('Import "Amp 1.sd" into Demo Amp 1?'), findsOneWidget);
    expect(find.text('No value differs from the amp'), findsOneWidget);
    expect(find.text('FIR filters in the file: 4 outputs · loaded too'), findsOneWidget);
    expect(find.text('The file fits this amp (same power)'), findsOneWidget);
    expect(find.byKey(AppKeys.importDanger(0)), findsNothing);
    expect(holdOf(h, AppKeys.importConfirm).level, HoldLevel.confirm);
    await h.tap(find.byKey(AppKeys.importConfirm));
    expect(amp.importsApplied, before, reason: 'a tap is not a hold: nothing sent');
    await h.hold(find.byKey(AppKeys.importConfirm), const Duration(milliseconds: 2200));
    await h.settle(const Duration(seconds: 10));
    expect(amp.importsApplied, before + 1);
    expect(find.text('Imported and confirmed by the amp.'), findsOneWidget);
    await h.tap(find.byKey(AppKeys.importClose));
    expect(find.byKey(AppKeys.importDialog), findsNothing);
    expect(h.controller.eventLog.events.map((e) => e.kind), contains(EventKind.presetImported));
  });

  testApp('a file that raises a limiter or removes a high-pass: red hold, named', (h) async {
    final bytes = await stateFile(h, older);
    final file = PresetFile.parse(bytes);
    final state = Uint8List.fromList(file.state);
    final now = h.controller.fleet!.device(older)!.parameters!.store.image!;
    rms0.writeInto(state, (rms0.decode(now) as double) + 15);
    final hp = DeviceParameter.filterBand(2, ChannelIo.output, highPassSlot);
    final band = hp.decode(now) as FilterBand;
    // The amp has its high-pass on output 3; the file has it off.
    final ampHp = Uint8List.fromList(h.demo.amp(older).image);
    hp.writeInto(
      ampHp,
      FilterBand(type: band.type, enabled: true, gainDb: 0, freqHz: 80, q: band.q),
    );
    h.demo.amp(older).image.setAll(0, ampHp);
    hp.writeInto(
      state,
      FilterBand(type: band.type, enabled: false, gainDb: 0, freqHz: 80, q: band.q),
    );
    await openDevicePage(h, older);
    h.controller.refreshDevice(older);
    await h.settle(const Duration(seconds: 2));
    await openImport(h, older, 'loud.sd', PresetFile(state: state).encode());
    expect(find.textContaining('Limiters are raised: Sub L'), findsOneWidget);
    expect(find.textContaining('High-pass goes: Top L'), findsOneWidget);
    expect(holdOf(h, AppKeys.importConfirm).level, HoldLevel.danger);
    await h.tap(find.byKey(AppKeys.importCancel));
  });

  testApp('a newer-platform file is refused on an older amp', (h) async {
    final bytes = await stateFile(h, newer);
    expect(bytes.length, 2687);
    await openDevicePage(h, older);
    await openImport(h, older, 'new.sd', bytes);
    expect(find.byKey(AppKeys.importRefused), findsOneWidget);
    expect(find.byKey(AppKeys.importConfirm), findsNothing);
  });

  testApp('older file on a newer amp: adapt (blue) or take 1:1 (red), per file', (h) async {
    final bytes = await stateFile(h, older);
    final cls = h.controller.fleet!.device(newer)!.identity!.gainClass;
    final fileCls = DeviceIdentity.parse(PresetFile.parse(bytes).deviceName).gainClass;
    await openDevicePage(h, newer);
    await openImport(h, newer, 'old.sd', bytes);
    expect(find.text('The file comes from an amp with firmware 1.18.'), findsOneWidget);
    expect(find.text('Adapt to this amp (recommended)'), findsOneWidget);
    expect(find.textContaining('does not take the rotary lock'), findsOneWidget);
    final differs = cls != fileCls;
    expect(find.byKey(AppKeys.importClassDiffers), differs ? findsOneWidget : findsNothing);
    expect(holdOf(h, AppKeys.importConfirm).level, differs ? HoldLevel.danger : HoldLevel.confirm);
    await h.tap(find.byKey(AppKeys.importLiteral));
    expect(holdOf(h, AppKeys.importConfirm).level, HoldLevel.danger);
    expect(holdOf(h, AppKeys.importConfirm).text, 'Hold 2 s: import 1:1');
    await h.tap(find.byKey(AppKeys.importAdapt));
    expect(holdOf(h, AppKeys.importConfirm).text, 'Hold 2 s: import');
    await h.tap(find.byKey(AppKeys.importCancel));
  });

  testApp('a file of unknown form is refused unsent', (h) async {
    await openDevicePage(h, older);
    await openImport(h, older, 'junk.sd', Uint8List(100));
    expect(find.byKey(AppKeys.importDialog), findsNothing);
    expect(
      find.text('junk.sd is not a preset file of a known form. Nothing was sent.'),
      findsOneWidget,
    );
  });

  testApp(
    'offline: slots and files send nothing and say so',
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
