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
/// * Takes a sync import (27, status 1) of 2232 bytes if its flow letter and
///   platform digits match its own name, and keeps its own name.
/// * Models the documented import interruption: a datagram of another
///   command that arrives after the first datagram of a multi-datagram
///   import drops the import and that command, both still ACKed; after the
///   second or later import datagram only that command is lost, without ACK.
class SimulatedAmp {
  SimulatedAmp(this.address, void Function(SimulatedAmp from, Uint8List data) reply)
    : _reply = reply,
      image = initialImage();

  final DeviceAddress address;
  final void Function(SimulatedAmp from, Uint8List data) _reply;
  final Uint8List image;
  final FrameReassembler _assembler = FrameReassembler();
  final List<AppliedCommand> applied = [];

  /// Name this amp reports in the first 32 bytes of its image. Flow letter
  /// `B` at index 5 and platform `005` at 9-11, like the documented scheme;
  /// the rest is made up.
  static const String simName = 'SIM00B00-005000';

  /// Imports that arrived complete and were taken.
  int importsApplied = 0;

  /// Imports dropped because another command came in after datagram 1.
  int importsInterrupted = 0;

  /// Foreign commands lost (no ACK) during the later part of an import.
  int commandsLostDuringImport = 0;

  /// Test knob for negative controls: while > 0, each import that starts is
  /// treated as if another sender's command arrived right after its first
  /// datagram (import dropped, everything ACKed). Decremented per use.
  int interruptNextImports = 0;

  // Transport signature (packetCount, lastLen) of the import in progress.
  (int, int)? _openImport;
  final Set<int> _importSteps = {};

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
    img.setRange(0, simName.length, simName.codeUnits);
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
    final open = _openImport;
    if (open != null && (nd.packetCount, nd.lastLen) != open) {
      if (_importSteps.length <= 1) {
        // Import and command are both lost, yet both are acknowledged.
        importsInterrupted++;
        _openImport = null;
        _importSteps.clear();
        _assembler.reset();
        _reply(this, ackFor(datagram));
      } else {
        commandsLostDuringImport++;
      }
      return;
    }
    _reply(this, ackFor(datagram));
    if (nd.step == 1 && nd.packetCount > 1 && _isImportStart(datagram)) {
      _openImport = (nd.packetCount, nd.lastLen);
      _importSteps.clear();
    }
    if (_openImport != null) _importSteps.add(nd.step);
    if (_openImport != null && nd.step == 1 && interruptNextImports > 0) {
      interruptNextImports--;
      importsInterrupted++;
      _openImport = null;
      _importSteps.clear();
      _assembler.reset();
      return;
    }
    final frame = _assembler.add(datagram);
    if (frame != null) {
      _openImport = null;
      _importSteps.clear();
      _apply(frame);
    }
  }

  static bool _isImportStart(Uint8List d) =>
      d.length >= networkDataSize + 3 &&
      d[networkDataSize] == 0x55 &&
      d[networkDataSize + 1] == FunctionCode.sync &&
      d[networkDataSize + 2] == CommandStatus.write;

  void _apply(ReceivedFrame f) {
    final h = f.header;
    if (h.function == FunctionCode.sync && h.status == CommandStatus.write) {
      applied.add(AppliedCommand(h, f.body));
      final body = f.body;
      if (body.length == SdImageV118.length &&
          body[5] == image[5] &&
          body[9] == image[9] &&
          body[10] == image[10] &&
          body[11] == image[11]) {
        image.setRange(32, SdImageV118.length, body, 32);
        importsApplied++;
      }
      return;
    }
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
