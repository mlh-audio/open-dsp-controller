import 'dart:typed_data';

import '../fir/fir_filter.dart';
import '../model/validation.dart';
import '../preset/preset_file.dart';
import '../preset/preset_v118.dart';
import '../preset/preset_v118_codec.dart';
import '../preset/preset_v119.dart' show V118Conversion;
import '../preset/preset_validation.dart';
import '../preset/scene_directory.dart';
import 'device_identity.dart';
import 'platform_adapter.dart';
import 'state_image_adapter.dart';

/// Adapter for platform 005 (firmware 1.18 family).
///
/// Workarounds, not fixes, for documented firmware behaviour, on top of the
/// shared ones in [StateImageAdapter]:
///
/// * **Peak threshold race.** Our documentation derives (emulation only)
///   that the firmware can hand the DSP the hold value instead of the peak
///   threshold. The stored state still shows the right threshold, so a
///   read-back cannot see it, and writing the threshold again carries the
///   same risk as the first write. The adapter therefore does not claim to
///   have checked it: every channel whose peak threshold the firmware
///   wrote is reported as [ChannelLimiterReport.peakLiveStateUnverified].
///   [refreshPeakThreshold] re-writes one channel's threshold, so a channel
///   the user measured as stuck can be retried without reloading the whole
///   preset, which would expose all four channels again.
/// * **70 V / 100 V.** The output mode is never sent as a single command
///   (documented to write a wrong gain). [setOutputMode] reads the device
///   state, changes the mode byte and imports the full state.
/// * **FIR remove.** The firmware does not take the reset request; the unit
///   impulse is loaded instead.
class V118Adapter extends StateImageAdapter {
  V118Adapter(
    super.session,
    super.identity, {
    super.config = const AdapterConfig(),
    super.validator = const PresetValidator(),
  });

  @override
  PlatformGeneration get generation => PlatformGeneration.v118;

  @override
  Set<KnownIssue> get knownIssues => const {
    KnownIssue.peakThresholdSafeloadRace,
    KnownIssue.outputModeSingleCommand,
    KnownIssue.emptyPresetSlot,
    KnownIssue.peakOvershoot,
  };

  @override
  int get stateLength => PresetV118.length;

  /// 24 slots (emulator).
  @override
  int get sceneDirectoryLength => SceneDirectory.v118Length;

  @override
  PlatformId get platformId => PlatformId.v118;

  @override
  KnownIssue get peakRaceIssue => KnownIssue.peakThresholdSafeloadRace;

  @override
  ImportPlan planFileImport(PresetFile file, {V118Conversion? v118Conversion}) {
    if (file.isV119State) {
      throw ValidationException(
        'file holds the newer platform\'s ${file.state.length}-byte state; converting it to '
        'v118 is not supported',
      );
    }
    return planStateImport(file.state);
  }

  @override
  ImportPlan planStateImport(Uint8List state) {
    if (state.length != PresetV118.length) {
      throw ValidationException(
        'the v118 adapter imports ${PresetV118.length}-byte states, got ${state.length}',
      );
    }
    final preset = PresetV118Codec.decode(state);
    return ImportPlan(
      bytes: importer.prepare(preset),
      expectedLimiters: [for (final c in preset.channels) LimiterTarget.fromPreset(c)],
    );
  }

  @override
  Future<DeviceApplyReport> setOutputMode(int channel, OutputMode mode) {
    config.limits.checkChannel(channel);
    return session.enqueueExclusive(
      'output mode',
      (ctx) => editAndImport(
        ctx,
        'output mode',
        (image) =>
            image[PresetV118Codec.channelBase +
                    channel * PresetV118Codec.channelStride +
                    ChannelLayout.outputMode] =
                mode.code,
        caveat: KnownIssue.outputModeSingleCommand,
      ),
    );
  }

  /// Workaround: the v118 emulator ignored the newer platform's reset
  /// request (function 43, status 6). The same end state, the factory unit
  /// impulse named "---", is loaded as a normal FIR instead.
  @override
  Future<FirWriteResult> removeFir(int channel, {bool muteDuringTransfer = true}) {
    config.limits.checkChannel(channel);
    return session.enqueueExclusive(
      'FIR remove',
      (ctx) => loadFirWithin(
        ctx,
        'remove',
        channel,
        FirFilter.unitImpulse(),
        mute: muteDuringTransfer,
        workaround: 'reset request (status 6) not taken by v118; unit impulse loaded instead',
      ),
    );
  }
}
