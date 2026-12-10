import 'dart:typed_data';

import '../model/float32.dart';
import '../preset/preset_import.dart';
import '../preset/preset_v118.dart';
import '../preset/preset_v118_codec.dart';
import '../session/device_session.dart';
import 'device_identity.dart';
import 'v118_adapter.dart';
import 'v119_adapter.dart';

/// Documented device behaviour an adapter works around or has to report.
/// Everything here is a property of the device or its firmware; adapters
/// mitigate or avoid it, they do not fix it.
enum KnownIssue {
  /// v118: a peak limiter threshold written by the firmware can be replaced
  /// inside the DSP by the hold value that follows it (safeload timing).
  /// Affects preset recall, import, power-up and every peak threshold
  /// change. The state image read back from the device still shows the
  /// intended threshold, so no read-back can detect it. [derived from
  /// emulation, not confirmed on hardware]
  peakThresholdSafeloadRace,

  /// v118: the single output-mode command writes a wrong gain for 70 V and
  /// 100 V. The same setting through a full preset import is correct.
  outputModeSingleCommand,

  /// v118: recalling a preset slot that was never saved loads 0xFF data
  /// (silent matrix, extreme limiter values).
  emptyPresetSlot,

  /// Both platforms: the peak limiter lets more voltage through than set,
  /// and its LED lights only above the threshold. Calibration inside the
  /// firmware; nothing in the control protocol changes it. [derived]
  peakOvershoot,

  /// v119: payload layouts and read-back are not confirmed; writes are only
  /// acknowledged, not verified.
  unverifiedProtocol,
}

/// Desired limiter values of one output channel. Null fields stay as they
/// are on the device.
class LimiterTarget {
  const LimiterTarget({
    this.rmsAttackMs,
    this.rmsRelease,
    this.rmsThresholdVrms,
    this.rmsBypass,
    this.peakHoldMs,
    this.peakDecayMs,
    this.peakThresholdVp,
    this.peakBypass,
  });

  /// All limiter fields of one channel of a preset.
  factory LimiterTarget.fromPreset(ChannelPresetV118 ch) => LimiterTarget(
    rmsAttackMs: ch.rmsLimiter.attackMs,
    rmsRelease: ch.rmsLimiter.release,
    rmsThresholdVrms: ch.rmsLimiter.thresholdVrms,
    rmsBypass: ch.rmsLimiter.bypass != 0,
    peakHoldMs: ch.peakLimiter.holdMs,
    peakDecayMs: ch.peakLimiter.decayMs,
    peakThresholdVp: ch.peakLimiter.thresholdVp,
    peakBypass: ch.peakLimiter.bypass != 0,
  );

  final int? rmsAttackMs;
  final int? rmsRelease;
  final double? rmsThresholdVrms;
  final bool? rmsBypass;
  final int? peakHoldMs;
  final int? peakDecayMs;
  final double? peakThresholdVp;
  final bool? peakBypass;

  bool get isEmpty =>
      rmsAttackMs == null &&
      rmsRelease == null &&
      rmsThresholdVrms == null &&
      rmsBypass == null &&
      peakHoldMs == null &&
      peakDecayMs == null &&
      peakThresholdVp == null &&
      peakBypass == null;

  /// Field names (as in [LimiterState.fields]) whose stored value differs
  /// from this target. Floats are compared as stored (float32).
  List<String> differences(LimiterState s) {
    final out = <String>[];
    void cmp(String name, Object? want, Object have) {
      if (want == null) return;
      final w = want is double ? toFloat32(want) : want;
      if (w != have) out.add(name);
    }

    cmp('rms.attack', rmsAttackMs, s.rmsAttackMs);
    cmp('rms.release', rmsRelease, s.rmsRelease);
    cmp('rms.threshold', rmsThresholdVrms, s.rmsThresholdVrms);
    cmp('rms.bypass', rmsBypass, s.rmsBypass);
    cmp('peak.hold', peakHoldMs, s.peakHoldMs);
    cmp('peak.decay', peakDecayMs, s.peakDecayMs);
    cmp('peak.threshold', peakThresholdVp, s.peakThresholdVp);
    cmp('peak.bypass', peakBypass, s.peakBypass);
    return out;
  }
}

/// Limiter values of one channel as stored in a v118 state image.
class LimiterState {
  const LimiterState({
    required this.rmsAttackMs,
    required this.rmsRelease,
    required this.rmsThresholdVrms,
    required this.rmsBypass,
    required this.rmsMax,
    required this.peakHoldMs,
    required this.peakDecayMs,
    required this.peakThresholdVp,
    required this.peakBypass,
    required this.peakMax,
    required this.rawBytes,
  });

  /// Offset of the limiter fields inside a 515-byte channel block, and their
  /// combined length (RMS 59-71, peak 72-84).
  static const int blockOffset = 59;
  static const int blockLength = 26;

  /// Reads channel [channel] from a 2232-byte v118 image.
  factory LimiterState.read(Uint8List image, int channel) {
    final c = PresetV118Codec.channelBase + channel * PresetV118Codec.channelStride;
    final b = ByteData.sublistView(image);
    return LimiterState(
      rmsAttackMs: b.getInt16(c + 59, Endian.little),
      rmsRelease: b.getUint8(c + 61),
      rmsThresholdVrms: b.getFloat32(c + 62, Endian.little),
      rmsBypass: b.getUint8(c + 66) != 0,
      rmsMax: b.getFloat32(c + 68, Endian.little),
      peakHoldMs: b.getInt16(c + 72, Endian.little),
      peakDecayMs: b.getInt16(c + 74, Endian.little),
      peakThresholdVp: b.getFloat32(c + 76, Endian.little),
      peakBypass: b.getUint8(c + 80) != 0,
      peakMax: b.getFloat32(c + 81, Endian.little),
      rawBytes: Uint8List.fromList(image.sublist(c + blockOffset, c + blockOffset + blockLength)),
    );
  }

  final int rmsAttackMs;
  final int rmsRelease;
  final double rmsThresholdVrms;
  final bool rmsBypass;

  /// Float the device keeps next to the threshold. Our documentation reads
  /// it as the device's own maximum; not interpreted for control.
  final double rmsMax;
  final int peakHoldMs;
  final int peakDecayMs;
  final double peakThresholdVp;
  final bool peakBypass;

  /// See [rmsMax].
  final double peakMax;

  /// The 26 limiter bytes as stored.
  final Uint8List rawBytes;

  /// True if every limiter byte is 0xFF, the documented content of a preset
  /// slot that was never saved.
  bool get looksErased => rawBytes.every((b) => b == 0xFF);

  /// Values that cannot be a working limiter setting.
  List<String> implausible() => [
    if (!rmsThresholdVrms.isFinite || rmsThresholdVrms <= 0) 'rms.threshold $rmsThresholdVrms',
    if (!peakThresholdVp.isFinite || peakThresholdVp <= 0) 'peak.threshold $peakThresholdVp',
    if (rmsAttackMs < 0) 'rms.attack $rmsAttackMs',
    if (peakHoldMs < 0) 'peak.hold $peakHoldMs',
    if (peakDecayMs < 0) 'peak.decay $peakDecayMs',
  ];

  Object valueOf(String field) => switch (field) {
    'rms.attack' => rmsAttackMs,
    'rms.release' => rmsRelease,
    'rms.threshold' => rmsThresholdVrms,
    'rms.bypass' => rmsBypass,
    'peak.hold' => peakHoldMs,
    'peak.decay' => peakDecayMs,
    'peak.threshold' => peakThresholdVp,
    'peak.bypass' => peakBypass,
    _ => throw ArgumentError.value(field, 'field'),
  };

  static const List<String> fields = [
    'rms.attack',
    'rms.release',
    'rms.threshold',
    'rms.bypass',
    'peak.hold',
    'peak.decay',
    'peak.threshold',
    'peak.bypass',
  ];
}

/// Outcome of a limiter write on one channel.
class LimiterWriteResult {
  LimiterWriteResult({
    required this.channel,
    required this.ok,
    required this.readBackVerified,
    required this.rounds,
    this.sentFields = const [],
    this.mismatches = const [],
    this.deviceAdjusted = const {},
    this.stored,
    this.caveats = const [],
    this.error,
  });

  final int channel;

  /// True if every requested value arrived: verified by read-back where the
  /// platform has one, otherwise only acknowledged ([readBackVerified]
  /// false).
  final bool ok;
  final bool readBackVerified;
  final int rounds;

  /// Fields for which commands were sent (in order, repeats included).
  final List<String> sentFields;

  /// Fields that still differ from the target.
  final List<String> mismatches;

  /// Fields the device acknowledged but kept at another value (for example
  /// a threshold above the device's own maximum), with the stored value.
  final Map<String, Object> deviceAdjusted;
  final LimiterState? stored;

  /// Device issues that still apply after this write.
  final List<KnownIssue> caveats;
  final String? error;

  @override
  String toString() =>
      'LimiterWriteResult(ch$channel ok=$ok verified=$readBackVerified rounds=$rounds'
      '${mismatches.isEmpty ? '' : ' mismatches=$mismatches'}'
      '${deviceAdjusted.isEmpty ? '' : ' adjusted=$deviceAdjusted'}'
      '${error == null ? '' : ' error=$error'})';
}

/// Limiter state of one channel after a check.
class ChannelLimiterReport {
  ChannelLimiterReport({
    required this.channel,
    required this.stored,
    this.problems = const [],
    this.mismatches = const [],
    this.correction,
    required this.peakLiveStateUnverified,
  });

  final int channel;
  final LimiterState stored;

  /// Implausible stored values (see [LimiterState.implausible]).
  final List<String> problems;

  /// Fields that differed from the expected values before any correction.
  final List<String> mismatches;

  /// The corrective write, if one was made.
  final LimiterWriteResult? correction;

  /// True when the firmware wrote this channel's peak threshold in a way
  /// that can go wrong inside the DSP without showing in any read-back (see
  /// [KnownIssue.peakThresholdSafeloadRace]). Only a measurement at the
  /// output can tell; [PlatformAdapter.refreshPeakThreshold] re-writes the
  /// threshold of this one channel.
  final bool peakLiveStateUnverified;

  /// Stored values are plausible and match the expectation (after any
  /// correction).
  bool get storedOk => problems.isEmpty && (mismatches.isEmpty || (correction?.ok ?? false));

  @override
  String toString() =>
      'ch$channel storedOk=$storedOk'
      '${problems.isEmpty ? '' : ' problems=$problems'}'
      '${mismatches.isEmpty ? '' : ' mismatches=$mismatches'}'
      '${correction == null ? '' : ' correction=$correction'}'
      '${peakLiveStateUnverified ? ' peakLive=unverified' : ''}';
}

class LimiterCheckReport {
  LimiterCheckReport({required this.channels, this.error});

  final List<ChannelLimiterReport> channels;
  final String? error;

  bool get storedOk => error == null && channels.every((c) => c.storedOk);

  /// True if every channel's limiter bytes look like an erased slot.
  bool get looksErased => channels.isNotEmpty && channels.every((c) => c.stored.looksErased);

  /// Channels whose peak threshold cannot be confirmed by read-back.
  List<int> get peakUnverifiedChannels => [
    for (final c in channels)
      if (c.peakLiveStateUnverified) c.channel,
  ];

  @override
  String toString() =>
      'LimiterCheckReport(storedOk=$storedOk${error == null ? '' : ' error=$error'} '
      '$channels)';
}

/// Outcome of a whole-device operation: preset import, preset recall, or an
/// output mode change (which the v118 adapter carries out as an import).
class DeviceApplyReport {
  DeviceApplyReport({
    required this.operation,
    this.initialImage,
    this.importResult,
    this.recallSent = false,
    this.erasedSlotLoaded = false,
    this.restoredPrevious,
    this.limiters,
    this.caveats = const [],
    this.error,
  });

  final String operation;

  /// The device state read at the start of the operation, before anything
  /// was sent (null if it could not be read). Lets callers tell changes made
  /// on the device before the operation from the operation's own changes.
  final Uint8List? initialImage;
  final ImportResult? importResult;

  /// Preset recall: the recall command was acknowledged.
  final bool recallSent;

  /// Preset recall: the read-back looked like an erased slot.
  final bool erasedSlotLoaded;

  /// Preset recall of an erased slot: the state from before the recall was
  /// imported again (null if not attempted).
  final ImportResult? restoredPrevious;
  final LimiterCheckReport? limiters;
  final List<KnownIssue> caveats;
  final String? error;

  /// The operation did what was asked and the stored limiter values are
  /// right. Says nothing about the DSP's live peak thresholds; see
  /// [LimiterCheckReport.peakUnverifiedChannels].
  bool get ok =>
      error == null &&
      !erasedSlotLoaded &&
      (importResult?.ok ?? true) &&
      (limiters?.storedOk ?? false);

  @override
  String toString() =>
      'DeviceApplyReport($operation ok=$ok'
      '${error == null ? '' : ' error=$error'}'
      '${importResult == null ? '' : ' import=$importResult'}'
      '${erasedSlotLoaded ? ' erasedSlot restored=$restoredPrevious' : ''}'
      ' limiters=$limiters)';
}

/// Outcome of [PlatformAdapter.refreshPeakThreshold].
class PeakRefreshResult {
  PeakRefreshResult({
    required this.channel,
    required this.ok,
    this.thresholdVp,
    this.sentValues = const [],
    this.caveats = const [],
    this.error,
  });

  final int channel;

  /// The stored threshold is back at [thresholdVp] after the refresh.
  final bool ok;
  final double? thresholdVp;

  /// Thresholds sent, in order.
  final List<double> sentValues;
  final List<KnownIssue> caveats;
  final String? error;

  @override
  String toString() =>
      'PeakRefreshResult(ch$channel ok=$ok sent=$sentValues${error == null ? '' : ' error=$error'})';
}

/// Outcome of saving or deleting a device preset slot.
class PresetSlotResult {
  PresetSlotResult({
    required this.operation,
    required this.slot,
    required this.acknowledged,
    this.error,
  });

  /// `save` or `delete`.
  final String operation;
  final int slot;

  /// The device acknowledged the command. Nothing more can be proven yet:
  /// the slot directory read (function 59, status 2) is not decoded, so the
  /// slot content is not read back.
  final bool acknowledged;
  final String? error;

  /// Always false until the slot directory can be read back.
  bool get verified => false;

  @override
  String toString() =>
      'PresetSlotResult($operation slot $slot ack=$acknowledged${error == null ? '' : ' error=$error'})';
}

/// Output mode of a channel. Codes follow the documented order Low-Z /
/// 70 V / 100 V; code 0 = Low-Z is confirmed in the emulation, 1 and 2 are
/// [derived].
enum OutputMode {
  lowZ(0),
  line70V(1),
  line100V(2);

  const OutputMode(this.code);
  final int code;

  static OutputMode? fromCode(int code) => values.where((m) => m.code == code).firstOrNull;
}

/// Everything that differs between hardware platforms. One adapter per
/// device; it uses the device's [DeviceSession] and nothing else.
///
/// Methods a platform cannot do (yet) throw [UnsupportedError] before
/// anything is sent. Invalid values throw `ValidationException`, also before
/// anything is sent.
abstract interface class PlatformAdapter {
  DeviceSession get session;
  DeviceIdentity get identity;
  PlatformGeneration get generation;

  /// Documented device issues on this platform that the UI should be able
  /// to explain.
  Set<KnownIssue> get knownIssues;

  /// Writes the non-null fields of [target] to output channel [channel].
  Future<LimiterWriteResult> setLimiter(int channel, LimiterTarget target);

  /// Reads the stored limiter values of all channels, compares them with
  /// [expected] (one entry per channel, null entries are only checked for
  /// plausibility) and, if [correct] is set, writes back fields that differ.
  Future<LimiterCheckReport> checkLimiters({List<LimiterTarget?>? expected, bool correct = true});

  /// Imports a preset file and checks the limiters afterwards.
  Future<DeviceApplyReport> importPreset(Uint8List presetFile);

  /// Recalls preset [slot] stored on the device and checks the limiters
  /// afterwards. [expectedFile] is the preset the app believes is in that
  /// slot, if it knows; its limiter values are then enforced.
  Future<DeviceApplyReport> recallPreset(int slot, {Uint8List? expectedFile});

  /// Sets the output mode of [channel].
  Future<DeviceApplyReport> setOutputMode(int channel, OutputMode mode);

  /// Writes the stored peak threshold of [channel] again, for a channel the
  /// user measured to be limited far below its setting.
  Future<PeakRefreshResult> refreshPeakThreshold(int channel);

  /// Changes values that have no usable single command: reads the device
  /// state, lets [edit] change a copy of it, and imports the result with
  /// verification (workaround). Nothing is sent if [edit] changes nothing.
  /// Holds the device queue for the whole operation.
  Future<DeviceApplyReport> editState(String label, void Function(Uint8List image) edit);

  /// Stores the device's current state in preset [slot] under [name].
  Future<PresetSlotResult> savePreset(int slot, String name);

  /// Erases preset [slot].
  Future<PresetSlotResult> deletePreset(int slot);
}

/// Picks the adapter for a device.
abstract final class PlatformAdapters {
  /// Throws [UnsupportedError] for unknown platforms and names with blocking
  /// issues; nothing is sent to such a device.
  ///
  /// [allowUnverifiedV119Writes] enables the few v119 writes our
  /// documentation supports, which can only be acknowledged, not verified.
  static PlatformAdapter forDevice(
    DeviceSession session,
    DeviceIdentity identity, {
    V118AdapterConfig v118Config = const V118AdapterConfig(),
    bool allowUnverifiedV119Writes = false,
  }) {
    if (identity.hasBlockingIssue) {
      throw UnsupportedError(
        'device ${identity.name} is not controlled: '
        '${identity.issues.where((i) => i.severity == IssueSeverity.blocking).join('; ')}',
      );
    }
    return switch (identity.generation) {
      PlatformGeneration.v118 => V118Adapter(session, identity, config: v118Config),
      PlatformGeneration.v119 => V119Adapter(
        session,
        identity,
        allowUnverifiedWrites: allowUnverifiedV119Writes,
      ),
      PlatformGeneration.unknown => throw UnsupportedError(
        'platform "${identity.platformDigits}" is not supported',
      ),
    };
  }
}
