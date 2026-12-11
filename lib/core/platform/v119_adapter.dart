import 'dart:convert';
import 'dart:typed_data';

import '../fir/fir_filter.dart';
import '../model/validation.dart';
import '../preset/preset_file.dart';
import '../preset/preset_v118.dart';
import '../preset/preset_v118_codec.dart';
import '../preset/preset_v119.dart';
import '../preset/preset_validation.dart';
import '../preset/scene_directory.dart';
import '../problem/problem.dart';
import '../protocol/fir_commands.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import 'device_identity.dart';
import 'platform_adapter.dart';
import 'state_image_adapter.dart';

/// Adapter for platform 106 (firmware 1.19 family).
///
/// Evidence: the platform's emulator over a UDP round trip (single writes
/// with read-back, full imports, value ranges) and the vendor software
/// V1.1.9 read statically (`reports/v119_protocol_cleanroom.md`,
/// `v119_pc_software_findings.md`). Nothing ran on hardware.
///
/// What is the same as v118: function codes (dispatch on header byte 1),
/// payloads, the first 2232 bytes of the state, limiter, FIR and scene
/// commands. What differs, and how this adapter handles it:
///
/// * **State = 2687 bytes**: v118 layout + 4 noise gate thresholds + 451
///   reserved bytes ([PresetV119]). Read-back, import and export use it.
/// * **Packetisation**: `count = ceil(n/450)`, `lastLen = 450` for exact
///   multiples. The constructor switches the session to it.
/// * **Software safeload here too** ([KnownIssue.peakSafeloadTimingOpen]):
///   the same limiter read-back and rewrite after every whole-device
///   operation as on v118, and active peak limiters stay "unverified".
/// * **Writes outside the accepted ranges are acknowledged but ignored**:
///   [ChannelLimits.newerPlatform] refuses them before sending; read-back
///   stays the only proof.
/// * **Import does not take every field** ([KnownIssue.importIgnoresFields]):
///   the read-back check leaves those out, and [editState] refuses edits of
///   them instead of importing something that would not arrive.
/// * **Output mode by single command** (code 49) with read-back. The
///   emulator showed the device changing other fields with it (70 V: output
///   high-pass slot 0 to 100 Hz and a bridge byte); they are reported in
///   [DeviceApplyReport.notes], not undone.
/// * **v118 files** are converted like V1.1.9 does (thresholds -70 dB, 451
///   zero bytes), see [AdapterConfig.v118Conversion] for what the firmware
///   does with them.
/// * **FIR remove** uses the platform's own reset request (status 6).
/// * The firmware does not check the platform of an import; this adapter
///   does, before anything is sent.
class V119Adapter extends StateImageAdapter {
  V119Adapter(
    super.session,
    super.identity, {
    super.config = defaultConfig,
    super.validator = const PresetValidator(),
  }) {
    session.packetisation = Packetisation.v119;
  }

  /// Default timing of [AdapterConfig] with [ChannelLimits.newerPlatform].
  static const AdapterConfig defaultConfig = AdapterConfig(limits: ChannelLimits.newerPlatform);

  @override
  PlatformGeneration get generation => PlatformGeneration.v119;

  /// RMS auto (48): stored by the emulated firmware (E1).
  @override
  bool get supportsRmsAuto => true;

  /// Identify, device info, customer name, network setup (E1).
  @override
  bool get hasDeviceFunctions => true;

  @override
  Set<KnownIssue> get knownIssues => const {
    KnownIssue.peakSafeloadTimingOpen,
    KnownIssue.importIgnoresFields,
    KnownIssue.peakOvershoot,
    KnownIssue.unverifiedProtocol,
  };

  @override
  int get stateLength => PresetV119.length;

  /// 40 slots (size of the emulator's reply).
  @override
  int get sceneDirectoryLength => SceneDirectory.v119Length;

  @override
  PlatformId get platformId => PresetV119.platform;

  @override
  KnownIssue get peakRaceIssue => KnownIssue.peakSafeloadTimingOpen;

  static const String _ignoredNote =
      'not taken from an import by this platform (left as the device had them): rotary lock, '
      'scene name, input priorities, gain fields, limiter maximum values';

  @override
  ImportPlan planFileImport(PresetFile file, {V118Conversion? v118Conversion}) {
    if (file.isV119State) {
      final p = PresetV119.platformOf(file.state);
      if (p != PresetV119.platform) {
        throw ValidationException(
          'file is for ${p ?? 'an unknown platform'}, this device is ${PresetV119.platform}',
          code: ProblemCode.importPlatformMismatch,
          facts: {
            ProblemFact.filePlatform: p?.toString(),
            ProblemFact.devicePlatform: PresetV119.platform.toString(),
          },
        );
      }
      return planStateImport(file.state);
    }
    return _planV118File(file.state, v118Conversion ?? config.v118Conversion);
  }

  ImportPlan _planV118File(Uint8List v118State, V118Conversion conversion) {
    final preset = PresetV118Codec.decode(v118State);
    if (preset.platformId != PlatformId.v118) {
      throw ValidationException(
        'a ${PresetV118.length}-byte file must be a v118 file, its name says '
        '${preset.platformId ?? 'nothing'}',
        code: ProblemCode.importPlatformMismatch,
        facts: {ProblemFact.filePlatform: preset.platformId?.toString()},
      );
    }
    final state = PresetV119.fromV118(v118State);
    final literal = conversion == V118Conversion.literal;
    if (literal) {
      final name = latin1.encode(identity.name);
      if (name.length > 32) {
        throw ValidationException(
          'device name longer than 32 bytes',
          code: ProblemCode.writeNameInvalid,
          facts: {ProblemFact.max: 32},
        );
      }
      state.fillRange(0, 32, 0);
      state.setRange(0, name.length, name);
    }
    PresetV119.validate(state, validator: validator, limits: config.limits);
    return ImportPlan(
      bytes: state,
      expectedLimiters: [for (final c in preset.channels) LimiterTarget.fromPreset(c)],
      ignore: literal ? PresetV119.importIgnores : _ignoresWithInputVolume,
      notes: [
        'v118 file converted to this platform (noise gate thresholds '
            '${PresetV119.defaultNoiseGateDb} dB, as the vendor software does)',
        if (!literal)
          'the device converts v118 files itself and may change the input volumes '
              '(emulator: 0 dB became -18 dB); they are not compared, check them after the import',
        _ignoredNote,
      ],
    );
  }

  static bool _ignoresWithInputVolume(int offset) {
    if (PresetV119.importIgnores(offset)) return true;
    if (offset < PresetV118Codec.channelBase || offset >= PresetV118Codec.tailOffset) return false;
    final o = (offset - PresetV118Codec.channelBase) % PresetV118Codec.channelStride;
    return o >= ChannelLayout.volumeIn && o < ChannelLayout.volumeIn + 4;
  }

  @override
  ImportPlan planStateImport(Uint8List state) {
    if (state.length != PresetV119.length) {
      throw ValidationException(
        'this platform imports ${PresetV119.length}-byte states, got ${state.length}',
        code: ProblemCode.fileSdInvalid,
        facts: {ProblemFact.length: state.length},
      );
    }
    final v = PresetV119.versionOf(state);
    if (v != null && v < PresetV119.firstOwnVersion) {
      // The firmware would convert values it takes for an older format.
      throw ValidationException(
        'state names firmware version $v; import it as a v118 file',
        code: ProblemCode.importV119AsV118,
        facts: {ProblemFact.firmware: v},
      );
    }
    PresetV119.validate(state, validator: validator, limits: config.limits);
    return ImportPlan(
      bytes: Uint8List.fromList(state),
      expectedLimiters: limiterTargetsOf(state),
      ignore: PresetV119.importIgnores,
      notes: const [_ignoredNote],
    );
  }

  @override
  String? refuseEdit(Uint8List current, Uint8List edited) {
    final fields = <String>{};
    for (var i = 0; i < edited.length; i++) {
      if (edited[i] != current[i] && PresetV119.importIgnores(i)) {
        fields.add(PresetV119.fieldAt(i));
      }
    }
    if (fields.isEmpty) return null;
    return 'this platform does not take ${fields.join(', ')} from an import (emulator)';
  }

  /// Single command 49 with read-back (a workaround for the v118 single
  /// command is not needed here as far as the emulation goes; the DSP gain
  /// it writes is not compared with the import path). Other fields the
  /// device changed with it are listed in [DeviceApplyReport.notes].
  @override
  Future<DeviceApplyReport> setOutputMode(int channel, OutputMode mode) {
    config.limits.checkChannel(channel);
    final cmd = Command(
      function: FunctionCode.outputMode,
      status: CommandStatus.write,
      channel: channel,
      io: ChannelIo.output.code,
      body: Uint8List.fromList([mode.code]),
    );
    final at =
        PresetV118Codec.channelBase +
        channel * PresetV118Codec.channelStride +
        ChannelLayout.outputMode;
    return session.enqueueExclusive('output mode', (ctx) async {
      Uint8List before;
      try {
        before = await ctx.readSyncImage();
      } on DeviceCommException catch (e) {
        return DeviceApplyReport(
          operation: 'output mode',
          error: 'could not read device: ${e.message}',
          problem: e.problem,
        );
      }
      final initial = Uint8List.fromList(before);
      Uint8List? after;
      String? error;
      AppProblem? problem;
      for (var round = 0; round < config.maxLimiterRounds; round++) {
        try {
          await ctx.send(cmd);
          after = await ctx.readSyncImage();
          if (after[at] == mode.code) {
            error = null;
            problem = null;
            break;
          }
          error = 'device kept output mode ${after[at]}';
          problem = AppProblem(
            ProblemCode.outModeKept,
            facts: {
              ProblemFact.channel: channel,
              ProblemFact.requested: mode.code,
              ProblemFact.deviceValue: after[at],
            },
            technical: error,
          );
        } on DeviceCommException catch (e) {
          error = e.message;
          problem = e.problem;
        }
      }
      final changed = <String>{};
      if (after != null && after.length == before.length) {
        for (var i = 32; i < after.length; i++) {
          if (i != at && after[i] != before[i]) changed.add(PresetV119.fieldAt(i));
        }
      }
      final limiters = await checkLimitersWithin(
        ctx,
        expected: limiterTargetsOf(before),
        image: after,
      );
      return DeviceApplyReport(
        operation: 'output mode',
        initialImage: initial,
        limiters: limiters,
        notes: [if (changed.isNotEmpty) 'the device also changed: ${changed.join(', ')}'],
        error: after == null ? (error ?? 'no read-back') : error,
        problem: after == null
            ? (problem ?? const AppProblem(ProblemCode.writeNoReadback, technical: 'no read-back'))
            : problem,
      );
    });
  }

  /// The platform's own reset request (status 6), verified by reading the
  /// FIR back: unit impulse named "---".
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
        command: FirCommands.remove(channel),
      ),
    );
  }
}
