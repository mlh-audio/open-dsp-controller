import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

void main() {
  const c = LimiterCommands();

  void expectCmd(Command cmd, int fn, int channel, List<int> body) {
    expect(cmd.function, fn);
    expect(cmd.status, CommandStatus.write);
    expect(cmd.channel, channel);
    expect(cmd.io, ChannelIo.output.code);
    expect(cmd.segment, 0);
    expect(cmd.link, 0);
    expect(cmd.body, body);
  }

  test('bodies follow the documented layout', () {
    expectCmd(c.rmsAttack(0, 200), 37, 0, [0xC8, 0x00]);
    expectCmd(c.rmsRelease(1, 16), 38, 1, [0x10]);
    expectCmd(c.rmsThreshold(2, 40), 39, 2, [0x00, 0x00, 0x20, 0x42]);
    expectCmd(c.rmsBypass(3, true), 46, 3, [1]);
    expectCmd(c.peakHold(0, 500), 40, 0, [0xF4, 0x01]);
    expectCmd(c.peakDecay(0, 1000), 41, 0, [0xE8, 0x03]);
    expectCmd(c.peakThreshold(0, 113), 42, 0, [0x00, 0x00, 0xE2, 0x42]);
    expectCmd(c.peakBypass(0, false), 47, 0, [0]);
  });

  test('frames decode back to the same header and body', () {
    final cmd = c.peakThreshold(3, 56);
    final frame = FrameReassembler().add(cmd.encodeDatagrams().single)!;
    expect(frame.header.function, FunctionCode.peakThreshold);
    expect(frame.header.channel, 3);
    expect(frame.header.io, 1);
    expect(ByteData.sublistView(frame.body).getFloat32(0, Endian.little), 56);
  });

  test('refuses values that must not reach the wire', () {
    expect(() => c.peakThreshold(0, double.nan), throwsA(isA<ValidationException>()));
    expect(() => c.rmsThreshold(0, double.infinity), throwsA(isA<ValidationException>()));
    expect(() => c.peakThreshold(0, -1), throwsA(isA<ValidationException>()));
    expect(() => c.peakThreshold(0, 5000), throwsA(isA<ValidationException>()));
    expect(() => c.rmsRelease(0, 300), throwsA(isA<ValidationException>()));
    expect(() => c.peakHold(0, -5), throwsA(isA<ValidationException>()));
    expect(() => c.peakHold(4, 10), throwsA(isA<ValidationException>()));
  });

  test('preset recall body: operation 2, slot, empty name', () {
    final cmd = PresetCommands.recall(5);
    expect(cmd.function, FunctionCode.preset);
    expect(cmd.status, CommandStatus.write);
    expect(cmd.body.length, 34);
    expect(cmd.body.sublist(0, 2), [2, 5]);
    expect(cmd.body.sublist(2).every((b) => b == 0), isTrue);
    expect(() => PresetCommands.recall(256), throwsA(isA<ValidationException>()));
  });

  test('scene statuses as observed: store and clear 0, recall 1, read 2', () {
    expect(PresetCommands.save(0, 'A').status, CommandStatus.store);
    expect(PresetCommands.save(0, 'A').body.sublist(0, 3), [1, 0, 65]);
    expect(PresetCommands.clearAllNames().status, CommandStatus.store);
    expect(PresetCommands.clearAllNames().body[0], 3);
    expect(PresetCommands.recall(1).status, CommandStatus.write);
    expect(PresetCommands.readDirectory().status, CommandStatus.read);
    final reset = PresetCommands.factoryReset();
    expect(reset.function, 16);
    expect(reset.status, CommandStatus.write);
    expect(reset.body, [1]);
  });

  test('ACK wait backs off to the observed 1.05 s spacing', () {
    const c = SessionConfig();
    expect(
      [for (var i = 1; i <= 8; i++) c.ackTimeoutFor(i).inMilliseconds],
      [150, 300, 600, 1050, 1050, 1050, 1050, 1050],
    );
    const slow = SessionConfig(ackTimeout: Duration(milliseconds: 1500));
    expect(slow.ackTimeoutFor(3).inMilliseconds, 1500);
  });
}
