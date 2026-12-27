import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';
import 'quiet_after_dispose.dart';
import 'show_session.dart';
import 'undo_history.dart';

/// One channel of an opened amp, as the overview and the amp page name it.
typedef GroupChannel = ({String host, ChannelIo io, int channel});

/// How far a group fader may move the members (relative, dB). The members'
/// own range still applies; a member that hits it is clamped.
const ValueRange groupOffsetRange = ValueRange('groupOffsetDb', -60, 12, unit: ' dB');

/// Where a group member stands after the last group write (UI spec 6,
/// per-member result).
enum MemberState {
  /// Every value the group wrote reads back as written.
  confirmed,

  /// A group write to this member is in flight.
  sending,

  /// The member's amp kept another value than the group wrote.
  deviating,

  /// The group could not write (no answer, refused); `Retry` sends again.
  failed,

  /// The member's amp is offline, locked or not read yet: nothing sent.
  offline,
}

class MemberStatus {
  const MemberStatus(this.state, {this.setDb, this.deviceDb, this.clamped = false});

  final MemberState state;

  /// Deviating level: what the group wrote and what the amp holds.
  final double? setDb;
  final double? deviceDb;

  /// The member hit the end of its level range at the last group move; its
  /// difference to the others is no longer kept.
  final bool clamped;
}

/// A group the app proposes from channel names (`Sub L`, `Sub R` → `Subs`).
class GroupSuggestion {
  const GroupSuggestion(this.name, this.members, {this.groupId});
  final String name;
  final List<GroupChannel> members;

  /// Set when the channels fit an existing group with no members yet (a
  /// group from a show template): accepting adds them to it.
  final String? groupId;
}

/// Groups of the open show in live and demo mode (UI spec 6, addendum 5
/// and 6). The groups live in the show; their effects are written to the
/// member channels with the fleet's verified writes, one transaction per
/// amp, all amps in parallel. The device stays the authority: the group
/// never writes HP/LP or PEQ bands it does not own, and every member shows
/// its own read-back result.
///
/// Group volume is relative: a move by x dB moves every member by x dB from
/// where it was when the move started. A group change is ONE undo step
/// over all amps.
class GroupController extends ChangeNotifier with QuietAfterDispose {
  GroupController({required this.session, required this.fleet});

  /// The open show and its fleet; null on the start screen.
  final ShowSession? Function() session;
  final Fleet? Function() fleet;

  ShowFile? get _show => session()?.show;

  /// The show's groups in sidebar order (= live page order).
  List<ShowGroup> get groups => _show?.groups ?? const [];

  ShowGroup? group(String id) => groups.where((g) => g.id == id).firstOrNull;

  // -- Members and channels ---------------------------------------------------

  /// Host of a member's amp, or null if the amp is not bound to one.
  String? hostOf(GroupMember m) => _show?.ampOrNull(m.ampId)?.host;

  /// The show member of a channel; null before the amp's state is read.
  GroupMember? memberOf(GroupChannel c) {
    final amp = session()?.ampOf(c.host);
    return amp == null ? null : GroupMember(amp.id, c.channel, c.io);
  }

  /// The group of a channel (at most one, addendum decision 5).
  ShowGroup? groupOf(GroupChannel c) {
    final m = memberOf(c);
    if (m == null) return null;
    return groups.where((g) => g.members.contains(m)).firstOrNull;
  }

  FleetDevice? deviceOf(GroupMember m) {
    final h = hostOf(m);
    return h == null ? null : fleet()?.device(h);
  }

  /// Number of different amps the members are on.
  int ampCount(ShowGroup g) => {for (final m in g.members) m.ampId}.length;

  /// Speaker or source name of a member, or null when unnamed.
  String? channelName(GroupMember m) {
    final d = deviceOf(m);
    final n = m.io == ChannelIo.output ? d?.speakerName(m.channel) : d?.sourceName(m.channel);
    return n == null || n.trim().isEmpty ? null : n.trim();
  }

  /// Takes the latest read-back of every amp into the show, so members
  /// can refer to the amps and conflicts are checked on what the devices
  /// hold now.
  bool _capture() {
    final s = session();
    final f = fleet();
    if (s == null || f == null) return false;
    s.capture(f);
    return true;
  }

  ShowEditor? get _editor {
    final show = _show;
    return show == null ? null : ShowEditor(show);
  }

  void _changed() {
    session()?.dirty = true;
    notifyListeners();
  }

  /// The show's groups changed outside this controller (an amp removed or
  /// put back): listeners rebuild.
  void showEdited() => notifyListeners();

  // -- Creating and editing groups ----------------------------------------------

  /// The channels of [channels] that are in another group than [except].
  List<(GroupChannel, ShowGroup)> inOtherGroups(List<GroupChannel> channels, {String? except}) => [
    for (final c in channels)
      if (groupOf(c) case final g? when g.id != except) (c, g),
  ];

  /// A new group from [channels]. Channels already in another group move to
  /// the new one (at most one group per channel); the caller asks first
  /// ([inOtherGroups]). Channels whose amp is not read yet are left out.
  /// Nothing is written to the amps: the group starts at 0 dB relative.
  ShowGroup? create(String name, List<GroupChannel> channels) {
    final n = name.trim();
    if (n.isEmpty || !_capture()) return null;
    final editor = _editor!;
    final members = _membersMovedFrom(channels);
    final g = editor.addGroup(n, members);
    _changed();
    return g;
  }

  /// Adds [channels] to [groupId]; channels in another group move.
  void addMembers(String groupId, List<GroupChannel> channels) {
    if (!_capture() || group(groupId) == null) return;
    final editor = _editor!;
    for (final m in _membersMovedFrom(channels, except: groupId)) {
      editor.addGroupMember(groupId, m);
    }
    unawaited(_writeBands(group(groupId)!));
    _changed();
  }

  List<GroupMember> _membersMovedFrom(List<GroupChannel> channels, {String? except}) {
    final editor = _editor!;
    final out = <GroupMember>[];
    for (final c in channels) {
      final m = memberOf(c);
      if (m == null || out.contains(m)) continue;
      for (final g in groups) {
        if (g.id != except && g.members.contains(m)) editor.removeGroupMember(g.id, m);
      }
      out.add(m);
    }
    return out;
  }

  /// Removes a member. Its values stay as they are on the amp. One undo
  /// step (show only, nothing is sent).
  void removeMember(String groupId, GroupMember m) {
    final g = group(groupId);
    if (g == null) return;
    final before = g.copy();
    _editor!.removeGroupMember(groupId, m);
    _pending[groupId]?.remove(m);
    _clamped[groupId]?.remove(m);
    _recordShowStep(g.name, UndoWhat.removeChannel, (editor, undo) {
      if (undo) {
        editor.restoreGroupMembers(before, (x) => x == m);
      } else if (group(groupId) != null) {
        editor.removeGroupMember(groupId, m);
      }
    });
    _changed();
  }

  bool rename(String groupId, String name) {
    final g = group(groupId);
    final n = name.trim();
    if (g == null || n.isEmpty || n == g.name) return false;
    g.name = n;
    _changed();
    return true;
  }

  /// Deletes the group. Member values stay as they are on the amps. One
  /// undo step (show only, nothing is sent; DECISIONS 6, mac_50b).
  void delete(String groupId) {
    final g = group(groupId);
    if (g == null) return;
    final before = g.copy();
    final index = groups.indexOf(g);
    _editor!.removeGroup(groupId);
    _pending.remove(groupId);
    _clamped.remove(groupId);
    _recordShowStep(g.name, UndoWhat.deleteGroup, (editor, undo) {
      if (undo) {
        editor.restoreGroup(before, index);
      } else if (group(groupId) != null) {
        editor.removeGroup(groupId);
      }
    });
    _changed();
  }

  /// Records an undo step that changes the show only. It puts back (or
  /// takes away again) exactly what the step changed: groups made or edited
  /// since stay as they are.
  void _recordShowStep(String name, String what, void Function(ShowEditor e, bool undo) travel) {
    fleet()?.history.record(
      UndoStep.showOnly(
        name: name,
        what: what,
        onTravel: (undo) {
          final editor = _editor;
          if (editor == null) return;
          travel(editor, undo);
          _changed();
        },
      ),
    );
  }

  /// Moves a group in the list (sidebar order = live page order).
  void move(String groupId, int to) {
    final list = _show?.groups;
    final g = group(groupId);
    if (list == null || g == null) return;
    list.remove(g);
    list.insert(to.clamp(0, list.length), g);
    _changed();
  }

  // -- Volume and mute ------------------------------------------------------------

  /// Member levels at the start of a fader move, per group.
  final Map<String, ({double offset, Map<GroupMember, double> bases})> _drag = {};

  /// Values the group wrote that the member did not confirm, for `Retry`.
  final Map<String, Map<GroupMember, Map<DeviceParameter, Object>>> _pending = {};

  /// Members clamped at the last move.
  final Map<String, Set<GroupMember>> _clamped = {};

  /// Group writes in flight.
  final Set<String> _busy = {};

  bool isBusy(String groupId) => _busy.contains(groupId);

  /// Starts a fader move: the members' levels now are the reference.
  void beginVolume(String groupId) {
    final g = group(groupId);
    if (g == null) return;
    _drag[groupId] = (offset: g.volumeOffsetDb, bases: _levels(g));
  }

  Map<GroupMember, double> _levels(ShowGroup g) => {
    for (final m in g.members) m: ?deviceOf(m)?.volume(m.channel, m.io),
  };

  /// Moves the group to [offsetDb] (relative). [done] false: an
  /// intermediate fader position (written, not an undo step); [done] true
  /// (or a single change without [beginVolume]): the end of the move, one
  /// undo step over every amp.
  Future<void> setVolume(String groupId, double offsetDb, {bool done = true}) async {
    final g = group(groupId);
    if (g == null) return;
    final offset = offsetDb.clamp(groupOffsetRange.min, groupOffsetRange.max).toDouble();
    final drag = _drag[groupId] ?? (offset: g.volumeOffsetDb, bases: _levels(g));
    if (done) _drag.remove(groupId);
    final delta = offset - drag.offset;
    final clamped = <GroupMember>{};
    final values = <GroupMember, Map<DeviceParameter, Object>>{};
    for (final m in g.members) {
      final base = drag.bases[m];
      final d = deviceOf(m);
      if (base == null || d == null) continue;
      final range = d.limits.volumeDb;
      var target = _round(base + delta);
      if (target < range.min || target > range.max) {
        target = target.clamp(range.min, range.max).toDouble();
        clamped.add(m);
      }
      values[m] = {DeviceParameter.volume(m.channel, m.io): target};
    }
    final before = g.volumeOffsetDb;
    final start = drag.offset;
    g.volumeOffsetDb = offset;
    _clamped[groupId] = clamped;
    Map<String, Map<DeviceParameter, Object>>? undoBefore;
    if (done) {
      undoBefore = {};
      for (final e in drag.bases.entries) {
        final h = hostOf(e.key);
        if (h != null) {
          (undoBefore[h] ??= {})[DeviceParameter.volume(e.key.channel, e.key.io)] = e.value;
        }
      }
    }
    _changed();
    await _send(
      g,
      values,
      what: UndoWhat.volume,
      record: done,
      undoBefore: undoBefore,
      onTravel: (undo) {
        if (group(groupId) case final x?) x.volumeOffsetDb = undo ? start : offset;
        notifyListeners();
      },
    );
    if (before != offset) session()?.dirty = true;
  }

  /// One fader step (`−1 dB` / `+1 dB` buttons, keyboard).
  Future<void> nudge(String groupId, double deltaDb) async {
    final g = group(groupId);
    if (g == null) return;
    await setVolume(groupId, g.volumeOffsetDb + deltaDb);
  }

  static double _round(double v) => (v * 10).round() / 10;

  /// Mutes or unmutes every member. One undo step.
  Future<void> setMute(String groupId, {required bool muted}) async {
    final g = group(groupId);
    if (g == null) return;
    final before = g.muted;
    g.muted = muted;
    _changed();
    await _send(
      g,
      {
        for (final m in g.members) m: {DeviceParameter.mute(m.channel, m.io): muted},
      },
      what: UndoWhat.mute,
      onTravel: (undo) {
        if (group(groupId) case final x?) x.muted = undo ? before : muted;
        notifyListeners();
      },
    );
  }

  /// Read-back mute of the group: true when every reachable member is
  /// muted, false when none is, null when mixed or unknown.
  bool? mutedNow(ShowGroup g) {
    final states = {for (final m in g.members) ?deviceOf(m)?.muted(m.channel, m.io)};
    return states.length == 1 ? states.first : null;
  }

  // -- Group PEQ (UI spec 6) ------------------------------------------------------

  /// The default value of a reserved band before the user sets it: an
  /// inactive peaking filter.
  static const FilterBand defaultBand = FilterBand(
    type: 0,
    enabled: false,
    gainDb: 0,
    freqHz: 1000,
    q: 1.4,
  );

  /// The group's value of a reserved slot (default when not set yet).
  FilterBand bandOf(ShowGroup g, int slot) => g.peqBands[slot] ?? defaultBand;

  /// The slots the app proposes for the group's PEQ (highest free ones).
  List<int> proposeSlots(String groupId) {
    if (!_capture() || group(groupId) == null) return const [];
    return _editor!.proposePeqSlots(groupId);
  }

  /// Sets how many bands the group reserves (1-4). Fewer than reserved:
  /// the highest reserved slots are released (their member values stay);
  /// more: the best free slots are added.
  Future<void> setBandCount(String groupId, int count) async {
    final g = group(groupId);
    if (g == null || count == g.peqBandCount || !_capture()) return;
    final before = g.copy();
    final editor = _editor!;
    final reserved = List.of(g.peqSlots)..sort();
    if (reserved.length > count) {
      editor.reservePeq(groupId, reserved.take(count).toList());
      editor.setPeqBandCount(groupId, count);
    } else {
      editor.setPeqBandCount(groupId, count);
      if (reserved.isNotEmpty) {
        final out = [...reserved];
        for (final s in editor.rankPeqSlots(groupId)) {
          if (out.length >= count) break;
          if (!out.contains(s)) out.add(s);
        }
        editor.reservePeq(groupId, out..sort());
      }
    }
    _changed();
    await _writeBands(g, before: before);
  }

  /// "Bänder ändern …" (DECISIONS 6): the group uses exactly [slots]
  /// (1 … [ShowGroup.maxPeqBandCount]); the band count follows. One step.
  Future<Set<BandConflict>> chooseSlots(String groupId, List<int> slots) async {
    final g = group(groupId);
    if (g == null || slots.isEmpty || slots.length > ShowGroup.maxPeqBandCount || !_capture()) {
      return const {};
    }
    final before = g.copy();
    final editor = _editor!;
    final Set<BandConflict> conflicts;
    if (slots.length >= g.peqBandCount) {
      editor.setPeqBandCount(groupId, slots.length);
      conflicts = editor.reservePeq(groupId, slots);
    } else {
      conflicts = editor.reservePeq(groupId, slots);
      editor.setPeqBandCount(groupId, slots.length);
    }
    _changed();
    await _writeBands(g, before: before);
    return conflicts;
  }

  /// Reserves [slots] (or the proposal) for the group's PEQ. Bands in use
  /// on a member become conflicts: nothing is written to them.
  Future<Set<BandConflict>> reserve(String groupId, [List<int>? slots]) async {
    final g = group(groupId);
    if (g == null || !_capture()) return const {};
    final before = g.copy();
    final editor = _editor!;
    final conflicts = editor.reservePeq(groupId, slots ?? editor.proposePeqSlots(groupId));
    _changed();
    await _writeBands(g, before: before);
    return conflicts;
  }

  /// Sets the group's value of a reserved slot and writes it into every
  /// member band the group owns. One undo step.
  Future<void> setBand(String groupId, int slot, FilterBand band) async {
    final g = group(groupId);
    if (g == null || !g.peqSlots.contains(slot)) return;
    _capture();
    final before = g.copy();
    _editor!.setGroupBands(groupId, {slot: band});
    _changed();
    await _writeBands(g, before: before);
  }

  /// The user takes over a conflicting band for the group (after seeing its
  /// value); the group's value is written into it.
  Future<void> takeOver(String groupId, GroupMember m, int slot) async {
    final g = group(groupId);
    if (g == null || !g.isConflict(m, slot)) return;
    _capture();
    final before = g.copy();
    _editor!.takeOverBand(groupId, m, slot);
    _changed();
    await _writeBands(g, before: before);
  }

  /// Leaves a member out of the group EQ, or takes it back in.
  Future<void> setExcluded(String groupId, GroupMember m, {required bool excluded}) async {
    final g = group(groupId);
    if (g == null || !g.members.contains(m)) return;
    _capture();
    final before = g.copy();
    _editor!.setPeqExcluded(groupId, m, excluded: excluded);
    _changed();
    if (!excluded) await _writeBands(g, before: before);
  }

  final Map<String, ChannelEqResponse> _responses = {};

  /// The computed response of the group's bands alone (inspector and group
  /// page curve, labelled `computed`). Cached per group.
  ChannelEqResponse responseOf(ShowGroup g) {
    final bands = <FilterBand?>[
      for (var s = 0; s < filterSlotCount; s++) g.peqSlots.contains(s) ? g.peqBands[s] : null,
    ];
    final cached = _responses[g.id];
    if (cached != null && listEquals(cached.bands, bands)) return cached;
    return _responses[g.id] = ChannelEqResponse.of(bands);
  }

  /// The member's current value of [slot] as the amp holds it.
  FilterBand? memberBand(GroupMember m, int slot) =>
      deviceOf(m)?.value(DeviceParameter.filterBand(m.channel, m.io, slot)) as FilterBand?;

  /// Writes the group's bands into the members. With [before] (the group
  /// before the change) it is an undo step, which takes the group's own EQ
  /// back too.
  Future<void> _writeBands(ShowGroup g, {ShowGroup? before}) async {
    final values = <GroupMember, Map<DeviceParameter, Object>>{};
    for (final m in g.members) {
      for (final s in g.peqSlots) {
        final band = g.peqBands[s];
        if (band == null || !g.owns(m, s)) continue;
        (values[m] ??= {})[DeviceParameter.filterBand(m.channel, m.io, s)] = band;
      }
    }
    if (values.isEmpty) return;
    final after = g.copy();
    await _send(
      g,
      values,
      what: UndoWhat.peq,
      record: before != null,
      onTravel: before == null
          ? null
          : (undo) {
              if (group(g.id) == null || !_capture()) return;
              _editor!.setGroupEq(g.id, undo ? before : after);
              _changed();
            },
    );
  }

  // -- Sending and per-member results ---------------------------------------------

  Future<void> _send(
    ShowGroup g,
    Map<GroupMember, Map<DeviceParameter, Object>> values, {
    required String what,
    bool record = true,
    Map<String, Map<DeviceParameter, Object>>? undoBefore,
    void Function(bool undo)? onTravel,
  }) async {
    final f = fleet();
    if (f == null) return;
    final pending = _pending[g.id] ??= {};
    final byHost = <String, Map<DeviceParameter, Object>>{};
    final membersOf = <String, List<GroupMember>>{};
    for (final e in values.entries) {
      (pending[e.key] ??= {}).addAll(e.value);
      final h = hostOf(e.key);
      if (h == null) continue;
      (byHost[h] ??= {}).addAll(e.value);
      (membersOf[h] ??= []).add(e.key);
    }
    if (byHost.isEmpty) {
      notifyListeners();
      return;
    }
    _busy.add(g.id);
    notifyListeners();
    final results = await f.setGroupValues(
      byHost,
      name: g.name,
      what: what,
      record: record,
      undoBefore: undoBefore,
      onTravel: onTravel,
    );
    _busy.remove(g.id);
    for (final e in results.entries) {
      final r = e.value;
      if (r == null || !r.ok) continue;
      for (final m in membersOf[e.key] ?? const <GroupMember>[]) {
        final p = pending[m];
        p?.removeWhere((k, _) => values[m]?.containsKey(k) ?? false);
        if (p != null && p.isEmpty) pending.remove(m);
      }
    }
    notifyListeners();
  }

  /// Sends the values the member did not confirm again.
  Future<void> retry(String groupId, GroupMember m) async {
    final g = group(groupId);
    final p = _pending[groupId]?[m];
    if (g == null || p == null || p.isEmpty) return;
    await _send(g, {m: Map.of(p)}, what: 'retry', record: false);
  }

  /// Sends again to every member that did not confirm.
  Future<void> retryFailed(String groupId) async {
    final g = group(groupId);
    final p = _pending[groupId];
    if (g == null || p == null || p.isEmpty) return;
    await _send(
      g,
      {for (final e in p.entries) e.key: Map.of(e.value)},
      what: 'retry',
      record: false,
    );
  }

  /// Members with values to send again.
  int failedCount(ShowGroup g) => g.members.where((m) {
    final s = statusOf(g, m).state;
    return s == MemberState.failed || s == MemberState.deviating;
  }).length;

  /// The member's result as the read-back shows it.
  MemberStatus statusOf(ShowGroup g, GroupMember m) {
    final d = deviceOf(m);
    final clamped = _clamped[g.id]?.contains(m) ?? false;
    if (d == null || !d.controllable || d.parameters?.store.image == null) {
      return MemberStatus(MemberState.offline, clamped: clamped);
    }
    final params = [
      DeviceParameter.volume(m.channel, m.io),
      DeviceParameter.mute(m.channel, m.io),
      for (final s in g.peqSlots)
        if (g.owns(m, s)) DeviceParameter.filterBand(m.channel, m.io, s),
    ];
    final states = [for (final p in params) d.stateOf(p)];
    if (states.contains(ParameterSyncState.sending)) {
      return MemberStatus(MemberState.sending, clamped: clamped);
    }
    if (states.contains(ParameterSyncState.deviating)) {
      final vol = d.parameters!.store.entry(DeviceParameter.volume(m.channel, m.io));
      final dev = d.stateOf(vol.parameter) == ParameterSyncState.deviating;
      return MemberStatus(
        MemberState.deviating,
        setDb: dev ? vol.target as double? : null,
        deviceDb: dev ? vol.deviceValue as double? : null,
        clamped: clamped,
      );
    }
    if (_pending[g.id]?[m]?.isNotEmpty ?? false) {
      return MemberStatus(MemberState.failed, clamped: clamped);
    }
    return MemberStatus(MemberState.confirmed, clamped: clamped);
  }

  // -- Suggestions ----------------------------------------------------------------------

  /// A name for a group of channels named [names]: the common stem in
  /// plural (`Sub L1`, `Sub L2` → `Subs`), or null when the names have
  /// nothing in common.
  static String? suggestName(List<String?> names) {
    final stems = {
      for (final n in names)
        if (n != null && n.trim().isNotEmpty) stemOf(n),
    };
    if (stems.length != 1) return null;
    final stem = stems.first;
    if (stem.isEmpty) return null;
    return stem.toLowerCase().endsWith('s') ? stem : '${stem}s';
  }

  /// The name without side, number or letter at the end (`Sub L1` → `Sub`,
  /// `Monitor 3` → `Monitor`, `Zone B` → `Zone`).
  static String stemOf(String name) {
    var s = name.trim();
    final tail = RegExp(
      r'[\s\-_]*(\b(left|right|links|rechts|l|r|c|m|[a-z])\b)?[\s\-_]*\d*$',
      caseSensitive: false,
    );
    for (var i = 0; i < 2; i++) {
      final m = tail.firstMatch(s);
      if (m == null || m.start == 0) break;
      s = s.substring(0, m.start).trim();
    }
    return s;
  }

  /// Groups proposed from the output names of every read amp: channels
  /// with the same stem, at least two, not in a group yet (addendum 5,
  /// empty live page; addendum 6, first start).
  List<GroupSuggestion> suggestions() {
    final f = fleet();
    if (f == null) return const [];
    final byStem = <String, List<GroupChannel>>{};
    final names = <String, List<String>>{};
    for (final d in f.devices) {
      if (d.parameters?.store.image == null) continue;
      for (var ch = 0; ch < 4; ch++) {
        final n = d.speakerName(ch)?.trim();
        if (n == null || n.isEmpty) continue;
        final c = (host: d.host, io: ChannelIo.output, channel: ch);
        if (groupOf(c) != null) continue;
        final stem = stemOf(n).toLowerCase();
        if (stem.isEmpty) continue;
        (byStem[stem] ??= []).add(c);
        (names[stem] ??= []).add(n);
      }
    }
    final out = <GroupSuggestion>[];
    for (final e in byStem.entries) {
      // An empty group of the same name (`Subs` for `Sub L`, `Sub R`)
      // takes the channels, even a single one.
      final empty = groups.where((g) => g.members.isEmpty && sameStem(g.name, e.key)).firstOrNull;
      if (empty != null) {
        out.add(GroupSuggestion(empty.name, e.value, groupId: empty.id));
      } else if (e.value.length >= 2) {
        out.add(GroupSuggestion(suggestName(names[e.key]!) ?? names[e.key]!.first, e.value));
      }
    }
    return out;
  }

  /// True if group name [group] is the plural (or the same word) of the
  /// channel stem [stem]: `Subs`/`Sub`, `Monitore`/`Monitor`, `Wedges`/`Wedge`.
  static bool sameStem(String group, String stem) {
    final g = group.trim().toLowerCase();
    final s = stem.trim().toLowerCase();
    if (s.isEmpty) return false;
    return g == s || g == '${s}s' || g == '${s}e' || g == '${s}es' || g == '${s}en';
  }

  /// Accepts [s]: adds its channels to its empty group or creates a new
  /// group with its name.
  ShowGroup? accept(GroupSuggestion s) {
    final id = s.groupId;
    if (id != null && group(id) != null) {
      addMembers(id, s.members);
      return group(id);
    }
    return create(s.name, s.members);
  }

  /// Adds empty groups named [names] (show templates, addendum 4.1). They
  /// fill when the channels are named or picked.
  void addEmptyGroups(List<String> names) {
    final s = session();
    if (s == null) return;
    final editor = ShowEditor(s.show);
    for (final n in names) {
      if (n.trim().isNotEmpty) editor.addGroup(n.trim(), const []);
    }
    _changed();
  }

  /// Output channels of read amps that are in no group (live page hint).
  List<GroupChannel> ungroupedOutputs() {
    final f = fleet();
    if (f == null) return const [];
    return [
      for (final d in f.devices)
        if (d.parameters?.store.image != null)
          for (var ch = 0; ch < 4; ch++)
            if (groupOf((host: d.host, io: ChannelIo.output, channel: ch)) == null)
              (host: d.host, io: ChannelIo.output, channel: ch),
    ];
  }

  /// Forgets pending results (new show).
  void reset() {
    _drag.clear();
    _pending.clear();
    _clamped.clear();
    _busy.clear();
    _responses.clear();
  }
}
