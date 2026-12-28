// The channel pages (inputs, matrix, outputs) and the amp page, operated
// control by control. Shared by the simulated run (every CI run) and the
// emulator run. See stage.dart for how every step is checked.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/screens/channel_workspace_screen.dart' show WorkspaceChannel;

import 'stage.dart';

const inIo = ChannelIo.input;
const outIo = ChannelIo.output;

WorkspaceChannel input(int i) => WorkspaceChannel.input(i);
WorkspaceChannel output(int i) => WorkspaceChannel.output(i);

bool isNewer(Stage s, String host) => s.h.device(host).generation == PlatformGeneration.v119;

/// Source page of an input: connection, jack, matching of every source and,
/// on the newer platform, switching on signal loss.
Future<void> sourcePage(Stage s, String host, int ch) async {
  final newer = isNewer(s, host);
  await s.openChannel(host, input(ch), 'source');
  final d = s.h.device(host);
  final sourceP = DeviceParameter.source(ch);
  for (final code in [...d.offeredSources, d.offeredSources.first]) {
    if (await s.stored(host, sourceP) == code) continue;
    await s.writes('source $code', () => s.tap(AppKeys.sourceItem(host, ch, code)), {
      (host, sourceP): code,
    });
  }
  final jackP = DeviceParameter.analogInput(ch);
  for (final jack in [3, 0, 1]) {
    if (await s.stored(host, jackP) == jack) continue;
    await s.writes(
      'jack ${jack + 1}',
      () => s.choose(AppKeys.analogJack(host, ch), AppKeys.analogJackItem(host, ch, jack)),
      {(host, jackP): jack},
    );
  }
  for (final (i, src) in d.offeredSources.indexed) {
    final level = DeviceParameter.gainMatchingLevel(ch, src);
    final delay = DeviceParameter.gainMatchingDelay(ch, src);
    await s.writes(
      'matching level of source $src',
      () => s.type(AppKeys.gainMatchLevel(host, ch, src), '${-3.5 - i}'),
      {(host, level): -3.5 - i},
    );
    await s.writes(
      'matching level of source $src, dragged',
      () => s.dragField(AppKeys.gainMatchLevel(host, ch, src), 4),
      {(host, level): -1.5 - i},
    );
    await s.writes(
      'matching delay of source $src',
      () => s.type(AppKeys.gainMatchDelay(host, ch, src), '${1.25 + i}'),
      {(host, delay): 1.25 + i},
    );
    await s.writesNothing(
      'matching delay above 10 ms',
      () => s.type(AppKeys.gainMatchDelay(host, ch, src), '11'),
    );
    await _leaveField(s, host, input(ch));
  }
  // Without a card there is only the analog input: nothing to switch to.
  if (!newer || !d.hasFailover) return;
  await s.writes(
    'source automatic',
    () => s.tap(AppKeys.sourceItem(host, ch, InputSource.automatic)),
    {(host, sourceP): InputSource.automatic},
  );
  for (final (step, p) in [
    (0, DeviceParameter.priorityFirst(ch)),
    (1, DeviceParameter.prioritySecond(ch)),
  ]) {
    final now = await s.stored(host, p);
    final other = d.offeredSources.firstWhere((c) => c != now);
    await s.writes(
      'priority ${step + 1}',
      () => s.choose(AppKeys.priority(host, ch, step), AppKeys.priorityItem(host, ch, step, other)),
      {(host, p): other},
    );
  }
  final backup = DeviceParameter.priorityBackup(ch);
  final backupBefore = await s.stored(host, backup);
  await s.writes('backup', () => s.tap(AppKeys.priorityBackup(host, ch)), {
    (host, backup): backupBefore == 0 ? 1 : 0,
  });
  await s.writes('switching threshold', () => s.type(AppKeys.priorityThreshold(host, ch), '-55'), {
    (host, DeviceParameter.priorityThreshold(ch)): -55,
  });
}

/// Leaves a field that refused its value, so that the next tap counts.
Future<void> _leaveField(Stage s, String host, WorkspaceChannel ch) async {
  await s.tap(AppKeys.channelSelect(host, ch.id));
  await s.tester.pump();
}

/// The bar on top of every channel page: name, level (typed, fader), mute,
/// delay in ms and metres, polarity.
Future<void> channelBar(Stage s, String host, WorkspaceChannel c) async {
  final io = c.io;
  final ch = c.index;
  await s.openChannel(host, c, c.isInput ? 'peq' : 'noisegate');
  final nameP = c.isInput ? DeviceParameter.sourceName(ch) : DeviceParameter.speakerName(ch);
  final volume = DeviceParameter.volume(ch, io);
  final mute = DeviceParameter.mute(ch, io);
  final delay = DeviceParameter.delay(ch, io);

  await s.writesNothing('name, cancelled', () async {
    await s.tap(AppKeys.channelName(host, c.id));
    await s.fill(AppKeys.nameField, 'Nope');
    await s.tap(AppKeys.nameCancel);
  });
  await s.writes('name', () async {
    await s.tap(AppKeys.channelName(host, c.id));
    await s.fill(AppKeys.nameField, 'Stage ${ch + 1}');
    await s.tap(AppKeys.nameSave);
  }, {(host, nameP): 'Stage ${ch + 1}'});

  await s.writes('level', () => s.type(AppKeys.channelVolume(host, c.id), '-12.5'), {
    (host, volume): -12.5,
  });
  await s.writes('level by fader', () => s.dragSlider(AppKeys.channelFader(host, c.id), -20), {
    (host, volume): -20.0,
  });
  await s.writes('level to the top', () => s.dragSlider(AppKeys.channelFader(host, c.id), 12), {
    (host, volume): 12.0,
  });
  await s.writes('level to the bottom', () => s.dragSlider(AppKeys.channelFader(host, c.id), -80), {
    (host, volume): -80.0,
  });
  await s.writesNothing(
    'level above +12 dB',
    () => s.type(AppKeys.channelVolume(host, c.id), '13'),
  );
  await _leaveField(s, host, c);

  final muted = await s.stored(host, mute) as bool;
  for (final on in [!muted, muted]) {
    await s.writes('mute $on', () => s.tap(AppKeys.channelMute(host, c.id)), {(host, mute): on});
  }
  await s.writes('delay', () => s.type(AppKeys.channelDelay(host, c.id), '7,25'), {
    (host, delay): 7.25,
  });
  final max = c.isInput ? 100.0 : 20.0;
  await s.writes('longest delay', () => s.type(AppKeys.channelDelay(host, c.id), '$max'), {
    (host, delay): max,
  });
  await s.writesNothing(
    'delay above the range',
    () => s.type(AppKeys.channelDelay(host, c.id), '${max + 1}'),
  );
  await _leaveField(s, host, c);
  await s.writes('delay in metres', () => s.type(AppKeys.channelDelayMetres(host, c.id), '1.715'), {
    (host, delay): 5.0,
  });
  if (!c.isInput) {
    final polarity = DeviceParameter.polarity(ch);
    final inverted = await s.stored(host, polarity) as bool;
    await s.writes('polarity', () => s.tap(AppKeys.polarity(host, ch)), {
      (host, polarity): !inverted,
    });
  }
}

/// Crossover page: both filters on/off, frequency, every family and slope.
Future<void> crossoverPage(Stage s, String host, WorkspaceChannel c) async {
  await s.openChannel(host, c, 'hplp');
  for (final slot in [highPassSlot, lowPassSlot]) {
    final p = DeviceParameter.filterBand(c.index, c.io, slot);
    Future<FilterBand> now() async => await s.stored(host, p) as FilterBand;
    final name = slot == highPassSlot ? 'high-pass' : 'low-pass';

    if (!(await now()).enabled) {
      await s.writes('$name on', () => s.tap(AppKeys.eqBandSwitch(slot)), {
        (host, p): bandWith(await now(), on: true),
      });
    }
    await s.writes('$name frequency', () => s.type(AppKeys.eqPassFreq(slot), '83'), {
      (host, p): bandWith(await now(), freq: 83),
    });
    await s.writesNothing(
      '$name frequency below 20 Hz',
      () => s.type(AppKeys.eqPassFreq(slot), '5'),
    );
    await _leaveField(s, host, c);
    for (final type in PassType.byFamily) {
      final band = await now();
      final current = PassType.fromCode(band.type)!;
      if (current.family != type.family) {
        // The family keeps the slope when it has it.
        final kept = PassType.values.firstWhere(
          (t) => t.family == type.family && t.dbPerOctave == current.dbPerOctave,
          orElse: () => type,
        );
        await s.writes(
          '$name ${type.family.name}',
          () => _pick(
            s,
            AppKeys.eqPassFamily(slot),
            AppKeys.eqPassFamilyItem(slot, type.family.name),
          ),
          {(host, p): bandWith(band, type: kept.code)},
        );
      }
      if ((await now()).type == type.code) continue;
      await s.writes(
        '$name ${type.name}',
        () => _pick(s, AppKeys.eqPassSlope(slot), AppKeys.eqPassSlopeItem(slot, type.dbPerOctave)),
        {(host, p): bandWith(band, type: type.code)},
      );
    }
    await s.writes('$name off', () async {
      await s.tap(AppKeys.eqBandSwitch(slot));
      if (find.byKey(AppKeys.eqHpOffDialog).evaluate().isNotEmpty) {
        await s.hold(AppKeys.eqDangerHold);
      }
    }, {(host, p): bandWith(await now(), on: false)});
    await s.writes('$name on again', () => s.tap(AppKeys.eqBandSwitch(slot)), {
      (host, p): bandWith(await now(), on: true),
    });
  }
}

/// A segment on the desktop, the item of a menu on the iPad.
Future<void> _pick(Stage s, ValueKey<String> menu, ValueKey<String> item) async =>
    find.byKey(item).evaluate().isNotEmpty ? s.tap(item) : s.choose(menu, item);

/// PEQ page: every band on/off with frequency, gain and Q, every type on
/// one band, bypass of all filters.
Future<void> peqPage(Stage s, String host, WorkspaceChannel c, {bool allBands = true}) async {
  await s.openChannel(host, c, 'peq');
  final table = find.byKey(AppKeys.eqPeqTable).evaluate().isNotEmpty;
  for (var slot = 1; slot <= (allBands ? 8 : 2); slot++) {
    final p = DeviceParameter.filterBand(c.index, c.io, slot);
    Future<FilterBand> now() async => await s.stored(host, p) as FilterBand;
    // iPad: the strip picks the band, one detail card edits it.
    if (!table) await s.tap(AppKeys.eqBand(slot));
    final freq = table ? AppKeys.eqRowFreq(slot) : AppKeys.eqFreq;
    final gain = table ? AppKeys.eqRowGain(slot) : AppKeys.eqGain;
    final q = table ? AppKeys.eqRowQ(slot) : AppKeys.eqQ;
    if (!(await now()).enabled) {
      await s.writes('band $slot on', () => s.tap(AppKeys.eqBandSwitch(slot)), {
        (host, p): bandWith(await now(), on: true),
      });
    }
    await s.writes('band $slot frequency', () => s.type(freq, '${200 * slot}'), {
      (host, p): bandWith(await now(), freq: 200.0 * slot),
    });
    await s.writes('band $slot gain', () => s.type(gain, '-4,5'), {
      (host, p): bandWith(await now(), gain: -4.5),
    });
    await s.writes('band $slot gain dragged', () => s.dragField(gain, 3), {
      (host, p): bandWith(await now(), gain: -3),
    });
    await s.writes('band $slot Q', () => s.type(q, '1.2'), {
      (host, p): bandWith(await now(), q: 1.2),
    });
    if (slot <= 2) {
      final codes = slot == 1 ? [for (var t = 1; t < filterTypeCount; t++) t, 0] : [1];
      for (final code in codes) {
        final before = await now();
        if (before.type == code) continue;
        await s.writes(
          'band $slot type $code',
          () => s.choose(
            table ? AppKeys.eqRowType(slot) : AppKeys.eqType,
            table ? AppKeys.eqRowTypeItem(slot, code) : AppKeys.eqTypeItem(code),
          ),
          {(host, p): bandWith(before, type: code)},
        );
      }
    }
    await s.writes('band $slot off', () => s.tap(AppKeys.eqBandSwitch(slot)), {
      (host, p): bandWith(await now(), on: false),
    });
  }
  final bypass = DeviceParameter.channelBypass(c.index, c.io);
  await s.writes('all filters bypassed', () async {
    await s.tap(AppKeys.eqBypass);
    if (find.byKey(AppKeys.eqBypassDialog).evaluate().isNotEmpty) {
      await s.hold(AppKeys.eqDangerHold);
    }
  }, {(host, bypass): true});
  await s.writes('filters back on', () => s.tap(AppKeys.eqBypassReenable), {(host, bypass): false});
}

/// Matrix page: all 16 cells, level typed and by fader, route on and off.
Future<void> matrixPage(Stage s, String host, {List<(int, int)>? cells}) async {
  if (find.byKey(AppKeys.matrixSelect(host)).evaluate().isEmpty) {
    await s.openChannel(host, output(0), 'noisegate');
  }
  await s.tap(AppKeys.matrixSelect(host));
  for (final (i, o)
      in cells ??
          [
            for (var i = 0; i < 4; i++)
              for (var o = 0; o < 4; o++) (i, o),
          ]) {
    final gain = DeviceParameter.matrixGain(o, i);
    final mute = DeviceParameter.matrixMute(o, i);
    await s.writesNothing('cell $i>$o selected', () => s.tap(AppKeys.matrixCell(host, i, o)));
    final off = await s.stored(host, mute) as bool;
    if (off) {
      await s.writes('route $i>$o on', () => s.tap(AppKeys.matrixRouteSwitch), {
        (host, mute): false,
      });
    }
    await s.writes('cell $i>$o level', () => s.type(AppKeys.matrixGain, '${-1 - i - 4 * o}'), {
      (host, gain): (-1 - i - 4 * o).toDouble(),
    });
    await s.writes('cell $i>$o fader', () => s.dragSlider(AppKeys.matrixFader, -40), {
      (host, gain): -40.0,
    });
    await s.writes('route $i>$o off', () => s.tap(AppKeys.matrixRouteSwitch), {(host, mute): true});
    await s.writes('route $i>$o on again', () => s.tap(AppKeys.matrixRouteSwitch), {
      (host, mute): false,
    });
  }
}

/// Gate page: on/off and, on the newer platform, the threshold.
Future<void> gatePage(Stage s, String host, int ch) async {
  await s.openChannel(host, output(ch), 'noisegate');
  final gate = DeviceParameter.noiseGate(ch);
  if (await s.stored(host, gate) == false) {
    await s.writes('gate on', () => s.tap(AppKeys.noiseGate(host, ch)), {(host, gate): true});
  }
  if (isNewer(s, host)) {
    final thr = DeviceParameter.noiseGateThreshold(ch);
    await s.writes('gate threshold', () => s.type(AppKeys.noiseGateThreshold(host, ch), '-62'), {
      (host, thr): -62,
    });
    await s.writes(
      'gate threshold by slider',
      () => s.dragSlider(AppKeys.noiseGateSlider(host, ch), -40),
      {(host, thr): -40},
    );
    await s.writes(
      'gate threshold dragged',
      () => s.dragField(AppKeys.noiseGateThreshold(host, ch), -5),
      {(host, thr): -45},
    );
  } else {
    expect(find.byKey(AppKeys.noiseGateFixed(host, ch)), findsOneWidget);
  }
  await s.writes('gate off', () => s.tap(AppKeys.noiseGate(host, ch)), {(host, gate): false});
}

/// Limiter page: every field, slider and switch of both limiters.
Future<void> limiterPage(Stage s, String host, int ch) async {
  await s.openChannel(host, output(ch), 'limiter');
  DeviceParameter p(ParameterKind k) => DeviceParameter.limiter(k, ch);
  final newer = isNewer(s, host);
  final autoP = p(ParameterKind.rmsAuto);
  if (newer && await s.stored(host, autoP) == true) {
    await s.writes('RMS auto off', () => s.tap(AppKeys.limiterRmsAuto(host, ch)), {
      (host, autoP): false,
    });
  }
  Future<void> field(Key key, ParameterKind k, String text, Object v) =>
      s.writes('${k.name} $text', () => s.type(key, text), {(host, p(k)): v});

  await field(AppKeys.limiterRmsThreshold(host, ch), ParameterKind.rmsThreshold, '20.5', 20.5);
  await s.writes(
    'RMS threshold dragged',
    () => s.dragField(AppKeys.limiterRmsThreshold(host, ch), 3),
    {(host, p(ParameterKind.rmsThreshold)): 22.0},
  );
  await field(AppKeys.limiterRmsAttack(host, ch), ParameterKind.rmsAttack, '55', 55);
  await field(AppKeys.limiterRmsRelease(host, ch), ParameterKind.rmsRelease, '12', 12);
  await field(AppKeys.limiterPeakThreshold(host, ch), ParameterKind.peakThreshold, '48', 48.0);
  await field(AppKeys.limiterPeakHold(host, ch), ParameterKind.peakHold, '25', 25);
  await field(AppKeys.limiterPeakDecay(host, ch), ParameterKind.peakDecay, '350', 350);
  await s.writesNothing(
    'peak decay below 20 ms',
    () => s.type(AppKeys.limiterPeakDecay(host, ch), '10'),
  );
  await _leaveField(s, host, output(ch));
  await s.openChannel(host, output(ch), 'limiter');
  await limiterSliders(s, host, ch);
  for (final (key, k) in [
    (AppKeys.limiterRmsActive(host, ch), ParameterKind.rmsBypass),
    (AppKeys.limiterPeakActive(host, ch), ParameterKind.peakBypass),
  ]) {
    await s.writesNothing('${k.name}, cancelled', () async {
      await s.tap(key);
      await s.tap(AppKeys.eqDangerCancel);
    });
    await s.writes(
      '${k.name} on',
      () async {
        await s.tap(key);
        await s.hold(AppKeys.eqDangerHold);
      },
      {(host, p(k)): true},
      undo: false,
    );
    await s.writes('${k.name} off', () => s.tap(key), {(host, p(k)): false}, undo: false);
  }
  if (newer) {
    await s.writes('RMS auto on', () => s.tap(AppKeys.limiterRmsAuto(host, ch)), {
      (host, autoP): true,
      (host, p(ParameterKind.rmsAttack)): 16,
      (host, p(ParameterKind.rmsRelease)): 16,
    });
  }
}

/// The threshold sliders of the limiter page.
Future<void> limiterSliders(Stage s, String host, int ch) async {
  for (final (key, k) in [
    (AppKeys.limiterRmsSlider(host, ch), ParameterKind.rmsThreshold),
    (AppKeys.limiterPeakSlider(host, ch), ParameterKind.peakThreshold),
  ]) {
    final p = DeviceParameter.limiter(k, ch);
    final before = await s.stored(host, p) as double;
    final box = s.tester.getRect(find.byKey(key));
    final after = await s.snapshotAfter(() async {
      await s.h.reveal(find.byKey(key));
      await s.tester.ensureVisible(find.byKey(key));
      await s.tester.pump();
      final r = s.tester.getRect(find.byKey(key));
      // Low on the scale: raising a threshold would ask first.
      await s.tester.tapAt(Offset(r.left + box.width * 0.12, r.top + 29));
    });
    final v = after[host]![p] as double;
    expect(v, lessThan(before), reason: '${k.name} slider moves the threshold');
    expect(s.h.device(host).stateOf(p), ParameterSyncState.confirmed);
  }
}

/// Output page: output mode there and back, nominal impedance.
Future<void> outputPage(Stage s, String host, int ch, {bool lineMode = true}) async {
  await s.openChannel(host, output(ch), 'output');
  final load = DeviceParameter.load(ch);
  await s.writes('load', () => s.type(AppKeys.outputLoad(host, ch), '16'), {(host, load): 16.0});
  await s.writesNothing('load 0', () => s.type(AppKeys.outputLoad(host, ch), '0'));
  await _leaveField(s, host, output(ch));
  await s.openChannel(host, output(ch), 'output');
  if (!lineMode) return;
  final mode = DeviceParameter.outputMode(ch);
  final d = s.h.device(host);
  final line = [
    OutputMode.line70V,
    OutputMode.line100V,
  ].where((m) => d.offersOutputMode(ch, m)).toList();
  for (final m in [...line, OutputMode.lowZ]) {
    if (await s.stored(host, mode) == m.code) continue;
    await s.writes(
      'output mode ${m.name}',
      () async {
        await s.tap(AppKeys.outputModeItem(host, ch, m.code));
        await s.hold(AppKeys.eqDangerHold);
      },
      {(host, mode): m.code},
      // The app puts the values the firmware changes with the mode back or
      // names them in the question (HP on the newer platform, limiters).
      side: {...DeviceParameter.limiterKinds, ParameterKind.filterBand},
      undo: false,
      wait: const Duration(seconds: 3),
    );
  }
}

/// Dynamic EQ (newer platform, unchecked functions shown).
Future<void> deqPage(Stage s, String host, int ch) async {
  await s.openChannel(host, output(ch), 'dynamiceq');
  for (var band = 0; band < DeviceParameter.deqBandCount; band++) {
    for (final (k, v) in [
      (ParameterKind.deqAttack, 20 + band),
      (ParameterKind.deqHold, 30 + band),
      (ParameterKind.deqRelease, 200 + band),
      (ParameterKind.deqKnee, 3 + band),
    ]) {
      await s.writes(
        '${k.name} of band ${band + 1}',
        () => s.type(AppKeys.deqField(host, ch, k.name, band), '$v'),
        {(host, DeviceParameter.deq(k, ch, band)): v},
        // The simulated amp starts with 0, which the app does not send.
        undo: false,
      );
    }
  }
  final bypass = DeviceParameter.deq(ParameterKind.deqBypass, ch);
  if (await s.stored(host, bypass) == true) {
    await s.writes('dynamic EQ on', () => s.tap(AppKeys.deqActive(host, ch)), {
      (host, bypass): false,
    });
  }
  await s.writes('dynamic EQ off', () => s.tap(AppKeys.deqActive(host, ch)), {
    (host, bypass): true,
  });
}

/// Amp page: rotary lock, standby both ways.
Future<void> devicePage(Stage s, String host, {bool standbyStored = true}) async {
  await s.openDevicePage(host);
  final lock = await s.stored(host, DeviceParameter.rotaryLock) as bool;
  for (final on in [!lock, lock]) {
    await s.writes('rotary lock $on', () => s.tap(AppKeys.rotaryLock(host)), {
      (host, DeviceParameter.rotaryLock): on,
    });
  }
  await s.writesNothing('standby, cancelled', () async {
    await s.tap(AppKeys.deviceStandby(host));
    await s.tap(AppKeys.standbyCancel);
  });
  if (!standbyStored) {
    await s.writesNothing('standby, not taken by the amp', () async {
      await s.tap(AppKeys.deviceStandby(host));
      await s.hold(AppKeys.standbyHold);
      await s.h.settle(const Duration(seconds: 6));
    });
    expect(
      s.h.device(host).stateOf(DeviceParameter.standby),
      isNot(ParameterSyncState.confirmed),
      reason: 'the app says that standby was not confirmed',
    );
  }
  for (final on in [
    if (standbyStored) ...[true, false],
  ]) {
    await s.writes(
      'standby $on',
      () async {
        await s.tap(AppKeys.deviceStandby(host));
        await s.hold(AppKeys.standbyHold);
      },
      {(host, DeviceParameter.standby): on},
      undo: false,
    );
  }
}
