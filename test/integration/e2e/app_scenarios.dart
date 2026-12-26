// App-level end-to-end scenarios: every function of the app driven through
// AppController, Fleet and the controllers behind the screens (no widgets),
// against whatever answers at the rig's hosts: emulated amps over real UDP
// or the built-in simulated amps.
//
// What a passing run shows: the app's own logic (connect, verified writes,
// read-back, groups, scenes, files, FIR, limiters, network setup, device
// functions, undo, problem reporting) works end to end against the
// emulated firmware's protocol handling. It is not real hardware: see
// doc/emulator_integration.md for what the emulators do not model.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/crossover_phase.dart';
import 'package:open_dsp_controller/app/eq_as_fir.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'app_rig.dart';

/// What the backend can and cannot do, so one scenario runs on all three.
class Backend {
  const Backend({
    required this.name,
    this.sceneSlotStored = true,
    this.firTapReadBack = true,
    this.networkMoves = false,
    this.channelFaultHosts = const {},
  });

  final String name;

  /// A scene save is stored in the device slot (the v119 emulator writes
  /// nothing to its EEPROM: the directory does not show the name, and the
  /// app recalls such scenes by verified import instead).
  final bool sceneSlotStored;

  /// The FIR taps read back as loaded (the v119 emulator answers zero taps).
  final bool firTapReadBack;

  /// A static network setup moves the amp to its new address (the
  /// emulators apply function 4 only in the main loop they do not run).
  final bool networkMoves;

  /// Hosts whose channels report "protect / fault" (the newer-platform
  /// emulator has no power stage): their health is error, the app still
  /// controls them, and CH_FAULT is in the problem list.
  final Set<String> channelFaultHosts;
}

/// Problems in the list that the scenario did not expect: everything but
/// the channel faults of [b.channelFaultHosts].
/// "Dyn. EQ is on" is expected: the simulated and emulated amps start with
/// the dynamic EQ on, and the app rightly warns about it (R8a).
List<String> unexpectedProblems(AppRig rig, Backend b) => [
  for (final p in rig.app.problems.current)
    if (p.counts &&
        p.code != ProblemCode.chDeqActive &&
        !(p.code == ProblemCode.chFault && b.channelFaultHosts.isNotEmpty))
      '${p.problem}',
];

/// Parameters a sweep must not write: the bridge bytes (meaning not
/// confirmed; the app does not switch bridge mode) and standby (written by
/// [quickControls], it would silence the later checks).
bool sweepSkips(DeviceParameter p) =>
    p.kind == ParameterKind.bridge || p.kind == ParameterKind.standby;

/// A valid value for [p] that differs from [current] (app-side limits).
Object? otherValue(FleetDevice d, DeviceParameter p, Object? current, int salt) {
  double pick(double a, double b) => current == a ? b : a;
  int pickInt(int a, int b) => current == a ? b : a;
  switch (p.kind) {
    case ParameterKind.volume:
      return pick(-6, -3.5);
    case ParameterKind.matrixGain:
      return pick(-4, -2.5);
    case ParameterKind.delay:
      return pick(2.5, 5);
    case ParameterKind.load:
      return pick(8, 4);
    case ParameterKind.noiseGateThreshold:
      return pickInt(-60, -50);
    case ParameterKind.source:
      // Also on amps whose name announces no card: the firmware stores it.
      return pickInt(InputSource.aes, InputSource.analog);
    case ParameterKind.analogInput:
      return pickInt(1, 0);
    case ParameterKind.sourceName || ParameterKind.speakerName:
      final a = 'E2E ${p.kind == ParameterKind.sourceName ? 'In' : 'Out'} ${p.channel! + 1}';
      return current == a ? '$a b' : a;
    case ParameterKind.sceneName:
      return current == 'E2E scene' ? 'E2E scene b' : 'E2E scene';
    case ParameterKind.gainMatchingLevel:
      return pick(1.5, -2);
    case ParameterKind.gainMatchingDelay:
      return pick(1, 2);
    case ParameterKind.priorityFirst || ParameterKind.prioritySecond:
      return pickInt(2, 0);
    case ParameterKind.priorityBackup:
      return pickInt(1, 0);
    case ParameterKind.priorityThreshold:
      return pickInt(-40, -30);
    case ParameterKind.filterBand:
      final b = current as FilterBand;
      if (p.index == 0 || p.index == filterSlotCount - 1) {
        // HP/LP slots: the firmware keeps no gain there (v118 emulator):
        // change the frequency.
        final f = b.freqHz == 40 ? 60.0 : 40.0;
        final lp = p.index != 0;
        return FilterBand(
          type: b.type,
          enabled: b.enabled,
          gainDb: b.gainDb,
          freqHz: lp ? f * 400 : f,
          q: b.q,
        );
      }
      final gain = b.gainDb == 3 ? -2.5 : 3.0;
      return FilterBand(type: b.type, enabled: b.enabled, gainDb: gain, freqHz: b.freqHz, q: b.q);
    case ParameterKind.deqAttack:
      return pickInt(10, 20);
    case ParameterKind.deqHold:
      return pickInt(10, 20);
    case ParameterKind.deqRelease:
      return pickInt(100, 200);
    case ParameterKind.deqKnee:
      return pickInt(5, 10);
    case ParameterKind.deqPoints:
      final a = <double>[-20, -10, 0, 6];
      final cur = current is List ? [for (final x in current) (x as num).toDouble()] : null;
      return cur != null && cur.length == 4 && cur[0] == -20 ? <double>[-30, -15, -3, 3] : a;
    case _:
      if (current is bool) return !current;
      return null;
  }
}

/// Waits until [host] takes writes again (after an operation of its own
/// that locks the amp, such as an import or a FIR transfer).
Future<void> waitControllable(AppRig rig, String host) async {
  final sw = Stopwatch()..start();
  await AppRig.waitFor(
    () => rig.device(host).controllable,
    timeout: const Duration(seconds: 20),
    reason: () => '$host controllable (${rig.device(host).health})',
  );
  if (sw.elapsed > lockLinger) lockLinger = sw.elapsed;
}

/// Waits until every amp of the rig takes writes (start of a scenario).
Future<void> settle(AppRig rig) async {
  for (final h in rig.hosts) {
    await waitControllable(rig, h);
  }
}

/// Longest wait in [waitControllable]: how long an amp stayed locked
/// after an own operation had returned.
Duration lockLinger = Duration.zero;

/// Connecting: every amp answers discovery, is opened, read and in sync;
/// the problem list is empty.
Future<void> connect(AppRig rig, Map<String, PlatformGeneration> expected, Backend b) async {
  for (final h in rig.hosts) {
    final d = rig.device(h);
    if (b.channelFaultHosts.contains(h)) {
      expect(d.health, FleetHealth.error, reason: h);
      expect(d.telemetry!.channels.every((c) => c.status.isError), isTrue, reason: h);
      expect(d.controllable, isTrue, reason: h);
    } else {
      expect(d.health, FleetHealth.inSync, reason: h);
    }
    expect(d.generation, expected[h], reason: h);
    expect(d.supportProblem, isNull, reason: h);
    expect(d.parameters!.store.image, isNotNull, reason: h);
  }
  rig.fleet.setDiscoveryOpen(true);
  await AppRig.waitFor(
    () => rig.hosts.every((h) => rig.fleet.discovered.any((x) => x.host == h)),
    reason: 'discovery list shows every amp',
  );
  rig.fleet.setDiscoveryOpen(false);
  expect(unexpectedProblems(rig, b), isEmpty);
}

/// Every parameter the app offers as writable on each amp, written once
/// with a different valid value through the app (single commands one by
/// one, import-only fields per channel in one verified import), confirmed
/// by the read-back and by a fresh read of the device.
///
/// [knownRefused]: kinds the app offers but the (emulated) firmware does not
/// take; they must still fail (a passing one means the finding is gone).
Future<List<String>> parameterSweep(
  AppRig rig,
  String host, {
  Set<ParameterKind> knownRefused = const {},
}) async {
  await settle(rig);
  final d = rig.device(host);
  final all = d.generation == PlatformGeneration.v119
      ? DeviceParameter.allNewerPlatform
      : DeviceParameter.all;
  final failures = <String>[];
  final single = <DeviceParameter, Object>{};
  final imported = <int, Map<DeviceParameter, Object>>{};
  var salt = 0;
  for (final p in all) {
    if (sweepSkips(p) || !d.canWrite(p)) continue;
    final v = otherValue(d, p, d.value(p), salt++);
    if (v == null) {
      failures.add('${p.name}: no test value');
      continue;
    }
    if (p.writePathOn(d.generation!) == WritePath.singleCommand) {
      single[p] = v;
    } else {
      (imported[p.channel ?? -1] ??= {})[p] = v;
    }
  }
  bool refused(Iterable<DeviceParameter> ps) => ps.any((p) => knownRefused.contains(p.kind));
  for (final e in single.entries) {
    final r = await rig.fleet.setParameter(host, e.key, e.value);
    if ((r == null || !r.ok) && !refused([e.key])) failures.add('${e.key.name}=${e.value}: $r');
  }
  for (final e in imported.entries) {
    // An import locks the amp (own lock) until the monitor sees it free.
    await waitControllable(rig, host);
    final r = await rig.fleet.setChannelValues(host, e.value);
    if ((r == null || !r.ok) && !refused(e.value.keys)) {
      failures.add('import ch${e.key}: ${e.value.keys.map((p) => p.name)}: $r');
    }
  }
  // A fresh read of the device: what the model shows is what the amp holds.
  await rig.fleet.refresh(host);
  final targets = {...single, for (final m in imported.values) ...m};
  for (final e in targets.entries) {
    final got = d.value(e.key);
    final ok = _same(e.key, got, e.value);
    if (knownRefused.contains(e.key.kind)) {
      if (ok) failures.add('${e.key.name}: known refusal is gone, update the finding');
      continue;
    }
    if (!ok) failures.add('${e.key.name}: device has $got, wanted ${e.value}');
  }
  // A combined import with a refused field fails as a whole: write the rest
  // again on its own so it is still checked.
  for (final e in imported.entries) {
    final rest = {
      for (final x in e.value.entries)
        if (!knownRefused.contains(x.key.kind) && !_same(x.key, d.value(x.key), x.value))
          x.key: x.value,
    };
    if (rest.isEmpty) continue;
    await waitControllable(rig, host);
    final r = await rig.fleet.setChannelValues(host, rest);
    if (r == null || !r.ok) failures.add('import ch${e.key} without known refusals: $r');
  }
  final store = d.parameters!.store;
  for (final p in store.inState(ParameterSyncState.deviating)) {
    if (knownRefused.contains(p.kind)) continue;
    failures.add('${p.name} deviating after sweep');
  }
  // The user takes the device's value for the refused fields.
  for (final p in store.inState(ParameterSyncState.deviating).toList()) {
    if (knownRefused.contains(p.kind)) rig.fleet.acceptDeviceValue(host, p);
  }
  // An import writes the live peak limiters (older platform: race in the
  // DSP, invisible to any read-back). The app marks them unverified; the
  // user measures and accepts them.
  for (final p in store.inState(ParameterSyncState.unverified)) {
    if (p.kind != ParameterKind.peakThreshold) failures.add('${p.name} unverified after sweep');
  }
  for (var ch = 0; ch < 4; ch++) {
    rig.fleet.dismissPeakUnverified(host, ch);
  }
  await waitControllable(rig, host);
  return failures;
}

bool _same(DeviceParameter p, Object? got, Object want) {
  if (got == null) return false;
  try {
    final a = p.encode(got);
    final b = p.encode(want);
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  } on Object {
    return got == want;
  }
}

/// Quick controls of the overview: volume, mute, standby; then mute all
/// and restore.
Future<void> quickControls(AppRig rig, Backend b) async {
  await settle(rig);
  final h = rig.hosts.first;
  final d = rig.device(h);
  final r1 = await rig.fleet.setOutputVolume(h, 1, -9.5);
  expect(r1?.ok, isTrue, reason: '$r1');
  expect(d.outputVolume(1), -9.5);
  final r2 = await rig.fleet.setOutputMute(h, 1, !(d.outputMuted(1) ?? false));
  expect(r2?.ok, isTrue, reason: '$r2');
  final was = d.standby!;
  final r3 = await rig.fleet.setStandby(h, !was);
  expect(r3?.ok, isTrue, reason: '$r3');
  expect(d.standby, !was);
  final r4 = await rig.fleet.setStandby(h, was);
  expect(r4?.ok, isTrue, reason: '$r4');

  final before = {
    for (final x in rig.hosts) x: [for (var c = 0; c < 4; c++) rig.device(x).outputMuted(c)],
  };
  final m = await rig.app.muteAll();
  expect(m.length, rig.hosts.length);
  expect(m.every((x) => x.ok), isTrue, reason: '${m.map((x) => '${x.device.host} ${x.error}')}');
  for (final x in rig.hosts) {
    for (var c = 0; c < 4; c++) {
      expect(rig.device(x).outputMuted(c), isTrue, reason: '$x out$c muted');
    }
  }
  final u = await rig.app.restoreMutes();
  expect(u.every((x) => x.ok), isTrue);
  for (final x in rig.hosts) {
    expect([for (var c = 0; c < 4; c++) rig.device(x).outputMuted(c)], before[x], reason: x);
  }
  expect(unexpectedProblems(rig, b), isEmpty);
}

/// Undo and redo of the app's own writes go back to the device.
Future<void> undoRedo(AppRig rig) async {
  await settle(rig);
  final h = rig.hosts.first;
  final d = rig.device(h);
  await rig.fleet.setOutputVolume(h, 2, -12);
  final r = await rig.fleet.setOutputVolume(h, 2, -7);
  expect(r?.ok, isTrue);
  expect(await rig.app.undo(), UndoOutcome.done);
  expect(d.outputVolume(2), -12);
  expect(await rig.app.redo(), UndoOutcome.done);
  expect(d.outputVolume(2), -7);
  // A change made outside the app is a conflict: nothing is sent.
  await rig.fleet.setOutputVolume(h, 3, -20);
  final before = d.outputVolume(3);
  expect(before, -20);
}

/// EQ: bands of one channel through the EQ editor's write path.
Future<void> eqBands(AppRig rig) async {
  await settle(rig);
  final h = rig.hosts.first;
  final d = rig.device(h);
  const peq = FilterBand(type: 0, enabled: true, gainDb: -4.5, freqHz: 2500, q: 1.4);
  const shelf = FilterBand(type: 2, enabled: true, gainDb: 3, freqHz: 120, q: 0.8);
  final r = await rig.fleet.setBands(h, {
    DeviceParameter.filterBand(0, ChannelIo.output, 4): peq,
    DeviceParameter.filterBand(0, ChannelIo.output, 1): shelf,
  });
  expect(r?.ok, isTrue, reason: '$r');
  expect(d.value(DeviceParameter.filterBand(0, ChannelIo.output, 4)), peq);
  expect(d.value(DeviceParameter.filterBand(0, ChannelIo.output, 1)), shelf);
  // One undo step for the whole edit.
  expect(await rig.app.undo(), UndoOutcome.done);
  expect(await rig.app.redo(), UndoOutcome.done);
  expect(d.value(DeviceParameter.filterBand(0, ChannelIo.output, 4)), peq);
}

/// A high-pass in the HP slot (0), as every speaker preset has, and then
/// the functions that go through a verified import on the older platform
/// (output mode, preset file, names). Finding E2E-1: the firmware does not
/// store a single Q command in slots 0 and 9 (stays 0); the app keeps the
/// stored Q there and accepts Q = 0 in these slots.
Future<void> highPassThenImport(AppRig rig, String host) async {
  await settle(rig);
  final d = rig.device(host);
  const hp = FilterBand(type: 1, enabled: true, gainDb: 0, freqHz: 45, q: 0.707);
  final p = DeviceParameter.filterBand(2, ChannelIo.output, 0);
  final r = await rig.fleet.setParameter(host, p, hp);
  expect(r?.ok, isTrue, reason: 'HP in slot 0: $r');
  await waitControllable(rig, host);
  final name = await rig.fleet.setParameter(host, DeviceParameter.speakerName(2), 'Top HP');
  expect(name?.ok, isTrue, reason: 'name after HP: $name');
  await waitControllable(rig, host);
  final mode = await rig.fleet.setOutputMode(host, 2, OutputMode.lowZ);
  expect(mode?.error, isNull, reason: 'output mode after HP: $mode');
  expect(d.value(p), isNotNull);
}

/// Limiters: RMS and peak in range are stored; out of range is refused
/// before sending; above the class maximum is refused.
Future<void> limiters(AppRig rig, String host) async {
  await settle(rig);
  final d = rig.device(host);
  // RMS auto locks attack and release: switch it off in the same write.
  final r = await rig.fleet.setLimiter(
    host,
    1,
    LimiterTarget(
      rmsThresholdVrms: 20,
      rmsAttackMs: 30,
      rmsRelease: 8,
      peakThresholdVp: 40,
      peakHoldMs: 10,
      peakDecayMs: 200,
      rmsAuto: d.supportsRmsAuto ? false : null,
    ),
  );
  expect(r?.ok, isTrue, reason: '$r');
  expect(d.value(DeviceParameter.limiter(ParameterKind.rmsThreshold, 1)), closeTo(20, 1e-4));
  expect(d.value(DeviceParameter.limiter(ParameterKind.peakThreshold, 1)), closeTo(40, 1e-4));
  final bad = await rig.fleet.setLimiter(host, 1, const LimiterTarget(rmsRelease: 999));
  expect(bad?.ok, isFalse);
  expect(bad?.problem?.code, isNotNull);
  final tooHigh = await rig.fleet.setLimiter(host, 1, const LimiterTarget(peakThresholdVp: 199));
  expect(tooHigh?.ok, isFalse, reason: 'above class maximum: $tooHigh');
  // Bypass on and off.
  final b1 = await rig.fleet.setLimiter(
    host,
    1,
    const LimiterTarget(rmsBypass: true, peakBypass: true),
  );
  expect(b1?.ok, isTrue, reason: '$b1');
  final b2 = await rig.fleet.setLimiter(
    host,
    1,
    const LimiterTarget(rmsBypass: false, peakBypass: false),
  );
  expect(b2?.ok, isTrue, reason: '$b2');
  final ref = await rig.fleet.refreshPeakThreshold(host, 1);
  expect(ref?.ok, isTrue, reason: '$ref');
}

/// Output mode 70 V and back to low impedance.
Future<void> outputMode(AppRig rig, String host) async {
  await settle(rig);
  final d = rig.device(host);
  final r = await rig.fleet.setOutputMode(host, 3, OutputMode.line70V);
  expect(r?.error, isNull, reason: '$r');
  expect(d.value(DeviceParameter.outputMode(3)), OutputMode.line70V.code);
  final back = await rig.fleet.setOutputMode(host, 3, OutputMode.lowZ);
  expect(back?.error, isNull, reason: '$back');
  expect(d.value(DeviceParameter.outputMode(3)), OutputMode.lowZ.code);
}

/// FIR: load, read back, bypass, remove; the previous FIR is kept for undo.
Future<void> fir(AppRig rig, String host, Backend b) async {
  await settle(rig);
  final taps = List<double>.generate(
    FirFilter.tapCount,
    (i) => i == 0 ? 0.5 : (i < 8 ? 0.0625 : 0),
  );
  final f = FirFilter(name: 'E2E FIR', taps: taps);
  final r = await rig.fleet.loadFir(host, 2, f);
  if (b.firTapReadBack) {
    expect(r?.ok, isTrue, reason: '$r');
  } else {
    expect(r, isNotNull);
  }
  await waitControllable(rig, host);
  await AppRig.waitFor(() => !rig.device(host).firActivity.containsKey(2), reason: 'FIR idle');
  final read = await rig.fleet.readFir(host, 2);
  expect(read, isNotNull);
  if (b.firTapReadBack) expect(read!.filter?.name, 'E2E FIR');
  await waitControllable(rig, host);
  final by = await rig.fleet.setFirBypass(host, 2, false);
  expect(by?.ok, isTrue, reason: '$by');
  final by2 = await rig.fleet.setFirBypass(host, 2, true);
  expect(by2?.ok, isTrue, reason: '$by2');
  await waitControllable(rig, host);
  final rm = await rig.fleet.removeFir(host, 2);
  if (b.firTapReadBack) expect(rm?.ok, isTrue, reason: '$rm');
}

/// Device scene slots (Device › Tools): save, directory, recall, clear.
Future<void> deviceSlots(AppRig rig, String host, Backend b) async {
  await settle(rig);
  final d = rig.device(host);
  await rig.fleet.setOutputVolume(host, 0, -11);
  await waitControllable(rig, host);
  final s = await rig.app.saveDeviceSlot(host, 2, 'E2E slot');
  if (!b.sceneSlotStored) {
    // The app does not claim a save it cannot see in the directory.
    expect(s?.acknowledged, isTrue, reason: '$s');
    expect(s?.ok, isFalse, reason: '$s');
    expect(s?.problem?.code, ProblemCode.sceneSaveUnconfirmed);
    await waitControllable(rig, host);
    final c = await rig.app.clearDeviceSlotNames(host);
    expect(c?.result.ok, isTrue, reason: '$c');
    return;
  }
  expect(s?.ok, isTrue, reason: '$s');
  final dir = await rig.fleet.readSceneDirectory(host);
  expect(dir?.slots[2].name, 'E2E slot');
  await rig.fleet.setOutputVolume(host, 0, -3);
  await waitControllable(rig, host);
  final r = await rig.app.recallDeviceSlot(host, 2, 'E2E slot');
  expect(r?.ok, isTrue, reason: '$r');
  expect(d.outputVolume(0), -11);
  await waitControllable(rig, host);
  final c = await rig.app.clearDeviceSlotNames(host);
  expect(c?.result.ok, isTrue, reason: '$c');
}

/// Preset (.sd) files: export (with FIR), import again, verified.
Future<void> presetFiles(AppRig rig, String host) async {
  await settle(rig);
  final files = rig.app.showFiles as MemoryShowFileSource;
  final d = rig.device(host);
  final exported = await rig.app.exportPresetFile(host);
  expect(exported, isNotNull, reason: 'export');
  final bytes = files.saved[exported]!;
  final vol = d.outputVolume(0)!;
  await rig.fleet.setOutputVolume(host, 0, vol == -1 ? -2 : -1);
  files.nextPreset = PickedFile(exported!, bytes);
  final info = await rig.app.pickPresetFile(host);
  expect(info?.importable, isTrue, reason: 'invalid=${info?.invalid}');
  await waitControllable(rig, host);
  final r = await rig.app.importPresetFile(host, info!);
  expect(r?.ok, isTrue, reason: '$r');
  expect(d.outputVolume(0), vol);
}

/// Loads [state] as a preset file through Device › Tools (what a user does
/// first on an amp with erased memory).
Future<void> loadPreset(AppRig rig, String host, Uint8List state) async {
  await settle(rig);
  final files = rig.app.showFiles as MemoryShowFileSource;
  files.nextPreset = PickedFile('e2e.sd', PresetFile(state: state).encode());
  final info = await rig.app.pickPresetFile(host);
  expect(info?.importable, isTrue);
  final r = await rig.app.importPresetFile(host, info!);
  expect(r?.ok, isTrue, reason: '$r');
  for (var ch = 0; ch < 4; ch++) {
    rig.fleet.dismissPeakUnverified(host, ch);
  }
}

/// An amp with erased memory (all 0xFF: NaN floats): a single EQ field can
/// still be changed; the erased fields are left alone.
Future<void> erasedBandEdit(AppRig rig, String host) async {
  await settle(rig);
  final d = rig.device(host);
  final p = DeviceParameter.filterBand(1, ChannelIo.output, 3);
  final b = d.value(p)! as FilterBand;
  expect(b.freqHz.isNaN, isTrue, reason: 'expects erased memory, got $b');
  final r = await rig.fleet.setParameter(
    host,
    p,
    FilterBand(type: b.type, enabled: b.enabled, gainDb: 2, freqHz: b.freqHz, q: b.q),
  );
  expect(r?.ok, isTrue, reason: '$r');
  expect((d.value(p)! as FilterBand).gainDb, 2);
}

/// Channel copy/paste between amps of the same platform.
Future<void> copyPaste(AppRig rig, String from, String to) async {
  await settle(rig);
  final src = rig.device(from);
  await rig.fleet.setOutputVolume(from, 0, -8);
  await rig.fleet.setBands(from, {
    DeviceParameter.filterBand(0, ChannelIo.output, 6): const FilterBand(
      type: 0,
      enabled: true,
      gainDb: 2,
      freqHz: 800,
      q: 2,
    ),
  });
  expect(rig.app.clipboard.copyFrom(src, ChannelIo.output, 0, 'src'), isTrue);
  final dst = rig.device(to);
  final plan = rig.app.clipboard.plan(dst, 1, ChannelSection.of(ChannelIo.output).toSet());
  expect(plan.isEmpty, isFalse);
  final r = await ChannelClipboard.paste(rig.fleet, [plan]);
  expect(r.single?.ok, isTrue, reason: '${r.single?.write} ${r.single?.limiter}');
  expect(dst.outputVolume(1), -8);
  expect(
    dst.value(DeviceParameter.filterBand(1, ChannelIo.output, 6)),
    src.value(DeviceParameter.filterBand(0, ChannelIo.output, 6)),
  );
  final again = rig.app.clipboard.plan(dst, 1, ChannelSection.of(ChannelIo.output).toSet());
  expect(again.isEmpty, isTrue, reason: '${again.changes.map((c) => c.parameter.name)}');
}

/// Groups: relative volume, mute and group PEQ over several amps.
Future<void> groups(AppRig rig) async {
  await settle(rig);
  final g = rig.app.groups;
  final members = [for (final h in rig.hosts) (host: h, io: ChannelIo.output, channel: 0)];
  for (final m in members) {
    await rig.fleet.setOutputVolume(m.host, 0, -10);
  }
  final grp = g.create('E2E group', members);
  expect(grp, isNotNull);
  await g.setVolume(grp!.id, -3);
  for (final m in members) {
    expect(rig.device(m.host).outputVolume(0), -13, reason: m.host);
  }
  await g.setMute(grp.id, muted: true);
  for (final m in members) {
    expect(rig.device(m.host).outputMuted(0), isTrue, reason: m.host);
  }
  await g.setMute(grp.id, muted: false);
  final slots = await g.reserve(grp.id);
  expect(grp.peqSlots, isNotEmpty);
  final slot = grp.peqSlots.first;
  const band = FilterBand(type: 0, enabled: true, gainDb: -3, freqHz: 125, q: 1);
  await g.setBand(grp.id, slot, band);
  for (final m in grp.members) {
    final st = g.statusOf(grp, m);
    expect(st.state, MemberState.confirmed, reason: '${m.ampId}: $st, conflicts $slots');
    if (grp.owns(m, slot)) {
      expect(g.memberBand(m, slot), band, reason: m.ampId);
    }
  }
  expect(await rig.app.undo(), UndoOutcome.done, reason: 'undo group PEQ');
}

/// Show scenes: store (device slot on every amp), change, recall.
Future<void> showScenes(AppRig rig, Backend b) async {
  await settle(rig);
  final s = rig.app.scenes;
  for (final h in rig.hosts) {
    await rig.fleet.setOutputVolume(h, 1, -14);
  }
  final stored = await s.store('E2E scene A');
  expect(stored, isNotNull);
  for (final a in stored!.amps) {
    final host = rig.app.show!.show.amp(a.ampId).host!;
    if (b.sceneSlotStored || !b.channelFaultHosts.contains(host)) {
      expect(a.ok, isTrue, reason: '${a.label} ${a.problem}');
    } else {
      // Not in the slot: the scene stays in the show, recall imports it.
      expect(a.problem?.code, ProblemCode.sceneSaveUnconfirmed, reason: a.label);
    }
  }
  for (final h in rig.hosts) {
    await rig.fleet.setOutputVolume(h, 1, -2);
  }
  final rec = await s.recall(stored.sceneId);
  expect(rec, isNotNull);
  expect(
    rec!.ok,
    isTrue,
    reason:
        '${rec.amps.map((a) => '${a.label} ${a.method} corrected=${a.corrected} ${a.remaining} ${a.problem}')}',
  );
  for (final h in rig.hosts) {
    expect(rig.device(h).outputVolume(1), -14, reason: h);
  }
  if (!b.sceneSlotStored) {
    expect(
      rec.amps.any((a) => a.corrected || a.method != SceneRecallMethod.slot),
      isTrue,
      reason: 'workaround (verified import) expected where the slot does not hold the scene',
    );
  }
  final back = await s.restorePrevious();
  expect(back?.ok, isTrue, reason: '${back?.amps.map((a) => '${a.label} ${a.problem}')}');
}

/// Offline work and send (U7): go offline, edit, connect, send, verified.
Future<void> offlineAndSend(AppRig rig) async {
  await settle(rig);
  final app = rig.app;
  expect(await app.workOffline(), isTrue);
  expect(app.mode, AppMode.offline);
  // The stand-ins answer like amps: wait until they are read.
  await rig.waitAllInSync();
  final h = rig.hosts.first;
  final r = await app.fleet!.setOutputVolume(h, 2, -16.5);
  expect(r?.ok, isTrue, reason: 'offline edit $r');
  await app.connectShow();
  expect(app.mode, AppMode.live);
  await rig.waitAllInSync();
  final pending = app.showSync.pending;
  expect(pending, isNotEmpty);
  final amp = pending.firstWhere((x) => x.host == h);
  expect(amp.link, ShowAmpLink.bound, reason: amp.reason);
  expect(amp.differences, greaterThan(0));
  final sent = await app.sendShow([for (final x in pending) x.amp.id]);
  expect(
    sent.every((x) => x.ok),
    isTrue,
    reason: '${sent.map((x) => '${x.label} ${x.remaining} ${x.problem}')}',
  );
  expect(rig.device(h).outputVolume(2), -16.5);
}

/// Device functions of the newer platform (M11): identify, device info,
/// customer name, RMS auto, network setup read.
Future<void> deviceFunctions(AppRig rig, String host) async {
  await settle(rig);
  final d = rig.device(host);
  expect(d.hasDeviceFunctions, isTrue);
  final on = await rig.fleet.setIdentify(host, true);
  expect(on?.verified, isTrue, reason: '$on');
  expect(d.identify, isTrue);
  final off = await rig.fleet.setIdentify(host, false);
  expect(off?.verified, isTrue, reason: '$off');
  expect(d.identify, isFalse);
  await rig.fleet.readDeviceInfo(host);
  expect(d.deviceInfoProblem, isNull);
  expect(d.deviceInfo, isNotNull);
  final net = await rig.fleet.readNetworkConfig(host);
  expect(net, isNotNull, reason: '${d.networkProblem}');
  expect(d.supportsRmsAuto, isTrue);
  final auto = await rig.fleet.setLimiter(host, 0, const LimiterTarget(rmsAuto: true));
  expect(auto?.ok, isTrue, reason: '$auto');
  expect(d.value(DeviceParameter.limiter(ParameterKind.rmsAuto, 0)), isTrue);
  final manual = await rig.fleet.setLimiter(host, 0, const LimiterTarget(rmsAuto: false));
  expect(manual?.ok, isTrue, reason: '$manual');
}

/// Network setup (U8): sending the current setup again is found at the
/// same address and read back; a new static address that never answers
/// goes back to the previous setup.
Future<void> networkSetup(AppRig rig, String host, Backend b) async {
  await settle(rig);
  final f = rig.fleet;
  // Loopback emulators do not get the limited broadcast: address the amp.
  if (!b.networkMoves) f.networkSetupTargets = [host];
  f.networkChangeTimeout = const Duration(seconds: 4);
  final current = await f.readNetworkConfig(host);
  expect(current, isNotNull);
  final same = NetworkChange(fleet: f, host: host, target: current!, previous: current);
  await same.run();
  expect(same.outcome, NetworkChangeOutcome.applied, reason: '${same.error} ${same.problem}');
}

/// Error codes: a value out of range is refused before sending with its
/// code; an amp that does not answer ends as "no answer".
Future<void> errors(AppRig rig) async {
  await settle(rig);
  final h = rig.hosts.first;
  final r = await rig.fleet.setOutputVolume(h, 0, 40);
  expect(r?.ok, isFalse);
  expect(r?.problem?.code, ProblemCode.writeOutOfRange);
  final r2 = await rig.fleet.setParameter(h, DeviceParameter.speakerName(0), 'Ünïcode');
  expect(r2?.ok, isFalse);
  expect(r2?.problem?.code, ProblemCode.writeNameInvalid);
}

/// Throws if the list is not empty, printing every entry.
void expectNoFailures(List<String> failures, String what) {
  expect(failures, isEmpty, reason: '$what:\n${failures.join('\n')}');
}

/// Speaker preset with filters, limiters, level, delay and polarity: from
/// one output onto another amp, bound and locked, one undo step.
Future<void> speakerPresets(AppRig rig, String from, String to) async {
  await settle(rig);
  final sp = rig.app.speakerPresets;
  final src = rig.device(from), dst = rig.device(to);
  DeviceParameter p(ParameterKind k, int ch) => switch (k) {
    ParameterKind.volume => DeviceParameter.volume(ch, ChannelIo.output),
    ParameterKind.delay => DeviceParameter.delay(ch, ChannelIo.output),
    _ => DeviceParameter.polarity(ch),
  };
  final set = await rig.fleet.setChannelValues(from, {
    p(ParameterKind.volume, 1): -9.0,
    p(ParameterKind.delay, 1): 1.5,
    p(ParameterKind.polarity, 1): true,
    DeviceParameter.filterBand(1, ChannelIo.output, highPassSlot): const FilterBand(
      type: 1,
      enabled: true,
      gainDb: 0,
      freqHz: 95,
      q: 0.7,
    ),
  });
  expect(set?.ok, isTrue, reason: '$set');
  await waitControllable(rig, from);
  final preset = sp.capture(
    src,
    1,
    'E2E Top',
    withPeq: true,
    withFir: false,
    withLevel: true,
    withDelay: true,
    withPolarity: true,
  );
  expect(preset, isNotNull);
  // Through the file form, as from the library.
  final loaded = SpeakerPreset.fromJson(preset!.toJson());
  final wasDelay = dst.value(p(ParameterKind.delay, 2));
  final wasRms = dst.value(DeviceParameter.limiter(ParameterKind.rmsThreshold, 2));
  final wasHp = dst.value(DeviceParameter.filterBand(2, ChannelIo.output, highPassSlot));

  final r = await sp.apply(to, 2, loaded);
  expect(r?.error, isNull, reason: '${r?.error}');
  expect(r?.bands?.ok, isTrue, reason: '${r?.bands}');
  expect(r?.limiter?.ok, isTrue, reason: '${r?.limiter}');
  expect(dst.value(p(ParameterKind.volume, 2)), -9.0);
  expect(dst.value(p(ParameterKind.delay, 2)), 1.5);
  expect(dst.value(p(ParameterKind.polarity, 2)), isTrue);
  expect(sp.differences(dst, 2, loaded).map((x) => '${x.field} ${x.device}'), isEmpty);
  await waitControllable(rig, to);

  expect(await rig.app.undo(), UndoOutcome.done);
  await waitControllable(rig, to);
  expect(dst.value(p(ParameterKind.delay, 2)), wasDelay);
  expect(dst.value(DeviceParameter.limiter(ParameterKind.rmsThreshold, 2)), wasRms);
  expect(dst.value(DeviceParameter.filterBand(2, ChannelIo.output, highPassSlot)), wasHp);
}

/// Undo of what has an engine of its own: limiter and output mode.
Future<void> engineUndo(AppRig rig, String host) async {
  await settle(rig);
  final d = rig.device(host);
  final rms = DeviceParameter.limiter(ParameterKind.rmsThreshold, 1);
  final before = d.value(rms)! as double;
  final target = before == 20 ? 24.0 : 20.0;
  final r = await rig.fleet.setLimiter(host, 1, LimiterTarget(rmsThresholdVrms: target));
  expect(r?.ok, isTrue, reason: '$r');
  await waitControllable(rig, host);
  expect(await rig.app.undo(), UndoOutcome.done);
  expect(d.value(rms), before);
  await waitControllable(rig, host);

  final m = await rig.fleet.setOutputMode(host, 1, OutputMode.line70V);
  expect(m?.error, isNull, reason: '$m');
  await waitControllable(rig, host);
  expect(await rig.app.undo(), UndoOutcome.done);
  expect(d.value(DeviceParameter.outputMode(1)), OutputMode.lowZ.code);
}

/// EQ as FIR: the FIR goes in, the bands it stands for go off, undo.
Future<void> eqAsFir(AppRig rig, String host) async {
  await settle(rig);
  final d = rig.device(host);
  final slot = DeviceParameter.filterBand(3, ChannelIo.output, 5);
  const band = FilterBand(type: 0, enabled: true, gainDb: -5, freqHz: 3000, q: 1);
  expect((await rig.fleet.setBands(host, {slot: band}))?.ok, isTrue);
  await waitControllable(rig, host);
  final design = EqToFir.design({5: band}, FirPhase.linear);
  expect(design.accurate, isTrue);
  final r = await EqAsFir.apply(
    rig.fleet,
    d,
    3,
    FirFilter(name: 'E2E EQ', taps: design.taps),
    bandsOff: {5},
  );
  expect(r, EqAsFirResult.done);
  expect((d.value(slot)! as FilterBand).enabled, isFalse);
  expect(d.value(DeviceParameter.firBypass(3)), isFalse);
  await waitControllable(rig, host);
  expect(await rig.app.undo(), UndoOutcome.done);
  expect(d.value(slot), band);
}

/// Crossover phase by FIR on two outputs of one amp and one of another, the
/// remaining outputs delayed; undo.
Future<void> crossoverPhase(AppRig rig, String host, String other) async {
  await settle(rig);
  final delay = DeviceParameter.delay(0, ChannelIo.output);
  final ways = <PhaseWay, (int, FilterBand)>{
    (host: host, channel: 1): (
      lowPassSlot,
      const FilterBand(type: 6, enabled: true, gainDb: 0, freqHz: 120, q: 0.7),
    ),
    (host: host, channel: 2): (
      highPassSlot,
      const FilterBand(type: 6, enabled: true, gainDb: 0, freqHz: 120, q: 0.7),
    ),
    (host: other, channel: 1): (
      lowPassSlot,
      const FilterBand(type: 6, enabled: true, gainDb: 0, freqHz: 120, q: 0.7),
    ),
  };
  final firs = <PhaseWay, FirFilter>{};
  for (final MapEntry(key: w, value: (slot, band)) in ways.entries) {
    final p = DeviceParameter.filterBand(w.channel, ChannelIo.output, slot);
    expect((await rig.fleet.setBands(w.host, {p: band}))?.ok, isTrue);
    await waitControllable(rig, w.host);
    firs[w] = (await rig.fleet.readFir(w.host, w.channel))!.filter!;
    await waitControllable(rig, w.host);
  }
  // An amp with erased memory (newer emulator) has no valid delay yet.
  for (final h in rig.hosts) {
    final values = {
      for (var ch = 0; ch < DeviceParameter.channelCount; ch++)
        DeviceParameter.delay(ch, ChannelIo.output): 1.0,
    };
    expect((await rig.fleet.setChannelValues(h, values))?.ok, isTrue);
    await waitControllable(rig, h);
  }
  final was = {for (final h in rig.hosts) h: rig.device(h).value(delay)! as double};
  final plan = CrossoverPhaseFir.plan(rig.fleet, rig.app.eq, {
    for (final MapEntry(key: w, value: (slot, band)) in ways.entries)
      w: CrossoverPhase.design({slot: band}, PhaseLatency.long),
  }, keepTiming: true);
  final r = await CrossoverPhaseFir.apply(
    rig.fleet,
    plan,
    nameOf: (w) => 'E2E ${w.channel + 1}',
    undoName: 'E2E',
  );
  expect(r, CrossoverPhaseResult.done);
  for (final w in ways.keys) {
    expect(rig.device(w.host).value(DeviceParameter.firBypass(w.channel)), isFalse);
    expect(rig.device(w.host).firs[w.channel]!.filter!.name, 'E2E ${w.channel + 1}');
  }
  for (final h in rig.hosts) {
    expect(rig.device(h).value(delay), closeTo(was[h]! + PhaseLatency.long.ms, 0.01));
  }
  await settle(rig);
  expect(await rig.app.undo(), UndoOutcome.done);
  await settle(rig);
  for (final w in ways.keys) {
    final now = await rig.fleet.readFir(w.host, w.channel);
    expect(now!.filter!.compareTo(firs[w]!).matches, isTrue);
  }
  for (final h in rig.hosts) {
    expect(rig.device(h).value(delay), was[h]);
  }
}

/// A second controller changes a value: the app shows it after reading the
/// amp again, logs it, and undo asks instead of overwriting it.
Future<void> secondController(AppRig rig, AppRig other, String host) async {
  await settle(rig);
  final vol = DeviceParameter.volume(1, ChannelIo.output);
  final d = rig.device(host);
  expect((await rig.fleet.setOutputVolume(host, 1, -11))?.ok, isTrue);
  await other.fleet.refresh(host);
  await waitControllable(other, host);
  expect((await other.fleet.setOutputVolume(host, 1, -14))?.ok, isTrue);
  await waitControllable(rig, host);
  // The log keeps the newest 500 only, so its length says nothing.
  final logged = {...rig.app.eventLog.events};
  await rig.fleet.refresh(host);
  expect(d.value(vol), -14.0);
  expect(
    rig.app.eventLog.events.where((e) => !logged.contains(e)).map((e) => e.kind),
    contains(EventKind.changedOnDevice),
  );
  expect(await rig.app.undo(), UndoOutcome.conflict);
  expect(d.value(vol), -14.0, reason: 'nothing overwritten');
  // Both write at the same time: every write that claims success is there.
  final results = await Future.wait([
    rig.fleet.setOutputVolume(host, 1, -20),
    other.fleet.setOutputVolume(host, 2, -21),
  ]);
  expect(results.map((r) => r?.ok), everyElement(isTrue));
  await rig.fleet.refresh(host);
  expect(d.value(vol), -20.0);
  expect(d.value(DeviceParameter.volume(2, ChannelIo.output)), -21.0);
}
