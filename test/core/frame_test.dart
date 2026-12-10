import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

Uint8List hex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16),
]);

String toHex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  // Vectors generated with the project's Python reference (emulator/proto.py).
  group('framing vectors', () {
    test('freq+boost write, channel 2, slot 2', () {
      final body = Uint8List.fromList([...float32Bytes(63), ...float32Bytes(-3)]);
      final cmd = Command(function: 33, status: 1, channel: 1, segment: 2, body: body);
      final d = cmd.encodeDatagrams();
      expect(d, hasLength(1));
      expect(toHex(d.single), '03d900000115000100005521010102000000000000007c42000040c000154d');
    });

    test('sync read request and its ACK', () {
      final d = Command(function: 27, status: 2).encodeDatagrams().single;
      expect(toHex(d), '03d90000010d00010000551b0200000000000000000d7f');
      expect(toHex(ackFor(d)), '03d90000010d00010100');
      expect(ackMatchesPacket(ackFor(d), d), isTrue);
    });

    test('device ACK as seen from the v118 emulator: fixed header, no echo', () {
      final d = Command(function: 27, status: 2).encodeDatagrams().single;
      final deviceAck = hex('03d994010100000101ff');
      expect(isDeviceAck(deviceAck), isTrue);
      expect(ackMatchesPacket(deviceAck, d), isFalse);
      expect(isDeviceAck(ackFor(d)), isTrue);
      expect(isDeviceAck(d), isFalse, reason: 'data datagram');
      expect(isDeviceAck(Uint8List.fromList([...deviceAck, 0])), isFalse, reason: 'too long');
    });

    test('multi-datagram split keeps lastLen in every datagram', () {
      final body = Uint8List.fromList([for (var i = 0; i < 1024; i++) i & 0xFF]);
      final d = Command(function: 27, status: 2, body: body).encodeDatagrams();
      expect(d.map((x) => x.length), [460, 460, 147]);
      expect(d.map((x) => toHex(x.sublist(0, 10))), [
        '03d90000038900010000',
        '03d90000038900020000',
        '03d90000038900030000',
      ]);
    });

    test('exact 450-byte frame announces 2 datagrams but sends 1 (v118 quirk)', () {
      final d = Command(function: 27, status: 1, body: Uint8List(437)).encodeDatagrams();
      expect(d, hasLength(1));
      expect(toHex(d.single.sublist(0, 10)), '03d90000020000010000');
    });
  });

  group('reassembly', () {
    test('round trip through reordered datagrams', () {
      final body = Uint8List.fromList([for (var i = 0; i < 2232; i++) (i * 7) & 0xFF]);
      final d = Command(function: 27, status: 2, body: body).encodeDatagrams();
      final r = FrameReassembler();
      ReceivedFrame? f;
      for (final x in d.reversed) {
        f = r.add(x) ?? f;
      }
      expect(f, isNotNull);
      expect(f!.header.function, 27);
      expect(f.body, body);
    });

    test('accepts the 450-byte quirk frame', () {
      final d = Command(function: 27, status: 1, body: Uint8List(437)).encodeDatagrams();
      final f = FrameReassembler().add(d.single);
      expect(f?.body.length, 437);
    });

    test('rejects a corrupted checksum', () {
      final d = Command(function: 33, status: 1, body: Uint8List(8)).encodeDatagrams().single;
      d[d.length - 1] ^= 0xFF;
      expect(FrameReassembler().add(d), isNull);
    });

    test('ignores wrong magic and ACKs', () {
      final d = Command(function: 6, status: 2).encodeDatagrams().single;
      expect(FrameReassembler().add(ackFor(d)), isNull);
      final bad = Uint8List.fromList(d)..[0] = 0;
      expect(FrameReassembler().add(bad), isNull);
    });
  });
}
