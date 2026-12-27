import 'dart:convert';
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
///   platform digits match its own name, and keeps its own name and its
///   rotary lock byte (the v118 emulator does not take that from an import).
/// * Single commands of both platforms (E2 analysis): rotary lock 17 (0/1),
///   source 11 (0..3), analog input 79 (any byte), gain matching 62
///   (segment 0..2), names 77 (io 0/1), bridge 50 (pair 0/1, value 0/1).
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
/// * Lists the slot directory (59, status 2, operation 0): 24 x 32-byte
///   names, "Null" for an empty slot; a read with an empty body gets no
///   answer (the emulator reused stale bytes). Operation 1 stores the name,
///   operation 3 resets ALL names but keeps the slot data, a recall copies
///   the slot's name into the scene name, as in the v118 emulator.
/// * Keeps one FIR per output (43): status 1 with 2080 bytes stores it,
///   rounded to the 8.24 grid and wrapped like the emulator; status 2
///   answers 2080 bytes; status 6 is ignored (v118 emulator). FIR bypass
///   (44) is stored at channel block +368 and can be read with status 2.
///   [corruptNextFirLoads] stores a wrong tap for the next loads.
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
///
/// With `newerPlatform` it models the platform-106 behaviour our emulator
/// runs showed (`v119_protocol_cleanroom.md` ch. 5 and 11): 2687-byte state
/// (noise gate thresholds -70 dB), the newer packetisation for its replies,
/// imports of 2687 or 2232 bytes without a platform check that leave rotary
/// lock, priorities, gain fields and limiter max values alone and write
/// "PC Recall" as scene name, a legacy conversion of v118-named files (input
/// volumes -18 dB, value from the emulator), 40 directory slots, FIR reset
/// (status 6), noise gate threshold (87, -100..0 dB), limiter values outside
/// the accepted ranges ACKed but ignored (thresholds above max included),
/// peak hold clamped to 1..2000, and output mode 1 also setting the output
/// high-pass (slot 0) to 100 Hz.
///
/// Newer platform single commands (M11, as the E1 emulator analysis showed
/// them), besides the ones of both platforms: priorities 80, customer name 60, RMS auto 48 (0/1), dynamic EQ
/// 19-24 and 53 with the firmware's ranges and **without** a band check
/// (band 4 lands in the next channel, like the firmware), identify 83
/// (status 0 sets, status 1 toggles), and reads of 83, 60, 71 and 4. A
/// network setup write (4) with this amp's MAC is stored and reported to
/// [onNetworkConfig]; nothing else checks it.
class SimulatedAmp {
  SimulatedAmp(
    this.address,
    void Function(SimulatedAmp from, Uint8List data) reply, {
    int seed = 1,
    this.newerPlatform = false,
    this.onNetworkConfig,
  }) : _reply = reply,
       _rng = Random(seed),
       image = initialImage(newerPlatform: newerPlatform);

  /// Platform 106 behaviour (see the class comment).
  final bool newerPlatform;

  Packetisation get _rule => newerPlatform ? Packetisation.v119 : Packetisation.v118;

  final Random _rng;

  /// False: every datagram is ignored, nothing is sent.
  bool online = true;

  /// When false, heartbeat reads get only their ACK and no reply: the amp
  /// still answers, but telemetry goes stale (demo scenario, tests).
  bool answerHeartbeats = true;

  /// Body of the next heartbeat replies.
  Uint8List heartbeatBody = HeartbeatParser.encode();
  int heartbeatsAnswered = 0;
  int discoveriesAnswered = 0;

  /// Made-up model text for discovery replies.
  static const String simModelText = 'SIM AMPLIFIER';

  /// MAC sent in the discovery reply (locally administered, made up).
  List<int> discoveryMac = const [0x02, 0, 0, 0, 0, 1];

  /// List status code sent in the discovery reply (byte 74).
  int discoveryStatus = 0;

  /// Vendor code of the discovery reply (byte 75).
  int discoveryVendorCode = 6;

  /// IP problem flag of the discovery reply (byte 76).
  bool discoveryIpProblem = false;

  /// Probability that one firmware write of a peak threshold leaves the
  /// live DSP value wrong. 0 by default.
  double peakRaceProbability = 0;

  /// Live peak threshold state per channel (true = what the image says).
  final List<bool> livePeakOk = List.filled(SdImageV118.channelCount, true);

  /// Peak threshold writes that reached the live state, per channel.
  final List<int> livePeakWrites = List.filled(SdImageV118.channelCount, 0);

  /// Stored preset slots (full images).
  final Map<int, Uint8List> presetSlots = {};

  /// Names in the slot directory; slots without an entry list as "Null".
  final Map<int, String> presetNames = {};
  int get presetSlotCount => newerPlatform ? 40 : 24;
  int directoryReads = 0;

  /// One FIR per output, factory: unit impulse named "---".
  final List<FirFilter> firs = List.generate(4, (_) => FirFilter.unitImpulse());
  int firLoads = 0;
  int firRemoveRequests = 0;

  /// The next n FIR loads store a wrong value in tap 100.
  int corruptNextFirLoads = 0;
  int recalls = 0;
  int outputModeCommands = 0;

  /// Changes when a network setup moves the amp (see [onNetworkConfig]).
  DeviceAddress address;

  /// Called with each network setup write this amp takes (own MAC).
  final void Function(SimulatedAmp amp, NetworkConfig config)? onNetworkConfig;

  /// Identify ("wink") state, newer platform.
  bool identify = false;

  /// Customer name (function 60), 32 bytes; erased memory at start.
  final Uint8List customerName = Uint8List(32)..fillRange(0, 32, 0xFF);

  /// Run time reported by function 71, minutes.
  int runTimeMinutes = 125;

  /// Serial number reported by function 71 (null = unset, 0xFF).
  String? serial;

  /// Network setup writes taken (own MAC).
  int networkWrites = 0;

  /// Network setup writes ignored because the MAC was not this amp's.
  int networkWritesIgnored = 0;

  /// Mode byte of the network setup (1 DHCP, 2 static).
  int networkMode = 1;
  List<int> networkMask = const [255, 255, 0, 0];
  List<int> networkGateway = const [0, 0, 0, 0];
  final void Function(SimulatedAmp from, Uint8List data) _reply;
  final Uint8List image;
  final FrameReassembler _assembler = FrameReassembler();
  final List<AppliedCommand> applied = [];

  /// Name this amp reports in the first 32 bytes of its image. Flow letter
  /// `B` at index 5 and platform `005` at 9-11, like the documented scheme;
  /// the rest is made up.
  static const String simName = 'SIM00B00-005000';

  /// Name of a newer-platform simulated amp.
  static const String simNameNewer = 'SIM00B00-106119';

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
  static Uint8List initialImage({bool newerPlatform = false}) {
    final img = Uint8List(newerPlatform ? PresetV119.length : SdImageV118.length);
    // Factory state: both output pairs stereo.
    img.fillRange(34, 36, 1);
    final name = newerPlatform ? simNameNewer : simName;
    img.setRange(0, name.length, name.codeUnits);
    if (newerPlatform) {
      img.fillRange(PresetV119.noiseGateOffset, PresetV119.reservedOffset, (-70) & 0xFF);
    }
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
    for (final d in command.encodeDatagrams(_rule)) {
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
      body: DiscoveryInfo.encode(
        name,
        modelText: newerPlatform
            ? latin1.decode(customerName.takeWhile((b) => b != 0).toList())
            : simModelText,
        extra: DiscoveryInfo.encodeInfo(
          mac: discoveryMac,
          status: discoveryStatus,
          maxGainDb: DeviceIdentity.parse(name).maxGainDb ?? 0,
          vendorCode: discoveryVendorCode,
          ipProblem: discoveryIpProblem,
          identifying: identify,
          staticIp: newerPlatform && networkMode == NetworkMode.staticIp.code,
        ),
      ),
    );
    for (final d in reply.encodeDatagrams(_rule)) {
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
      if (newerPlatform) {
        _importNewer(body);
        return;
      }
      if (body.length == SdImageV118.length &&
          body[5] == image[5] &&
          body[9] == image[9] &&
          body[10] == image[10] &&
          body[11] == image[11]) {
        // Like the v118 emulator (finding E2E-3): the rotary lock byte is
        // not taken from an import.
        final lock = image[33];
        image.setRange(32, SdImageV118.length, body, 32);
        image[33] = lock;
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
      for (final d in reply.encodeDatagrams(_rule)) {
        _reply(this, d);
      }
      return;
    }
    if (h.function == FunctionCode.heartbeat) {
      if (h.status != CommandStatus.read || !answerHeartbeats) return;
      heartbeatsAnswered++;
      final reply = Command(
        function: FunctionCode.heartbeat,
        status: 1,
        channel: 0x20,
        segment: 0x0A,
        body: Uint8List.fromList(heartbeatBody),
      );
      for (final d in reply.encodeDatagrams(_rule)) {
        _reply(this, d);
      }
      return;
    }
    if (h.function == FunctionCode.preset && h.status == CommandStatus.read) {
      if (f.body.isEmpty || f.body[0] != PresetCommands.opDirectory) return;
      directoryReads++;
      _send(
        Command(
          function: FunctionCode.preset,
          status: 1,
          channel: 32,
          body: SceneDirectory.encode([for (var i = 0; i < presetSlotCount; i++) presetNames[i]]),
        ),
      );
      return;
    }
    if ((h.function == FunctionCode.fir || h.function == FunctionCode.firBypass) &&
        h.status == CommandStatus.read) {
      if (h.channel > 3) return;
      final c = SdImageV118.channelBase + h.channel * SdImageV118.channelStride;
      _send(
        Command(
          function: h.function,
          status: 1,
          channel: h.channel,
          io: 1,
          body: h.function == FunctionCode.fir
              ? firs[h.channel].encodeUnchecked()
              : Uint8List.fromList([image[c + 368]]),
        ),
      );
      return;
    }
    if (newerPlatform && h.status == CommandStatus.read && _answerNewerRead(h)) return;
    applied.add(AppliedCommand(h, f.body));
    if (h.function == FunctionCode.fir) {
      if (h.status == FirCommands.statusRemove) {
        firRemoveRequests++;
        if (newerPlatform && h.channel < 4) firs[h.channel] = FirFilter.unitImpulse();
      }
      if (h.status == CommandStatus.write &&
          f.body.length == FirFilter.blockSize &&
          h.channel < 4) {
        firLoads++;
        final sent = FirFilter.decode(f.body);
        final taps = [for (final t in sent.taps) _to824(t)];
        if (corruptNextFirLoads > 0) {
          corruptNextFirLoads--;
          taps[100] += 0.25;
        }
        firs[h.channel] = FirFilter(name: sent.name, taps: taps);
      }
      return;
    }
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
      final clamp = clampFilterGainAboveDb;
      if (next != null && clamp != null && next.gainDb > clamp) {
        next = FilterBand(
          type: next.type,
          enabled: next.enabled,
          gainDb: clamp,
          freqHz: next.freqHz,
          q: next.q,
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
      FunctionCode.firBypass,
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
        case FunctionCode.firBypass when body.isNotEmpty:
          image[c + 368] = body[0];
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

  /// Filter gains above this are stored as this value (models a device that
  /// clamps a band; the app must show it as deviating).
  double? clampFilterGainAboveDb;

  void _rollAllPeaks() {
    for (var ch = 0; ch < SdImageV118.channelCount; ch++) {
      _rollPeak(ch);
    }
  }

  void _rollPeak(int ch) {
    livePeakWrites[ch]++;
    livePeakOk[ch] = !(_rng.nextDouble() < peakRaceProbability);
  }

  /// Rounds to the DSP's 8.24 grid and wraps outside -128 .. < 128, like the
  /// v118 emulator (200.0 read back as -56.0).
  static double _to824(double v) {
    final q = (v * (1 << 24)).round().toSigned(32);
    return q / (1 << 24);
  }

  void _send(Command c) {
    for (final d in c.encodeDatagrams(_rule)) {
      _reply(this, d);
    }
  }

  /// Limiter, output mode and preset commands. Returns true if handled.
  bool _applyOther(CommandHeader h, Uint8List body) {
    final b = ByteData.sublistView(body);
    if (h.function == FunctionCode.preset && body.length >= 2) {
      final op = body[0];
      final slot = body[1];
      if (op == 1 && slot < presetSlotCount && body.length >= 34) {
        presetSlots[slot] = Uint8List.fromList(image);
        final name = String.fromCharCodes(body.sublist(2, 34).takeWhile((b) => b != 0));
        presetNames[slot] = name;
      }
      if (op == 3) presetNames.clear();
      if (op == 2) {
        recalls++;
        final stored = presetSlots[slot];
        // The rotary lock is not part of a scene (v118 emulator, E2).
        final lock = image[33];
        if (stored == null) {
          image.fillRange(32, image.length, 0xFF);
        } else {
          image.setRange(32, image.length, stored, 32);
        }
        image[33] = lock;
        final scene = Uint8List(32);
        final n = (presetNames[slot] ?? SceneDirectory.emptyName).codeUnits;
        scene.setRange(0, n.length, n);
        if (stored != null) image.setRange(2160, 2192, scene);
        _rollAllPeaks();
      }
      return true;
    }
    if (_applyParameter(h, body)) return true;
    if (newerPlatform && h.function == FunctionCode.noiseGateThreshold) {
      final v = body.isEmpty ? null : ByteData.sublistView(body).getInt8(0);
      if (v != null && v >= -100 && v <= 0 && h.channel < 4) {
        image[PresetV119.noiseGateOffset + h.channel] = v & 0xFF;
      }
      return true;
    }
    if (_applySingle(h, body)) return true;
    if (newerPlatform && !_inNewerRange(h.function, body)) return true;
    const limiterCodes = {37, 38, 39, 40, 41, 42, 46, 47, FunctionCode.outputMode};
    if (!limiterCodes.contains(h.function)) return false;
    if (h.function == FunctionCode.outputMode) outputModeCommands++;
    final ch = h.channel;
    if (ch >= SdImageV118.channelCount || body.isEmpty) return true;
    final c = SdImageV118.channelBase + ch * SdImageV118.channelStride;
    final img = ByteData.sublistView(image);
    double clamp(double v, int maxOffset) {
      final m = img.getFloat32(c + maxOffset, Endian.little);
      if (newerPlatform) {
        // Outside 0 .. max + 1: ignored, the stored threshold stays.
        final stored = maxOffset == 68 ? 62 : 76;
        return v < 0 || v > m + 1 ? img.getFloat32(c + stored, Endian.little) : v;
      }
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
        var hold = b.getInt16(0, Endian.little);
        if (newerPlatform) hold = hold.clamp(1, 2000);
        img.setInt16(c + 72, hold, Endian.little);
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
        if (newerPlatform && body[0] == 1) {
          final hp = SdImageV118(image).band(ch, ChannelIo.output, highPassSlot);
          SdImageV118.writeBand(
            image,
            ch,
            ChannelIo.output,
            highPassSlot,
            FilterBand(type: hp.type, enabled: true, gainDb: hp.gainDb, freqHz: 100, q: hp.q),
          );
        }
    }
    return true;
  }

  /// Newer platform: limiter values its emulator ignored (ACKed, not
  /// stored). Thresholds must be 0 .. max + 1.
  bool _inNewerRange(int function, Uint8List body) {
    if (body.isEmpty) return false;
    final b = ByteData.sublistView(body);
    return switch (function) {
      37 when body.length >= 2 => b.getUint16(0, Endian.little) >= 1,
      38 => body[0] >= 2 && body[0] <= 32,
      41 when body.length >= 2 => () {
        final v = b.getUint16(0, Endian.little);
        return v >= 20 && v <= 4000;
      }(),
      39 || 42 => true, // checked below with the stored max
      _ => true,
    };
  }

  /// Number of channel-block bytes the v118 sync layout has.
  static const int _v118Length = 2232;

  void _importNewer(Uint8List body) {
    if (body.length != PresetV119.length && body.length != _v118Length) return;
    final old = Uint8List.fromList(image);
    image.setRange(32, body.length, body, 32);
    for (var i = 32; i < _v118Length; i++) {
      if (PresetV119.importIgnores(i)) image[i] = old[i];
    }
    final scene = Uint8List(32)..setRange(0, 9, 'PC Recall'.codeUnits);
    image.setRange(2160, 2192, scene);
    final version = int.tryParse(String.fromCharCodes(body.sublist(12, 15)));
    if (version != null && version < 119) {
      for (var ch = 0; ch < 4; ch++) {
        final c = SdImageV118.channelBase + ch * SdImageV118.channelStride;
        ByteData.sublistView(image).setFloat32(c + 369, -18, Endian.little);
      }
    }
    importsApplied++;
    _rollAllPeaks();
  }

  List<int> get _ipBytes =>
      address.host.split('.').map((x) => int.tryParse(x) ?? 0).toList(growable: false);

  /// Body of a network setup read (function 4, 23 bytes).
  Uint8List get networkConfigBody => Uint8List.fromList([
    ...discoveryMac,
    networkMode,
    ..._ipBytes,
    ...networkMask,
    ...networkGateway,
    3,
    0,
    0,
    0,
  ]);

  bool _answerNewerRead(CommandHeader h) {
    final body = switch (h.function) {
      FunctionCode.identify => Uint8List.fromList([identify ? 1 : 0]),
      FunctionCode.customerName => Uint8List.fromList(customerName),
      FunctionCode.deviceInfo => DeviceInfo.encode(
        ip: _ipBytes,
        mac: discoveryMac,
        serial: serial,
        name: name,
        runTimeMinutes: runTimeMinutes,
      ),
      FunctionCode.networkConfig => networkConfigBody,
      _ => null,
    };
    if (body == null) return false;
    _send(Command(function: h.function, status: 1, channel: 32, segment: 10, body: body));
    return true;
  }

  /// Single commands of both platforms (E2) and of the newer platform only
  /// (M11). Returns true if handled.
  bool _applySingle(CommandHeader h, Uint8List body) {
    const both = {
      FunctionCode.rotaryLock,
      FunctionCode.source,
      FunctionCode.analogInput,
      FunctionCode.gainMatching,
      FunctionCode.channelName,
      FunctionCode.bridge,
    };
    if (!newerPlatform && !both.contains(h.function)) return false;
    final ch = h.channel;
    final chOk = ch < SdImageV118.channelCount;
    final c = SdImageV118.channelBase + ch * SdImageV118.channelStride;
    final b = ByteData.sublistView(body);
    void put(int offset, List<int> bytes) {
      if (offset >= 0 && offset + bytes.length <= image.length) {
        image.setRange(offset, offset + bytes.length, bytes);
      }
    }

    // Dynamic EQ block: no band check, like the firmware.
    final deq = c + 410;
    final band = h.segment;
    switch (h.function) {
      case FunctionCode.rotaryLock:
        if (body.isNotEmpty && body[0] <= 1) image[33] = body[0];
      case FunctionCode.source:
        if (chOk && body.isNotEmpty && body[0] <= 3) image[c + 49] = body[0];
      case FunctionCode.analogInput:
        if (chOk && body.isNotEmpty) image[2196 + ch] = body[0];
      case FunctionCode.bridge:
        if (ch < 2 && body.isNotEmpty && body[0] <= 1) image[34 + ch] = body[0];
      case FunctionCode.priorities:
        if (chOk && body.length >= 4) put(2200 + 4 * ch, body.sublist(0, 4));
      case FunctionCode.gainMatching:
        if (chOk && body.length >= 8 && h.segment < 3) put(c + 8 * h.segment, body.sublist(0, 8));
      case FunctionCode.channelName:
        if (chOk && body.length >= 16) put(c + (h.io == 0 ? 378 : 394), body.sublist(0, 16));
      case FunctionCode.customerName:
        if (body.length >= 32) customerName.setRange(0, 32, body);
      case FunctionCode.rmsAuto:
        if (chOk && body.isNotEmpty && body[0] <= 1) image[c + 67] = body[0];
      case FunctionCode.identify:
        if (h.status == CommandStatus.assign && body.isNotEmpty) {
          identify = body[0] != 0;
        } else if (h.status == CommandStatus.write) {
          identify = !identify;
        }
      case FunctionCode.networkConfig:
        if (h.status != CommandStatus.write || body.length < 23) return true;
        if (!_sameBytes(body.sublist(0, 6), discoveryMac)) {
          networkWritesIgnored++;
          return true;
        }
        networkWrites++;
        final cfg = NetworkConfig.decode(Uint8List.fromList(body.sublist(0, 23)));
        networkMode = body[6];
        if (cfg.mode == NetworkMode.staticIp) {
          networkMask = cfg.mask;
          networkGateway = cfg.gateway;
        }
        if (onNetworkConfig != null) {
          // A setup the amp follows is taken as fitting the network.
          discoveryIpProblem = false;
          onNetworkConfig!.call(this, cfg);
        }
      case FunctionCode.deqAttack when chOk && body.length >= 2:
        if (b.getUint16(0, Endian.little) >= 1) put(deq + band * 2, body.sublist(0, 2));
      case FunctionCode.deqHold when chOk && body.length >= 2:
        final v = b.getUint16(0, Endian.little);
        if (v >= 1 && v <= 500) put(deq + 8 + band * 2, body.sublist(0, 2));
      case FunctionCode.deqRelease when chOk && body.length >= 2:
        final v = b.getUint16(0, Endian.little);
        if (v >= 1 && v <= 2000) put(deq + 16 + band * 2, body.sublist(0, 2));
      case FunctionCode.deqKnee when chOk && body.isNotEmpty:
        if (body[0] >= 1 && body[0] <= 100) put(deq + 24 + band, [body[0]]);
      case FunctionCode.deqPoints when chOk && body.length >= 16:
        put(deq + 28 + band * 16, body.sublist(0, 16));
      case FunctionCode.deqBypass when chOk && body.isNotEmpty:
        image[deq + 104] = body[0];
      case FunctionCode.deqBlock when chOk && body.length >= 105:
        put(deq, body.sublist(0, 105));
      case FunctionCode.deqAttack ||
          FunctionCode.deqHold ||
          FunctionCode.deqRelease ||
          FunctionCode.deqKnee ||
          FunctionCode.deqPoints ||
          FunctionCode.deqBypass ||
          FunctionCode.deqBlock:
        break;
      default:
        return false;
    }
    // Kept out of the generic limiter handling below.
    return true;
  }

  static bool _sameBytes(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
