import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show OutlinedButton;
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/screens/channel_workspace_screen.dart';
import 'package:open_dsp_controller/ui/widgets/block_chain.dart';
import 'package:open_dsp_controller/ui/widgets/sync_parameter_field.dart';

import '../flows/flows.dart' show typeValue;
import '../support/app_harness.dart';

const older = '192.0.2.11';
const newer = '192.0.2.14';

DeviceParameter lim(ParameterKind k, int ch) => DeviceParameter.limiter(k, ch);

void main() {
  /// Opens output [ch] of [host] on [block].
  Future<void> open(AppHarness h, String host, int ch, ChainBlock block) async {
    await h.tap(find.byKey(AppKeys.openChannel(host, ch)));
    await h.tap(find.byKey(AppKeys.block(block.id)));
    expect(OpenDspApp.shellKey.currentState!.workspace!.block, block);
  }

  group('output chain (U5)', () {
    testApp('noise gate, limiter and output blocks; dynamic EQ hidden by default', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(older, 0)));
      for (final b in ['noisegate', 'limiter', 'output']) {
        expect(find.byKey(AppKeys.block(b)), findsOneWidget, reason: b);
      }
      expect(find.byKey(AppKeys.block('dynamiceq')), findsNothing);
      expect(
        ChainBlock.chainOf(const WorkspaceChannel.output(0)),
        orderedEquals([
          ChainBlock.matrix,
          ChainBlock.noiseGate,
          ChainBlock.hpLp,
          ChainBlock.peq,
          ChainBlock.fir,
          ChainBlock.limiter,
          ChainBlock.output,
        ]),
      );
      // Inputs have no gate (the device has one per output only).
      await h.tap(find.byKey(AppKeys.channelSelect(older, 'in1')));
      expect(find.byKey(AppKeys.block('noisegate')), findsNothing);
    });

    testApp('dynamic EQ shows on the newer platform with unconfirmed functions only', (h) async {
      await h.tap(find.byKey(AppKeys.openChannel(newer, 0)));
      expect(find.byKey(AppKeys.block('dynamiceq')), findsOneWidget);
      await h.tap(find.byKey(AppKeys.block('dynamiceq')));
      expect(find.byKey(AppKeys.deqPanel), findsOneWidget);
      // Attack of band 2: single command, read back.
      await typeValue(h, AppKeys.deqField(newer, 0, 'deqAttack', 1), '120');
      await h.settle(const Duration(seconds: 1));
      final p = DeviceParameter.deq(ParameterKind.deqAttack, 0, 1);
      expect(p.decode(h.demo.amp(newer).image), 120);
      expect(h.device(newer).stateOf(p), ParameterSyncState.confirmed);

      await h.tap(find.byKey(AppKeys.navOverview));
      await h.tap(find.byKey(AppKeys.openChannel(older, 0)));
      expect(find.byKey(AppKeys.block('dynamiceq')), findsNothing, reason: 'older platform');
    }, settings: const AppSettings(language: AppLanguage.english, showUnconfirmedFunctions: true));

    testApp('dynamic EQ switched on in the amp: warn block, problem, switch off (DECISIONS 4e)', (
      h,
    ) async {
      final bypass = DeviceParameter.deq(ParameterKind.deqBypass, 0);
      await h.tap(find.byKey(AppKeys.openChannel(newer, 0)));
      expect(find.byKey(AppKeys.block('dynamiceq')), findsNothing, reason: 'factory: off');
      // Something else (a file, other software) switched it on.
      unawaited(h.controller.fleet!.setParameter(newer, bypass, false));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.block('dynamiceq')), findsOneWidget);
      expect(find.text('on · unchecked'), findsOneWidget);
      expect(
        h.controller.problems.current.where((p) => p.problem.code == ProblemCode.chDeqActive),
        hasLength(1),
      );
      await h.tap(find.byKey(AppKeys.block('dynamiceq')));
      expect(find.byKey(AppKeys.deqWarn(newer, 0)), findsOneWidget);
      expect(find.byKey(AppKeys.deqPanel), findsNothing, reason: 'raw values only via settings');
      expect(find.text('on · effect not checked'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.deqTurnOff(newer, 0)));
      await h.settle(const Duration(seconds: 1));
      expect(bypass.decode(h.demo.amp(newer).image), isTrue);
      expect(find.byKey(AppKeys.block('dynamiceq')), findsNothing, reason: 'leaves the chain');
      expect(find.byKey(AppKeys.block('noisegate')), findsOneWidget);
      h.controller.problems.refresh();
      expect(
        h.controller.problems.current.where((p) => p.problem.code == ProblemCode.chDeqActive),
        isEmpty,
      );
    });
  });

  group('limiter panel', () {
    testApp('RMS threshold is written by the limiter engine and read back', (h) async {
      await open(h, older, 2, ChainBlock.limiter);
      await typeValue(h, AppKeys.limiterRmsThreshold(older, 2), '22,5');
      await h.settle(const Duration(seconds: 1));
      final amp = h.demo.amp(older);
      expect(lim(ParameterKind.rmsThreshold, 2).decode(amp.image), 22.5);
      expect(
        h.device(older).stateOf(lim(ParameterKind.rmsThreshold, 2)),
        ParameterSyncState.confirmed,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'RMS threshold, 22\.5 Vrms, confirmed$')),
        findsOneWidget,
      );
      // Peak hold and bypass.
      await typeValue(h, AppKeys.limiterPeakHold(older, 2), '50');
      await h.settle(const Duration(seconds: 1));
      expect(lim(ParameterKind.peakHold, 2).decode(amp.image), 50);
      await h.tap(find.byKey(AppKeys.limiterPeakActive(older, 2)));
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(lim(ParameterKind.peakBypass, 2).decode(amp.image), isTrue);
      // The older platform has no RMS auto.
      expect(find.byKey(AppKeys.limiterRmsAuto(older, 2)), findsNothing);
    });

    testApp('turning a limiter off asks with a red 2 s hold; on is instant', (h) async {
      await open(h, older, 2, ChainBlock.limiter);
      final amp = h.demo.amp(older);
      final bypass = lim(ParameterKind.rmsBypass, 2);
      expect(bypass.decode(amp.image), isFalse);
      await h.tap(find.byKey(AppKeys.limiterRmsActive(older, 2)));
      expect(find.byKey(AppKeys.limiterOffDialog), findsOneWidget);
      expect(find.textContaining('Then only the peak limiter limits'), findsOneWidget);
      // A short press does nothing; cancel keeps the limiter on.
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 600));
      expect(find.byKey(AppKeys.limiterOffDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqDangerCancel));
      await h.settle(const Duration(seconds: 1));
      expect(bypass.decode(amp.image), isFalse);
      // Held: off.
      await h.tap(find.byKey(AppKeys.limiterRmsActive(older, 2)));
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(bypass.decode(amp.image), isTrue);
      // On again: no question.
      await h.tap(find.byKey(AppKeys.limiterRmsActive(older, 2)));
      expect(find.byKey(AppKeys.limiterOffDialog), findsNothing);
      await h.settle(const Duration(seconds: 1));
      expect(bypass.decode(amp.image), isFalse);
    });

    testApp('calculator sets both thresholds and the speaker limit; above it asks', (h) async {
      await open(h, older, 2, ChainBlock.limiter);
      final amp = h.demo.amp(older);
      final rms = lim(ParameterKind.rmsThreshold, 2);
      final peak = lim(ParameterKind.peakThreshold, 2);
      // Program power is turned into continuous power: 400 W program at
      // 8 Ω = 200 W continuous -> 40 Vrms, 56.4 Vp.
      await h.tester.enterText(find.byKey(AppKeys.limiterCalcPower(older, 2)), '400');
      await h.tap(find.byKey(AppKeys.limiterCalcRating('program')));
      await h.tap(find.byKey(AppKeys.limiterCalcOhms(8)));
      expect(find.bySemanticsLabel('Calculated: 40.0 Vrms, 56.4 Vp'), findsOneWidget);
      // Nothing is sent before Apply.
      expect(rms.decode(amp.image), isNot(40.0));
      await h.tester.ensureVisible(find.byKey(AppKeys.limiterCalcApply(older, 2)));
      await h.tap(find.byKey(AppKeys.limiterCalcApply(older, 2)));
      await h.settle(const Duration(seconds: 1));
      expect(rms.decode(amp.image), 40.0);
      expect(peak.decode(amp.image), closeTo(56.4, 0.01));
      expect(
        h.controller.speakerPresets.speakerLimitOf(older, 2),
        const SpeakerLimit(
          rmsVrms: 40,
          peakVp: 56.4,
          watts: 400,
          ohms: 8,
          rating: PowerRating.program,
        ),
      );
      expect(h.controller.show!.dirty, isTrue);
      expect(h.controller.show!.ampOf(older)!.speakerLimits[2]?.rmsVrms, 40);

      // Lowering and raising up to the limit: no question.
      await h.tester.ensureVisible(find.byKey(AppKeys.limiterRmsThreshold(older, 2)));
      await typeValue(h, AppKeys.limiterRmsThreshold(older, 2), '35');
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.limiterRaiseDialog), findsNothing);
      expect(rms.decode(amp.image), 35.0);
      await typeValue(h, AppKeys.limiterRmsThreshold(older, 2), '40');
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.limiterRaiseDialog), findsNothing);
      expect(rms.decode(amp.image), 40.0);
      // Above it: level 3 with the consequence in watts and percent.
      await typeValue(h, AppKeys.limiterRmsThreshold(older, 2), '50');
      await h.settle(const Duration(milliseconds: 300));
      expect(find.byKey(AppKeys.limiterRaiseDialog), findsOneWidget);
      expect(find.textContaining('50.0 Vrms is about 310 W, roughly 55 %'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqDangerCancel));
      await h.settle(const Duration(seconds: 1));
      expect(rms.decode(amp.image), 40.0);
      await typeValue(h, AppKeys.limiterRmsThreshold(older, 2), '50');
      await h.settle(const Duration(milliseconds: 300));
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 1));
      expect(rms.decode(amp.image), 50.0);
      // The peak threshold has its own limit.
      await h.tester.ensureVisible(find.byKey(AppKeys.limiterPeakThreshold(older, 2)));
      await typeValue(h, AppKeys.limiterPeakThreshold(older, 2), '70');
      await h.settle(const Duration(milliseconds: 300));
      expect(find.byKey(AppKeys.limiterRaiseDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.eqDangerCancel));
      await h.settle(const Duration(seconds: 1));
      expect(peak.decode(amp.image), closeTo(56.4, 0.01));
    });

    testApp('newer platform: RMS auto sets 16 ms / 16 and locks both fields', (h) async {
      await open(h, newer, 1, ChainBlock.limiter);
      final amp = h.demo.amp(newer);
      expect(lim(ParameterKind.rmsAuto, 1).decode(amp.image), isFalse);
      await h.tap(find.byKey(AppKeys.limiterRmsAuto(newer, 1)));
      await h.settle(const Duration(seconds: 1));
      expect(lim(ParameterKind.rmsAuto, 1).decode(amp.image), isTrue);
      expect(lim(ParameterKind.rmsAttack, 1).decode(amp.image), LimiterTarget.autoAttackMs);
      expect(lim(ParameterKind.rmsRelease, 1).decode(amp.image), LimiterTarget.autoRelease);
      expect(find.byKey(AppKeys.limiterAutoNote(newer, 1)), findsOneWidget);
      expect(
        h.tester.widget<SyncParameterField>(find.byKey(AppKeys.limiterRmsAttack(newer, 1))).enabled,
        isFalse,
      );
      // Off again: the fields can be edited.
      await h.tap(find.byKey(AppKeys.limiterRmsAuto(newer, 1)));
      await h.settle(const Duration(seconds: 1));
      expect(lim(ParameterKind.rmsAuto, 1).decode(amp.image), isFalse);
      await typeValue(h, AppKeys.limiterRmsRelease(newer, 1), '4');
      await h.settle(const Duration(seconds: 1));
      expect(lim(ParameterKind.rmsRelease, 1).decode(amp.image), 4);
    });

    testApp('unverified peak: write again, or confirm after measuring', (h) async {
      final d = h.device(older);
      expect(d.onlyPeakUnverified, isFalse);
      d.parameters!.markPeakUnverified([0, 1], 'test');
      await open(h, older, 0, ChainBlock.limiter);
      expect(find.byKey(AppKeys.peakUnverified(older, 0)), findsOneWidget);
      // Nothing differs from what was sent, so nothing says "differs".
      expect(d.onlyPeakUnverified, isTrue);
      final amp = h.demo.amp(older);
      final before = amp.applied.length;
      await h.tap(find.byKey(AppKeys.peakWriteAgain(older, 0)));
      await h.settle(const Duration(seconds: 1));
      expect(amp.applied.length, greaterThan(before), reason: 'threshold sent again');
      expect(d.stateOf(lim(ParameterKind.peakThreshold, 0)), ParameterSyncState.confirmed);
      expect(find.byKey(AppKeys.peakUnverified(older, 0)), findsNothing);

      await h.tap(find.byKey(AppKeys.channelSelect(older, 'out2')));
      final sent = amp.applied.length;
      await h.tap(find.byKey(AppKeys.peakMeasured(older, 1)));
      expect(amp.applied.length, sent, reason: 'nothing is sent');
      expect(d.stateOf(lim(ParameterKind.peakThreshold, 1)), ParameterSyncState.confirmed);
    });

    testApp('limiter reduction shows in the panel and in the channel bar', (h) async {
      // Demo amp 1, Sub L: RMS threshold 7 V below its level.
      await open(h, older, 0, ChainBlock.limiter);
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.channelBarLimiting(older, 0)), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Gain reduction, −1\.\d dB, limiting$')),
        findsOneWidget,
      );
      // Out 3 is not limiting.
      await h.tap(find.byKey(AppKeys.channelSelect(older, 'out3')));
      await h.settle(const Duration(seconds: 1));
      expect(find.byKey(AppKeys.channelBarLimiting(older, 2)), findsNothing);
    });
  });

  group('gate page (design v4, DECISIONS 4a)', () {
    testApp('older platform: on/off only, threshold fixed', (h) async {
      await open(h, older, 2, ChainBlock.noiseGate);
      final amp = h.demo.amp(older);
      final gate = DeviceParameter.noiseGate(2);
      expect(gate.decode(amp.image), isTrue);
      expect(find.byKey(AppKeys.noiseGateThreshold(older, 2)), findsNothing);
      expect(find.byKey(AppKeys.noiseGateSlider(older, 2)), findsNothing);
      expect(find.byKey(AppKeys.noiseGateFixed(older, 2)), findsOneWidget);
      // A top (no low-pass): no sub hint.
      expect(find.byKey(AppKeys.gateSubHint(older, 2)), findsNothing);
      await h.tap(find.byKey(AppKeys.noiseGate(older, 2)));
      await h.settle(const Duration(seconds: 1));
      expect(gate.decode(amp.image), isFalse);
      await h.tester.ensureVisible(find.byKey(AppKeys.noiseGate(older, 2)));
      await h.settle(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel(RegExp(r'^Out 3 Gate, off, confirmed$')), findsOneWidget);
    });

    testApp('newer platform: threshold in dB (single command 87)', (h) async {
      await open(h, newer, 0, ChainBlock.noiseGate);
      await typeValue(h, AppKeys.noiseGateThreshold(newer, 0), '-60');
      await h.settle(const Duration(seconds: 1));
      final p = DeviceParameter.noiseGateThreshold(0);
      expect(p.decode(h.demo.amp(newer).image), -60);
      expect(h.device(newer).stateOf(p), ParameterSyncState.confirmed);
      expect(find.byKey(AppKeys.noiseGateSlider(newer, 0)), findsOneWidget);
      expect(find.byKey(AppKeys.noiseGateFixed(newer, 0)), findsNothing);
    });

    testApp('sub with the gate on: hint, "Gate ausschalten" switches it off (undo)', (h) async {
      // Sub L of the first amp: low-pass 100 Hz, gate off in the demo.
      await open(h, older, 0, ChainBlock.noiseGate);
      expect(find.byKey(AppKeys.gateSubHint(older, 0)), findsNothing);
      await h.tap(find.byKey(AppKeys.noiseGate(older, 0)));
      await h.settle(const Duration(seconds: 1));
      final gate = DeviceParameter.noiseGate(0);
      final amp = h.demo.amp(older);
      expect(gate.decode(amp.image), isTrue);
      expect(find.byKey(AppKeys.gateSubHint(older, 0)), findsOneWidget);
      expect(find.textContaining('100 Hz'), findsWidgets);
      await h.tap(find.byKey(AppKeys.gateTurnOff(older, 0)));
      await h.settle(const Duration(seconds: 1));
      expect(gate.decode(amp.image), isFalse);
      expect(find.byKey(AppKeys.gateSubHint(older, 0)), findsNothing);
      // One undo step back to on.
      await h.tap(find.byKey(AppKeys.undo));
      await h.settle(const Duration(seconds: 1));
      expect(gate.decode(amp.image), isTrue);
    });
  });

  group('output page (design v4, DECISIONS 4g)', () {
    testApp('70 V asks with a red 2 s hold; the older amp writes it by full transfer', (h) async {
      await open(h, older, 3, ChainBlock.output);
      final amp = h.demo.amp(older);
      final mode = DeviceParameter.outputMode(3);
      expect(mode.decode(amp.image), 0);
      await h.tap(find.byKey(AppKeys.outputModeItem(older, 3, OutputMode.line70V.code)));
      expect(find.byKey(AppKeys.outputModeDialog), findsOneWidget);
      expect(find.textContaining('is only for distributed-line speakers'), findsOneWidget);
      expect(find.textContaining('sound of all outputs can drop'), findsOneWidget);
      // A short press does nothing.
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 600));
      expect(mode.decode(amp.image), 0);
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 3));
      expect(mode.decode(amp.image), OutputMode.line70V.code);
      expect(h.device(older).stateOf(mode), ParameterSyncState.confirmed);
      expect(find.byKey(AppKeys.outputModeResult(older, 3)), findsOneWidget);
    });

    testApp('cancel sends nothing; back to Low-Z asks too; load is written', (h) async {
      await open(h, newer, 2, ChainBlock.output);
      final amp = h.demo.amp(newer);
      final sent = amp.applied.length;
      // 100 V: greyed, this amp's maximum is below it.
      await h.tap(find.byKey(AppKeys.outputModeItem(newer, 2, OutputMode.line100V.code)));
      expect(find.byKey(AppKeys.outputModeDialog), findsNothing);
      await h.tap(find.byKey(AppKeys.outputModeItem(newer, 2, OutputMode.line70V.code)));
      await h.tap(find.byKey(AppKeys.eqDangerCancel));
      expect(amp.applied.length, sent);
      expect(DeviceParameter.outputMode(2).decode(amp.image), 0);

      await h.tap(find.byKey(AppKeys.outputModeItem(newer, 2, OutputMode.line70V.code)));
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 2));
      expect(DeviceParameter.outputMode(2).decode(amp.image), OutputMode.line70V.code);

      await h.tap(find.byKey(AppKeys.outputModeItem(newer, 2, OutputMode.lowZ.code)));
      expect(find.byKey(AppKeys.outputModeDialog), findsOneWidget);
      expect(find.textContaining('Low-Z is for normal speakers'), findsOneWidget);
      await h.hold(find.byKey(AppKeys.eqDangerHold), const Duration(milliseconds: 2200));
      await h.settle(const Duration(seconds: 2));
      expect(DeviceParameter.outputMode(2).decode(amp.image), OutputMode.lowZ.code);

      await typeValue(h, AppKeys.outputLoad(newer, 2), '6');
      await h.settle(const Duration(seconds: 1));
      expect(DeviceParameter.load(2).decode(amp.image), 6.0);
      expect(find.byKey(AppKeys.outputCondition(newer, 2)), findsOneWidget);
      expect(find.byKey(AppKeys.bridgeState(newer, 1)), findsOneWidget);
    });
  });

  group('device page', () {
    testApp('older platform: rotary lock and standby (2 s hold), no identify', (h) async {
      await h.openAmpPage(older);
      await h.tap(find.byKey(AppKeys.deviceSelect(older)));
      expect(OpenDspApp.shellKey.currentState!.devicePage, isTrue);
      expect(find.byKey(AppKeys.devicePanel(older)), findsOneWidget);
      // Firmware 1.19 functions stay visible, greyed.
      expect(h.tester.widget<OutlinedButton>(find.byKey(AppKeys.identify(older))).enabled, isFalse);
      expect(find.byKey(AppKeys.deviceSerial(older)), findsNothing);
      final amp = h.demo.amp(older);
      // Rotary lock: single command 17 on this platform too (E2, E2E-3).
      final lockBefore = DeviceParameter.rotaryLock.decode(amp.image) as bool;
      await h.tap(find.byKey(AppKeys.rotaryLock(older)));
      await h.settle(const Duration(seconds: 3));
      expect(DeviceParameter.rotaryLock.decode(amp.image), !lockBefore);
      // Standby: always a 2 s hold (DECISIONS 5), the outputs with signal
      // named.
      await h.tap(find.byKey(AppKeys.deviceStandby(older)));
      expect(find.byKey(AppKeys.standbyDialog), findsOneWidget);
      expect(find.textContaining('Affected: Sub L'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.standbyHold));
      expect(DeviceParameter.standby.decode(amp.image), isFalse, reason: 'a tap is not a hold');
      await h.hold(find.byKey(AppKeys.standbyHold), const Duration(milliseconds: 2100));
      await h.settle(const Duration(seconds: 1));
      expect(DeviceParameter.standby.decode(amp.image), isTrue);
      // Ending standby asks the same way.
      await h.tap(find.byKey(AppKeys.deviceStandby(older)));
      expect(find.text('Hold 2 s: end standby'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.standbyCancel));
      expect(DeviceParameter.standby.decode(amp.image), isTrue);
      // A channel goes back to the channel page.
      await h.tap(find.byKey(AppKeys.channelSelect(older, 'out1')));
      expect(OpenDspApp.shellKey.currentState!.devicePage, isFalse);
      expect(find.byKey(AppKeys.devicePanel(older)), findsNothing);
    });

    testApp('newer platform: name in the amp, verified; invalid names not sent', (h) async {
      final amp = h.demo.amp(newer);
      await h.openAmpPage(newer);
      await h.tap(find.byKey(AppKeys.deviceSelect(newer)));
      await h.settle(const Duration(seconds: 1));
      expect(find.text('Amp · $newer'), findsOneWidget, reason: 'header without class');
      final field = find.byKey(AppKeys.ampCustomerName(newer));
      await h.tester.enterText(field, 'Bühne');
      await h.tester.testTextInput.receiveAction(TextInputAction.done);
      await h.settle(const Duration(seconds: 1));
      expect(find.textContaining('At most 32 characters'), findsOneWidget);
      expect(String.fromCharCodes(amp.customerName.takeWhile((b) => b != 0 && b != 0xFF)), '');
      await h.tester.enterText(field, 'FOH-RACK-1');
      await h.tester.testTextInput.receiveAction(TextInputAction.done);
      await h.settle(const Duration(seconds: 2));
      expect(String.fromCharCodes(amp.customerName.takeWhile((b) => b != 0)), 'FOH-RACK-1');
      expect(h.device(newer).customerName, 'FOH-RACK-1', reason: 'read back');
      expect(find.byKey(AppKeys.devicePanel(newer)), findsOneWidget);
    });

    testApp('newer platform: identify with auto-off, serial and run time', (h) async {
      final amp = h.demo.amp(newer);
      amp.serial = 'SN-TEST-0001';
      await h.openAmpPage(newer);
      await h.tap(find.byKey(AppKeys.deviceSelect(newer)));
      await h.settle(const Duration(seconds: 1));
      expect(find.text('SN-TEST-0001'), findsOneWidget);
      expect(find.text('2 h'), findsOneWidget);
      await h.tap(find.byKey(AppKeys.identify(newer)));
      await h.settle(const Duration(seconds: 1));
      expect(amp.identify, isTrue);
      expect(h.device(newer).identify, isTrue);
      expect(
        h.tester.widget<Text>(find.byKey(AppKeys.identifyState(newer))).data,
        'blinking · off after 30 s',
      );
      await h.settle(const Duration(seconds: 31));
      expect(amp.identify, isFalse, reason: 'auto-off');
      expect(h.device(newer).identify, isFalse);
      // Turned on and off by hand.
      await h.tap(find.byKey(AppKeys.identify(newer)));
      await h.settle(const Duration(seconds: 1));
      await h.tap(find.byKey(AppKeys.identify(newer)));
      await h.settle(const Duration(seconds: 1));
      expect(amp.identify, isFalse);
    });
  });
}
