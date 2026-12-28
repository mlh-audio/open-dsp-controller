import 'dart:convert';
import 'dart:typed_data';

import '../model/device_parameter.dart';
import '../model/filter_band.dart';
import '../model/float32.dart';
import '../model/validation.dart';
import '../problem/problem.dart';
import 'frame.dart';
import 'function_codes.dart';

/// Encoders for the single-value commands of milestone 7 in the documented
/// platform-005 (v118) layout.
///
/// Header fields follow what the v118 emulator sweep sent and read back:
///
/// | Code | Body | Header | Stored at (channel block / image) |
/// |---|---|---|---|
/// | 9 volume | f32 dB | channel, io | in +369, out +44 |
/// | 10 mute | u8, 0 = muted | channel, io | in 2192 + ch, out +48 |
/// | 12 matrix | f32 dB + u8 mute | channel = output, segment = input | +24 + 5 x input |
/// | 14 delay | f32 ms | channel, io | in +50, out +54 |
/// | 15 standby | u8, 1 = standby | - | 32 |
/// | 18 polarity | u8, 1 = inverted | channel | +58 |
/// | 36 channel bypass | u8, 1 = bypassed | channel, io | in +225, out +366 |
/// | 44 FIR bypass | u8, 1 = bypassed | channel, io = output | +368 |
/// | 69 noise gate | u8, 0 = on | channel, io = output | +373 |
/// | 72 load | f32 Ohm | channel | +374 |
///
/// Both platforms (E1 analysis for the newer platform; E2 analysis, Dec
/// 2026, for v118: single command and a full import of the same value give
/// the same state image, DSP words and EEPROM bytes in the v118 emulator):
///
/// | Code | Body | Header | Stored at |
/// |---|---|---|---|
/// | 17 rotary lock | u8, 1 = locked | - | 33 |
/// | 11 source | u8 0..3 | channel, io = input | +49 |
/// | 62 gain matching | f32 dB + f32 ms | channel, segment = source 0..2 | +8 x source |
/// | 77 name | 16 B | channel, io 0 = source / 1 = speaker | +378 / +394 |
/// | 79 analog input | u8 0..3 | channel | 2196 + ch |
/// | 50 bridge | u8 0/1 | channel = pair | 34 + pair |
///
/// Newer platform only (E1 analysis, newer-platform emulator write +
/// read-back; the v118 adapter never sends these; v118 ignores code 80):
///
/// | Code | Body | Header | Stored at |
/// |---|---|---|---|
/// | 80 priorities | first, second, backup, threshold (s8) | channel | 2200 + 4 ch |
/// | 19/20/21 dyn. EQ attack/hold/release | u16 ms | channel, segment = band | +410/+418/+426 + 2 band |
/// | 23 dyn. EQ knee | u8 | channel, segment = band | +434 + band |
/// | 22 dyn. EQ points | 4 x f32 | channel, segment = band | +438 + 16 band |
/// | 24 dyn. EQ bypass | u8 | channel | +514 |
/// | 53 dyn. EQ block | 105 B | channel | +410 |
///
/// The firmware checks neither body lengths nor the band index of the
/// dynamic EQ (band 4 writes into the next channel). Workarounds: every
/// encoder sends the exact size, bands are refused outside 0..3, the analog
/// input outside 0..3.
///
/// Every encoder validates its value with [ChannelLimits] (placeholder
/// ranges) and refuses values that must never reach the wire (non-finite
/// floats, values outside their storage type), also when the caller skipped
/// validation.
class ParameterCommands {
  const ParameterCommands({
    this.limits = const ChannelLimits(),
    this.filterLimits = const FilterLimits(),
  });

  final ChannelLimits limits;

  /// Ranges of filter band writes (app-side placeholders).
  final FilterLimits filterLimits;

  /// Code 9: input or output volume in dB.
  Command volume(int channel, ChannelIo io, double db) {
    limits.checkVolume(db);
    return _ch(FunctionCode.volume, channel, io: io, body: _f32('volumeDb', db));
  }

  /// Code 10: input or output mute. The device stores 0 for muted.
  Command mute(int channel, ChannelIo io, {required bool muted}) =>
      _ch(FunctionCode.mute, channel, io: io, body: _u8(muted ? 0 : 1));

  /// Code 12: one matrix cell of [output], fed by [input]. The command
  /// always carries gain and mute together. Mute byte 1 = muted is
  /// [derived] from our own preset builder, not confirmed on hardware.
  Command matrix(int output, int input, {required double gainDb, required bool muted}) {
    limits.checkMatrixGain(gainDb);
    if (input < 0 || input >= 4) throw ValidationException('matrix input $input out of 0..3');
    return _ch(
      FunctionCode.matrix,
      output,
      segment: input,
      body: Uint8List.fromList([..._f32('matrixGainDb', gainDb), muted ? 1 : 0]),
    );
  }

  /// Code 14: input or output delay in ms.
  Command delay(int channel, ChannelIo io, double ms) {
    limits.checkDelay(ms, input: io == ChannelIo.input);
    return _ch(FunctionCode.delay, channel, io: io, body: _f32('delayMs', ms));
  }

  /// Code 18: output polarity (the device state has no input polarity).
  Command polarity(int channel, {required bool inverted}) =>
      _ch(FunctionCode.polarity, channel, body: _u8(inverted ? 1 : 0));

  /// Code 36: bypass of the whole filter block of one channel side.
  Command channelBypass(int channel, ChannelIo io, {required bool bypassed}) =>
      _ch(FunctionCode.channelBypass, channel, io: io, body: _u8(bypassed ? 1 : 0));

  /// Code 69: noise gate on/off of an output. The device stores 0 for "on".
  Command noiseGate(int channel, {required bool enabled}) =>
      _ch(FunctionCode.noiseGate, channel, io: ChannelIo.output, body: _u8(enabled ? 0 : 1));

  /// Code 44: FIR bypass of an output, 1 = bypassed (factory value).
  /// v118 emulator: stored at channel block +368, read back via the image.
  Command firBypass(int channel, {required bool bypassed}) =>
      _ch(FunctionCode.firBypass, channel, io: ChannelIo.output, body: _u8(bypassed ? 1 : 0));

  /// Code 72: nominal load of an output in Ohm.
  Command load(int channel, double ohms) {
    limits.checkLoad(ohms);
    return _ch(FunctionCode.load, channel, body: _f32('loadOhms', ohms));
  }

  /// Code 15: standby of the whole amp (1 = standby).
  Command standby({required bool standby}) => Command(
    function: FunctionCode.standby,
    status: CommandStatus.write,
    body: _u8(standby ? 1 : 0),
  );

  /// Newer platform only, code 87: noise gate threshold in dB, one signed
  /// byte per output (stored at 2232 + channel of the 2687-byte state).
  /// Proven in the newer-platform emulator; the v118 adapter never sends it.
  Command noiseGateThreshold(int channel, int db) {
    limits.checkNoiseGateThreshold(db);
    if (db < -128 || db > 127) throw ValidationException('threshold $db does not fit a byte');
    return _ch(
      FunctionCode.noiseGateThreshold,
      channel,
      io: ChannelIo.output,
      body: Uint8List.fromList([db & 0xFF]),
    );
  }

  // -- Both platforms (E2) / newer platform (E1) ------------------------------

  /// Code 50: bridge mode of output [pair] (0 = outputs 1+2, 1 = outputs
  /// 3+4), see [PairMode]. The firmware stores only 0 and 1 from this
  /// command.
  Command bridge(int pair, int value) {
    if (pair < 0 || pair > 1) throw ValidationException('bridge pair $pair out of 0..1');
    if (value < 0 || value > 1) throw ValidationException('bridge value $value must be 0 or 1');
    return Command(
      function: FunctionCode.bridge,
      status: CommandStatus.write,
      channel: pair,
      body: _u8(value),
    );
  }

  /// Code 17: rotary encoder / display lock of the whole amp.
  Command rotaryLock({required bool locked}) => Command(
    function: FunctionCode.rotaryLock,
    status: CommandStatus.write,
    body: _u8(locked ? 1 : 0),
  );

  /// Code 11: input source of [channel], see [InputSource].
  Command source(int channel, int code) {
    _code('source', code, 3);
    return _ch(FunctionCode.source, channel, io: ChannelIo.input, body: _u8(code));
  }

  /// Code 79: analog input 0..3 feeding [channel] (vendor label
  /// "Analog-1..4"). The firmware writes any byte into the DSP mux.
  Command analogInput(int channel, int input) {
    _code('analogInput', input, 3);
    return _ch(FunctionCode.analogInput, channel, io: ChannelIo.input, body: _u8(input));
  }

  /// Code 62: gain matching of input [source] (0 analog, 1 network audio,
  /// 2 AES) of [channel]. Level and delay always travel together.
  Command gainMatching(
    int channel,
    int source, {
    required double levelDb,
    required double delayMs,
  }) {
    _code('gain matching source', source, 2);
    limits.checkGainMatching(levelDb);
    limits.checkGainMatchingDelay(delayMs);
    return _ch(
      FunctionCode.gainMatching,
      channel,
      io: ChannelIo.input,
      segment: source,
      body: Uint8List.fromList([
        ..._f32('gainMatchingDb', levelDb),
        ..._f32('gainMatchingDelayMs', delayMs),
      ]),
    );
  }

  /// Code 77, io = input: source name of [channel] (16 bytes, zero padded).
  Command sourceName(int channel, String name) => _name(channel, ChannelIo.input, name);

  /// Code 77, io = output: speaker name of [channel].
  Command speakerName(int channel, String name) => _name(channel, ChannelIo.output, name);

  Command _name(int channel, ChannelIo io, String name) {
    ChannelLimits.checkText(io == ChannelIo.input ? 'sourceName' : 'speakerName', name, 16);
    return _ch(FunctionCode.channelName, channel, io: io, body: textField(name, 16));
  }

  /// Code 60: customer name of the device (32 bytes, zero padded).
  Command customerName(String name) {
    ChannelLimits.checkText('customerName', name, 32);
    return Command(
      function: FunctionCode.customerName,
      status: CommandStatus.write,
      body: textField(name, 32),
    );
  }

  /// Code 80: input priorities of [channel]. All four bytes travel
  /// together: first and second source (codes 0..2 as in [source]), backup
  /// on (1) or off (0), threshold in dB. The firmware stores them without a
  /// check.
  Command priorities(
    int channel, {
    required int first,
    required int second,
    required int backup,
    required int threshold,
  }) {
    for (final (n, v) in [('first', first), ('second', second), ('backup', backup)]) {
      if (v < 0 || v > 255) throw ValidationException('priority $n $v does not fit a byte');
    }
    limits.checkPriorityThreshold(threshold);
    return _ch(
      FunctionCode.priorities,
      channel,
      io: ChannelIo.input,
      body: Uint8List.fromList([first, second, backup, threshold & 0xFF]),
    );
  }

  /// Code 19: dynamic EQ attack of [band], ms.
  Command deqAttack(int channel, int band, int ms) {
    DynamicEqLimits.attackMs.check(ms);
    return _deq(FunctionCode.deqAttack, channel, band, _u16(ms));
  }

  /// Code 20: dynamic EQ hold of [band], ms.
  Command deqHold(int channel, int band, int ms) {
    DynamicEqLimits.holdMs.check(ms);
    return _deq(FunctionCode.deqHold, channel, band, _u16(ms));
  }

  /// Code 21: dynamic EQ release of [band], ms.
  Command deqRelease(int channel, int band, int ms) {
    DynamicEqLimits.releaseMs.check(ms);
    return _deq(FunctionCode.deqRelease, channel, band, _u16(ms));
  }

  /// Code 23: dynamic EQ knee of [band].
  Command deqKnee(int channel, int band, int knee) {
    DynamicEqLimits.knee.check(knee);
    return _deq(FunctionCode.deqKnee, channel, band, _u8(knee));
  }

  /// Code 22: the four curve points of [band], see
  /// [DynamicEqLimits.checkPoints]. The firmware builds its level -> gain
  /// table from them and stores them without a check.
  Command deqPoints(int channel, int band, List<double> points) {
    DynamicEqLimits.checkPoints(points);
    final body = Uint8List(16);
    final b = ByteData.sublistView(body);
    for (var i = 0; i < 4; i++) {
      b.setFloat32(i * 4, points[i], Endian.little);
    }
    return _deq(FunctionCode.deqPoints, channel, band, body);
  }

  /// Code 24: bypass of the whole dynamic EQ of [channel] (one byte; the
  /// firmware ignores the band).
  Command deqBypass(int channel, {required bool bypassed}) =>
      _deq(FunctionCode.deqBypass, channel, 0, _u8(bypassed ? 1 : 0));

  /// Code 53: the whole 105-byte dynamic EQ block of [channel], for
  /// example to restore it. Every field is checked like the single
  /// commands; crossover frequencies only for being finite.
  Command deqBlock(int channel, Uint8List block) {
    if (block.length != DeviceParameter.deqBlockLength) {
      throw ValidationException(
        'dynamic EQ block must be ${DeviceParameter.deqBlockLength} bytes, got ${block.length}',
      );
    }
    final b = ByteData.sublistView(block);
    for (var band = 0; band < 4; band++) {
      DynamicEqLimits.attackMs.check(b.getUint16(band * 2, Endian.little));
      DynamicEqLimits.holdMs.check(b.getUint16(8 + band * 2, Endian.little));
      DynamicEqLimits.releaseMs.check(b.getUint16(16 + band * 2, Endian.little));
      DynamicEqLimits.knee.check(block[24 + band]);
      DynamicEqLimits.checkPoints([
        for (var i = 0; i < 4; i++) b.getFloat32(28 + band * 16 + i * 4, Endian.little),
      ]);
    }
    for (var i = 0; i < 3; i++) {
      HardLimits.finite('deqCrossover', b.getFloat32(92 + i * 4, Endian.little));
    }
    return _ch(
      FunctionCode.deqBlock,
      channel,
      io: ChannelIo.output,
      body: Uint8List.fromList(block),
    );
  }

  Command _deq(int fn, int channel, int band, Uint8List body) {
    DynamicEqLimits.checkBand(band);
    return _ch(fn, channel, io: ChannelIo.output, segment: band, body: body);
  }

  /// Parameters that share one command: a write of one of them sends the
  /// others too (from the pending values, else as stored). Null for
  /// parameters with a command of their own.
  /// The fields of [next] that differ from [current] (float32 precision),
  /// as a target for [planBandDelta].
  static BandTarget bandDelta(FilterBand current, FilterBand next) {
    // Erased memory reads as NaN; NaN never equals itself, so without this
    // an erased field would count as changed and be sent (and refused).
    bool same(double a, double b) {
      final x = toFloat32(a), y = toFloat32(b);
      return x == y || (x.isNaN && y.isNaN);
    }

    return BandTarget(
      type: next.type == current.type ? null : next.type,
      enabled: next.enabled == current.enabled ? null : next.enabled,
      gainDb: same(next.gainDb, current.gainDb) ? null : next.gainDb,
      freqHz: same(next.freqHz, current.freqHz) ? null : next.freqHz,
      q: same(next.q, current.q) ? null : next.q,
    );
  }

  static Object? commandGroup(DeviceParameter p) => switch (p.kind) {
    ParameterKind.matrixGain || ParameterKind.matrixMute => ('matrix', p.channel, p.index),
    ParameterKind.gainMatchingLevel ||
    ParameterKind.gainMatchingDelay => ('gainMatching', p.channel, p.index),
    ParameterKind.priorityFirst ||
    ParameterKind.prioritySecond ||
    ParameterKind.priorityBackup ||
    ParameterKind.priorityThreshold => ('priorities', p.channel),
    _ => null,
  };

  /// Checks [v] for [p] without sending anything: type and storage first
  /// ([ValidationException] instead of [ArgumentError]), then the range
  /// checks of the parameter's encoder. [current] is the state the value
  /// would go into (needed for matrix cells). Used by the live controller
  /// and by offline show-file edits.
  void validateValue(DeviceParameter p, Object v, Uint8List current) {
    final l = limits;
    // Type and storage checks first: encode throws ArgumentError.
    try {
      p.encode(v);
    } on ArgumentError catch (e) {
      throw ValidationException('${p.name}: ${e.message}');
    }
    switch (p.kind) {
      case ParameterKind.gainMatchingLevel:
        l.checkGainMatching((v as num).toDouble());
      case ParameterKind.gainMatchingDelay:
        l.checkGainMatchingDelay((v as num).toDouble());
      case ParameterKind.priorityThreshold:
        l.checkPriorityThreshold(v as int);
      case ParameterKind.sourceName || ParameterKind.speakerName || ParameterKind.sceneName:
        ChannelLimits.checkText(p.name, v as String, p.length);
      case ParameterKind.source || ParameterKind.analogInput:
        // Source codes: 0 analog; 1 network audio, 2 AES, 3 priority/backup
        // [derived]. Analog inputs 0..3 (vendor label Analog-1..4).
        if (v is! int || v < 0 || v > 3) {
          throw ValidationException(
            '${p.name} must be 0..3, got $v',
            code: ProblemCode.writeOutOfRange,
            facts: {
              ProblemFact.parameter: p.name,
              ProblemFact.requested: v,
              ProblemFact.min: 0,
              ProblemFact.max: 3,
            },
          );
        }
      case ParameterKind.deqAttack:
        DynamicEqLimits.attackMs.check(v as int);
      case ParameterKind.deqHold:
        DynamicEqLimits.holdMs.check(v as int);
      case ParameterKind.deqRelease:
        DynamicEqLimits.releaseMs.check(v as int);
      case ParameterKind.deqKnee:
        DynamicEqLimits.knee.check(v as int);
      case ParameterKind.deqPoints:
        DynamicEqLimits.checkPoints([for (final x in v as List) (x as num).toDouble()]);
      case ParameterKind.priorityBackup:
        if (v is! int || v < 0 || v > 1) {
          throw ValidationException('${p.name} must be 0 (off) or 1 (on), got $v');
        }
      case ParameterKind.priorityFirst || ParameterKind.prioritySecond:
        // Source codes 0..2 follow the documented order analog / network
        // audio / AES [derived].
        if (v is! int || v < 0 || v > 2) {
          throw ValidationException('${p.name} must be a source code 0..2, got $v');
        }
      case ParameterKind.bridge:
        // Raw byte: only "off" (0) and the value 1 are offered until the
        // meaning of other values is known.
        if (v is! int || v < 0 || v > 1) {
          throw ValidationException('${p.name} must be 0 or 1, got $v');
        }
      case ParameterKind.filterBand:
        // Only the fields that change are checked: the device's own state
        // may hold values outside the placeholders (Q = 0 on a disabled
        // HP/LP slot, milestone 5) that a write leaves alone.
        final band = v as FilterBand;
        final target = bandDelta(p.decode(current) as FilterBand, band);
        if (!target.isEmpty) {
          filterLimits
            ..validate(target, slot: p.index!)
            ..checkShelf(band, slot: p.index!);
        }
      case _ when p.writePath == WritePath.singleCommand:
        // Builds the command once against an empty state, which runs the
        // encoder's own range checks.
        forParameter(p, v, current);
      default:
        break;
    }
  }

  /// The single command that sets [parameter] to [value]. [current] is the
  /// device state the command is planned against; matrix commands take the
  /// other half of the cell (gain or mute) from it.
  ///
  /// Throws [ArgumentError] for parameters without a single command and
  /// [ValidationException] for values outside the limits.
  ///
  /// Parameters that share a command ([commandGroup]) take the other fields
  /// from [pending] first, then from [current].
  Command forParameter(
    DeviceParameter parameter,
    Object value,
    Uint8List current, {
    Map<DeviceParameter, Object> pending = const {},
  }) {
    final ch = parameter.channel;
    final io = parameter.io;
    final ix = parameter.index;
    Object other(DeviceParameter q) => q == parameter ? value : (pending[q] ?? q.decode(current));
    // Neutral stand-in for an erased partner that is not being set.
    double? erased(DeviceParameter q) => q == parameter || pending.containsKey(q) ? null : 0;
    return switch (parameter.kind) {
      ParameterKind.volume => volume(ch!, io!, _double(value)),
      ParameterKind.mute => mute(ch!, io!, muted: _bool(value)),
      ParameterKind.delay => delay(ch!, io!, _double(value)),
      ParameterKind.channelBypass => channelBypass(ch!, io!, bypassed: _bool(value)),
      ParameterKind.matrixGain || ParameterKind.matrixMute => matrix(
        ch!,
        ix!,
        gainDb: _usable(DeviceParameter.matrixGain(ch, ix), other, 'matrix gain'),
        muted: _bool(other(DeviceParameter.matrixMute(ch, ix))),
      ),
      ParameterKind.polarity => polarity(ch!, inverted: _bool(value)),
      ParameterKind.noiseGate => noiseGate(ch!, enabled: _bool(value)),
      ParameterKind.noiseGateThreshold => noiseGateThreshold(ch!, _intValue(value)),
      ParameterKind.firBypass => firBypass(ch!, bypassed: _bool(value)),
      ParameterKind.load => load(ch!, _double(value)),
      ParameterKind.standby => standby(standby: _bool(value)),
      ParameterKind.rotaryLock => rotaryLock(locked: _bool(value)),
      ParameterKind.bridge => bridge(ix!, _intValue(value)),
      ParameterKind.source => source(ch!, _intValue(value)),
      ParameterKind.analogInput => analogInput(ch!, _intValue(value)),
      ParameterKind.sourceName => sourceName(ch!, _text(value)),
      ParameterKind.speakerName => speakerName(ch!, _text(value)),
      ParameterKind.gainMatchingLevel || ParameterKind.gainMatchingDelay => gainMatching(
        ch!,
        ix!,
        levelDb: _usable(
          DeviceParameter.gainMatchingLevel(ch, ix),
          other,
          'gain matching level',
          erasedAs: erased(DeviceParameter.gainMatchingLevel(ch, ix)),
        ),
        delayMs: _usable(
          DeviceParameter.gainMatchingDelay(ch, ix),
          other,
          'gain matching delay',
          erasedAs: erased(DeviceParameter.gainMatchingDelay(ch, ix)),
        ),
      ),
      ParameterKind.priorityFirst ||
      ParameterKind.prioritySecond ||
      ParameterKind.priorityBackup ||
      ParameterKind.priorityThreshold => priorities(
        ch!,
        first: _intValue(other(DeviceParameter.priorityFirst(ch))),
        second: _intValue(other(DeviceParameter.prioritySecond(ch))),
        backup: _intValue(other(DeviceParameter.priorityBackup(ch))),
        threshold: _intValue(other(DeviceParameter.priorityThreshold(ch))),
      ),
      ParameterKind.deqAttack => deqAttack(ch!, ix!, _intValue(value)),
      ParameterKind.deqHold => deqHold(ch!, ix!, _intValue(value)),
      ParameterKind.deqRelease => deqRelease(ch!, ix!, _intValue(value)),
      ParameterKind.deqKnee => deqKnee(ch!, ix!, _intValue(value)),
      ParameterKind.deqPoints => deqPoints(ch!, ix!, _doubles(value)),
      ParameterKind.deqBypass => deqBypass(ch!, bypassed: _bool(value)),
      _ => throw ArgumentError.value(parameter, 'parameter', 'has no single command'),
    };
  }

  /// The other half of a shared command (matrix gain, gain matching), sent
  /// again with a change of its partner. A stored value that is not finite
  /// (erased memory reads as NaN) is refused: set both values together.
  /// With [erasedAs] a non-finite partner is sent as that neutral value
  /// instead (gain matching: 0 dB and 0 ms, finding E2E-5), so a field of
  /// an erased amp can be set from the UI one at a time. Callers pass it
  /// only for a partner that is not being set itself.
  double _usable(
    DeviceParameter p,
    Object Function(DeviceParameter) valueOf,
    String what, {
    double? erasedAs,
  }) {
    final v = _double(valueOf(p));
    if (!v.isFinite) {
      if (erasedAs != null) return erasedAs;
      throw ValidationException('stored $what is not finite; set it together with this value');
    }
    return v;
  }

  Command _ch(int fn, int channel, {ChannelIo? io, int segment = 0, required Uint8List body}) {
    limits.checkChannel(channel);
    return Command(
      function: fn,
      status: CommandStatus.write,
      channel: channel,
      segment: segment,
      io: io?.code ?? 0,
      body: body,
    );
  }

  static Uint8List _u8(int v) => Uint8List.fromList([v]);

  static Uint8List _u16(int v) {
    if (v < 0 || v > 65535) throw ValidationException('value $v does not fit 16 bits');
    return (ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List();
  }

  static void _code(String name, int v, int max) {
    if (v < 0 || v > max) {
      throw ValidationException(
        '$name $v out of range 0..$max',
        code: ProblemCode.writeOutOfRange,
        facts: {
          ProblemFact.parameter: name,
          ProblemFact.requested: v,
          ProblemFact.min: 0,
          ProblemFact.max: max,
        },
      );
    }
  }

  /// [text] as a fixed Latin-1 field of [length] bytes, zero padded. The
  /// firmware takes the body as it comes, so the full length is always
  /// sent.
  static Uint8List textField(String text, int length) {
    final t = latin1.encode(text);
    if (t.length > length) throw ValidationException('"$text" longer than $length bytes');
    return Uint8List(length)..setRange(0, t.length, t);
  }

  static String _text(Object v) =>
      v is String ? v : throw ValidationException('expected text, got $v');

  static List<double> _doubles(Object v) => v is List && v.every((x) => x is num)
      ? [for (final x in v) (x as num).toDouble()]
      : throw ValidationException('expected a list of numbers, got $v');

  static Uint8List _f32(String name, double v) {
    if (!v.isFinite) throw ValidationException('$name must be finite, got $v');
    if (!toFloat32(v).isFinite) throw ValidationException('$name $v overflows float32');
    return float32Bytes(v);
  }

  static double _double(Object v) =>
      v is num ? v.toDouble() : throw ValidationException('expected a number, got $v');

  static int _intValue(Object v) =>
      v is int ? v : throw ValidationException('expected an integer, got $v');

  static bool _bool(Object v) =>
      v is bool ? v : throw ValidationException('expected a bool, got $v');
}
