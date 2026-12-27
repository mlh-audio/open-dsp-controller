import 'dart:typed_data';

import 'checksum.dart';

/// Magic value at the start of every datagram.
const int networkMagic = 55555;

/// Maximum frame bytes carried by one datagram.
const int maxPacketPayload = 450;

/// Size of the per-datagram transport header ("networkData").
const int networkDataSize = 10;

/// Size of the command header inside a frame.
const int commandHeaderSize = 10;

const int _frameStart = 0x55;

/// The 10-byte transport header in front of every datagram.
///
/// Layout (little-endian): u16 magic, i16 mode, u8 packetCount, i16 lastLen,
/// u8 step, u8 state (0 = data, 1 = ACK), u8 pad.
class NetworkData {
  const NetworkData({
    this.magic = networkMagic,
    this.mode = 0,
    required this.packetCount,
    required this.lastLen,
    required this.step,
    this.state = 0,
    this.pad = 0,
  });

  final int magic;
  final int mode;
  final int packetCount;
  final int lastLen;
  final int step;
  final int state;
  final int pad;

  bool get isAck => state == 1;

  Uint8List encode() {
    final b = ByteData(networkDataSize)
      ..setUint16(0, magic, Endian.little)
      ..setInt16(2, mode, Endian.little)
      ..setUint8(4, packetCount)
      ..setInt16(5, lastLen, Endian.little)
      ..setUint8(7, step)
      ..setUint8(8, state)
      ..setUint8(9, pad);
    return b.buffer.asUint8List();
  }

  /// Returns null if [datagram] is too short or has the wrong magic.
  static NetworkData? tryParse(Uint8List datagram) {
    if (datagram.length < networkDataSize) return null;
    final b = ByteData.sublistView(datagram, 0, networkDataSize);
    final magic = b.getUint16(0, Endian.little);
    if (magic != networkMagic) return null;
    return NetworkData(
      magic: magic,
      mode: b.getInt16(2, Endian.little),
      packetCount: b.getUint8(4),
      lastLen: b.getInt16(5, Endian.little),
      step: b.getUint8(7),
      state: b.getUint8(8),
      pad: b.getUint8(9),
    );
  }
}

/// ACK for a received data datagram: its networkData with state set to 1.
///
/// The ACK carries no sequence number, so on its own it cannot be tied to a
/// specific command. See [DeviceSession] for how the engine copes with that.
Uint8List ackFor(Uint8List datagram) {
  final ack = Uint8List.fromList(datagram.sublist(0, networkDataSize));
  ack[8] = 1;
  return ack;
}

/// True if [ack] echoes the first 8 networkData bytes of [packet].
///
/// This is how the controller acknowledges the device's data. The device
/// does NOT acknowledge this way: against the v118 emulator its ACK is a
/// fixed 10-byte header of its own (see [isDeviceAck]), so the engine must
/// not require an echo. Kept for diagnostics and the protocol vectors.
bool ackMatchesPacket(Uint8List ack, Uint8List packet) {
  if (ack.length < networkDataSize || packet.length < networkDataSize) return false;
  for (var i = 0; i < 8; i++) {
    if (ack[i] != packet[i]) return false;
  }
  return true;
}

/// True if [datagram] is an ACK as the device sends it: a bare networkData
/// header with state 1.
///
/// Observed against the v118 emulator (not yet on hardware): the device's
/// ACK does not echo the acknowledged datagram. It carries the device's own
/// header values (mode 404, packet count 1, last length 0, step 1, state 1,
/// pad 0xFF), identical for every datagram. An ACK therefore only says
/// "the device received something"; it cannot be tied to a datagram.
bool isDeviceAck(Uint8List datagram) {
  if (datagram.length != networkDataSize) return false;
  final nd = NetworkData.tryParse(datagram);
  return nd != null && nd.isAck;
}

/// The 10-byte command header at the start of every frame.
class CommandHeader {
  const CommandHeader({
    required this.function,
    required this.status,
    this.channel = 0,
    this.segment = 0,
    this.link = 0,
    this.io = 0,
  });

  final int function;
  final int status;
  final int channel;
  final int segment;

  /// Channel link bitmask (int32); 0 = only [channel].
  final int link;
  final int io;

  Uint8List encode() {
    final b = ByteData(commandHeaderSize)
      ..setUint8(0, _frameStart)
      ..setUint8(1, function)
      ..setUint8(2, status)
      ..setUint8(3, channel)
      ..setUint8(4, segment)
      ..setInt32(5, link, Endian.little)
      ..setUint8(9, io);
    return b.buffer.asUint8List();
  }

  static CommandHeader parse(Uint8List frame) {
    final b = ByteData.sublistView(frame, 0, commandHeaderSize);
    return CommandHeader(
      function: b.getUint8(1),
      status: b.getUint8(2),
      channel: b.getUint8(3),
      segment: b.getUint8(4),
      link: b.getInt32(5, Endian.little),
      io: b.getUint8(9),
    );
  }
}

/// A command: header fields plus body.
class Command {
  Command({
    required this.function,
    required this.status,
    this.channel = 0,
    this.segment = 0,
    this.link = 0,
    this.io = 0,
    Uint8List? body,
  }) : body = body ?? Uint8List(0);

  final int function;
  final int status;
  final int channel;
  final int segment;
  final int link;
  final int io;
  final Uint8List body;

  CommandHeader get header => CommandHeader(
    function: function,
    status: status,
    channel: channel,
    segment: segment,
    link: link,
    io: io,
  );

  /// Header + body + checksum trailer.
  Uint8List encodeFrame() {
    final head = BytesBuilder(copy: false)
      ..add(header.encode())
      ..add(body);
    final f = head.takeBytes();
    return Uint8List.fromList([...f, ...frameChecksum(f)]);
  }

  /// Splits the frame into datagrams by [rule] (default: the v118 sender,
  /// byte for byte). See [Packetisation].
  List<Uint8List> encodeDatagrams([Packetisation rule = Packetisation.v118]) =>
      splitFrame(encodeFrame(), rule);

  @override
  String toString() =>
      'Command(fn=$function st=$status ch=$channel seg=$segment io=$io link=$link body=${body.length}B)';
}

/// How a frame is cut into datagrams. Both rules put 450 frame bytes into
/// every datagram but the last and write the same `lastLen` into every
/// datagram; they differ only for frames whose length is an exact multiple
/// of 450.
enum Packetisation {
  /// The v118 sender: `packetCount = len ~/ 450 + 1` (one too many for an
  /// exact multiple, so an empty last datagram follows) and
  /// `lastLen = len % 450`.
  v118,

  /// The newer platform and its vendor software V1.1.9: `packetCount =
  /// ceil(len / 450)` and `lastLen = 450` for an exact multiple, so no
  /// datagram is announced that does not exist. The platform's 2700-byte
  /// sync frame (6 x 450) is the case that needs it. [proven in the newer
  /// platform's emulator; the amp sends this form itself]
  v119,
}

/// See [Command.encodeDatagrams].
List<Uint8List> splitFrame(Uint8List frame, [Packetisation rule = Packetisation.v118]) {
  final len = frame.length;
  final exact = len > 0 && len % maxPacketPayload == 0;
  final v119 = rule == Packetisation.v119;
  final count = v119 && exact ? len ~/ maxPacketPayload : len ~/ maxPacketPayload + 1;
  final lastLen = v119 && exact ? maxPacketPayload : len % maxPacketPayload;
  Uint8List packet(int step, List<int> chunk) {
    final nd = NetworkData(packetCount: count, lastLen: lastLen, step: step).encode();
    return Uint8List.fromList([...nd, ...chunk]);
  }

  if (len <= maxPacketPayload) return [packet(1, frame)];
  final out = <Uint8List>[];
  for (var step = 1; step <= count; step++) {
    final start = (step - 1) * maxPacketPayload;
    final end = (start + maxPacketPayload).clamp(0, len);
    out.add(packet(step, frame.sublist(start, end)));
  }
  return out;
}

/// A complete, checksum-valid frame received from a peer.
class ReceivedFrame {
  ReceivedFrame(this.header, this.body);
  final CommandHeader header;
  final Uint8List body;
}

/// Reassembles multi-datagram frames.
///
/// Unlike a strictly sequential receiver this tolerates reordering: datagrams
/// are stored by step and the frame completes when every step is present.
/// It also accepts the v118 sender quirk where a frame of exactly 450 bytes
/// announces two datagrams but only sends one.
class FrameReassembler {
  final Map<int, Uint8List> _parts = {};
  int _count = 0;
  int _lastLen = 0;

  void reset() {
    _parts.clear();
    _count = 0;
  }

  /// Feeds one data datagram. Returns the frame once complete and valid.
  /// A complete but invalid frame is dropped and null is returned.
  ReceivedFrame? add(Uint8List datagram) {
    final nd = NetworkData.tryParse(datagram);
    if (nd == null || nd.isAck) return null;
    if (nd.packetCount == 0 || nd.step == 0 || nd.step > nd.packetCount) return null;
    if (nd.packetCount != _count || nd.lastLen != _lastLen) {
      // A different frame started; drop whatever we had.
      _parts.clear();
      _count = nd.packetCount;
      _lastLen = nd.lastLen;
    }
    _parts[nd.step] = datagram.sublist(networkDataSize);

    final haveAll = List.generate(_count, (i) => i + 1).every(_parts.containsKey);
    final quirkComplete =
        _lastLen == 0 &&
        _count > 1 &&
        !_parts.containsKey(_count) &&
        List.generate(_count - 1, (i) => i + 1).every((s) => _parts[s]?.length == maxPacketPayload);
    if (!haveAll && !quirkComplete) return null;

    final b = BytesBuilder(copy: false);
    for (var s = 1; s <= _count; s++) {
      final p = _parts[s];
      if (p != null) b.add(p);
    }
    reset();
    final frame = b.takeBytes();
    if (frame.length < commandHeaderSize + 3 || frame[0] != _frameStart) return null;
    if (!verifyFrameChecksum(frame)) return null;
    return ReceivedFrame(
      CommandHeader.parse(frame),
      Uint8List.fromList(frame.sublist(commandHeaderSize, frame.length - 3)),
    );
  }
}
