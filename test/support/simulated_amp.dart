import 'dart:typed_data';

import 'package:open_dsp_controller/core/core.dart';

/// A record of one command the simulated amp applied.
class AppliedCommand {
  AppliedCommand(this.header, this.body);
  final CommandHeader header;
  final Uint8List body;
}

/// A software model of an amplifier, written from the project's protocol
/// documentation. It is NOT the vendor firmware and does not reproduce its
/// timing or its quirks beyond what is listed here:
///
/// * ACKs every data datagram by echoing its transport header with state 1.
/// * Applies filter commands 30-34 (by channel, io, segment = slot and the
///   link bitmask) and the full EQ block 52 to its state image.
/// * Answers a sync read (27, status 2) with its full 2232-byte image, sent
///   once and never retransmitted (worst case for the client).
class SimulatedAmp {
  SimulatedAmp(this.address, void Function(SimulatedAmp from, Uint8List data) reply)
    : _reply = reply,
      image = initialImage();

  final DeviceAddress address;
  final void Function(SimulatedAmp from, Uint8List data) _reply;
  final Uint8List image;
  final FrameReassembler _assembler = FrameReassembler();
  final List<AppliedCommand> applied = [];

  static const List<double> peqDefaultFreqs = [
    20,
    60,
    132,
    290,
    638,
    1405,
    3092,
    6802,
    14966,
    19900,
  ];

  /// Start state: every channel has an active high-pass at 38 Hz (slot 0),
  /// an active low-pass at 125 Hz (slot 9) and disabled PEQs in between,
  /// like a subwoofer preset.
  static Uint8List initialImage() {
    final img = Uint8List(SdImageV118.length);
    img.setRange(0, 7, 'SIM-AMP'.codeUnits);
    for (var ch = 0; ch < SdImageV118.channelCount; ch++) {
      for (final io in ChannelIo.values) {
        for (var s = 0; s < filterSlotCount; s++) {
          SdImageV118.writeBand(img, ch, io, s, initialBand(s));
        }
      }
    }
    return img;
  }

  static FilterBand initialBand(int slot) => switch (slot) {
    highPassSlot => const FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 38, q: 0.707),
    lowPassSlot => const FilterBand(type: 6, enabled: true, gainDb: 0, freqHz: 125, q: 0.707),
    _ => FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: peqDefaultFreqs[slot], q: 1.41),
  };

  SdImageV118 get state => SdImageV118(Uint8List.fromList(image));

  void receive(Uint8List datagram) {
    final nd = NetworkData.tryParse(datagram);
    if (nd == null || nd.isAck) return;
    _reply(this, ackFor(datagram));
    final frame = _assembler.add(datagram);
    if (frame != null) _apply(frame);
  }

  void _apply(ReceivedFrame f) {
    final h = f.header;
    if (h.function == FunctionCode.sync && h.status == CommandStatus.read) {
      final reply = Command(
        function: FunctionCode.sync,
        status: CommandStatus.read,
        body: Uint8List.fromList(image),
      );
      for (final d in reply.encodeDatagrams()) {
        _reply(this, d);
      }
      return;
    }
    applied.add(AppliedCommand(h, f.body));
    final io = h.io == 1 ? ChannelIo.output : ChannelIo.input;
    final channels = h.link == 0
        ? [h.channel]
        : [
            for (var c = 0; c < SdImageV118.channelCount; c++)
              if (h.link & (1 << c) != 0) c,
          ];
    final b = ByteData.sublistView(f.body);
    for (final ch in channels) {
      if (ch >= SdImageV118.channelCount) continue;
      if (h.function == FunctionCode.eqBlock && f.body.length == 141) {
        for (var s = 0; s < filterSlotCount; s++) {
          final o = s * 14;
          SdImageV118.writeBand(
            image,
            ch,
            io,
            s,
            FilterBand.fromRaw(
              rawType: b.getInt8(o),
              gainDb: b.getFloat32(o + 1, Endian.little),
              freqHz: b.getFloat32(o + 5, Endian.little),
              q: b.getFloat32(o + 9, Endian.little),
            ),
          );
        }
        continue;
      }
      if (h.segment >= filterSlotCount) continue;
      final cur = SdImageV118(image).band(ch, io, h.segment);
      FilterBand? next;
      switch (h.function) {
        case FunctionCode.filterType when f.body.isNotEmpty:
          next = FilterBand.fromRaw(
            rawType: b.getInt8(0),
            gainDb: cur.gainDb,
            freqHz: cur.freqHz,
            q: cur.q,
          );
        case FunctionCode.filterBoost when f.body.length >= 4:
          next = FilterBand(
            type: cur.type,
            enabled: cur.enabled,
            gainDb: b.getFloat32(0, Endian.little),
            freqHz: cur.freqHz,
            q: cur.q,
          );
        case FunctionCode.filterFreq when f.body.length >= 4:
          next = FilterBand(
            type: cur.type,
            enabled: cur.enabled,
            gainDb: cur.gainDb,
            freqHz: b.getFloat32(0, Endian.little),
            q: cur.q,
          );
        case FunctionCode.filterFreqBoost when f.body.length >= 8:
          next = FilterBand(
            type: cur.type,
            enabled: cur.enabled,
            gainDb: b.getFloat32(4, Endian.little),
            freqHz: b.getFloat32(0, Endian.little),
            q: cur.q,
          );
        case FunctionCode.filterQ when f.body.length >= 4:
          next = FilterBand(
            type: cur.type,
            enabled: cur.enabled,
            gainDb: cur.gainDb,
            freqHz: cur.freqHz,
            q: b.getFloat32(0, Endian.little),
          );
      }
      if (next != null) SdImageV118.writeBand(image, ch, io, h.segment, next);
    }
  }
}
