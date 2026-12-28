import 'dart:math' as math;
import 'dart:typed_data';

import '../platform/device_identity.dart';

/// How well a telemetry field is understood. Nothing here has been checked
/// on a real amplifier yet; the best evidence is the emulated firmware.
enum TelemetryEvidence {
  /// Seen in the emulated firmware with injected values (field position,
  /// scaling or formula). Still not checked on hardware.
  emulator,

  /// Position known, meaning or unit derived from analysis or from the
  /// names another controller program gives it. Not measured.
  derived,

  /// Unit, scaling or meaning still open. Show the value, but do not build
  /// alarms or limits on it until it is confirmed on a device.
  unconfirmed,
}

/// The fields of the 92-byte heartbeat.
enum TelemetryField {
  temperature,
  supplyTemperature,
  outputVoltage,
  outputCurrent,
  status,
  signalLevel,
  limiterReduction,
  signalFlag,
}

/// What we know about one [TelemetryField] on one platform.
class TelemetryFieldInfo {
  const TelemetryFieldInfo(this.unit, this.evidence, this.note);

  /// Display unit as far as known ('' for codes and ratios).
  final String unit;
  final TelemetryEvidence evidence;

  /// Short statement of what is open, for tooltips and the docs.
  final String note;

  bool get isConfirmed => evidence == TelemetryEvidence.emulator;
}

/// Per-platform documentation of the heartbeat fields. The UI shows a field
/// whose [TelemetryFieldInfo.isConfirmed] is false with an "unconfirmed"
/// marker.
abstract final class TelemetryFields {
  static const Map<TelemetryField, TelemetryFieldInfo> _v118 = {
    TelemetryField.temperature: TelemetryFieldInfo(
      '°C',
      TelemetryEvidence.unconfirmed,
      'field proven in the emulator, unit (°C assumed) not confirmed',
    ),
    TelemetryField.supplyTemperature: TelemetryFieldInfo(
      '°C',
      TelemetryEvidence.unconfirmed,
      'fifth temperature-like value, probably power supply; meaning and unit not confirmed',
    ),
    TelemetryField.outputVoltage: TelemetryFieldInfo(
      'V',
      TelemetryEvidence.unconfirmed,
      'output voltage, peak over the measurement window (derived); accuracy not confirmed',
    ),
    TelemetryField.outputCurrent: TelemetryFieldInfo(
      'A',
      TelemetryEvidence.unconfirmed,
      'output current, values below 0.1 reported as 0; accuracy not confirmed',
    ),
    TelemetryField.status: TelemetryFieldInfo(
      '',
      TelemetryEvidence.emulator,
      'state codes and their priority proven by injection in the emulator',
    ),
    TelemetryField.signalLevel: TelemetryFieldInfo(
      '',
      TelemetryEvidence.unconfirmed,
      'linear, 1.0 = indicator threshold (scaling proven); signal tap point not confirmed',
    ),
    TelemetryField.limiterReduction: TelemetryFieldInfo(
      'dB',
      TelemetryEvidence.derived,
      '20·log10 of a DSP gain read-back (formula proven); limiter meaning derived',
    ),
    TelemetryField.signalFlag: TelemetryFieldInfo(
      '',
      TelemetryEvidence.emulator,
      '1 = level at or below the indicator threshold, 0 = above',
    ),
  };

  static const Map<TelemetryField, TelemetryFieldInfo> _v119 = {
    TelemetryField.temperature: TelemetryFieldInfo(
      '°C',
      TelemetryEvidence.unconfirmed,
      'per output channel per the other controller program; unit (°C assumed) not confirmed',
    ),
    TelemetryField.supplyTemperature: TelemetryFieldInfo(
      '°C',
      TelemetryEvidence.unconfirmed,
      'named power supply by the other controller program; unit not confirmed',
    ),
    TelemetryField.outputVoltage: TelemetryFieldInfo(
      'V',
      TelemetryEvidence.unconfirmed,
      'output voltage per the other controller program; not run, accuracy not confirmed',
    ),
    TelemetryField.outputCurrent: TelemetryFieldInfo(
      'A',
      TelemetryEvidence.unconfirmed,
      'output current per the other controller program; not run, accuracy not confirmed',
    ),
    TelemetryField.status: TelemetryFieldInfo(
      '',
      TelemetryEvidence.derived,
      'code names from the other controller program; firmware evaluation not traced',
    ),
    TelemetryField.signalLevel: TelemetryFieldInfo(
      '',
      TelemetryEvidence.unconfirmed,
      'called input signal by the other controller program, output level by the '
          'firmware analysis; tap point and scaling not confirmed',
    ),
    TelemetryField.limiterReduction: TelemetryFieldInfo(
      'dB',
      TelemetryEvidence.unconfirmed,
      'negative = active reduction: the other controller program fills its limit bar only for '
          'negative values (observed with injected values vs emulator); not confirmed on a device',
    ),
    TelemetryField.signalFlag: TelemetryFieldInfo(
      '',
      TelemetryEvidence.unconfirmed,
      'input signal state byte: 0 = input clip shown, 1/-1/2 = no clip (other controller program, '
          'observed with injected values vs emulator); not confirmed on a device',
    ),
  };

  static TelemetryFieldInfo of(PlatformGeneration generation, TelemetryField field) =>
      (generation == PlatformGeneration.v119 ? _v119 : _v118)[field]!;
}

/// What a channel status code means, independent of platform.
enum ChannelCondition {
  active,
  standby,
  fault,

  /// Older platform: open load, detected by counting heartbeat polls. A
  /// hint, never an alarm: detection depends on the poll rate.
  openLoad,

  /// Newer platform code 3.
  warning,

  /// Older platform code 4: current > 10 A and V/A < 1 Ω.
  shortCircuit,

  /// Newer platform code 4.
  overload,
  clip,
  dcProtect,
  powerError,
  idle,
  overTemperature,
  limiting,
  sleep,

  /// A code the platform is not documented to send.
  unknown,
}

/// Severity drives colour and the device's overall state.
enum StatusSeverity { none, neutral, info, warning, error }

/// A decoded channel status code (UI spec section 7.3).
class ChannelStatus {
  const ChannelStatus._(this.code, this.condition, this.severity, this.label);

  final int code;
  final ChannelCondition condition;
  final StatusSeverity severity;

  /// English UI text.
  final String label;

  bool get isError => severity == StatusSeverity.error;

  /// Maps [code] for [generation]. Codes the platform is not documented to
  /// send come back as [ChannelCondition.unknown] with label `Status n`.
  static ChannelStatus decode(PlatformGeneration generation, int code) {
    final newer = generation == PlatformGeneration.v119;
    ChannelStatus s(ChannelCondition c, StatusSeverity sev, String label) =>
        ChannelStatus._(code, c, sev, label);
    switch (code) {
      case 0:
        return s(ChannelCondition.active, StatusSeverity.none, 'Active');
      case 1:
        return s(ChannelCondition.standby, StatusSeverity.neutral, 'Standby');
      case 2:
        return s(ChannelCondition.fault, StatusSeverity.error, 'Protect / fault');
      case 3:
        return newer
            ? s(ChannelCondition.warning, StatusSeverity.warning, 'Warning')
            : s(ChannelCondition.openLoad, StatusSeverity.info, 'Open load (hint)');
      case 4:
        return newer
            ? s(ChannelCondition.overload, StatusSeverity.error, 'Overload')
            : s(ChannelCondition.shortCircuit, StatusSeverity.error, 'Short / overload');
      case 5:
        return s(ChannelCondition.clip, StatusSeverity.warning, 'Clip');
      case 6:
        return s(ChannelCondition.dcProtect, StatusSeverity.error, 'DC protect');
      case 8:
        return s(ChannelCondition.idle, StatusSeverity.none, 'Idle');
    }
    if (newer) {
      switch (code) {
        case 7:
          return s(ChannelCondition.powerError, StatusSeverity.error, 'Power error');
        case 9:
          return s(ChannelCondition.overTemperature, StatusSeverity.error, 'Over temperature');
        case 10:
          return s(ChannelCondition.limiting, StatusSeverity.info, 'Limiting');
        case 11:
          return s(ChannelCondition.sleep, StatusSeverity.neutral, 'Sleep');
      }
    }
    return s(ChannelCondition.unknown, StatusSeverity.neutral, 'Status $code');
  }

  @override
  bool operator ==(Object other) =>
      other is ChannelStatus && other.code == code && other.condition == condition;

  @override
  int get hashCode => Object.hash(code, condition);

  @override
  String toString() => 'ChannelStatus($code $label)';
}

/// Telemetry of one output channel from one heartbeat. Values the device
/// sent as NaN or infinity are null.
class ChannelTelemetry {
  const ChannelTelemetry({
    required this.channel,
    required this.temperature,
    required this.outputVoltage,
    required this.outputCurrent,
    required this.status,
    required this.signalLevel,
    required this.limiterRaw,
    required this.signalFlagRaw,
    required this.generation,
  });

  final int channel;
  final PlatformGeneration generation;

  /// See [TelemetryFields] for units and what is unconfirmed.
  final double? temperature;
  final double? outputVoltage;
  final double? outputCurrent;
  final ChannelStatus status;
  final double? signalLevel;

  /// The limiter float exactly as sent.
  final double? limiterRaw;

  /// The flag byte at offset 88 + channel, unsigned.
  final int signalFlagRaw;

  /// Gain reduction in dB, always <= 0 (0 = no reduction). Both platforms:
  /// a negative value is active reduction, taken as sent. A positive value
  /// counts as no reduction (older platform: firmware sends 20·log10 <= 0;
  /// newer platform: another controller program shows its limit bar only
  /// for negative values, observed against the emulator with injected
  /// values). Confirm on a device.
  double? get limiterReductionDb {
    final r = limiterRaw;
    if (r == null) return null;
    return r < 0 ? r : 0;
  }

  /// Newer platform only: true if the input clip indicator is on (signed
  /// flag byte 0; 1, -1 and 2 mean off). Observed only as the display of
  /// another controller program with injected values. Null on the older
  /// platform.
  bool? get inputClip => generation == PlatformGeneration.v119 ? signalFlagRaw == 0 : null;

  /// Older platform only: true if the level is above the channel's
  /// indicator threshold. Null on the newer platform, where the meaning of
  /// the flag is not confirmed.
  bool? get overThreshold => generation == PlatformGeneration.v118 ? signalFlagRaw == 0 : null;

  /// Signal level in dBFS, or null without a level (0 gives negative
  /// infinity). Older platform: linear, 1.0 = indicator threshold, raw full
  /// scale 1.8 (scaling proven in the emulator): 20·log10(level / 1.8).
  /// Newer platform: another controller program shows 20·log10(level), so
  /// 0 dBFS = 1.0 there; tap point and scaling not confirmed. Mark it as
  /// unverified wherever it is shown.
  double? get signalDbfs {
    final l = signalLevel;
    if (l == null) return null;
    if (l <= 0) return double.negativeInfinity;
    final fullScale = generation == PlatformGeneration.v118 ? v118SignalFullScale : 1.0;
    return 20 * math.log(l / fullScale) / math.ln10;
  }

  /// Older platform: raw signal level at full scale (1.0 = threshold).
  static const double v118SignalFullScale = 1.8;

  /// Load impedance estimate V / A in ohms, only when the current is above
  /// 0.1 A. An estimate from two unconfirmed values; label it as such.
  double? get loadEstimateOhm {
    final v = outputVoltage;
    final a = outputCurrent;
    if (v == null || a == null || a <= 0.1) return null;
    return v / a;
  }

  @override
  String toString() =>
      'ChannelTelemetry(ch$channel ${status.label} ${outputVoltage}V ${outputCurrent}A '
      'T=$temperature lvl=$signalLevel lim=$limiterRaw flag=$signalFlagRaw)';
}

/// One decoded heartbeat.
class TelemetrySnapshot {
  TelemetrySnapshot({
    required this.generation,
    required this.supplyTemperature,
    required List<ChannelTelemetry> channels,
    required this.raw,
    this.receivedAt,
  }) : channels = List.unmodifiable(channels);

  final PlatformGeneration generation;
  final double? supplyTemperature;
  final List<ChannelTelemetry> channels;

  /// The 92-byte body as received (88-byte bodies padded with 0xFF).
  final Uint8List raw;

  /// Time on the monitor's clock when this heartbeat arrived.
  final Duration? receivedAt;

  /// Highest severity over all channels.
  StatusSeverity get worstSeverity => channels
      .map((c) => c.status.severity)
      .fold(StatusSeverity.none, (a, b) => b.index > a.index ? b : a);

  /// Fields that are not confirmed on this platform.
  Set<TelemetryField> get unconfirmedFields => {
    for (final f in TelemetryField.values)
      if (!TelemetryFields.of(generation, f).isConfirmed) f,
  };

  TelemetrySnapshot at(Duration time) => TelemetrySnapshot(
    generation: generation,
    supplyTemperature: supplyTemperature,
    channels: channels,
    raw: raw,
    receivedAt: time,
  );
}

/// Decodes the heartbeat body (function 6, status 1).
///
/// Layout (little-endian), the same on both platforms as far as known:
///
/// | Offset | Type | Field |
/// |---|---|---|
/// | 0 | f32[4] | temperature per channel |
/// | 16 | f32 | fifth temperature (supply, derived) |
/// | 20 | f32[4] | output voltage |
/// | 36 | f32[4] | output current |
/// | 52 | u8[4] | status code |
/// | 56 | f32[4] | signal level |
/// | 72 | f32[4] | limiter value |
/// | 88 | u8[4] | signal flag |
abstract final class HeartbeatParser {
  static const int length = 92;

  /// Shorter variant the other controller program also accepts (padded with
  /// 0xFF, so the signal flags read 0xFF).
  static const int shortLength = 88;
  static const int channelCount = 4;

  /// Returns null if [body] has neither documented length. Bodies of other
  /// models (96 bytes with a fan value) are not supported.
  static TelemetrySnapshot? tryParse(Uint8List body, PlatformGeneration generation) {
    final Uint8List b;
    if (body.length == length) {
      b = Uint8List.fromList(body);
    } else if (body.length == shortLength) {
      b = Uint8List(length)
        ..fillRange(0, length, 0xFF)
        ..setRange(0, shortLength, body);
    } else {
      return null;
    }
    final d = ByteData.sublistView(b);
    double? f(int offset) {
      final v = d.getFloat32(offset, Endian.little);
      return v.isFinite ? v : null;
    }

    return TelemetrySnapshot(
      generation: generation,
      supplyTemperature: f(16),
      raw: b,
      channels: [
        for (var ch = 0; ch < channelCount; ch++)
          ChannelTelemetry(
            channel: ch,
            generation: generation,
            temperature: f(ch * 4),
            outputVoltage: f(20 + ch * 4),
            outputCurrent: f(36 + ch * 4),
            status: ChannelStatus.decode(generation, b[52 + ch]),
            signalLevel: f(56 + ch * 4),
            limiterRaw: f(72 + ch * 4),
            signalFlagRaw: b[88 + ch],
          ),
      ],
    );
  }

  /// Builds a body (for simulations and tests).
  static Uint8List encode({
    List<double> temperature = const [0, 0, 0, 0],
    double supplyTemperature = 0,
    List<double> outputVoltage = const [0, 0, 0, 0],
    List<double> outputCurrent = const [0, 0, 0, 0],
    List<int> status = const [8, 8, 8, 8],
    List<double> signalLevel = const [0, 0, 0, 0],
    List<double> limiter = const [0, 0, 0, 0],
    List<int> signalFlag = const [1, 1, 1, 1],
  }) {
    final d = ByteData(length);
    for (var ch = 0; ch < channelCount; ch++) {
      d
        ..setFloat32(ch * 4, temperature[ch], Endian.little)
        ..setFloat32(20 + ch * 4, outputVoltage[ch], Endian.little)
        ..setFloat32(36 + ch * 4, outputCurrent[ch], Endian.little)
        ..setUint8(52 + ch, status[ch])
        ..setFloat32(56 + ch * 4, signalLevel[ch], Endian.little)
        ..setFloat32(72 + ch * 4, limiter[ch], Endian.little)
        ..setUint8(88 + ch, signalFlag[ch]);
    }
    d.setFloat32(16, supplyTemperature, Endian.little);
    return d.buffer.asUint8List();
  }
}
