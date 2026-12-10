import 'dart:math';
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
/// * Applies the limiter commands 37-42, 46, 47 to its image. A threshold
///   above the positive "max" float stored next to it is clamped to that
///   value (modelled on the documented clamping, values made up).
/// * Recalls preset slots (59, operation 2). A slot that was never stored
///   loads 0xFF into everything after the name, like the documented erased
///   slot. Operation 1 stores the current state.
/// * Records output mode commands (49) and applies the mode byte.
/// * Keeps a separate "live" flag per channel for the peak threshold inside
///   the DSP, which the image does not show. With [peakRaceProbability] > 0
///   every firmware write of a peak threshold (a changed value, an import, a
///   recall) can leave it wrong, as derived in our documentation. Writing the
///   value the image already holds does not touch the live state.
/// * Answers a discovery read (0, status 2) with a 79-byte body (name from
///   its image, a made-up model text, 15 zero bytes) and, like the emulator,
///   does not ACK the request.
/// * Answers a heartbeat read (6, status 2) with [heartbeatBody] (status 1,
///   channel 0x20, segment 0x0A); status 0/1 gets only the ACK.
/// * Answers nothing at all while [online] is false (power off, cable out).
class SimulatedAmp {
  SimulatedAmp(this.address, void Function(SimulatedAmp from, Uint8List data) reply, {int seed = 1})
    : _reply = reply,
      _rng = Random(seed),
      image = initialImage();

  final Random _rng;

  /// False: every datagram is ignored, nothing is sent.
  bool online = true;

  /// Body of the next heartbeat replies.
  Uint8List heartbeatBody = HeartbeatParser.encode();
  int heartbeatsAnswered = 0;
  int discoveriesAnswered = 0;

  /// Made-up model text for discovery replies.
  static const String simModelText = 'SIM AMPLIFIER';

  /// Probability that one firmware write of a peak threshold leaves the
  /// live DSP value wrong. 0 by default.
  double peakRaceProbability = 0;

  /// Live peak threshold state per channel (true = what the image says).
  final List<bool> livePeakOk = List.filled(SdImageV118.channelCount, true);

  /// Peak threshold writes that reached the live state, per channel.
  final List<int> livePeakWrites = List.filled(SdImageV118.channelCount, 0);

  /// Stored preset slots (full images).
  final Map<int, Uint8List> presetSlots = {};
  int recalls = 0;
  int outputModeCommands = 0;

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

  /// Made-up maxima stored next to the thresholds in the start image.
  static const double rmsMax = 90;
  static const double peakMax = 130;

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
      final c = SdImageV118.channelBase + ch * SdImageV118.channelStride;
      ByteData.sublistView(img)
        ..setInt16(c + 59, 10, Endian.little)
        ..setUint8(c + 61, 16)
        ..setFloat32(c + 62, 40, Endian.little)
        ..setFloat32(c + 68, rmsMax, Endian.little)
        ..setInt16(c + 72, 10, Endian.little)
        ..setInt16(c + 74, 100, Endian.little)
        ..setFloat32(c + 76, 56, Endian.little)
        ..setFloat32(c + 81, peakMax, Endian.little)
        ..setFloat32(c + 374, 8, Endian.little);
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

  /// ACK as the device sends it (observed against the v118 emulator): a
  /// fixed header that does not echo the acknowledged datagram.
  static final Uint8List deviceAck = const NetworkData(
    mode: 404,
    packetCount: 1,
    lastLen: 0,
    step: 1,
    state: 1,
    pad: 0xFF,
  ).encode();

  SdImageV118 get state => SdImageV118(Uint8List.fromList(image));

  /// Replaces the device name in the image (zero padded to 32 bytes).
  void setName(String name) {
    image.fillRange(0, 32, 0);
    image.setRange(0, name.length, name.codeUnits);
  }

  /// Sends [command] to the controller unasked, like a change notice.
  void sendUnsolicited(Command command) {
    for (final d in command.encodeDatagrams()) {
      _reply(this, d);
    }
  }

  String get name => String.fromCharCodes(image.sublist(0, 32).takeWhile((b) => b != 0));

  void receive(Uint8List datagram) {
    if (!online) return;
    final nd = NetworkData.tryParse(datagram);
    if (nd == null || nd.isAck) return;
    if (_openImport == null && nd.packetCount == 1 && _isDiscovery(datagram)) {
      final f = FrameReassembler().add(datagram);
      if (f != null && f.header.status == CommandStatus.read) _answerDiscovery();
      return;
    }
    final open = _openImport;
    if (open != null && (nd.packetCount, nd.lastLen) != open) {
      if (_importSteps.length <= 1) {
        // Import and command are both lost, yet both are acknowledged.
        importsInterrupted++;
        _openImport = null;
        _importSteps.clear();
        _assembler.reset();
        _reply(this, deviceAck);
      } else {
        commandsLostDuringImport++;
      }
      return;
    }
    _reply(this, deviceAck);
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

  static bool _isDiscovery(Uint8List d) =>
      d.length >= networkDataSize + 2 &&
      d[networkDataSize] == 0x55 &&
      d[networkDataSize + 1] == FunctionCode.discovery;

  void _answerDiscovery() {
    discoveriesAnswered++;
    final reply = Command(
      function: FunctionCode.discovery,
      status: 1,
      channel: 3,
      segment: 10,
      body: DiscoveryInfo.encode(name, modelText: simModelText, extra: List.filled(15, 0)),
    );
    for (final d in reply.encodeDatagrams()) {
      _reply(this, d);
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
        _rollAllPeaks();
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
    if (h.function == FunctionCode.heartbeat) {
      if (h.status != CommandStatus.read) return;
      heartbeatsAnswered++;
      final reply = Command(
        function: FunctionCode.heartbeat,
        status: 1,
        channel: 0x20,
        segment: 0x0A,
        body: Uint8List.fromList(heartbeatBody),
      );
      for (final d in reply.encodeDatagrams()) {
        _reply(this, d);
      }
      return;
    }
    applied.add(AppliedCommand(h, f.body));
    if (_applyOther(h, f.body)) return;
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

  /// Milestone 7 single commands, stored where the v118 emulator sweep
  /// stored them. Out-of-range values are taken as sent (the simulator does
  /// no checking, like the documented device).
  bool _applyParameter(CommandHeader h, Uint8List body) {
    const codes = {
      FunctionCode.volume,
      FunctionCode.mute,
      FunctionCode.matrix,
      FunctionCode.delay,
      FunctionCode.standby,
      FunctionCode.polarity,
      FunctionCode.channelBypass,
      FunctionCode.noiseGate,
      FunctionCode.load,
    };
    if (!codes.contains(h.function)) return false;
    if (h.function == FunctionCode.standby) {
      if (body.isNotEmpty) image[32] = body[0];
      return true;
    }
    final io = h.io == 1 ? ChannelIo.output : ChannelIo.input;
    final channels = h.link == 0
        ? [h.channel]
        : [
            for (var c = 0; c < SdImageV118.channelCount; c++)
              if (h.link & (1 << c) != 0) c,
          ];
    final b = ByteData.sublistView(body);
    final img = ByteData.sublistView(image);
    final input = io == ChannelIo.input;
    for (final ch in channels) {
      if (ch >= SdImageV118.channelCount) continue;
      // Offsets written out independently of the app's parameter model, from
      // the layout documentation and the emulator sweep.
      final c = SdImageV118.channelBase + ch * SdImageV118.channelStride;
      switch (h.function) {
        case FunctionCode.volume when body.length >= 4:
          img.setFloat32(c + (input ? 369 : 44), b.getFloat32(0, Endian.little), Endian.little);
        case FunctionCode.delay when body.length >= 4:
          img.setFloat32(c + (input ? 50 : 54), b.getFloat32(0, Endian.little), Endian.little);
        case FunctionCode.load when body.length >= 4:
          img.setFloat32(c + 374, b.getFloat32(0, Endian.little), Endian.little);
        case FunctionCode.mute when body.isNotEmpty:
          image[input ? 2192 + ch : c + 48] = body[0];
        case FunctionCode.polarity when body.isNotEmpty:
          image[c + 58] = body[0];
        case FunctionCode.channelBypass when body.isNotEmpty:
          image[c + (input ? 225 : 366)] = body[0];
        case FunctionCode.noiseGate when body.isNotEmpty:
          image[c + 373] = body[0];
        case FunctionCode.matrix when body.length >= 5 && h.segment < 4:
          final gain = b.getFloat32(0, Endian.little);
          if (rejectMatrixBelowDb != null && gain < rejectMatrixBelowDb!) continue;
          img.setFloat32(c + 24 + 5 * h.segment, gain, Endian.little);
          image[c + 28 + 5 * h.segment] = body[4];
      }
    }
    return true;
  }

  /// Test knob: matrix gains below this value are acknowledged but not
  /// stored (models a device that rejects a value).
  double? rejectMatrixBelowDb;

  void _rollAllPeaks() {
    for (var ch = 0; ch < SdImageV118.channelCount; ch++) {
      _rollPeak(ch);
    }
  }

  void _rollPeak(int ch) {
    livePeakWrites[ch]++;
    livePeakOk[ch] = !(_rng.nextDouble() < peakRaceProbability);
  }

  /// Limiter, output mode and preset commands. Returns true if handled.
  bool _applyOther(CommandHeader h, Uint8List body) {
    final b = ByteData.sublistView(body);
    if (h.function == FunctionCode.preset && body.length >= 2) {
      final op = body[0];
      final slot = body[1];
      if (op == 1) presetSlots[slot] = Uint8List.fromList(image);
      if (op == 3) presetSlots.remove(slot);
      if (op == 2) {
        recalls++;
        final stored = presetSlots[slot];
        if (stored == null) {
          image.fillRange(32, SdImageV118.length, 0xFF);
        } else {
          image.setRange(32, SdImageV118.length, stored, 32);
        }
        _rollAllPeaks();
      }
      return true;
    }
    if (_applyParameter(h, body)) return true;
    const limiterCodes = {37, 38, 39, 40, 41, 42, 46, 47, FunctionCode.outputMode};
    if (!limiterCodes.contains(h.function)) return false;
    if (h.function == FunctionCode.outputMode) outputModeCommands++;
    final ch = h.channel;
    if (ch >= SdImageV118.channelCount || body.isEmpty) return true;
    final c = SdImageV118.channelBase + ch * SdImageV118.channelStride;
    final img = ByteData.sublistView(image);
    double clamp(double v, int maxOffset) {
      final m = img.getFloat32(c + maxOffset, Endian.little);
      return m.isFinite && m > 0 && v > m ? m : v;
    }

    switch (h.function) {
      case 37 when body.length >= 2:
        img.setInt16(c + 59, b.getInt16(0, Endian.little), Endian.little);
      case 38:
        img.setUint8(c + 61, body[0]);
      case 39 when body.length >= 4:
        img.setFloat32(c + 62, clamp(b.getFloat32(0, Endian.little), 68), Endian.little);
      case 46:
        img.setUint8(c + 66, body[0]);
      case 40 when body.length >= 2:
        img.setInt16(c + 72, b.getInt16(0, Endian.little), Endian.little);
      case 41 when body.length >= 2:
        img.setInt16(c + 74, b.getInt16(0, Endian.little), Endian.little);
      case 42 when body.length >= 4:
        final before = img.getFloat32(c + 76, Endian.little);
        final v = clamp(b.getFloat32(0, Endian.little), 81);
        img.setFloat32(c + 76, v, Endian.little);
        if (v != before) _rollPeak(ch);
      case 47:
        img.setUint8(c + 80, body[0]);
      case FunctionCode.outputMode:
        img.setUint8(c + 367, body[0]);
    }
    return true;
  }
}
