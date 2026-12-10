import 'dart:typed_data';

import '../fir/fir_filter.dart';
import '../model/validation.dart';
import '../preset/preset_file.dart';
import '../preset/scene_directory.dart';
import '../protocol/limiter_commands.dart';
import '../session/device_session.dart';
import 'device_identity.dart';
import 'platform_adapter.dart';

/// Adapter for platform 106 (firmware 1.19 family). A deliberate stub.
///
/// What our documentation supports for v119 (static analysis and a partial
/// emulation, nothing run end to end, nothing on hardware):
///
/// * Same name scheme, so detection and the gain-class warning work.
/// * Peak threshold, hold and decay are separate commands, each writing its
///   own DSP address directly. The shared safeload buffer behind the v118
///   peak threshold race was not found in v119, so this adapter does not
///   report that race.
/// * The peak limiter calibration matches v118, so the peak overshoot
///   applies here too.
///
/// What is not known, and therefore throws [UnsupportedError]:
///
/// * The sync / preset layout (about 2016 bytes, unconfirmed). Without it
///   there is no read-back, no preset import, no preset recall check and no
///   output mode change. TODO(v119): implement once the layout is confirmed
///   from a real v119 export.
/// * The payload layout of hold, decay, attack, release and bypass: in the
///   emulation those handlers did not react to the v118 layout. TODO(v119).
///
/// With [allowUnverifiedWrites] the RMS and peak thresholds can be sent in
/// the v118 layout (the only limiter handlers seen writing to the DSP with
/// it). Those writes are acknowledged, never verified, and say so.
class V119Adapter implements PlatformAdapter {
  V119Adapter(
    this.session,
    this.identity, {
    this.allowUnverifiedWrites = false,
    this.commands = const LimiterCommands(),
  });

  @override
  final DeviceSession session;
  @override
  final DeviceIdentity identity;
  final bool allowUnverifiedWrites;
  final LimiterCommands commands;

  @override
  PlatformGeneration get generation => PlatformGeneration.v119;

  @override
  Set<KnownIssue> get knownIssues => const {
    KnownIssue.unverifiedProtocol,
    KnownIssue.peakOvershoot,
  };

  static Never _unsupported(String what) => throw UnsupportedError(
    'v119: $what is not supported yet; the v119 state layout and payloads are not confirmed',
  );

  @override
  Future<LimiterWriteResult> setLimiter(int channel, LimiterTarget target) {
    if (!allowUnverifiedWrites) {
      _unsupported('limiter writes (enable allowUnverifiedWrites to send unverified thresholds)');
    }
    if (target.rmsAttackMs != null ||
        target.rmsRelease != null ||
        target.rmsBypass != null ||
        target.peakHoldMs != null ||
        target.peakDecayMs != null ||
        target.peakBypass != null) {
      _unsupported('limiter fields other than the thresholds');
    }
    if (target.isEmpty) throw ValidationException('nothing to write');
    final cmds = [
      if (target.rmsThresholdVrms != null)
        ('rms.threshold', commands.rmsThreshold(channel, target.rmsThresholdVrms!)),
      if (target.peakThresholdVp != null)
        ('peak.threshold', commands.peakThreshold(channel, target.peakThresholdVp!)),
    ];
    return session.enqueue((ctx) async {
      final sent = <String>[];
      try {
        for (final (field, cmd) in cmds) {
          await ctx.send(cmd);
          sent.add(field);
        }
      } on SessionTimeoutException catch (e) {
        return LimiterWriteResult(
          channel: channel,
          ok: false,
          readBackVerified: false,
          rounds: 1,
          sentFields: sent,
          caveats: const [KnownIssue.unverifiedProtocol],
          error: e.message,
        );
      }
      return LimiterWriteResult(
        channel: channel,
        ok: true,
        readBackVerified: false,
        rounds: 1,
        sentFields: sent,
        caveats: [
          KnownIssue.unverifiedProtocol,
          if (target.peakThresholdVp != null) KnownIssue.peakOvershoot,
        ],
      );
    });
  }

  @override
  Future<LimiterCheckReport> checkLimiters({List<LimiterTarget?>? expected, bool correct = true}) =>
      _unsupported('limiter read-back');

  @override
  Future<DeviceApplyReport> importPreset(
    Uint8List presetFile, {
    bool applyFir = false,
    bool muteDuringFirTransfer = true,
  }) => _unsupported('preset import');

  @override
  Future<PresetFile> exportPresetFile({bool includeFir = true}) => _unsupported('preset export');

  @override
  Future<DeviceApplyReport> recallPreset(
    int slot, {
    Uint8List? expectedFile,
    bool allowEmptySlot = false,
  }) => _unsupported('preset recall');

  @override
  Future<DeviceApplyReport> setOutputMode(int channel, OutputMode mode) =>
      _unsupported('output mode');

  /// Not needed on v119 as far as our documentation goes (no shared
  /// safeload buffer); not offered rather than sending writes without a
  /// reason.
  @override
  Future<PeakRefreshResult> refreshPeakThreshold(int channel) =>
      _unsupported('peak threshold refresh');

  @override
  Future<DeviceApplyReport> editState(String label, void Function(Uint8List image) edit) =>
      _unsupported('state edits ($label)');

  @override
  Future<PresetSlotResult> savePreset(int slot, String name) => _unsupported('preset save');

  @override
  Future<PresetSlotResult> clearPresetNames() => _unsupported('clearing scene names');

  // FIR: same commands as v118 by our documentation (static analysis, read
  // size proven in emulation); not offered before the M9 adapter.

  @override
  Future<SceneDirectory> readSceneDirectory() => _unsupported('scene directory');

  @override
  Future<FirReadResult> readFir(int channel) => _unsupported('FIR read');

  @override
  Future<FirWriteResult> loadFir(int channel, FirFilter filter, {bool muteDuringTransfer = true}) =>
      _unsupported('FIR load');

  @override
  Future<FirWriteResult> removeFir(int channel, {bool muteDuringTransfer = true}) =>
      _unsupported('FIR remove');
}
