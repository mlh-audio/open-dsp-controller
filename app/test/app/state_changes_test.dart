// What a whole-state change does to an amp (design v4 guard level 3): the
// value count and the limiter / high-pass checks behind the red hold of the
// .sd import and the slot recall.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/device_tools.dart';
import 'package:open_dsp_controller/core/core.dart';

import '../support/preset_fixture.dart';

void main() {
  final base = PresetV118Codec.encode(buildTestPreset());
  Uint8List copy() => Uint8List.fromList(base);
  DeviceParameter lim(ParameterKind k, int ch) => DeviceParameter.limiter(k, ch);
  final hp = DeviceParameter.filterBand(1, ChannelIo.output, highPassSlot);

  test('the same state changes nothing', () {
    final c = StateChanges.compare(base, copy());
    expect(c.count, 0);
    expect(c.dangerous, isFalse);
  });

  test('a lower limiter or a new high-pass is safe; values are counted', () {
    final after = copy();
    final rms = lim(ParameterKind.rmsThreshold, 0);
    rms.writeInto(after, (rms.decode(base) as double) - 5);
    DeviceParameter.volume(2, ChannelIo.input).writeInto(after, -6.0);
    final c = StateChanges.compare(base, after);
    expect(c.count, 2);
    expect(c.dangerous, isFalse);
  });

  test('a raised or switched-off limiter is named per output', () {
    final after = copy();
    final rms = lim(ParameterKind.rmsThreshold, 0);
    final from = rms.decode(base) as double;
    rms.writeInto(after, from + 10);
    lim(ParameterKind.peakBypass, 3).writeInto(after, true);
    final c = StateChanges.compare(base, after);
    expect(c.dangerous, isTrue);
    expect(c.risingChannels, [0, 3]);
    final r0 = c.limiterRises.firstWhere((r) => r.channel == 0);
    expect(r0.peak, isFalse);
    expect(r0.from, closeTo(from, 0.01));
    expect(r0.to, closeTo(from + 10, 0.01));
    expect(c.limiterRises.firstWhere((r) => r.channel == 3).turnedOff, isTrue);
  });

  test('a high-pass that goes (off or filters bypassed) is named', () {
    final on = copy();
    final band = hp.decode(base) as FilterBand;
    hp.writeInto(on, FilterBand(type: band.type, enabled: true, gainDb: 0, freqHz: 60, q: band.q));
    final off = Uint8List.fromList(on);
    hp.writeInto(
      off,
      FilterBand(type: band.type, enabled: false, gainDb: 0, freqHz: 60, q: band.q),
    );
    expect(StateChanges.compare(on, off).highPassRemoved, [1]);
    final bypassed = Uint8List.fromList(on);
    DeviceParameter.channelBypass(1, ChannelIo.output).writeInto(bypassed, true);
    expect(StateChanges.compare(on, bypassed).highPassRemoved, [1]);
    expect(StateChanges.compare(off, on).dangerous, isFalse, reason: 'safer direction');
  });

  test('ignored offsets are not counted', () {
    final after = copy();
    final vol = DeviceParameter.volume(0, ChannelIo.input);
    vol.writeInto(after, -18.0);
    final c = StateChanges.compare(
      base,
      after,
      ignore: (o) => o >= vol.offset && o < vol.offset + vol.length,
    );
    expect(c.count, 0);
  });
}
