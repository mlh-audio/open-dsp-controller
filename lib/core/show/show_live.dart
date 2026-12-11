import 'dart:typed_data';

import '../discovery/device_discovery.dart';
import '../fir/fir_filter.dart';
import '../model/device_parameter.dart';
import '../model/validation.dart';
import '../platform/device_identity.dart';
import '../platform/platform_adapter.dart';
import '../preset/preset_v118_codec.dart';
import '../preset/preset_v119.dart';
import 'show_editor.dart';
import 'show_file.dart';
import '../problem/problem.dart';

// =============================================================================
// Binding: show amps <-> discovered devices
// =============================================================================

enum BindingStatus {
  /// Show amp and device belong together; diff and send are possible.
  bound,

  /// No device with the amp's MAC or IP was found.
  notFound,

  /// The amp's IP answers with another MAC: a different device.
  otherDeviceAtIp,

  /// The device has not answered discovery (manual IP without reply).
  noReply,

  /// The device's name has a blocking issue; nothing is sent to it.
  blocked,

  /// Platform (v118 / v119) of device and show amp differ.
  platformMismatch,

  /// Gain class in the device name differs from the show amp's.
  classMismatch,

  /// The device is already bound to another amp of this show.
  alreadyBound,
}

/// Which device a show amp is bound to, or why it is not.
class AmpBinding {
  AmpBinding(this.amp, this.status, {this.device, this.byMac = false, this.reason});

  final ShowAmp amp;
  final BindingStatus status;
  final DiscoveredDevice? device;

  /// Found by MAC (true) or by IP (false).
  final bool byMac;
  final String? reason;

  bool get ok => status == BindingStatus.bound;

  @override
  String toString() =>
      'AmpBinding(${amp.id} ${status.name}${device == null ? '' : ' ${device!.host}'}'
      '${reason == null ? '' : ': $reason'})';
}

/// Matches show amps to discovered devices. Nothing is sent and nothing is
/// bound automatically beyond the match; the UI shows the result and the
/// user goes on with diff / send / take.
abstract final class ShowBinder {
  /// MAC (discovery bytes 64-69) first; an amp without a MAC is matched by
  /// its IP. Each device is bound to at most one amp; MAC matches take
  /// precedence over IP matches.
  static List<AmpBinding> bindAll(ShowFile show, Iterable<DiscoveredDevice> devices) {
    final list = devices.toList();
    final taken = <String>{};
    final out = <String, AmpBinding>{};
    // Pass 1: MAC.
    for (final amp in show.amps) {
      final mac = amp.mac;
      if (mac == null) continue;
      final d = list.where((d) => normalizeMac(d.info?.macText) == mac).firstOrNull;
      if (d == null) continue;
      final b = check(amp, d, byMac: true);
      out[amp.id] = b;
      if (b.ok) taken.add(d.host);
    }
    // Pass 2: IP.
    for (final amp in show.amps) {
      if (out.containsKey(amp.id)) continue;
      final host = amp.host;
      final d = host == null ? null : list.where((d) => d.host == host).firstOrNull;
      if (d == null) {
        out[amp.id] = AmpBinding(amp, BindingStatus.notFound);
        continue;
      }
      final deviceMac = normalizeMac(d.info?.macText);
      if (amp.mac != null && deviceMac != null && deviceMac != amp.mac) {
        out[amp.id] = AmpBinding(
          amp,
          BindingStatus.otherDeviceAtIp,
          device: d,
          reason: '${d.host} is now $deviceMac, the show expects ${amp.mac}',
        );
        continue;
      }
      if (taken.contains(d.host)) {
        out[amp.id] = AmpBinding(amp, BindingStatus.alreadyBound, device: d);
        continue;
      }
      final b = check(amp, d, byMac: false);
      out[amp.id] = b;
      if (b.ok) taken.add(d.host);
    }
    return [for (final a in show.amps) out[a.id]!];
  }

  /// Checks whether [device] can stand for [amp] (also for a binding the
  /// user picks by hand): it answered, its name is usable, and platform and
  /// gain class match.
  static AmpBinding check(ShowAmp amp, DiscoveredDevice device, {bool byMac = false}) {
    final id = device.identity;
    if (id == null) return AmpBinding(amp, BindingStatus.noReply, device: device);
    if (id.hasBlockingIssue) {
      return AmpBinding(
        amp,
        BindingStatus.blocked,
        device: device,
        reason: id.issues.where((i) => i.severity == IssueSeverity.blocking).join('; '),
      );
    }
    final reason = mismatch(amp, id);
    if (reason != null) return AmpBinding(amp, reason.$1, device: device, reason: reason.$2);
    return AmpBinding(amp, BindingStatus.bound, device: device, byMac: byMac);
  }

  /// Platform or gain class differences between a show amp and a device.
  static (BindingStatus, String)? mismatch(ShowAmp amp, DeviceIdentity device) {
    if (device.generation != amp.platform.generation) {
      return (
        BindingStatus.platformMismatch,
        'device is ${device.generation.name}, show amp is ${amp.platform.name}',
      );
    }
    final want = amp.identity.maxGainDb;
    final have = device.maxGainDb;
    if (want != have || amp.identity.isHighVoltageVariant != device.isHighVoltageVariant) {
      return (
        BindingStatus.classMismatch,
        'device class ${device.gainClass}, show amp class ${amp.identity.gainClass}',
      );
    }
    return null;
  }

  /// Stores the device's MAC and IP in the show amp, so the next bind finds
  /// it by MAC.
  static void remember(ShowAmp amp, DiscoveredDevice device) {
    amp.mac = normalizeMac(device.info?.macText) ?? amp.mac;
    amp.host = device.host;
  }

  /// `AA:BB:CC:DD:EE:FF`, or null for null / zero MACs.
  static String? normalizeMac(String? mac) {
    if (mac == null) return null;
    final m = mac.toUpperCase();
    return ShowAmp.isValidMac(m) ? m : null;
  }
}

// =============================================================================
// Diff: show amp vs device state
// =============================================================================

class ParameterDifference {
  ParameterDifference(this.parameter, this.showValue, this.deviceValue, {required this.notTaken});

  final DeviceParameter parameter;
  final Object showValue;
  final Object deviceValue;

  /// The device does not take this field from an import (see
  /// [KnownIssue.importIgnoresFields]); sending the show will not change
  /// it.
  final bool notTaken;

  @override
  String toString() =>
      '${parameter.name}: show $showValue, device $deviceValue${notTaken ? ' (not sent)' : ''}';
}

/// A field outside the parameter model (for example dynamic EQ or link
/// data) whose bytes differ.
class FieldDifference {
  FieldDifference(this.field, {required this.notTaken});
  final String field;
  final bool notTaken;

  @override
  String toString() => '$field${notTaken ? ' (not sent)' : ''}';
}

/// Differences between a show amp and a device state.
class AmpDiff {
  AmpDiff({
    required this.ampId,
    required this.parameters,
    required this.otherFields,
    required this.firCompared,
    this.firChannels = const [],
  });

  final String ampId;
  final List<ParameterDifference> parameters;
  final List<FieldDifference> otherFields;

  /// FIR filters were compared (the show manages them and the device's
  /// were read).
  final bool firCompared;

  /// Outputs whose FIR differs (taps beyond the read-back tolerance, or
  /// name).
  final List<int> firChannels;

  bool get identical => parameters.isEmpty && otherFields.isEmpty && firChannels.isEmpty;

  /// Differences that sending the show would change.
  bool get hasSendableDifferences =>
      parameters.any((p) => !p.notTaken) ||
      otherFields.any((f) => !f.notTaken) ||
      firChannels.isNotEmpty;

  @override
  String toString() => identical
      ? 'AmpDiff($ampId identical)'
      : 'AmpDiff($ampId $parameters${otherFields.isEmpty ? '' : ' other=$otherFields'}'
            '${firChannels.isEmpty ? '' : ' fir=$firChannels'})';
}

abstract final class ShowDiff {
  /// Compares [amp] with [deviceState] (same platform, same length) and, if
  /// both are given, the FIR filters (tolerance [FirFilter.defaultTolerance]).
  static AmpDiff compare(ShowAmp amp, Uint8List deviceState, {List<FirFilter>? deviceFirs}) {
    final show = amp.stateView;
    if (deviceState.length != show.length) {
      throw ValidationException(
        'device state has ${deviceState.length} bytes, the show amp ${show.length}',
      );
    }
    final ignored = notTakenByImport(amp.platform);
    final covered = Uint8List(show.length);
    final params = <ParameterDifference>[];
    for (final p in ShowEditor.parametersOf(amp)) {
      covered.fillRange(p.offset, p.offset + p.length, 1);
      if (!p.differs(show, deviceState)) continue;
      params.add(
        ParameterDifference(
          p,
          p.decode(show),
          p.decode(deviceState),
          notTaken: _any(p.offset, p.length, ignored),
        ),
      );
    }
    final other = <String, bool>{};
    for (var i = 0; i < show.length; i++) {
      if (covered[i] == 1 || show[i] == deviceState[i]) continue;
      final name = amp.platform == ShowPlatform.v119
          ? PresetV119.fieldAt(i)
          : PresetV118Codec.fieldAt(i);
      other[name] = (other[name] ?? true) && ignored(i);
    }
    final firs = amp.firs;
    final firChannels = <int>[];
    final compared = firs != null && deviceFirs != null;
    if (compared) {
      for (var ch = 0; ch < firs.length; ch++) {
        if (!firs[ch].compareTo(deviceFirs[ch]).matches) firChannels.add(ch);
      }
    }
    return AmpDiff(
      ampId: amp.id,
      parameters: params,
      otherFields: [for (final e in other.entries) FieldDifference(e.key, notTaken: e.value)],
      firCompared: compared,
      firChannels: firChannels,
    );
  }

  /// Offsets the platform's import does not take (or, for the device name,
  /// does not check).
  static bool Function(int offset) notTakenByImport(ShowPlatform p) => switch (p) {
    ShowPlatform.v119 => PresetV119.importIgnores,
    ShowPlatform.v118 => (o) => o < 32,
  };

  static bool _any(int offset, int length, bool Function(int) f) {
    for (var i = offset; i < offset + length; i++) {
      if (f(i)) return true;
    }
    return false;
  }
}

// =============================================================================
// Send / take / backup
// =============================================================================

/// Outcome of sending one show amp to its device.
class AmpSendResult {
  AmpSendResult({
    required this.ampId,
    this.refused,
    this.report,
    this.remaining,
    this.error,
    this.problem,
  });

  final String ampId;

  /// Set when nothing was sent, with the reason (wrong device, device
  /// changed since the diff, invalid values).
  final String? refused;

  /// The adapter's report of the verified import (with limiter check and
  /// FIR results).
  final DeviceApplyReport? report;

  /// Device state read after the import, compared with the show.
  final AmpDiff? remaining;
  final String? error;

  /// Why it failed, with a code (see [ProblemCode]); null when it worked.
  final AppProblem? problem;

  bool get sent => report != null;

  /// The import was verified and nothing the import can change still
  /// differs. Fields the platform does not take from an import may still
  /// differ ([AmpDiff.parameters] with `notTaken`). Says nothing about the
  /// live peak limiters; see [DeviceApplyReport.limiters].
  bool get ok =>
      refused == null &&
      error == null &&
      (report?.ok ?? false) &&
      !(remaining?.hasSendableDifferences ?? true);

  @override
  String toString() =>
      'AmpSendResult($ampId ok=$ok'
      '${refused == null ? '' : ' refused=$refused'}'
      '${error == null ? '' : ' error=$error'}'
      '${remaining == null ? '' : ' remaining=$remaining'})';
}

/// The live side of a show: diff, send (verified import), take from device
/// and backup. Every operation goes through the device's [PlatformAdapter];
/// nothing here writes anything the adapter does not verify.
abstract final class ShowSync {
  /// Reads the device (state, and FIR when the show manages FIR for this
  /// amp and [includeFir] is set) and compares it with the show.
  static Future<AmpDiff> diffWithDevice(
    ShowAmp amp,
    PlatformAdapter adapter, {
    bool includeFir = true,
  }) async {
    _checkDevice(amp, adapter);
    final file = await adapter.exportPresetFile(includeFir: includeFir && amp.firs != null);
    return ShowDiff.compare(amp, file.state, deviceFirs: file.firs);
  }

  /// Sends [amp] to its device with the adapter's verified import (FIR
  /// blocks too when the show has them and [includeFir] is set), then
  /// reads the device state and compares it with the show.
  ///
  /// [expectedDeviceState] is the device state the user saw the diff
  /// against: if the device state differs from it now (changed on the
  /// device since), nothing is sent. The app never overwrites a device-side
  /// change it has not shown.
  static Future<AmpSendResult> send(
    ShowAmp amp,
    PlatformAdapter adapter, {
    bool includeFir = true,
    Uint8List? expectedDeviceState,
  }) async {
    final mismatch = _mismatch(amp, adapter);
    if (mismatch != null) return AmpSendResult(ampId: amp.id, refused: mismatch);
    final applyFir = includeFir && amp.firs != null;
    try {
      if (expectedDeviceState != null) {
        final now = (await adapter.session.read()).bytes;
        if (!_same(now, expectedDeviceState)) {
          return AmpSendResult(
            ampId: amp.id,
            refused: 'the device changed since the diff; compare again before sending',
          );
        }
      }
      final DeviceApplyReport report;
      try {
        report = await adapter.importPreset(
          amp.toPresetFile().encode(includeFir: applyFir),
          applyFir: applyFir,
        );
      } on ValidationException catch (e) {
        return AmpSendResult(ampId: amp.id, refused: e.message, problem: e.problem);
      }
      final after = (await adapter.session.read()).bytes;
      return AmpSendResult(ampId: amp.id, report: report, remaining: ShowDiff.compare(amp, after));
    } on Exception catch (e) {
      return AmpSendResult(
        ampId: amp.id,
        error: e.toString(),
        problem: e is ProblemException
            ? e.problem
            : AppProblem(ProblemCode.showSendPartial, technical: e.toString(), cause: e),
      );
    }
  }

  /// Sends several amps; each device on its own session, in parallel.
  /// [adapters] maps amp id to the adapter of its bound device.
  static Future<List<AmpSendResult>> sendAll(
    ShowFile show,
    Map<String, PlatformAdapter> adapters, {
    bool includeFir = true,
    Map<String, Uint8List>? expectedDeviceStates,
  }) => Future.wait([
    for (final e in adapters.entries)
      send(
        show.amp(e.key),
        e.value,
        includeFir: includeFir,
        expectedDeviceState: expectedDeviceStates?[e.key],
      ),
  ]);

  /// Replaces the show amp's state (and FIR, if the show manages FIR for it
  /// or [includeFir] asks for it) with what the device has. Returns what
  /// changed in the show.
  static Future<AmpDiff> takeFromDevice(
    ShowAmp amp,
    PlatformAdapter adapter, {
    bool? includeFir,
  }) async {
    _checkDevice(amp, adapter);
    final withFir = includeFir ?? amp.firs != null;
    final file = await adapter.exportPresetFile(includeFir: withFir);
    final diff = ShowDiff.compare(amp, file.state, deviceFirs: file.firs);
    amp.state = file.state;
    if (withFir) amp.firs = file.firs;
    return diff;
  }

  /// Reads one device into a new show amp.
  static Future<ShowAmp> capture(
    PlatformAdapter adapter, {
    required String id,
    String? label,
    DiscoveredDevice? device,
    bool includeFir = true,
  }) async {
    final platform = ShowPlatform.of(adapter.generation);
    if (platform == null) throw UnsupportedError('platform ${adapter.generation.name}');
    final file = await adapter.exportPresetFile(includeFir: includeFir);
    final amp = ShowAmp(
      id: id,
      label: label ?? adapter.identity.name,
      platform: platform,
      state: file.state,
      firs: file.firs,
      host: adapter.session.address.host,
    );
    if (device != null) ShowBinder.remember(amp, device);
    return amp;
  }

  /// Backup: a new show file with the current state of every given device.
  /// Devices that cannot be read are listed in the returned failures and
  /// left out.
  static Future<(ShowFile, Map<String, String>)> backup(
    String name,
    List<(PlatformAdapter, DiscoveredDevice?)> devices, {
    bool includeFir = true,
    DateTime Function() clock = DateTime.now,
  }) async {
    final show = ShowFile(name: name, created: clock(), modified: clock());
    final ids = [for (var i = 0; i < devices.length; i++) 'a${i + 1}'];
    final failures = <String, String>{};
    final amps = await Future.wait([
      for (var i = 0; i < devices.length; i++)
        capture(
          devices[i].$1,
          id: ids[i],
          device: devices[i].$2,
          includeFir: includeFir,
        ).then<ShowAmp?>(
          (a) => a,
          onError: (Object e) {
            failures[devices[i].$1.session.address.host] = e.toString();
            return null;
          },
        ),
    ]);
    show.amps.addAll(amps.whereType<ShowAmp>());
    show.checkConsistency();
    return (show, failures);
  }

  static void _checkDevice(ShowAmp amp, PlatformAdapter adapter) {
    final m = _mismatch(amp, adapter);
    if (m != null) throw ValidationException(m);
  }

  static String? _mismatch(ShowAmp amp, PlatformAdapter adapter) =>
      ShowBinder.mismatch(amp, adapter.identity)?.$2;

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
