// Parameter model and single-command encoders. Offsets are cross-checked
// against the preset codec (written separately in milestone 3) and the
// command bytes against bodies the v118 emulator sweep sent; nothing here
// was run against real hardware.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import '../support/preset_fixture.dart';

String hex(Uint8List b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('layout', () {
    test('every parameter lies inside one field of the codec layout', () {
      for (final p in DeviceParameter.all) {
        final first = PresetV118Codec.fieldAt(p.offset);
        final last = PresetV118Codec.fieldAt(p.offset + p.length - 1);
        expect(last, first, reason: '$p spans two fields');
        final expected = switch (p.kind) {
          ParameterKind.volume => p.io == ChannelIo.input ? 'volumeIn' : 'volumeOut',
          ParameterKind.mute => p.io == ChannelIo.input ? 'inputMutes' : 'muteOut',
          ParameterKind.delay => p.io == ChannelIo.input ? 'delayIn' : 'delayOut',
          ParameterKind.channelBypass =>
            p.io == ChannelIo.input ? 'inputEq.bypass' : 'outputEq.bypass',
          ParameterKind.matrixGain || ParameterKind.matrixMute => 'matrix[${p.index}]',
          ParameterKind.polarity => 'polarity',
          ParameterKind.noiseGate => 'noiseGate',
          ParameterKind.load => 'load',
          ParameterKind.outputMode => 'outputMode',
          ParameterKind.firBypass => 'firBypass',
          ParameterKind.speakerName => 'speakerName',
          ParameterKind.source => 'source',
          ParameterKind.sourceName => 'sourceName',
          ParameterKind.gainMatchingLevel ||
          ParameterKind.gainMatchingDelay => 'gainMatching[${p.index}]',
          ParameterKind.priorityFirst ||
          ParameterKind.prioritySecond ||
          ParameterKind.priorityBackup ||
          ParameterKind.priorityThreshold => 'priorities',
          ParameterKind.filterBand =>
            '${p.io == ChannelIo.input ? 'inputEq' : 'outputEq'}.slot[${p.index}]',
          ParameterKind.standby => 'standby',
          ParameterKind.rotaryLock => 'rotaryLock',
          ParameterKind.bridge => 'bridge',
          ParameterKind.sceneName => 'sceneName',
          ParameterKind.analogInput => 'analogMatrix',
          ParameterKind.amplifierGain => 'gains',
          _ when DeviceParameter.deqKinds.contains(p.kind) => 'dynamicEq',
          _ when p.kind.name.startsWith('rms') => 'rmsLimiter',
          _ => 'peakLimiter',
        };
        expect(first, endsWith(expected), reason: '$p at ${p.offset}');
        if (p.channel != null && first.startsWith('channel[')) {
          expect(first, startsWith('channel[${p.channel}]'), reason: '$p');
        }
      }
    });

    test('no two parameters share a byte', () {
      final owner = <int, DeviceParameter>{};
      for (final p in DeviceParameter.all) {
        for (var i = p.offset; i < p.offset + p.length; i++) {
          expect(owner[i], isNull, reason: '$p overlaps ${owner[i]} at $i');
          owner[i] = p;
        }
      }
    });

    test('values decode like the preset codec reads them', () {
      final preset = buildTestPreset()
        ..standby = 1
        ..rotaryLock = 1
        ..sceneNameText = 'Stage left';
      preset.bridge[1] = 1;
      final ch = preset.channels[2]
        ..volumeOutDb = -7.25
        ..volumeInDb = 2.5
        ..muteOut = 0
        ..delayInMs = 1.5
        ..delayOutMs = 12.75
        ..polarity = 1
        ..noiseGate = 0
        ..loadOhms = 4
        ..source = 2
        ..sourceNameText = 'AES 3'
        ..speakerNameText = 'Sub L';
      ch.matrix[1]
        ..gainDb = -6
        ..mute = 1;
      ch.gainMatching[1]
        ..volumeDb = -3
        ..delayMs = 0.5;
      ch.inputEq.bypass = 1;
      preset.inputMutes[2] = 0;
      preset.priorities[2]
        ..first = 1
        ..second = 2
        ..backup = 0
        ..threshold = -40;
      final img = PresetV118Codec.encode(preset);

      expect(DeviceParameter.standby.decode(img), isTrue);
      expect(DeviceParameter.rotaryLock.decode(img), isTrue);
      expect(DeviceParameter.bridge(1).decode(img), 1);
      expect(DeviceParameter.sceneName.decode(img), 'Stage left');
      expect(DeviceParameter.volume(2, ChannelIo.output).decode(img), -7.25);
      expect(DeviceParameter.volume(2, ChannelIo.input).decode(img), 2.5);
      expect(DeviceParameter.mute(2, ChannelIo.output).decode(img), isTrue);
      expect(DeviceParameter.mute(2, ChannelIo.input).decode(img), isTrue);
      expect(DeviceParameter.mute(1, ChannelIo.input).decode(img), isFalse);
      expect(DeviceParameter.delay(2, ChannelIo.input).decode(img), 1.5);
      expect(DeviceParameter.delay(2, ChannelIo.output).decode(img), 12.75);
      expect(DeviceParameter.polarity(2).decode(img), isTrue);
      expect(DeviceParameter.noiseGate(2).decode(img), isTrue);
      expect(DeviceParameter.load(2).decode(img), 4.0);
      expect(DeviceParameter.source(2).decode(img), 2);
      expect(DeviceParameter.sourceName(2).decode(img), 'AES 3');
      expect(DeviceParameter.speakerName(2).decode(img), 'Sub L');
      expect(DeviceParameter.matrixGain(2, 1).decode(img), -6.0);
      expect(DeviceParameter.matrixMute(2, 1).decode(img), isTrue);
      expect(DeviceParameter.gainMatchingLevel(2, 1).decode(img), -3.0);
      expect(DeviceParameter.gainMatchingDelay(2, 1).decode(img), 0.5);
      expect(DeviceParameter.channelBypass(2, ChannelIo.input).decode(img), isTrue);
      expect(DeviceParameter.channelBypass(2, ChannelIo.output).decode(img), isFalse);
      expect(DeviceParameter.priorityFirst(2).decode(img), 1);
      expect(DeviceParameter.prioritySecond(2).decode(img), 2);
      expect(DeviceParameter.priorityBackup(2).decode(img), 0);
      expect(DeviceParameter.priorityThreshold(2).decode(img), -40);
      expect(
        DeviceParameter.filterBand(2, ChannelIo.output, 3).decode(img),
        preset.channels[2].outputEq.slots[3].band,
      );
      expect(
        DeviceParameter.limiter(ParameterKind.peakThreshold, 2).decode(img),
        preset.channels[2].peakLimiter.thresholdVp,
      );
    });

    test('writeInto changes only the parameter bytes and holds() sees it', () {
      final img = PresetV118Codec.encode(buildTestPreset());
      for (final (p, v) in <(DeviceParameter, Object)>[
        (DeviceParameter.volume(0, ChannelIo.output), -12.5),
        (DeviceParameter.mute(3, ChannelIo.input), true),
        (DeviceParameter.matrixMute(1, 2), false),
        (DeviceParameter.sourceName(0), 'Dante 1'),
        (DeviceParameter.priorityThreshold(1), -60),
      ]) {
        final copy = Uint8List.fromList(img);
        p.writeInto(copy, v);
        expect(p.holds(copy, v), isTrue, reason: '$p');
        final changed = [
          for (var i = 0; i < img.length; i++)
            if (img[i] != copy[i]) i,
        ];
        for (final i in changed) {
          expect(i, inInclusiveRange(p.offset, p.offset + p.length - 1), reason: '$p');
        }
      }
    });

    test('mute and noise gate store 0 for "on"', () {
      expect(DeviceParameter.mute(0, ChannelIo.output).encode(true), [0]);
      expect(DeviceParameter.mute(0, ChannelIo.output).encode(false), [1]);
      expect(DeviceParameter.noiseGate(0).encode(true), [0]);
      expect(DeviceParameter.matrixMute(0, 0).encode(true), [1]);
    });

    test('write paths and evidence', () {
      expect(DeviceParameter.volume(0, ChannelIo.input).writePath, WritePath.singleCommand);
      expect(DeviceParameter.source(0).writePath, WritePath.singleCommand);
      expect(DeviceParameter.rotaryLock.writePath, WritePath.singleCommand);
      expect(DeviceParameter.bridge(1).writePath, WritePath.singleCommand);
      expect(DeviceParameter.priorityFirst(0).writePath, WritePath.stateImport);
      expect(
        DeviceParameter.priorityFirst(0).writePathOn(PlatformGeneration.v119),
        WritePath.singleCommand,
      );
      expect(DeviceParameter.sceneName.writePath, WritePath.readOnly);
      expect(DeviceParameter.outputMode(0).writePath, WritePath.readOnly);
      expect(DeviceParameter.filterBand(0, ChannelIo.input, 0).writePath, WritePath.singleCommand);
      expect(DeviceParameter.matrixMute(0, 0).evidence, Evidence.derived);
      expect(DeviceParameter.volume(0, ChannelIo.output).evidence, Evidence.provenEmulator);
    });

    test('wrong value types are refused', () {
      expect(() => DeviceParameter.volume(0, ChannelIo.input).encode('x'), throwsArgumentError);
      expect(() => DeviceParameter.mute(0, ChannelIo.input).encode(1), throwsArgumentError);
      expect(() => DeviceParameter.sourceName(0).encode('x' * 17), throwsArgumentError);
      expect(() => DeviceParameter.volume(4, ChannelIo.input), throwsRangeError);
    });
  });

  group('commands', () {
    const c = ParameterCommands();

    // Bodies as sent in the v118 emulator sweep (sweep_results.jsonl).
    test('bodies and headers match the emulator sweep', () {
      final vol = c.volume(3, ChannelIo.input, -20.5);
      expect((vol.function, vol.channel, vol.io, hex(vol.body)), (9, 3, 0, '0000a4c1'));
      final mute = c.mute(0, ChannelIo.output, muted: true);
      expect((mute.function, mute.io, hex(mute.body)), (10, 1, '00'));
      final m = c.matrix(0, 2, gainDb: -80, muted: true);
      expect((m.function, m.channel, m.segment, hex(m.body)), (12, 0, 2, '0000a0c201'));
      final d = c.delay(3, ChannelIo.output, 1.5);
      expect((d.function, d.io, hex(d.body)), (14, 1, '0000c03f'));
      final pol = c.polarity(3, inverted: true);
      expect((pol.function, pol.channel, hex(pol.body)), (18, 3, '01'));
      final byp = c.channelBypass(0, ChannelIo.output, bypassed: true);
      expect((byp.function, byp.io, hex(byp.body)), (36, 1, '01'));
      final load = c.load(0, 4);
      expect((load.function, hex(load.body)), (72, '00008040'));
      final ng = c.noiseGate(1, enabled: true);
      expect((ng.function, ng.channel, ng.io, hex(ng.body)), (69, 1, 1, '00'));
      final sb = c.standby(standby: true);
      expect((sb.function, sb.channel, hex(sb.body)), (15, 0, '01'));
      final ngt = c.noiseGateThreshold(2, -70);
      expect((ngt.function, ngt.channel, hex(ngt.body)), (87, 2, 'ba'));
      for (final cmd in [vol, mute, m, d, pol, byp, load, ng, sb, ngt]) {
        expect(cmd.status, CommandStatus.write);
      }
    });

    test('preset save / clear names / directory read bodies', () {
      final save = PresetCommands.save(5, 'Test5');
      expect(save.function, 59);
      expect(save.body.length, 34);
      expect(save.body.sublist(0, 7), [1, 5, ...'Test5'.codeUnits]);
      expect(save.body.sublist(7).every((b) => b == 0), isTrue);
      final clear = PresetCommands.clearAllNames();
      expect((clear.status, clear.body.length), (CommandStatus.store, 34));
      expect(clear.body.first, 3);
      // A directory read always carries the full body: with an empty body
      // the emulator reused the previous request's operation byte.
      final dir = PresetCommands.readDirectory();
      expect((dir.status, dir.body.length), (CommandStatus.read, 34));
      expect(dir.body.every((b) => b == 0), isTrue);
      expect(() => PresetCommands.save(0, ''), throwsA(isA<ValidationException>()));
      expect(() => PresetCommands.save(0, 'Null'), throwsA(isA<ValidationException>()));
      expect(() => PresetCommands.save(0, 'x' * 33), throwsA(isA<ValidationException>()));
      expect(() => PresetCommands.save(0, 'Bühne'), throwsA(isA<ValidationException>()));
    });

    test('invalid values never become a command', () {
      expect(() => c.volume(0, ChannelIo.input, double.nan), throwsA(isA<ValidationException>()));
      expect(() => c.volume(0, ChannelIo.input, 40), throwsA(isA<ValidationException>()));
      expect(() => c.delay(0, ChannelIo.input, -1), throwsA(isA<ValidationException>()));
      expect(() => c.load(0, 0), throwsA(isA<ValidationException>()));
      expect(() => c.matrix(0, 4, gainDb: 0, muted: false), throwsA(isA<ValidationException>()));
      expect(() => c.mute(4, ChannelIo.input, muted: true), throwsA(isA<ValidationException>()));
      expect(() => c.noiseGateThreshold(0, 10), throwsA(isA<ValidationException>()));
    });

    test('forParameter takes the other half of a matrix cell from the state', () {
      final img = PresetV118Codec.encode(buildTestPreset());
      DeviceParameter.matrixGain(1, 3).writeInto(img, -9.0);
      final cmd = c.forParameter(DeviceParameter.matrixMute(1, 3), true, img);
      expect(hex(cmd.body), '${hex(float32Bytes(-9))}01');
      expect(() => c.forParameter(DeviceParameter.outputMode(0), 1, img), throwsArgumentError);
    });

    test('gain matching: an erased partner is sent as 0 (E2E-5), a matrix partner is refused', () {
      final img = PresetV118Codec.encode(buildTestPreset());
      DeviceParameter.gainMatchingLevel(1, 2).writeInto(img, double.nan);
      DeviceParameter.gainMatchingDelay(1, 2).writeInto(img, double.nan);
      final cmd = c.forParameter(DeviceParameter.gainMatchingDelay(1, 2), 1.5, img);
      expect(hex(cmd.body), '${hex(float32Bytes(0))}${hex(float32Bytes(1.5))}');
      // The value being set is never replaced.
      expect(
        () => c.forParameter(DeviceParameter.gainMatchingLevel(1, 2), double.nan, img),
        throwsA(isA<ValidationException>()),
      );
      DeviceParameter.matrixGain(1, 3).writeInto(img, double.nan);
      expect(
        () => c.forParameter(DeviceParameter.matrixMute(1, 3), true, img),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  test('band delta: erased (NaN) fields count as unchanged', () {
    const erased = FilterBand(
      type: 0,
      enabled: false,
      gainDb: 0,
      freqHz: double.nan,
      q: double.nan,
    );
    const next = FilterBand(type: 0, enabled: false, gainDb: 2, freqHz: double.nan, q: double.nan);
    final t = ParameterCommands.bandDelta(erased, next);
    expect(t.gainDb, 2);
    expect(t.freqHz, isNull);
    expect(t.q, isNull);
    expect(ParameterCommands.bandDelta(erased, erased).isEmpty, isTrue);
  });
}
