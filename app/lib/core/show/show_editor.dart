import 'dart:typed_data';

import '../fir/fir_filter.dart';
import '../model/device_parameter.dart';
import '../model/filter_band.dart';
import '../model/validation.dart';
import '../preset/scene_directory.dart';
import '../protocol/function_codes.dart';
import '../protocol/parameter_commands.dart';
import 'show_file.dart';

/// Outcome of a relative group volume change.
class GroupVolumeResult {
  GroupVolumeResult({required this.offsetDb, required this.clamped});

  /// The group's volume offset after the change.
  final double offsetDb;

  /// Members that hit the end of their volume range, with the value they
  /// got instead. Their difference to the other members is no longer kept.
  final Map<GroupMember, double> clamped;
}

/// Outcome of writing the group PEQ into the members.
class GroupEqResult {
  GroupEqResult({required this.written, required this.skipped});

  /// Member bands that now carry the group's values.
  final List<(GroupMember, int)> written;

  /// Member bands the group reserves but did not write (conflicts and
  /// excluded members).
  final List<(GroupMember, int)> skipped;
}

/// Outcome of recalling a show scene.
class SceneRecallResult {
  SceneRecallResult({required this.recalled, required this.notInScene, required this.skipped});

  /// Amps whose state (and FIR) now come from the scene.
  final List<String> recalled;

  /// Amps added to the show after the scene was stored; left as they are.
  final List<String> notInScene;

  /// Amps in the scene that are no longer in the show, or whose platform
  /// changed; nothing done for them.
  final List<String> skipped;
}

/// Offline editing of a [ShowFile]. Nothing here talks to a device.
///
/// Every change goes into the amp states, so what is sent later is exactly
/// what the editors show. Values are checked with the same limits as live
/// writes on the amp's platform before they are stored; an invalid value
/// leaves the show unchanged ([ValidationException]).
///
/// Groups follow the UI decisions of `doc/ui-spec.md` section 6: volume is
/// relative, the group PEQ reserves 1-4 PEQ bands per group, and bands in use
/// on a member are never overwritten (conflict; the user decides).
class ShowEditor {
  ShowEditor(this.show, {this.filterLimits = const FilterLimits(), DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ShowFile show;
  final FilterLimits filterLimits;
  final DateTime Function() _clock;

  void _touch() => show.modified = _clock();

  ChannelLimits limitsFor(ShowAmp amp) =>
      amp.platform == ShowPlatform.v119 ? ChannelLimits.newerPlatform : const ChannelLimits();

  /// The parameters the amp's state has.
  static List<DeviceParameter> parametersOf(ShowAmp amp) =>
      amp.platform == ShowPlatform.v119 ? DeviceParameter.allNewerPlatform : DeviceParameter.all;

  // -- Amps -------------------------------------------------------------------

  /// Adds [amp]. Its id must be new; use [ShowFile.newId] for one.
  void addAmp(ShowAmp amp) {
    if (show.ampOrNull(amp.id) != null) throw ArgumentError.value(amp.id, 'amp id', 'already used');
    if (amp.mac != null && show.amps.any((a) => a.mac == amp.mac)) {
      throw ValidationException('MAC ${amp.mac} is already in this show');
    }
    show.amps.add(amp);
    _touch();
  }

  /// Removes an amp and its group memberships. Scenes keep their snapshot
  /// of it (skipped on recall).
  void removeAmp(String ampId) {
    show.amp(ampId);
    show.amps.removeWhere((a) => a.id == ampId);
    for (final g in show.groups) {
      g.members.removeWhere((m) => m.ampId == ampId);
      g.peqExcluded.removeWhere((m) => m.ampId == ampId);
      g.peqConflicts.removeWhere((c) => c.member.ampId == ampId);
    }
    for (final s in show.scenes) {
      s.storedIn.remove(ampId);
    }
    _touch();
  }

  // -- Parameters -------------------------------------------------------------

  Object get(String ampId, DeviceParameter p) => p.decode(show.amp(ampId).stateView);

  void set(String ampId, DeviceParameter p, Object value) => setAll(ampId, {p: value});

  /// Sets several parameters of one amp. All values are checked first.
  /// Unlike live writes, filter bands, limiter fields and the output mode
  /// can be set here too: they reach the device with the verified import.
  void setAll(String ampId, Map<DeviceParameter, Object> values) {
    final amp = show.amp(ampId);
    final image = amp.state;
    for (final e in values.entries) {
      validate(amp, e.key, e.value, image);
    }
    for (final e in values.entries) {
      e.key.writeInto(image, e.value);
    }
    amp.state = image;
    _touch();
  }

  /// Checks one value for [amp] without storing it.
  void validate(ShowAmp amp, DeviceParameter p, Object value, [Uint8List? image]) {
    if (p.newerPlatformOnly && amp.platform != ShowPlatform.v119) {
      throw ValidationException('${p.name}: only the newer platform has this value');
    }
    final limits = limitsFor(amp);
    switch (p.kind) {
      case ParameterKind.filterBand:
        if (value is! FilterBand) throw ValidationException('${p.name}: not a filter band');
        filterLimits
          ..validateBand(value, slot: p.index!)
          ..checkShelf(value, slot: p.index!);
      case ParameterKind.rmsAttack:
        limits.checkRmsLimiter(attackMs: _int(p, value));
      case ParameterKind.rmsRelease:
        limits.checkRmsLimiter(release: _int(p, value));
      case ParameterKind.rmsThreshold:
        limits.checkRmsLimiter(thresholdVrms: _double(p, value));
      case ParameterKind.peakHold:
        limits.checkPeakLimiter(holdMs: _int(p, value));
      case ParameterKind.peakDecay:
        limits.checkPeakLimiter(decayMs: _int(p, value));
      case ParameterKind.peakThreshold:
        limits.checkPeakLimiter(thresholdVp: _double(p, value));
      case ParameterKind.rmsBypass || ParameterKind.peakBypass:
        if (value is! bool) throw ValidationException('${p.name}: not a bool');
      case ParameterKind.outputMode:
        // Low-Z / 70 V / 100 V; only 0 is confirmed (see OutputMode).
        if (value is! int || value < 0 || value > 2) {
          throw ValidationException('${p.name} must be 0..2, got $value');
        }
      case ParameterKind.volume:
        limits.checkVolume(_double(p, value));
      case ParameterKind.delay:
        limits.checkDelay(_double(p, value), input: p.io == ChannelIo.input);
      default:
        ParameterCommands(limits: limits).validateValue(p, value, image ?? amp.state);
    }
  }

  /// Sets the FIR of output [channel]. The amp then carries FIR filters for
  /// all outputs (unit impulse where none was set).
  void setFir(String ampId, int channel, FirFilter filter) {
    final amp = show.amp(ampId);
    limitsFor(amp).checkChannel(channel);
    filter.validate();
    final firs = List<FirFilter>.of(amp.firs ?? List.generate(4, (_) => FirFilter.unitImpulse()));
    firs[channel] = filter;
    amp.firs = firs;
    _touch();
  }

  /// The show stops managing this amp's FIR filters: they stay as the
  /// device has them when the show is sent.
  void clearFirs(String ampId) {
    show.amp(ampId).firs = null;
    _touch();
  }

  // -- Groups -----------------------------------------------------------------

  ShowGroup addGroup(String name, List<GroupMember> members, {int? peqBandCount}) {
    final g = ShowGroup(
      id: show.newId('g'),
      name: name,
      peqBandCount: peqBandCount ?? ShowGroup.defaultPeqBandCount,
    );
    _checkBandCount(g.peqBandCount);
    show.groups.add(g);
    for (final m in members) {
      addGroupMember(g.id, m);
    }
    _touch();
    return g;
  }

  /// Removes the group. Member values stay as they are.
  void removeGroup(String groupId) {
    show.group(groupId);
    show.groups.removeWhere((g) => g.id == groupId);
    _touch();
  }

  /// Adds a member. If the group already reserves PEQ bands, their
  /// conflicts on the new member are recorded and the group's bands written
  /// where there is none. The member's volume is not moved by the existing
  /// offset (the offset applies to changes from now on).
  void addGroupMember(String groupId, GroupMember m) {
    final g = show.group(groupId);
    final amp = show.amp(m.ampId);
    limitsFor(amp).checkChannel(m.channel);
    if (g.members.contains(m)) return;
    g.members.add(m);
    for (final s in g.peqSlots) {
      final c = _conflictFor(g, m, s);
      if (c != null) g.peqConflicts.add(c);
    }
    _writeGroupBands(g);
    _touch();
  }

  void removeGroupMember(String groupId, GroupMember m) {
    final g = show.group(groupId);
    g.members.remove(m);
    g.peqExcluded.remove(m);
    g.peqConflicts.removeWhere((c) => c.member == m);
    _touch();
  }

  /// Puts a deleted group back at [index] as it was. Members that are in
  /// another group by now stay there; members whose amp is gone are left
  /// out. Does nothing if the group is in the show.
  void restoreGroup(ShowGroup deleted, int index) {
    if (show.groups.any((g) => g.id == deleted.id)) return;
    final g = deleted.copy();
    for (final m in deleted.members) {
      if (!_canJoin(m)) {
        g.members.remove(m);
        g.peqExcluded.remove(m);
        g.peqConflicts.removeWhere((c) => c.member == m);
      }
    }
    show.groups.insert(index.clamp(0, show.groups.length), g);
    _touch();
  }

  /// Puts members of [before] that [which] picks back into the group with
  /// the same id, each at its place, with its group EQ exclusion and
  /// conflicts. Other changes of the group since stay.
  void restoreGroupMembers(ShowGroup before, bool Function(GroupMember m) which) {
    final g = show.groups.where((x) => x.id == before.id).firstOrNull;
    if (g == null) return;
    for (final (i, m) in before.members.indexed) {
      if (!which(m) || !_canJoin(m)) continue;
      g.members.insert(i.clamp(0, g.members.length), m);
      _copyMemberEq(before, g, m);
    }
    _touch();
  }

  bool _canJoin(GroupMember m) =>
      show.ampOrNull(m.ampId) != null && !show.groups.any((g) => g.members.contains(m));

  /// Exclusion and conflicts of [m] as in [from]. A slot [from] did not
  /// reserve is checked on what the member holds now.
  void _copyMemberEq(ShowGroup from, ShowGroup g, GroupMember m) {
    if (from.peqExcluded.contains(m)) g.peqExcluded.add(m);
    for (final s in g.peqSlots) {
      final c = from.peqSlots.contains(s)
          ? from.peqConflicts.where((c) => c.member == m && c.slot == s).firstOrNull
          : _conflictFor(g, m, s);
      if (c != null) g.peqConflicts.add(c);
    }
  }

  /// Gives the group the EQ (reserved slots, bands, exclusions, conflicts)
  /// of [from], an earlier state of it (undo, scene). The members stay the
  /// group's own; one [from] does not know keeps its exclusion, and a band
  /// it uses becomes a conflict. Member bands are not written.
  void setGroupEq(String groupId, ShowGroup from) {
    final g = show.group(groupId);
    final excluded = Set.of(g.peqExcluded);
    g
      ..peqBandCount = from.peqBandCount
      ..peqExcluded.clear()
      ..peqConflicts.clear();
    g.peqSlots
      ..clear()
      ..addAll(from.peqSlots);
    g.peqBands
      ..clear()
      ..addAll(from.peqBands);
    for (final m in g.members) {
      if (from.members.contains(m)) {
        _copyMemberEq(from, g, m);
        continue;
      }
      if (excluded.contains(m)) g.peqExcluded.add(m);
      for (final s in g.peqSlots) {
        final c = _conflictFor(g, m, s);
        if (c != null) g.peqConflicts.add(c);
      }
    }
    _touch();
  }

  /// Relative volume: moves every member by `offsetDb - current offset`,
  /// keeping their differences. Members at the end of their range are
  /// clamped and reported.
  GroupVolumeResult setGroupVolume(String groupId, double offsetDb) {
    HardLimits.finite('group volume', offsetDb);
    final g = show.group(groupId);
    final delta = offsetDb - g.volumeOffsetDb;
    final clamped = <GroupMember, double>{};
    final byAmp = <String, Map<DeviceParameter, Object>>{};
    for (final m in g.members) {
      final amp = show.amp(m.ampId);
      final range = limitsFor(amp).volumeDb;
      final p = DeviceParameter.volume(m.channel, m.io);
      final current = (p.decode(amp.stateView) as double);
      var target = current + delta;
      if (target < range.min || target > range.max) {
        target = target.clamp(range.min, range.max).toDouble();
        clamped[m] = target;
      }
      (byAmp[m.ampId] ??= {})[p] = target;
    }
    for (final e in byAmp.entries) {
      setAll(e.key, e.value);
    }
    g.volumeOffsetDb = offsetDb;
    _touch();
    return GroupVolumeResult(offsetDb: offsetDb, clamped: clamped);
  }

  void setGroupMute(String groupId, {required bool muted}) {
    final g = show.group(groupId);
    final byAmp = <String, Map<DeviceParameter, Object>>{};
    for (final m in g.members) {
      (byAmp[m.ampId] ??= {})[DeviceParameter.mute(m.channel, m.io)] = muted;
    }
    for (final e in byAmp.entries) {
      setAll(e.key, e.value);
    }
    g.muted = muted;
    _touch();
  }

  void setPeqBandCount(String groupId, int count) {
    _checkBandCount(count);
    final g = show.group(groupId);
    if (g.peqSlots.length > count) {
      throw ValidationException(
        'group "${g.name}" reserves ${g.peqSlots.length} bands; reserve fewer slots first',
      );
    }
    g.peqBandCount = count;
    _touch();
  }

  /// The highest PEQ slots that are free on every member (not switched on,
  /// not reserved by another group), up to the group's band count. If not
  /// enough are free everywhere, the remaining ones are the highest slots
  /// with the fewest conflicts.
  List<int> proposePeqSlots(String groupId) {
    final g = show.group(groupId);
    return (rankPeqSlots(groupId).take(g.peqBandCount).toList()..sort());
  }

  /// Every PEQ slot, best first for the group: fewest conflicts on its
  /// members, then the highest slot. A band the group already owns is no
  /// conflict.
  List<int> rankPeqSlots(String groupId) {
    final g = show.group(groupId);
    final active = g.members.where((m) => !g.peqExcluded.contains(m)).toList();
    int conflicts(int s) =>
        active.where((m) => !g.owns(m, s) && _conflictFor(g, m, s) != null).length;
    return [...peqSlots.reversed]..sort((a, b) {
      final c = conflicts(a).compareTo(conflicts(b));
      return c != 0 ? c : b.compareTo(a);
    });
  }

  /// Reserves [slots] for the group's PEQ and records, per member, the
  /// bands it must not write. Bands the group wrote before in slots it no
  /// longer reserves stay in the members as they are. Returns the
  /// conflicts.
  Set<BandConflict> reservePeq(String groupId, List<int> slots) {
    final g = show.group(groupId);
    if (slots.length > g.peqBandCount) {
      throw ValidationException('group "${g.name}" reserves at most ${g.peqBandCount} bands');
    }
    if (slots.toSet().length != slots.length) throw ValidationException('slot listed twice');
    for (final s in slots) {
      if (!peqSlots.contains(s)) {
        throw ValidationException('a group can only reserve PEQ slots 1-8, not $s');
      }
    }
    final previouslyOwned = {
      for (final m in g.members)
        for (final s in g.peqSlots)
          if (g.owns(m, s)) (m, s),
    };
    final conflicts = <BandConflict>{};
    for (final m in g.members) {
      for (final s in slots) {
        if (previouslyOwned.contains((m, s))) continue;
        final c = _conflictFor(g, m, s);
        if (c != null) conflicts.add(c);
      }
    }
    g.peqSlots
      ..clear()
      ..addAll(slots);
    g.peqBands.removeWhere((s, _) => !slots.contains(s));
    g.peqConflicts
      ..clear()
      ..addAll(conflicts);
    _writeGroupBands(g);
    _touch();
    return conflicts;
  }

  /// Sets the group's values for reserved slots and writes them into every
  /// member band the group owns. Conflicting bands and excluded members are
  /// not touched. HP/LP and all other bands are never written.
  GroupEqResult setGroupBands(String groupId, Map<int, FilterBand> bands) {
    final g = show.group(groupId);
    for (final e in bands.entries) {
      if (!g.peqSlots.contains(e.key)) {
        throw ValidationException('group "${g.name}" does not reserve slot ${e.key}');
      }
      filterLimits
        ..validateBand(e.value, slot: e.key)
        ..checkShelf(e.value, slot: e.key);
    }
    g.peqBands.addAll(bands);
    final r = _writeGroupBands(g);
    _touch();
    return r;
  }

  /// The user takes over a conflicting band for the group (after seeing its
  /// old value, [get] with [DeviceParameter.filterBand]). The group's value
  /// is written into it, if it has one.
  void takeOverBand(String groupId, GroupMember m, int slot) {
    final g = show.group(groupId);
    if (!g.peqConflicts.any((c) => c.member == m && c.slot == slot)) {
      throw ArgumentError('$m slot $slot is not a conflict of group "${g.name}"');
    }
    // A band reserved by another group stays that group's: taking it over
    // removes it from the other group first.
    for (final other in show.groups) {
      if (other.id != g.id && other.owns(m, slot)) {
        other.peqConflicts.add(BandConflict(m, slot, BandConflictReason.otherGroup));
      }
    }
    g.peqConflicts.removeWhere((c) => c.member == m && c.slot == slot);
    _writeGroupBands(g);
    _touch();
  }

  /// Leaves a member out of the group EQ (or takes it back in with
  /// [excluded] false; its conflicts are then checked again).
  void setPeqExcluded(String groupId, GroupMember m, {required bool excluded}) {
    final g = show.group(groupId);
    if (!g.members.contains(m)) throw ArgumentError('$m is not in group "${g.name}"');
    if (excluded) {
      g.peqExcluded.add(m);
    } else if (g.peqExcluded.remove(m)) {
      g.peqConflicts.removeWhere((c) => c.member == m);
      for (final s in g.peqSlots) {
        final c = _conflictFor(g, m, s);
        if (c != null) g.peqConflicts.add(c);
      }
      _writeGroupBands(g);
    }
    _touch();
  }

  BandConflict? _conflictFor(ShowGroup g, GroupMember m, int s) {
    for (final other in show.groups) {
      if (other.id != g.id && other.owns(m, s)) {
        return BandConflict(m, s, BandConflictReason.otherGroup);
      }
    }
    final band = DeviceParameter.filterBand(
      m.channel,
      m.io,
      s,
    ).decode(show.amp(m.ampId).stateView) as FilterBand;
    if (band.enabled) return BandConflict(m, s, BandConflictReason.inUse);
    return null;
  }

  GroupEqResult _writeGroupBands(ShowGroup g) {
    final written = <(GroupMember, int)>[];
    final skipped = <(GroupMember, int)>[];
    final byAmp = <String, Map<DeviceParameter, Object>>{};
    for (final m in g.members) {
      for (final s in g.peqSlots) {
        final band = g.peqBands[s];
        if (band == null) continue;
        if (!g.owns(m, s)) {
          skipped.add((m, s));
          continue;
        }
        (byAmp[m.ampId] ??= {})[DeviceParameter.filterBand(m.channel, m.io, s)] = band;
        written.add((m, s));
      }
    }
    for (final e in byAmp.entries) {
      setAll(e.key, e.value);
    }
    return GroupEqResult(written: written, skipped: skipped);
  }

  void _checkBandCount(int count) {
    if (count < 1 || count > ShowGroup.maxPeqBandCount) {
      throw ValidationException('a group reserves 1..${ShowGroup.maxPeqBandCount} PEQ bands');
    }
  }

  // -- Scenes -----------------------------------------------------------------

  /// Stores the current state of every amp and the groups as a new scene.
  ShowScene storeScene(String name) {
    final s = ShowScene(
      id: show.newId('s'),
      name: name,
      created: _clock(),
      amps: {for (final a in show.amps) a.id: a.copy()},
      groups: [for (final g in show.groups) g.copy()],
    );
    show.scenes.add(s);
    show.activeScene = ActiveSceneRecord(sceneId: s.id, since: _clock());
    _touch();
    return s;
  }

  /// Replaces a scene's content with the current state. Its device slots
  /// no longer hold it until they are stored again.
  void updateScene(String sceneId) {
    final s = show.scene(sceneId);
    s.storedIn.clear();
    s.amps
      ..clear()
      ..addAll({for (final a in show.amps) a.id: a.copy()});
    s.groups
      ..clear()
      ..addAll([for (final g in show.groups) g.copy()]);
    show.activeScene = ActiveSceneRecord(sceneId: sceneId, since: _clock());
    _touch();
  }

  /// Renames a scene. Empty names are refused. The device slots keep the
  /// old name until the scene is stored there again.
  void renameScene(String sceneId, String name) {
    final n = name.trim();
    if (n.isEmpty) throw ValidationException('a scene needs a name');
    show.scene(sceneId).name = n;
    _touch();
  }

  /// Gives scene [sceneId] a device slot (0 .. [slotCount] - 1) if it has
  /// none: the lowest slot no other scene of the show uses, preferring
  /// slots in [free] (slots empty on every amp, so no scene stored with
  /// other software is overwritten). Returns the slot, or null when every
  /// slot is taken by scenes of the show.
  int? assignSlot(String sceneId, int slotCount, {Set<int> free = const {}}) {
    final s = show.scene(sceneId);
    if (s.slot != null && s.slot! < slotCount) return s.slot;
    final used = {
      for (final o in show.scenes)
        if (o.id != sceneId && o.slot != null) o.slot!,
    };
    final candidates = [
      for (var i = 0; i < slotCount; i++)
        if (!used.contains(i)) i,
    ];
    if (candidates.isEmpty) return null;
    final slot = candidates.where(free.contains).firstOrNull ?? candidates.first;
    s
      ..slot = slot
      ..storedIn.clear();
    _touch();
    return slot;
  }

  /// The name a scene gets in a device slot: printable ASCII (German
  /// umlauts spelled out, other characters replaced), at most
  /// [SceneDirectory.nameLength] characters, never empty or the
  /// firmware's empty marker.
  static String deviceSlotName(String name, int slot) {
    const spelled = {
      'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'Ä': 'Ae', 'Ö': 'Oe', 'Ü': 'Ue', 'ß': 'ss', //
      'é': 'e', 'è': 'e', 'à': 'a', '–': '-', '—': '-', '„': '"', '“': '"', '”': '"',
    };
    final b = StringBuffer();
    for (final r in name.trim().runes) {
      final c = String.fromCharCode(r);
      if (r >= 0x20 && r <= 0x7E) {
        b.write(c);
      } else {
        b.write(spelled[c] ?? '-');
      }
    }
    var out = b.toString().trim();
    if (out.length > SceneDirectory.nameLength) {
      out = out.substring(0, SceneDirectory.nameLength).trimRight();
    }
    if (out.isEmpty || out == SceneDirectory.emptyName) out = 'Scene ${slot + 1}';
    return out;
  }

  void removeScene(String sceneId) {
    show.scene(sceneId);
    show.scenes.removeWhere((s) => s.id == sceneId);
    if (show.activeScene?.sceneId == sceneId) show.activeScene = null;
    _touch();
  }

  /// Loads a scene into the show (offline). Sending it to the devices is a
  /// separate step.
  SceneRecallResult recallScene(String sceneId) {
    final s = show.scene(sceneId);
    final recalled = <String>[];
    final skipped = <String>[];
    for (final e in s.amps.entries) {
      final amp = show.ampOrNull(e.key);
      if (amp == null || amp.platform != e.value.platform) {
        skipped.add(e.key);
        continue;
      }
      amp
        ..state = e.value.state
        ..firs = e.value.firs;
      recalled.add(e.key);
    }
    final ampIds = {for (final a in show.amps) a.id};
    show.groups
      ..clear()
      ..addAll([
        for (final g in s.groups)
          g.copy()
            ..members.removeWhere((m) => !ampIds.contains(m.ampId))
            ..peqExcluded.removeWhere((m) => !ampIds.contains(m.ampId))
            ..peqConflicts.removeWhere((c) => !ampIds.contains(c.member.ampId)),
      ]);
    show.activeScene = ActiveSceneRecord(sceneId: s.id, since: _clock());
    _touch();
    return SceneRecallResult(
      recalled: recalled,
      notInScene: [
        for (final a in show.amps)
          if (!s.amps.containsKey(a.id)) a.id,
      ],
      skipped: skipped,
    );
  }

  static int _int(DeviceParameter p, Object v) =>
      v is int ? v : throw ValidationException('${p.name}: not an int');
  static double _double(DeviceParameter p, Object v) =>
      v is num ? v.toDouble() : throw ValidationException('${p.name}: not a number');
}

/// Shorthand for a member on the output side.
GroupMember outputMember(String ampId, int channel) =>
    GroupMember(ampId, channel, ChannelIo.output);
