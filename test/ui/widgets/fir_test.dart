// FIR panel (U4 part 2, spec 5.4) against the demo fleet's simulated amps.
// Proves the UI and the app's FIR path against our own amp model, not the
// device.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show CheckboxListTile, OutlinedButton;
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

const host = '192.0.2.11';

/// Out 3 of the first demo amp ("Top L"): demo FIR, active.
const top = 2;

/// Out 1 ("Sub L"): factory pass-through.
const sub = 0;

Future<void> openFir(AppHarness h, {int ch = top}) async {
  await h.tap(find.byKey(AppKeys.openChannel(host, ch)));
  await h.tap(find.byKey(AppKeys.block('fir')));
  await h.settle(const Duration(seconds: 1));
  expect(find.byKey(AppKeys.firPanel), findsOneWidget);
}

PickedFile csv(String name, List<double> values) =>
    PickedFile(name, Uint8List.fromList(utf8.encode(values.join('\n'))));

void offer(AppHarness h, PickedFile? f) => (h.controller.firFiles as MemoryFirFileSource).next = f;

/// A short low-pass-ish FIR (moving average over 8 taps).
final average8 = List<double>.filled(8, 0.125);

void main() {
  group('FIR panel (U4)', () {
    testApp('opening reads the FIR: name, taps, curve, active; nothing written', (h) async {
      await openFir(h);
      expect(find.text('Top LinPhase v2'), findsOneWidget);
      expect(find.byKey(AppKeys.firCurve), findsOneWidget);
      expect(find.textContaining('512 taps'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Top L FIR, active, confirmed$')), findsOneWidget);
      expect(find.byKey(AppKeys.firBypassHint), findsNothing);
      expect(h.device(host).firs[top]!.filter!.name, 'Top LinPhase v2');
      expect(h.demo.amp(host).applied, isEmpty, reason: 'opening only reads');
    });

    testApp('an output without FIR shows pass-through; Remove is off', (h) async {
      await openFir(h, ch: sub);
      expect(find.text('No FIR (pass-through)'), findsOneWidget);
      expect(find.byKey(AppKeys.firCurve), findsNothing);
      expect(h.tester.widget<OutlinedButton>(find.byKey(AppKeys.firRemove)).onPressed, isNull);
    });

    testApp('bypass switch writes the FIR bypass and reads it back', (h) async {
      await openFir(h);
      await h.tap(find.byKey(AppKeys.firBypass));
      await h.settle(const Duration(seconds: 1));
      final amp = h.demo.amp(host);
      expect(DeviceParameter.firBypass(top).decode(amp.image), isTrue);
      expect(find.byKey(AppKeys.firBypassHint), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Top L FIR, bypassed, confirmed$')), findsOneWidget);
      expect(h.controller.fleet!.history.canUndo, isTrue);
    });

    testApp('load: confirm dialog with values and name, muted transfer, read-back', (h) async {
      await openFir(h, ch: sub);
      final amp = h.demo.amp(host);
      offer(h, csv('Sub Phase.csv', average8));
      await h.tap(find.byKey(AppKeys.firLoad));
      expect(find.byKey(AppKeys.firDialog), findsOneWidget);
      expect(find.text('Sub Phase.csv · 8 values, filled up to 512 with zeros'), findsOneWidget);
      await h.tester.enterText(find.byKey(AppKeys.firDialogName), 'Sub 8-avg');
      await h.tap(find.byKey(AppKeys.firConfirm));
      await h.settle(const Duration(seconds: 3));
      expect(amp.firs[sub].name, 'Sub 8-avg');
      expect(amp.firs[sub].taps[7], closeTo(0.125, 1e-7));
      expect(amp.firs[sub].taps[8], 0);
      expect(find.byKey(AppKeys.firResult), findsOneWidget);
      expect(find.textContaining('Loaded and read back: matches'), findsOneWidget);
      expect(find.text('Sub 8-avg'), findsOneWidget);
      // Muted for the transfer, restored afterwards (Sub L was unmuted).
      final mutes = amp.applied.where((c) => c.header.function == FunctionCode.mute).toList();
      expect(mutes.length, 2);
      expect(DeviceParameter.mute(sub, ChannelIo.output).decode(amp.image), isFalse);
      expect(
        h.controller.eventLog.events.where((e) => e.kind == EventKind.firLoaded),
        hasLength(1),
      );
      // Undo with the same confirmation: the previous (pass-through) FIR.
      expect(find.byKey(AppKeys.firRestore), findsOneWidget);
    });

    testApp('mute opt-out: no mute commands', (h) async {
      await openFir(h, ch: sub);
      final amp = h.demo.amp(host);
      offer(h, csv('x.txt', average8));
      await h.tap(find.byKey(AppKeys.firLoad));
      await h.tap(find.byKey(AppKeys.firDialogMute));
      await h.tap(find.byKey(AppKeys.firConfirm));
      await h.settle(const Duration(seconds: 3));
      expect(amp.firs[sub].name, 'x');
      expect(amp.applied.where((c) => c.header.function == FunctionCode.mute), isEmpty);
    });

    testApp('setting "mute during FIR load" off: the dialog starts unticked, no mute commands', (
      h,
    ) async {
      await openFir(h, ch: sub);
      final amp = h.demo.amp(host);
      offer(h, csv('y.txt', average8));
      await h.tap(find.byKey(AppKeys.firLoad));
      final box = h.tester.widget<CheckboxListTile>(find.byKey(AppKeys.firDialogMute));
      expect(box.value, isFalse);
      await h.tap(find.byKey(AppKeys.firConfirm));
      await h.settle(const Duration(seconds: 3));
      expect(amp.firs[sub].name, 'y');
      expect(amp.applied.where((c) => c.header.function == FunctionCode.mute), isEmpty);
    }, settings: const AppSettings(language: AppLanguage.english, muteDuringFirLoad: false));

    testApp('cancel and a cancelled file dialog send nothing', (h) async {
      await openFir(h, ch: sub);
      final amp = h.demo.amp(host);
      offer(h, null);
      await h.tap(find.byKey(AppKeys.firLoad));
      expect(find.byKey(AppKeys.firDialog), findsNothing);
      offer(h, csv('x.txt', average8));
      await h.tap(find.byKey(AppKeys.firLoad));
      await h.tap(find.byKey(AppKeys.firCancel));
      await h.settle();
      expect(amp.applied, isEmpty);
      expect(amp.firLoads, 0);
    });

    testApp('unusable file: message at the spot with the reason, nothing sent', (h) async {
      await openFir(h, ch: sub);
      offer(h, PickedFile('bad.csv', Uint8List.fromList(utf8.encode('0.5\nabc\n'))));
      await h.tap(find.byKey(AppKeys.firLoad));
      expect(find.byKey(AppKeys.firDialog), findsNothing);
      expect(find.byKey(AppKeys.firFileError), findsOneWidget);
      expect(find.text('bad.csv cannot be loaded'), findsOneWidget);
      expect(find.textContaining('Details: line 2'), findsOneWidget);
      offer(h, PickedFile('sheet.xls', Uint8List(64)));
      await h.tap(find.byKey(AppKeys.firLoad));
      expect(find.textContaining('Save the sheet as CSV'), findsOneWidget);
      expect(h.demo.amp(host).firLoads, 0);
      expect(
        h.controller.eventLog.events.where((e) => e.code == ProblemCode.firFileInvalid),
        hasLength(2),
      );
    });

    testApp('read-back differs: problem at the spot and in the counter; Send again fixes it', (
      h,
    ) async {
      await openFir(h, ch: sub);
      final amp = h.demo.amp(host)..corruptNextFirLoads = 3;
      offer(h, csv('x.csv', average8));
      await h.tap(find.byKey(AppKeys.firLoad));
      await h.tap(find.byKey(AppKeys.firConfirm));
      await h.settle(const Duration(seconds: 4));
      expect(amp.firLoads, 3, reason: 'three attempts, all differ');
      expect(
        h.controller.problems.current.where((p) => p.code == ProblemCode.firReadbackDiffers),
        hasLength(1),
      );
      expect(find.byKey(AppKeys.firResend), findsOneWidget);
      // The panel shows what the amp holds now (read again after the failure).
      expect(find.text('x'), findsOneWidget);
      expect(h.device(host).firs[sub]!.filter!.taps[100], closeTo(0.25, 1e-6));
      expect(find.byKey(AppKeys.firResult), findsOneWidget);
      expect(find.textContaining('Loaded and read back'), findsNothing);
      await h.tap(find.byKey(AppKeys.firResend));
      await h.settle(const Duration(seconds: 3));
      expect(amp.firLoads, 4);
      expect(find.textContaining('Loaded and read back: matches'), findsOneWidget);
      expect(
        h.controller.problems.current.where((p) => p.code == ProblemCode.firReadbackDiffers),
        isEmpty,
        reason: 'clears itself once the FIR is right',
      );
    });

    testApp('remove resets to pass-through after a confirmation; restore loads it back', (h) async {
      await openFir(h);
      final amp = h.demo.amp(host);
      await h.tap(find.byKey(AppKeys.firRemove));
      expect(find.byKey(AppKeys.firDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.firConfirm));
      await h.settle(const Duration(seconds: 3));
      expect(amp.firs[top].isUnitImpulse, isTrue);
      expect(find.text('No FIR (pass-through)'), findsOneWidget);
      expect(find.textContaining('Removed and read back'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.firRestore));
      await h.tap(find.byKey(AppKeys.firConfirm));
      await h.settle(const Duration(seconds: 3));
      expect(amp.firs[top].name, 'Top LinPhase v2');
      expect(
        amp.firs[top].compareTo(DemoFleet.demoTopFir).matches,
        isTrue,
        reason: 'the previous taps, not only the name',
      );
    });

    testApp('EQ graph of an output carries the FIR curve and its state', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(host, top)));
      await h.tap(find.byKey(AppKeys.block('peq')));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.eqFirLegend), findsOneWidget);
      expect(find.text('··· FIR active · FIR latency 5.3 ms left out of phase'), findsOneWidget);
      final r = h.controller.eq.response(h.device(host), ChannelIo.output, top);
      expect(r.fir, isNotNull);
      expect(r.firActive, isTrue);
      // Sub L: pass-through FIR, nothing drawn.
      await h.tap(find.byKey(AppKeys.channelSelect(host, 'out1')));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.eqFirLegend), findsNothing);
    });
  });
}
