import 'dart:typed_data';

import '../model/filter_band.dart';
import 'preset_v118.dart';

/// Reads and writes [PresetV118] as the 2232-byte v118 image.
///
/// Byte layout (little-endian, packed):
///
/// * 0: device name (32 B), 32: standby, 33: rotary lock, 34: bridge[2]
/// * 36 + ch * 515: four channel blocks, see [ChannelLayout]
/// * 2096: link input int32[8], 2128: link output int32[8],
///   2160: scene name (32 B), 2192: input mutes[4], 2196: analog matrix[4],
///   2200: priorities 4 x (first, second, backup, threshold sbyte),
///   2216: gains float[4]
///
/// Roundtrip: `encode(decode(b))` equals `b` for every image whose float
/// fields are not NaN. A NaN may come back with a different payload because
/// the platform's float conversion is free to change it. Such images are
/// rejected by validation before an import anyway.
abstract final class PresetV118Codec {
  static const int length = PresetV118.length;
  static const int channelBase = 36;
  static const int channelStride = ChannelPresetV118.length;
  static const int tailOffset = channelBase + PresetV118.channelCount * channelStride;

  static PresetV118 decode(Uint8List bytes) {
    if (bytes.length != length) {
      throw FormatException('v118 preset must be $length bytes, got ${bytes.length}');
    }
    final r = _Reader(ByteData.sublistView(bytes));
    return PresetV118(
      deviceName: r.bytesAt(0, 32),
      standby: r.u8(32),
      rotaryLock: r.u8(33),
      bridge: [r.u8(34), r.u8(35)],
      channels: [
        for (var ch = 0; ch < PresetV118.channelCount; ch++)
          _decodeChannel(r, channelBase + ch * channelStride),
      ],
      linkInput: [for (var i = 0; i < 8; i++) r.i32(2096 + 4 * i)],
      linkOutput: [for (var i = 0; i < 8; i++) r.i32(2128 + 4 * i)],
      sceneName: r.bytesAt(2160, 32),
      inputMutes: [for (var i = 0; i < 4; i++) r.u8(2192 + i)],
      analogMatrix: [for (var i = 0; i < 4; i++) r.u8(2196 + i)],
      priorities: [
        for (var i = 0; i < 4; i++)
          SourcePriority(
            first: r.u8(2200 + 4 * i),
            second: r.u8(2201 + 4 * i),
            backup: r.u8(2202 + 4 * i),
            threshold: r.i8(2203 + 4 * i),
          ),
      ],
      gains: [for (var i = 0; i < 4; i++) r.f32(2216 + 4 * i)],
    );
  }

  static Uint8List encode(PresetV118 p) {
    final out = Uint8List(length);
    final w = _Writer(ByteData.sublistView(out), out);
    w.bytesAt(0, p.deviceName);
    w.u8(32, p.standby);
    w.u8(33, p.rotaryLock);
    w.u8(34, p.bridge[0]);
    w.u8(35, p.bridge[1]);
    for (var ch = 0; ch < PresetV118.channelCount; ch++) {
      _encodeChannel(w, channelBase + ch * channelStride, p.channels[ch]);
    }
    for (var i = 0; i < 8; i++) {
      w.i32(2096 + 4 * i, p.linkInput[i]);
      w.i32(2128 + 4 * i, p.linkOutput[i]);
    }
    w.bytesAt(2160, p.sceneName);
    for (var i = 0; i < 4; i++) {
      w.u8(2192 + i, p.inputMutes[i]);
      w.u8(2196 + i, p.analogMatrix[i]);
      final pr = p.priorities[i];
      w.u8(2200 + 4 * i, pr.first);
      w.u8(2201 + 4 * i, pr.second);
      w.u8(2202 + 4 * i, pr.backup);
      w.i8(2203 + 4 * i, pr.threshold);
      w.f32(2216 + 4 * i, p.gains[i]);
    }
    return out;
  }

  static ChannelPresetV118 _decodeChannel(_Reader r, int c) {
    return ChannelPresetV118(
      gainMatching: [
        for (var k = 0; k < 3; k++)
          GainMatching(volumeDb: r.f32(c + 8 * k), delayMs: r.f32(c + 8 * k + 4)),
      ],
      matrix: [
        for (var j = 0; j < 4; j++)
          MatrixCell(gainDb: r.f32(c + ChannelLayout.matrix + 5 * j), mute: r.u8(c + 28 + 5 * j)),
      ],
      volumeOutDb: r.f32(c + ChannelLayout.volumeOut),
      muteOut: r.u8(c + ChannelLayout.muteOut),
      source: r.u8(c + ChannelLayout.source),
      delayInMs: r.f32(c + ChannelLayout.delayIn),
      delayOutMs: r.f32(c + ChannelLayout.delayOut),
      polarity: r.u8(c + ChannelLayout.polarity),
      rmsLimiter: RmsLimiter(
        attackMs: r.i16(c + 59),
        release: r.u8(c + 61),
        thresholdVrms: r.f32(c + 62),
        bypass: r.u8(c + 66),
        auto: r.u8(c + 67),
        max: r.f32(c + 68),
      ),
      peakLimiter: PeakLimiter(
        holdMs: r.i16(c + 72),
        decayMs: r.i16(c + 74),
        thresholdVp: r.f32(c + 76),
        bypass: r.u8(c + 80),
        max: r.f32(c + 81),
      ),
      inputEq: _decodeFilters(r, c + ChannelLayout.inputEq),
      outputEq: _decodeFilters(r, c + ChannelLayout.outputEq),
      outputMode: r.u8(c + ChannelLayout.outputMode),
      firBypass: r.u8(c + 368),
      volumeInDb: r.f32(c + ChannelLayout.volumeIn),
      noiseGate: r.u8(c + ChannelLayout.noiseGate),
      loadOhms: r.f32(c + ChannelLayout.load),
      sourceName: r.bytesAt(c + ChannelLayout.sourceName, 16),
      speakerName: r.bytesAt(c + ChannelLayout.speakerName, 16),
      dynamicEq: _decodeDeq(r, c + ChannelLayout.dynamicEq),
    );
  }

  static void _encodeChannel(_Writer w, int c, ChannelPresetV118 ch) {
    for (var k = 0; k < 3; k++) {
      w.f32(c + 8 * k, ch.gainMatching[k].volumeDb);
      w.f32(c + 8 * k + 4, ch.gainMatching[k].delayMs);
    }
    for (var j = 0; j < 4; j++) {
      w.f32(c + ChannelLayout.matrix + 5 * j, ch.matrix[j].gainDb);
      w.u8(c + 28 + 5 * j, ch.matrix[j].mute);
    }
    w.f32(c + ChannelLayout.volumeOut, ch.volumeOutDb);
    w.u8(c + ChannelLayout.muteOut, ch.muteOut);
    w.u8(c + ChannelLayout.source, ch.source);
    w.f32(c + ChannelLayout.delayIn, ch.delayInMs);
    w.f32(c + ChannelLayout.delayOut, ch.delayOutMs);
    w.u8(c + ChannelLayout.polarity, ch.polarity);
    final rms = ch.rmsLimiter;
    w.i16(c + 59, rms.attackMs);
    w.u8(c + 61, rms.release);
    w.f32(c + 62, rms.thresholdVrms);
    w.u8(c + 66, rms.bypass);
    w.u8(c + 67, rms.auto);
    w.f32(c + 68, rms.max);
    final pk = ch.peakLimiter;
    w.i16(c + 72, pk.holdMs);
    w.i16(c + 74, pk.decayMs);
    w.f32(c + 76, pk.thresholdVp);
    w.u8(c + 80, pk.bypass);
    w.f32(c + 81, pk.max);
    _encodeFilters(w, c + ChannelLayout.inputEq, ch.inputEq);
    _encodeFilters(w, c + ChannelLayout.outputEq, ch.outputEq);
    w.u8(c + ChannelLayout.outputMode, ch.outputMode);
    w.u8(c + 368, ch.firBypass);
    w.f32(c + ChannelLayout.volumeIn, ch.volumeInDb);
    w.u8(c + ChannelLayout.noiseGate, ch.noiseGate);
    w.f32(c + ChannelLayout.load, ch.loadOhms);
    w.bytesAt(c + ChannelLayout.sourceName, ch.sourceName);
    w.bytesAt(c + ChannelLayout.speakerName, ch.speakerName);
    _encodeDeq(w, c + ChannelLayout.dynamicEq, ch.dynamicEq);
  }

  static FilterBlock _decodeFilters(_Reader r, int o) => FilterBlock(
    slots: [
      for (var s = 0; s < filterSlotCount; s++)
        FilterSlot(
          FilterBand.fromRaw(
            rawType: r.i8(o + 14 * s),
            gainDb: r.f32(o + 14 * s + 1),
            freqHz: r.f32(o + 14 * s + 5),
            q: r.f32(o + 14 * s + 9),
          ),
          reset: r.u8(o + 14 * s + 13),
        ),
    ],
    bypass: r.u8(o + 140),
  );

  static void _encodeFilters(_Writer w, int o, FilterBlock b) {
    for (var s = 0; s < filterSlotCount; s++) {
      final slot = b.slots[s];
      w.i8(o + 14 * s, slot.band.rawType);
      w.f32(o + 14 * s + 1, slot.band.gainDb);
      w.f32(o + 14 * s + 5, slot.band.freqHz);
      w.f32(o + 14 * s + 9, slot.band.q);
      w.u8(o + 14 * s + 13, slot.reset);
    }
    w.u8(o + 140, b.bypass);
  }

  static DynamicEq _decodeDeq(_Reader r, int o) => DynamicEq(
    attackTimes: [for (var i = 0; i < 4; i++) r.i16(o + 2 * i)],
    holdTimes: [for (var i = 0; i < 4; i++) r.i16(o + 8 + 2 * i)],
    releaseTimes: [for (var i = 0; i < 4; i++) r.i16(o + 16 + 2 * i)],
    knees: [for (var i = 0; i < 4; i++) r.u8(o + 24 + i)],
    bandPoints: [for (var i = 0; i < 16; i++) r.f32(o + 28 + 4 * i)],
    frequencies: [for (var i = 0; i < 3; i++) r.f32(o + 92 + 4 * i)],
    bypass: r.u8(o + 104),
  );

  static void _encodeDeq(_Writer w, int o, DynamicEq d) {
    for (var i = 0; i < 4; i++) {
      w.i16(o + 2 * i, d.attackTimes[i]);
      w.i16(o + 8 + 2 * i, d.holdTimes[i]);
      w.i16(o + 16 + 2 * i, d.releaseTimes[i]);
      w.u8(o + 24 + i, d.knees[i]);
    }
    for (var i = 0; i < 16; i++) {
      w.f32(o + 28 + 4 * i, d.bandPoints[i]);
    }
    for (var i = 0; i < 3; i++) {
      w.f32(o + 92 + 4 * i, d.frequencies[i]);
    }
    w.u8(o + 104, d.bypass);
  }

  /// Human-readable name of the field that holds byte [offset], for
  /// reporting which part of an import did not verify.
  static String fieldAt(int offset) {
    RangeError.checkValueInInterval(offset, 0, length - 1, 'offset');
    if (offset < 32) return 'deviceName';
    if (offset == 32) return 'standby';
    if (offset == 33) return 'rotaryLock';
    if (offset < channelBase) return 'bridge';
    if (offset < tailOffset) {
      final ch = (offset - channelBase) ~/ channelStride;
      return 'channel[$ch].${ChannelLayout.fieldAt((offset - channelBase) % channelStride)}';
    }
    if (offset < 2128) return 'linkInput';
    if (offset < 2160) return 'linkOutput';
    if (offset < 2192) return 'sceneName';
    if (offset < 2196) return 'inputMutes';
    if (offset < 2200) return 'analogMatrix';
    if (offset < 2216) return 'priorities';
    return 'gains';
  }
}

/// Offsets inside one 515-byte channel block.
abstract final class ChannelLayout {
  static const int matrix = 24;
  static const int volumeOut = 44;
  static const int muteOut = 48;
  static const int source = 49;
  static const int delayIn = 50;
  static const int delayOut = 54;
  static const int polarity = 58;
  static const int rmsLimiter = 59;
  static const int peakLimiter = 72;
  static const int inputEq = 85;
  static const int outputEq = 226;
  static const int outputMode = 367;
  static const int firBypass = 368;
  static const int volumeIn = 369;
  static const int noiseGate = 373;
  static const int load = 374;
  static const int sourceName = 378;
  static const int speakerName = 394;
  static const int dynamicEq = 410;

  static String fieldAt(int o) {
    if (o < matrix) return 'gainMatching[${o ~/ 8}]';
    if (o < volumeOut) return 'matrix[${(o - matrix) ~/ 5}]';
    if (o < muteOut) return 'volumeOut';
    if (o == muteOut) return 'muteOut';
    if (o == source) return 'source';
    if (o < delayOut) return 'delayIn';
    if (o < polarity) return 'delayOut';
    if (o == polarity) return 'polarity';
    if (o < peakLimiter) return 'rmsLimiter';
    if (o < inputEq) return 'peakLimiter';
    if (o < outputEq) return _eq('inputEq', o - inputEq);
    if (o < outputMode) return _eq('outputEq', o - outputEq);
    if (o == outputMode) return 'outputMode';
    if (o == firBypass) return 'firBypass';
    if (o < noiseGate) return 'volumeIn';
    if (o == noiseGate) return 'noiseGate';
    if (o < sourceName) return 'load';
    if (o < speakerName) return 'sourceName';
    if (o < dynamicEq) return 'speakerName';
    return 'dynamicEq';
  }

  static String _eq(String name, int o) => o >= 140 ? '$name.bypass' : '$name.slot[${o ~/ 14}]';
}

class _Reader {
  _Reader(this.b);
  final ByteData b;
  int u8(int o) => b.getUint8(o);
  int i8(int o) => b.getInt8(o);
  int i16(int o) => b.getInt16(o, Endian.little);
  int i32(int o) => b.getInt32(o, Endian.little);
  double f32(int o) => b.getFloat32(o, Endian.little);
  Uint8List bytesAt(int o, int n) =>
      Uint8List.fromList(b.buffer.asUint8List(b.offsetInBytes + o, n));
}

class _Writer {
  _Writer(this.b, this.bytes);
  final ByteData b;
  final Uint8List bytes;

  // Range checks: a value that does not fit its storage type is a bug in the
  // caller, never something to truncate silently.
  void u8(int o, int v) => b.setUint8(o, _fit(v, 0, 0xff, o));
  void i8(int o, int v) => b.setInt8(o, _fit(v, -128, 127, o));
  void i16(int o, int v) => b.setInt16(o, _fit(v, -32768, 32767, o), Endian.little);
  void i32(int o, int v) => b.setInt32(o, _fit(v, -0x80000000, 0x7fffffff, o), Endian.little);
  void f32(int o, double v) => b.setFloat32(o, v, Endian.little);
  void bytesAt(int o, Uint8List v) => bytes.setRange(o, o + v.length, v);

  static int _fit(int v, int min, int max, int o) {
    if (v < min || v > max) {
      throw ArgumentError(
        'value $v at ${PresetV118Codec.fieldAt(o)} (offset $o) outside $min..$max',
      );
    }
    return v;
  }
}
