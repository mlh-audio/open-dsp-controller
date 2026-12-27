import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../fir/fir_filter.dart';
import '../model/device_parameter.dart';
import '../model/filter_band.dart';
import '../model/validation.dart';
import '../platform/device_identity.dart';
import '../platform/platform_adapter.dart';
import '../preset/preset_file.dart';
import '../preset/preset_v118.dart';
import '../protocol/function_codes.dart';

part 'eq_file.dart';
part 'show_archive.dart';
part 'speaker_limit.dart';
part 'speaker_preset.dart';

/// A show file could not be read: wrong format, unsupported version, or
/// contents that do not fit together. Nothing of the file is used then.
class ShowFormatException implements Exception {
  ShowFormatException(this.message);
  final String message;
  @override
  String toString() => 'ShowFormatException: $message';
}

/// A show (project) file: several amplifiers with their complete state, the
/// groups across them and show-level scenes. The unit for offline work,
/// for sending a prepared setup to the devices and for backups.
///
/// The format is the app's own JSON, documented in `doc/show-file-format.md`.
/// Device states are stored byte for byte (base64), so a show file can carry
/// every field of a device, also fields the app does not interpret yet, and
/// a file written from a device restores exactly that device state.
///
/// The model is mutable and meant to be edited through [ShowEditor]; all
/// lists are owned by this object. [toJson] / [ShowFile.fromJson] round-trip
/// exactly.
class ShowFile {
  ShowFile({
    required this.name,
    List<ShowAmp>? amps,
    List<ShowGroup>? groups,
    List<ShowScene>? scenes,
    List<SpeakerPreset>? speakerPresets,
    this.created,
    this.modified,
    this.muteAll,
    this.activeScene,
  }) : amps = amps ?? [],
       groups = groups ?? [],
       scenes = scenes ?? [],
       speakerPresets = speakerPresets ?? [];

  /// Identifies the format in the JSON (`format` key).
  static const String formatId = 'open-dsp-show';

  /// Format version this code writes. Files with a higher version are
  /// refused (a newer app wrote them); lower versions are migrated on read.
  static const int formatVersion = 1;

  String name;
  final List<ShowAmp> amps;
  final List<ShowGroup> groups;
  final List<ShowScene> scenes;

  /// Copies of the speaker presets this show uses (addendum 4.4); output
  /// channels refer to them through [ShowAmp.outputPresets].
  final List<SpeakerPreset> speakerPresets;
  DateTime? created;
  DateTime? modified;

  /// "Alle stummschalten" is active (DECISIONS 17): when it started and
  /// each amp's output mutes from before, so a crash or restart keeps the
  /// state and "Wiederherstellen" still knows what to bring back. Null
  /// when not active.
  MuteAllRecord? muteAll;

  /// The scene that was last recalled, stored or updated, and when (live
  /// page scene line, DECISIONS 7/8). Null when none is, or after the
  /// scene was deleted or the state before a recall was brought back.
  ActiveSceneRecord? activeScene;

  /// [activeScene]'s scene, or null.
  ShowScene? get activeSceneOrNull {
    final id = activeScene?.sceneId;
    return id == null ? null : scenes.where((s) => s.id == id).firstOrNull;
  }

  ShowAmp amp(String id) =>
      amps.firstWhere((a) => a.id == id, orElse: () => throw ArgumentError.value(id, 'amp id'));

  ShowAmp? ampOrNull(String id) => amps.where((a) => a.id == id).firstOrNull;

  ShowGroup group(String id) =>
      groups.firstWhere((g) => g.id == id, orElse: () => throw ArgumentError.value(id, 'group id'));

  SpeakerPreset? speakerPreset(String id) => speakerPresets.where((p) => p.id == id).firstOrNull;

  ShowScene scene(String id) =>
      scenes.firstWhere((s) => s.id == id, orElse: () => throw ArgumentError.value(id, 'scene id'));

  /// Highest number given out per id prefix since the show was opened.
  final Map<String, int> _lastIds = {};

  /// A new id with [prefix] that no amp, group or scene uses, also not
  /// inside a scene, and that was not given out before: the id of a deleted
  /// group must not come back for another one, or a scene (or undo) would
  /// put the old group's values on it.
  String newId(String prefix) {
    final used = {
      ...amps.map((a) => a.id),
      ...groups.map((g) => g.id),
      for (final s in scenes) ...[s.id, ...s.amps.keys, ...s.groups.map((g) => g.id)],
    };
    var n = (_lastIds[prefix] ?? 0) + 1;
    while (used.contains('$prefix$n')) {
      n++;
    }
    _lastIds[prefix] = n;
    return '$prefix$n';
  }

  /// Checks that all parts fit together. Throws [ShowFormatException].
  void checkConsistency() {
    _unique('amp', amps.map((a) => a.id));
    _unique('group', groups.map((g) => g.id));
    _unique('scene', scenes.map((s) => s.id));
    _unique('speaker preset', speakerPresets.map((p) => p.id));
    final presetIds = {for (final p in speakerPresets) p.id};
    for (final a in amps) {
      for (final e in a.outputPresets.entries) {
        if (!presetIds.contains(e.value.presetId)) {
          throw ShowFormatException(
            'amp "${a.id}" output ${e.key + 1} refers to unknown speaker preset "${e.value.presetId}"',
          );
        }
      }
    }
    final macs = [for (final a in amps) ?a.mac];
    _unique('MAC', macs);
    final ampIds = {for (final a in amps) a.id};
    for (final g in groups) {
      g.checkConsistency(ampIds);
    }
    for (final s in scenes) {
      for (final id in s.amps.keys) {
        if (!ampIds.contains(id) && !s.removedAmpsAllowed) {
          throw ShowFormatException('scene "${s.name}" refers to unknown amp "$id"');
        }
      }
      _unique('group in scene "${s.name}"', s.groups.map((g) => g.id));
    }
    final active = activeScene;
    if (active != null && !scenes.any((s) => s.id == active.sceneId)) {
      throw ShowFormatException('active scene refers to unknown scene "${active.sceneId}"');
    }
    _unique('scene slot', [
      for (final s in scenes)
        if (s.slot != null) '${s.slot}',
    ]);
  }

  static void _unique(String what, Iterable<String> ids) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) throw ShowFormatException('duplicate $what "$id"');
    }
  }

  // -- JSON -------------------------------------------------------------------

  Map<String, Object?> toJson() => {
    'format': formatId,
    'formatVersion': formatVersion,
    'name': name,
    if (created != null) 'created': created!.toUtc().toIso8601String(),
    if (modified != null) 'modified': modified!.toUtc().toIso8601String(),
    'amps': [for (final a in amps) a.toJson()],
    'groups': [for (final g in groups) g.toJson()],
    'scenes': [for (final s in scenes) s.toJson()],
    if (speakerPresets.isNotEmpty) 'speakerPresets': [for (final p in speakerPresets) p.toJson()],
    if (muteAll != null) 'muteAll': muteAll!.toJson(),
    if (activeScene != null) 'activeScene': activeScene!.toJson(),
  };

  /// Pretty-printed JSON text (UTF-8 when written to disk).
  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Parses and checks a show file. Throws [ShowFormatException] for
  /// anything that is not a valid show file of a supported version.
  factory ShowFile.decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (e) {
      throw ShowFormatException('not JSON: ${e.message}');
    }
    return ShowFile.fromJson(json);
  }

  factory ShowFile.fromJson(Object? json) {
    final m = _map(json, 'show file');
    if (m['format'] != formatId) {
      throw ShowFormatException('not a show file (format "${m['format']}")');
    }
    final version = m['formatVersion'];
    if (version is! int || version < 1) {
      throw ShowFormatException('missing or invalid formatVersion');
    }
    if (version > formatVersion) {
      throw ShowFormatException(
        'show file version $version was written by a newer app; this app reads up to '
        '$formatVersion',
      );
    }
    final show = ShowFile(
      name: _string(m, 'name'),
      created: _date(m, 'created'),
      modified: _date(m, 'modified'),
      amps: [for (final a in _list(m, 'amps')) ShowAmp.fromJson(a)],
      groups: [for (final g in _list(m, 'groups')) ShowGroup.fromJson(g)],
      scenes: [for (final s in _list(m, 'scenes')) ShowScene.fromJson(s)],
      speakerPresets: m['speakerPresets'] == null
          ? null
          : [for (final p in _list(m, 'speakerPresets')) SpeakerPreset.fromJson(p)],
      muteAll: m['muteAll'] == null ? null : MuteAllRecord.fromJson(m['muteAll']),
      activeScene: m['activeScene'] == null ? null : ActiveSceneRecord.fromJson(m['activeScene']),
    );
    show.checkConsistency();
    return show;
  }
}

/// An active "Alle stummschalten" (DECISIONS 17), saved with the show.
class MuteAllRecord {
  MuteAllRecord({required this.since, Map<String, List<bool>>? before}) : before = before ?? {};

  /// When muting all started (wall clock, UTC in the file).
  final DateTime since;

  /// Output mutes of each amp (by show amp id) from before muting all;
  /// restoring sends these back. An amp that was offline gets its entry
  /// when it comes back and is muted.
  final Map<String, List<bool>> before;

  Map<String, Object?> toJson() => {
    'since': since.toUtc().toIso8601String(),
    'before': {for (final e in before.entries) e.key: e.value},
  };

  factory MuteAllRecord.fromJson(Object? json) {
    final m = _map(json, 'muteAll');
    final since = _date(m, 'since');
    if (since == null) throw ShowFormatException('muteAll: "since" missing');
    final before = <String, List<bool>>{};
    for (final e in _map(m['before'] ?? const <String, Object?>{}, 'muteAll before').entries) {
      final v = _listOf(e.value, 'muteAll before "${e.key}"');
      if (v.length != 4 || v.any((b) => b is! bool)) {
        throw ShowFormatException('muteAll before "${e.key}": expected 4 true/false values');
      }
      before[e.key] = [for (final b in v) b as bool];
    }
    return MuteAllRecord(since: since, before: before);
  }
}

/// Which scene is active (last recalled, stored or updated) and since when.
class ActiveSceneRecord {
  const ActiveSceneRecord({required this.sceneId, required this.since});

  final String sceneId;

  /// When it became active (wall clock, UTC in the file).
  final DateTime since;

  Map<String, Object?> toJson() => {'sceneId': sceneId, 'since': since.toUtc().toIso8601String()};

  factory ActiveSceneRecord.fromJson(Object? json) {
    final m = _map(json, 'activeScene');
    final since = _date(m, 'since');
    if (since == null) throw ShowFormatException('activeScene: "since" missing');
    return ActiveSceneRecord(sceneId: _string(m, 'sceneId'), since: since);
  }
}

/// The hardware platform of a show amp, as written in the file.
enum ShowPlatform {
  v118(PlatformGeneration.v118, PresetV118.length),
  v119(PlatformGeneration.v119, PresetFile.v119StateLength);

  const ShowPlatform(this.generation, this.stateLength);
  final PlatformGeneration generation;
  final int stateLength;

  static ShowPlatform? of(PlatformGeneration g) =>
      values.where((p) => p.generation == g).firstOrNull;
}

/// One amplifier of a show: who it is, where it is, and its full state.
class ShowAmp {
  ShowAmp({
    required this.id,
    required this.label,
    required this.platform,
    required Uint8List state,
    List<FirFilter>? firs,
    this.location = '',
    this.mac,
    this.host,
    this.ratedVrms,
    Map<int, PresetBinding>? outputPresets,
    Map<int, SpeakerLimit>? speakerLimits,
  }) : _state = Uint8List.fromList(state),
       _firs = firs == null ? null : List.of(firs),
       outputPresets = {...?outputPresets},
       speakerLimits = {...?speakerLimits} {
    for (final ch in this.speakerLimits.keys) {
      if (ch < 0 || ch >= PresetFile.outputCount) {
        throw ShowFormatException('amp "$id": speaker limit on unknown output ${ch + 1}');
      }
    }
    for (final ch in this.outputPresets.keys) {
      if (ch < 0 || ch >= PresetFile.outputCount) {
        throw ShowFormatException('amp "$id": speaker preset on unknown output ${ch + 1}');
      }
    }
    if (state.length != platform.stateLength) {
      throw ShowFormatException(
        'amp "$id": a ${platform.name} state has ${platform.stateLength} bytes, got ${state.length}',
      );
    }
    if (firs != null && firs.length != PresetFile.outputCount) {
      throw ShowFormatException(
        'amp "$id": ${PresetFile.outputCount} FIR filters expected, got ${firs.length}',
      );
    }
    final g = identity.generation;
    if (g != platform.generation) {
      throw ShowFormatException(
        'amp "$id": device name "${identity.name}" in the state is platform '
        '"${identity.platformDigits}", not ${platform.name}',
      );
    }
    if (mac != null && !isValidMac(mac!)) {
      throw ShowFormatException('amp "$id": invalid MAC "$mac"');
    }
  }

  /// Stable id inside the show (groups and scenes refer to it).
  final String id;
  String label;
  String location;
  final ShowPlatform platform;

  /// Identity of the physical device once known: MAC from the discovery
  /// reply (bytes 64-69, `AA:BB:CC:DD:EE:FF`), and the last known IP.
  String? mac;
  String? host;

  /// Rated output voltage (Vrms) from the amp's data sheet, entered by the
  /// user for the class check (optional, app-side only).
  double? ratedVrms;

  /// Output channel (0–3) -> the speaker preset it uses, and its lock.
  final Map<int, PresetBinding> outputPresets;

  /// Output channel (0–3) -> the loudspeaker limit set by the limiter
  /// calculator or a speaker preset (DECISIONS 4f).
  final Map<int, SpeakerLimit> speakerLimits;

  Uint8List _state;
  List<FirFilter>? _firs;

  /// The device state (copy). Name in the first 32 bytes.
  Uint8List get state => Uint8List.fromList(_state);

  /// Read-only view for comparisons without a copy.
  Uint8List get stateView => Uint8List.view(_state.buffer).asUnmodifiableView();

  set state(Uint8List value) {
    if (value.length != platform.stateLength) {
      throw ArgumentError.value(value.length, 'state length', 'must be ${platform.stateLength}');
    }
    _state = Uint8List.fromList(value);
  }

  /// One FIR per output, or null if the show does not manage FIRs for
  /// this amp (they stay as the device has them).
  List<FirFilter>? get firs => _firs == null ? null : List.unmodifiable(_firs!);
  set firs(List<FirFilter>? value) {
    if (value != null && value.length != PresetFile.outputCount) {
      throw ArgumentError.value(value.length, 'FIR count', 'must be ${PresetFile.outputCount}');
    }
    _firs = value == null ? null : List.of(value);
  }

  /// Device name stored in the state (gain class and platform).
  String get deviceName => fixedText(Uint8List.sublistView(_state, 0, 32));
  DeviceIdentity get identity => DeviceIdentity.parse(deviceName);

  /// The state as a preset file (with the FIR blocks when the show has
  /// them), the form the adapters import.
  PresetFile toPresetFile() => PresetFile(state: _state, firs: _firs);

  ShowAmp copy({String? id}) => ShowAmp(
    id: id ?? this.id,
    label: label,
    location: location,
    platform: platform,
    state: _state,
    firs: _firs,
    mac: mac,
    host: host,
    ratedVrms: ratedVrms,
    outputPresets: {
      for (final e in outputPresets.entries)
        e.key: PresetBinding(presetId: e.value.presetId, locked: e.value.locked),
    },
    speakerLimits: speakerLimits,
  );

  static Map<int, SpeakerLimit>? _optLimits(Map<String, Object?> m, String id) {
    final v = m['speakerLimits'];
    if (v == null) return null;
    final map = _map(v, 'amp "$id" speakerLimits');
    return {
      for (final e in map.entries)
        (int.tryParse(e.key) ??
                (throw ShowFormatException('amp "$id": invalid output "${e.key}"'))):
            SpeakerLimit.fromJson(e.value, 'amp "$id" speaker limit ${e.key}'),
    };
  }

  static Map<int, PresetBinding>? _optPresets(Map<String, Object?> m, String id) {
    final v = m['outputPresets'];
    if (v == null) return null;
    final map = _map(v, 'amp "$id" outputPresets');
    return {
      for (final e in map.entries)
        (int.tryParse(e.key) ??
                (throw ShowFormatException('amp "$id": invalid output "${e.key}"'))):
            PresetBinding.fromJson(e.value, 'amp "$id" output ${e.key}'),
    };
  }

  static double? _optRated(Map<String, Object?> m, String id) {
    final v = m['ratedVrms'];
    if (v == null) return null;
    if (v is! num || !v.isFinite || v <= 0 || v > 1000) {
      throw ShowFormatException('amp "$id": invalid ratedVrms "$v"');
    }
    return v.toDouble();
  }

  static final RegExp _macPattern = RegExp(r'^[0-9A-F]{2}(:[0-9A-F]{2}){5}$');

  /// Upper-case, colon-separated, not all zero (a zero MAC is not listed by
  /// the vendor software either).
  static bool isValidMac(String mac) => _macPattern.hasMatch(mac) && mac != '00:00:00:00:00:00';

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    if (location.isNotEmpty) 'location': location,
    if (ratedVrms != null) 'ratedVrms': ratedVrms,
    if (outputPresets.isNotEmpty)
      'outputPresets': {for (final e in outputPresets.entries) '${e.key}': e.value.toJson()},
    if (speakerLimits.isNotEmpty)
      'speakerLimits': {for (final e in speakerLimits.entries) '${e.key}': e.value.toJson()},
    'mac': mac,
    'host': host,
    'platform': platform.name,
    'state': base64.encode(_state),
    'firs': _firs == null ? null : [for (final f in _firs!) _firToJson(f)],
  };

  factory ShowAmp.fromJson(Object? json) {
    final m = _map(json, 'amp');
    final id = _string(m, 'id');
    final platformName = _string(m, 'platform');
    final platform = ShowPlatform.values.where((p) => p.name == platformName).firstOrNull;
    if (platform == null) throw ShowFormatException('amp "$id": unknown platform "$platformName"');
    final firsJson = m['firs'];
    return ShowAmp(
      id: id,
      label: _string(m, 'label'),
      location: m['location'] as String? ?? '',
      ratedVrms: _optRated(m, id),
      outputPresets: _optPresets(m, id),
      speakerLimits: _optLimits(m, id),
      mac: _optString(m, 'mac'),
      host: _optString(m, 'host'),
      platform: platform,
      state: _bytes(m, 'state', 'amp "$id" state'),
      firs: firsJson == null
          ? null
          : [for (final f in _listOf(firsJson, 'amp "$id" firs')) _firFromJson(f, id)],
    );
  }

  static Map<String, Object?> _firToJson(FirFilter f) {
    final block = f.encodeUnchecked();
    return {
      'name': f.name,
      'taps': base64.encode(Uint8List.sublistView(block, FirFilter.nameLength)),
    };
  }

  static FirFilter _firFromJson(Object? json, String ampId) {
    final m = _map(json, 'FIR');
    final taps = _bytes(m, 'taps', 'amp "$ampId" FIR taps');
    if (taps.length != FirFilter.tapsSize) {
      throw ShowFormatException(
        'amp "$ampId": FIR taps must be ${FirFilter.tapsSize} bytes, got ${taps.length}',
      );
    }
    final f = FirFilter.decode(taps);
    return FirFilter(name: _string(m, 'name'), taps: f.taps);
  }
}

/// One member of a group: a channel (input or output side) of a show amp.
class GroupMember {
  const GroupMember(this.ampId, this.channel, this.io);

  final String ampId;
  final int channel;
  final ChannelIo io;

  @override
  bool operator ==(Object other) =>
      other is GroupMember && other.ampId == ampId && other.channel == channel && other.io == io;

  @override
  int get hashCode => Object.hash(ampId, channel, io);

  @override
  String toString() => '$ampId/${io.name}${channel + 1}';

  Map<String, Object?> toJson() => {'amp': ampId, 'channel': channel, 'io': io.name};

  factory GroupMember.fromJson(Object? json) {
    final m = _map(json, 'group member');
    final ioName = _string(m, 'io');
    final io = ChannelIo.values.where((v) => v.name == ioName).firstOrNull;
    final ch = m['channel'];
    if (io == null) throw ShowFormatException('group member: unknown io "$ioName"');
    if (ch is! int || ch < 0 || ch >= PresetFile.outputCount) {
      throw ShowFormatException('group member: channel must be 0..3, got $ch');
    }
    return GroupMember(_string(m, 'amp'), ch, io);
  }
}

/// A band of a member that the group does not write, and why.
class BandConflict {
  const BandConflict(this.member, this.slot, this.reason);

  final GroupMember member;
  final int slot;
  final BandConflictReason reason;

  @override
  bool operator ==(Object other) =>
      other is BandConflict && other.member == member && other.slot == slot;

  @override
  int get hashCode => Object.hash(member, slot);

  @override
  String toString() => '$member slot $slot (${reason.name})';

  Map<String, Object?> toJson() => {...member.toJson(), 'slot': slot, 'reason': reason.name};

  factory BandConflict.fromJson(Object? json) {
    final m = _map(json, 'band conflict');
    final reasonName = _string(m, 'reason');
    final reason = BandConflictReason.values.where((r) => r.name == reasonName).firstOrNull;
    final slot = m['slot'];
    if (reason == null) throw ShowFormatException('unknown conflict reason "$reasonName"');
    if (slot is! int || !peqSlots.contains(slot)) {
      throw ShowFormatException('conflict slot must be a PEQ slot, got $slot');
    }
    return BandConflict(GroupMember.fromJson(m), slot, reason);
  }
}

enum BandConflictReason {
  /// The band was switched on in the member when the group reserved it.
  inUse,

  /// Another group already reserves this band in the member.
  otherGroup,
}

/// A group across amps. Lives only in the show file; the devices have no
/// group concept. Its effects (volume, mute, PEQ) are written into the
/// member states, so the amp states stay the single source of truth.
class ShowGroup {
  ShowGroup({
    required this.id,
    required this.name,
    List<GroupMember>? members,
    this.volumeOffsetDb = 0,
    this.muted = false,
    this.peqBandCount = defaultPeqBandCount,
    List<int>? peqSlots,
    Map<int, FilterBand>? peqBands,
    Set<GroupMember>? peqExcluded,
    Set<BandConflict>? peqConflicts,
  }) : members = members ?? [],
       peqSlots = peqSlots ?? [],
       peqBands = peqBands ?? {},
       peqExcluded = peqExcluded ?? {},
       peqConflicts = peqConflicts ?? {};

  static const int defaultPeqBandCount = 2;

  /// The PEQ slots a group may reserve (same as `peqSlots` of the filter
  /// model; HP 0 and LP 9 are never group bands).
  static const List<int> _peq = [1, 2, 3, 4, 5, 6, 7, 8];
  static const int maxPeqBandCount = 4;

  final String id;
  String name;
  final List<GroupMember> members;

  /// Relative group volume: how far every member was moved, in dB.
  double volumeOffsetDb;
  bool muted;

  /// How many PEQ bands the group reserves (1-4, the user's choice).
  int peqBandCount;

  /// The PEQ slots (1-8) reserved in every member, empty if none yet.
  final List<int> peqSlots;

  /// The group's band values per reserved slot (written to every member
  /// slot that is not in [peqConflicts] and every member not in
  /// [peqExcluded]).
  final Map<int, FilterBand> peqBands;

  /// Members the user left out of the group EQ.
  final Set<GroupMember> peqExcluded;

  /// Member bands that were in use when the group reserved them. The group
  /// never writes them until the user takes them over.
  final Set<BandConflict> peqConflicts;

  bool isConflict(GroupMember m, int slot) =>
      peqConflicts.any((c) => c.member == m && c.slot == slot);

  /// True if the group writes [slot] of member [m].
  bool owns(GroupMember m, int slot) =>
      peqSlots.contains(slot) &&
      members.contains(m) &&
      !peqExcluded.contains(m) &&
      !isConflict(m, slot);

  ShowGroup copy() => ShowGroup.fromJson(toJson());

  void checkConsistency(Set<String> ampIds) {
    for (final m in members) {
      if (!ampIds.contains(m.ampId)) {
        throw ShowFormatException('group "$name" refers to unknown amp "${m.ampId}"');
      }
    }
    if (members.toSet().length != members.length) {
      throw ShowFormatException('group "$name" lists a member twice');
    }
    if (peqBandCount < 1 || peqBandCount > maxPeqBandCount) {
      throw ShowFormatException('group "$name": PEQ band count must be 1..$maxPeqBandCount');
    }
    if (peqSlots.length > peqBandCount || peqSlots.toSet().length != peqSlots.length) {
      throw ShowFormatException('group "$name": invalid reserved slots $peqSlots');
    }
    for (final s in peqSlots) {
      if (!_peq.contains(s)) {
        throw ShowFormatException('group "$name": slot $s is not a PEQ slot');
      }
    }
    for (final s in peqBands.keys) {
      if (!peqSlots.contains(s)) {
        throw ShowFormatException('group "$name": band for slot $s which is not reserved');
      }
    }
    if (!volumeOffsetDb.isFinite) {
      throw ShowFormatException('group "$name": volume offset is not finite');
    }
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'members': [for (final m in members) m.toJson()],
    'volumeOffsetDb': volumeOffsetDb,
    'muted': muted,
    'peq': {
      'bandCount': peqBandCount,
      'slots': peqSlots,
      'bands': [
        for (final e in peqBands.entries)
          {
            'slot': e.key,
            'type': e.value.type,
            'enabled': e.value.enabled,
            'gainDb': e.value.gainDb,
            'freqHz': e.value.freqHz,
            'q': e.value.q,
          },
      ],
      'excluded': [for (final m in peqExcluded) m.toJson()],
      'conflicts': [for (final c in peqConflicts) c.toJson()],
    },
  };

  factory ShowGroup.fromJson(Object? json) {
    final m = _map(json, 'group');
    final id = _string(m, 'id');
    final peq = _map(m['peq'], 'group "$id" peq');
    final count = peq['bandCount'];
    if (count is! int) throw ShowFormatException('group "$id": bandCount missing');
    final volume = m['volumeOffsetDb'];
    final muted = m['muted'];
    if (volume is! num) throw ShowFormatException('group "$id": volumeOffsetDb missing');
    if (muted is! bool) throw ShowFormatException('group "$id": muted missing');
    return ShowGroup(
      id: id,
      name: _string(m, 'name'),
      members: [for (final x in _list(m, 'members')) GroupMember.fromJson(x)],
      volumeOffsetDb: volume.toDouble(),
      muted: muted,
      peqBandCount: count,
      peqSlots: [
        for (final s in _list(peq, 'slots'))
          s is int ? s : throw ShowFormatException('group "$id": slot "$s" is not a number'),
      ],
      peqBands: {for (final b in _list(peq, 'bands')) ..._bandFromJson(b, id)},
      peqExcluded: {for (final x in _list(peq, 'excluded')) GroupMember.fromJson(x)},
      peqConflicts: {for (final x in _list(peq, 'conflicts')) BandConflict.fromJson(x)},
    );
  }

  static Map<int, FilterBand> _bandFromJson(Object? json, String groupId) {
    final m = _map(json, 'group "$groupId" band');
    final slot = m['slot'];
    final type = m['type'];
    final enabled = m['enabled'];
    double num_(String k) {
      final v = m[k];
      if (v is! num) throw ShowFormatException('group "$groupId" band: $k missing');
      return v.toDouble();
    }

    if (slot is! int || type is! int || enabled is! bool) {
      throw ShowFormatException('group "$groupId" band: slot, type or enabled missing');
    }
    return {
      slot: FilterBand(
        type: type,
        enabled: enabled,
        gainDb: num_('gainDb'),
        freqHz: num_('freqHz'),
        q: num_('q'),
      ),
    };
  }
}

/// A show-level scene: a snapshot of every amp's state (and FIR) and of the
/// groups at the time it was stored. Recalled offline into the show; going
/// to the devices is a separate, explicit step. Not the same as the
/// device's own scene slots.
class ShowScene {
  ShowScene({
    required this.id,
    required this.name,
    required this.amps,
    required this.groups,
    this.created,
    this.slot,
    Set<String>? storedIn,
  }) : storedIn = {...?storedIn};

  final String id;
  String name;
  DateTime? created;

  /// The device scene slot this scene is stored in on every amp (wire
  /// number, from 0), or null before it was given one (UI design addendum
  /// decision 2: show scenes are recalled through device slots).
  int? slot;

  /// Amps whose device slot [slot] holds this scene as it is now (stored
  /// there after the scene was last stored or updated). Recall uses the
  /// device's own scene recall only for these amps; the others get the
  /// scene by verified import.
  final Set<String> storedIn;

  /// Amp id -> snapshot (state and FIR filters).
  final Map<String, ShowAmp> amps;
  final List<ShowGroup> groups;

  /// Scenes may keep snapshots of amps that were removed from the show;
  /// recalling skips them.
  bool get removedAmpsAllowed => true;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (created != null) 'created': created!.toUtc().toIso8601String(),
    if (slot != null) 'slot': slot,
    if (storedIn.isNotEmpty) 'storedIn': [...storedIn],
    'amps': [
      for (final a in amps.values)
        {
          'amp': a.id,
          'platform': a.platform.name,
          'state': base64.encode(a.stateView),
          'firs': a.toJson()['firs'],
        },
    ],
    'groups': [for (final g in groups) g.toJson()],
  };

  factory ShowScene.fromJson(Object? json) {
    final m = _map(json, 'scene');
    final id = _string(m, 'id');
    final amps = <String, ShowAmp>{};
    for (final a in _list(m, 'amps')) {
      final am = _map(a, 'scene "$id" amp');
      final ampId = _string(am, 'amp');
      if (amps.containsKey(ampId)) {
        throw ShowFormatException('scene "$id" lists amp "$ampId" twice');
      }
      amps[ampId] = ShowAmp.fromJson({
        'id': ampId,
        'label': '',
        'platform': am['platform'],
        'state': am['state'],
        'firs': am['firs'],
      });
    }
    final slot = m['slot'];
    if (slot != null && (slot is! int || slot < 0 || slot > 255)) {
      throw ShowFormatException('scene "$id": slot must be a number 0..255');
    }
    final stored = m['storedIn'];
    return ShowScene(
      id: id,
      name: _string(m, 'name'),
      created: _date(m, 'created'),
      slot: slot as int?,
      storedIn: stored == null
          ? null
          : {
              for (final a in _listOf(stored, 'scene "$id" storedIn'))
                a is String ? a : throw ShowFormatException('scene "$id": storedIn lists text ids'),
            },
      amps: amps,
      groups: [for (final g in _list(m, 'groups')) ShowGroup.fromJson(g)],
    );
  }
}

// -- JSON helpers -------------------------------------------------------------

Map<String, Object?> _map(Object? v, String what) {
  if (v is Map<String, Object?>) return v;
  if (v is Map) return v.cast<String, Object?>();
  throw ShowFormatException('$what: expected an object');
}

List<Object?> _list(Map<String, Object?> m, String key) => _listOf(m[key], key);

List<Object?> _listOf(Object? v, String what) {
  if (v is List) return v;
  throw ShowFormatException('$what: expected a list');
}

String _string(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v is String) return v;
  throw ShowFormatException('"$key" missing or not text');
}

String? _optString(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v == null || v is String) return v as String?;
  throw ShowFormatException('"$key" is not text');
}

DateTime? _date(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v == null) return null;
  if (v is String) {
    final d = DateTime.tryParse(v);
    if (d != null) return d;
  }
  throw ShowFormatException('"$key" is not an ISO 8601 time');
}

Uint8List _bytes(Map<String, Object?> m, String key, String what) {
  final v = m[key];
  if (v is! String) throw ShowFormatException('$what missing');
  try {
    return base64.decode(v);
  } on FormatException {
    throw ShowFormatException('$what is not base64');
  }
}
