import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';
import 'quiet_after_dispose.dart';
import 'show_session.dart';

/// How a show scene reaches one amp when it is recalled (UI design
/// addendum, decision 2 and section 7).
enum SceneRecallMethod {
  /// The device's own scene recall from the scene's slot.
  slot,

  /// The amp's slot does not hold the scene (amp added later, slot changed
  /// by other software, scene renamed or updated while the amp was away):
  /// verified import of the scene state, then the slot is stored.
  import,

  /// Nothing is sent: the amp is offline, locked, not read yet, or its
  /// snapshot does not fit (platform changed).
  skip,
}

/// Where a scene stands on one amp of the show.
enum SceneSlotState {
  /// The amp's slot holds the scene (stored there after the last update and
  /// the directory still shows its name).
  stored,

  /// Not stored in this amp yet.
  notStored,

  /// Stored once, but the slot now shows another name or is empty.
  slotChanged,
}

/// One amp of a scene: what recall would do.
class SceneAmpPlan {
  const SceneAmpPlan({
    required this.ampId,
    required this.label,
    required this.host,
    required this.method,
    required this.slotState,
    required this.differences,
  });

  final String ampId;
  final String label;
  final String? host;
  final SceneRecallMethod method;
  final SceneSlotState slotState;

  /// Values the scene would change on this amp (null when unknown).
  final int? differences;
}

/// What recalling a scene changes in one group (recall sheet).
class SceneGroupChange {
  const SceneGroupChange({
    required this.name,
    this.fromDb,
    this.toDb,
    this.fromMuted,
    this.toMuted,
    this.peqChanged = false,
  });

  final String name;

  /// Relative level before and after (null: unchanged).
  final double? fromDb;
  final double? toDb;

  /// Mute before and after (null: unchanged).
  final bool? fromMuted;
  final bool? toMuted;
  final bool peqChanged;

  bool get unchanged => toDb == null && toMuted == null && !peqChanged;
}

/// Everything the recall sheet shows before the user holds the button.
class SceneRecallPreview {
  const SceneRecallPreview({
    required this.scene,
    required this.amps,
    required this.groups,
    required this.signalPresent,
  });

  final ShowScene scene;
  final List<SceneAmpPlan> amps;
  final List<SceneGroupChange> groups;

  /// Some output carries signal now: the sheet notes that whether recall
  /// interrupts audio is not confirmed on hardware.
  final bool signalPresent;

  int get differences => amps.fold(0, (n, a) => n + (a.differences ?? 0));
  Iterable<SceneAmpPlan> get reached => amps.where((a) => a.method != SceneRecallMethod.skip);
}

/// Result of a scene operation on one amp.
class SceneAmpResult {
  SceneAmpResult({
    required this.ampId,
    required this.label,
    required this.ok,
    this.method,
    this.corrected = false,
    this.slotStored = false,
    this.peakUnverified = const [],
    this.remaining = 0,
    this.problem,
    this.skippedOffline = false,
  });

  final String ampId;
  final String label;
  final bool ok;
  final SceneRecallMethod? method;

  /// The slot recall did not give the scene exactly; the app sent the
  /// scene by verified import afterwards (workaround).
  final bool corrected;

  /// The scene was stored in the amp's slot.
  final bool slotStored;

  /// Outputs whose live peak limiter the firmware wrote (spec 5.5): the
  /// result offers to write them again.
  final List<int> peakUnverified;

  /// Values that still differ from the scene after the operation.
  final int remaining;
  final AppProblem? problem;

  /// Nothing was sent: the amp was offline, locked or not read.
  final bool skippedOffline;
}

enum SceneOperation { store, update, recall, restore }

/// One value recalling a scene changes ([SceneController.valueChanges]).
class SceneValueChange {
  const SceneValueChange({
    required this.ampId,
    required this.ampLabel,
    required this.host,
    required this.parameter,
    required this.now,
    required this.scene,
  });

  final String ampId;
  final String ampLabel;
  final String? host;
  final DeviceParameter parameter;
  final Object now;
  final Object scene;
}

/// A recall that makes an output less safe ([SceneController.dangers]):
/// a limiter rises ([from] → [to]) or goes off, or the high-pass goes off.
class SceneDanger {
  const SceneDanger({
    required this.ampLabel,
    required this.channel,
    this.peak = false,
    this.from,
    this.to,
    this.limiterOff = false,
    this.highPassOff = false,
  });

  final String ampLabel;

  /// Output channel, from 0.
  final int channel;
  final bool peak;
  final double? from;
  final double? to;
  final bool limiterOff;
  final bool highPassOff;
}

/// How a scene differs from now ([SceneController.differenceOf]).
class SceneDifference {
  const SceneDifference({
    this.groups = 0,
    this.groupLevelsOnly = true,
    this.values = 0,
    this.amps = 0,
  });

  /// Groups whose level, mute or group EQ the scene changes.
  final int groups;

  /// Those groups only change their level.
  final bool groupLevelsOnly;

  /// Other values in the amps, and in how many amps.
  final int values;
  final int amps;

  bool get none => groups == 0 && values == 0;

  /// Changes in total (scene line "n Änderungen seitdem").
  int get count => groups + values;
}

/// Result of storing, updating or recalling a scene.
class SceneOutcome {
  SceneOutcome({
    required this.operation,
    required this.sceneId,
    required this.sceneName,
    required this.amps,
    this.slot,
    this.noSlot = false,
    this.previous = const {},
    this.previousActive,
    this.previousGroups = const [],
  });

  final SceneOperation operation;
  final String sceneId;
  final String sceneName;

  /// Device slot used (wire number, from 0).
  final int? slot;

  /// Every slot is taken by other scenes of the show: stored in the show
  /// only.
  final bool noSlot;
  final List<SceneAmpResult> amps;

  /// Recall: the amps' states before the recall (preset file form), so the
  /// result can offer to go back.
  final Map<String, Uint8List> previous;

  /// Recall: the scene that was active before (going back restores it).
  final ActiveSceneRecord? previousActive;

  /// Recall: the groups before the recall (level, mute and EQ go back too).
  final List<ShowGroup> previousGroups;

  bool get ok => !noSlot && amps.every((a) => a.ok);
  int get failed => amps.where((a) => !a.ok).length;
  List<SceneAmpResult> get peakUnverified => [
    for (final a in amps)
      if (a.peakUnverified.isNotEmpty) a,
  ];
}

/// Show scenes in live and demo mode (UI design addendum, decision 2 and
/// section 7; spec 8.1 and 8.3).
///
/// A scene is a snapshot of every amp's state and of the groups, kept in
/// the show. Storing or updating a scene also stores the amps' current
/// state in the scene's fixed device slot on every amp that is online
/// (the device's own scene save, verified by the directory read-back).
/// Recall uses the device's scene recall from that slot and then compares
/// the read-back with the scene; an amp whose slot does not hold the scene,
/// or whose recall left differences, gets the scene by verified import
/// (workaround). Peak limiters the firmware wrote are marked unverified.
class SceneController extends ChangeNotifier with QuietAfterDispose {
  SceneController({
    required this.session,
    required this.fleet,
    this.uiLocked,
    this.recallLocked,
    this.onOutcome,
    this.offline,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Offline mode: the amps are stand-ins. Scenes are stored in the show
  /// only and recall changes the show (through the stand-ins); no device
  /// slot is written or counted as stored.
  final bool Function()? offline;
  bool get isOffline => offline?.call() ?? false;

  /// Every finished operation (event log).
  final void Function(SceneOutcome o)? onOutcome;

  final DateTime Function() _clock;

  final ShowSession? Function() session;
  final Fleet? Function() fleet;

  /// Scene changes and recalls are refused while the UI lock is on.
  final bool Function()? uiLocked;

  /// Recall is refused (Gesperrt). Betrieb locks editing ([uiLocked]) but
  /// may recall scenes (DECISIONS 10). Defaults to [uiLocked].
  final bool Function()? recallLocked;

  /// Slot count used before any directory was read (older platform, the
  /// smaller of the two; proven in the emulator).
  static const int defaultSlotCount = 24;

  /// A signal level at or above this counts as "signal present". The
  /// level is linear with 1.0 = the device's signal indicator threshold;
  /// the sheet warns well below it (about -26 dB).
  static const double signalFrom = 0.05;

  List<ShowScene> get scenes => session()?.show.scenes ?? const [];
  ShowScene? scene(String id) => scenes.where((s) => s.id == id).firstOrNull;

  /// The scene operation running, or null.
  SceneOperation? _busy;
  String? _busyScene;
  SceneOperation? get busy => _busy;
  String? get busySceneId => _busyScene;

  /// The last finished operation (result panel), until dismissed.
  SceneOutcome? _last;
  SceneOutcome? get lastOutcome => _last;

  bool get _locked => uiLocked?.call() ?? false;
  bool get _recallLocked => recallLocked?.call() ?? _locked;

  void dismissOutcome() {
    if (_last == null) return;
    _last = null;
    notifyListeners();
  }

  void reset() {
    _busy = null;
    _busyScene = null;
    _last = null;
  }

  ShowEditor? get _editor {
    final s = session();
    return s == null ? null : ShowEditor(s.show, clock: () => _clock().toUtc());
  }

  void _capture() {
    final s = session();
    final f = fleet();
    if (s != null && f != null) s.capture(f);
  }

  void _changed() {
    session()?.dirty = true;
    notifyListeners();
  }

  // -- Amps -------------------------------------------------------------------

  FleetDevice? _device(ShowAmp amp) {
    final h = amp.host;
    return h == null ? null : fleet()?.device(h);
  }

  /// The show's amps that are online, read and not locked.
  List<(ShowAmp, FleetDevice)> get _reachable => [
    for (final a in session()?.show.amps ?? const <ShowAmp>[])
      if (_device(a) case final d? when d.controllable) (a, d),
  ];

  /// Slots every reachable amp has (the smaller platform wins).
  int get slotCount {
    var n = 0;
    for (final (_, d) in _reachable) {
      final c = d.sceneDirectory?.slotCount;
      if (c != null && (n == 0 || c < n)) n = c;
    }
    return n == 0 ? defaultSlotCount : n;
  }

  /// Reads the slot directory of every reachable amp (scenes page opened).
  /// Read only.
  Future<void> readDirectories() async {
    final f = fleet();
    if (f == null || isOffline) return;
    await Future.wait([for (final (_, d) in _reachable) f.readSceneDirectory(d.host)]);
  }

  // -- Status -----------------------------------------------------------------

  /// Where [scene] stands on [amp].
  SceneSlotState slotState(ShowScene scene, ShowAmp amp) {
    final slot = scene.slot;
    if (slot == null || !scene.storedIn.contains(amp.id)) return SceneSlotState.notStored;
    final dir = _device(amp)?.sceneDirectory;
    if (dir == null || slot >= dir.slotCount) return SceneSlotState.stored;
    final name = dir[slot].name;
    return name == ShowEditor.deviceSlotName(scene.name, slot)
        ? SceneSlotState.stored
        : SceneSlotState.slotChanged;
  }

  /// Number of amps whose slot holds [scene].
  int storedCount(ShowScene scene) {
    final show = session()?.show;
    if (show == null) return 0;
    return show.amps.where((a) => slotState(scene, a) == SceneSlotState.stored).length;
  }

  /// The current state of [amp]: the amp's read-back when it is open,
  /// otherwise the show's snapshot.
  Uint8List? _current(ShowAmp amp) {
    final img = _device(amp)?.parameters?.store.image;
    if (img != null && img.length == amp.platform.stateLength) return img;
    return amp.stateView;
  }

  /// Values [scene] would change on [amp] (the scene name field the device
  /// sets on recall and fields the platform does not take from an import
  /// are not counted). Null when the scene has no fitting snapshot.
  int? differencesOn(ShowScene scene, ShowAmp amp) {
    final snap = scene.amps[amp.id];
    final cur = _current(amp);
    if (snap == null || cur == null || snap.platform != amp.platform) return null;
    return _count(ShowDiff.compare(snap, cur));
  }

  static int _count(AmpDiff d) =>
      d.parameters.where((p) => !p.notTaken && p.parameter != DeviceParameter.sceneName).length +
      d.otherFields.where((f) => !f.notTaken).length;

  /// Differences of [scene] to now over every amp of the show.
  int differences(ShowScene scene) {
    final show = session()?.show;
    if (show == null) return 0;
    var n = 0;
    for (final a in show.amps) {
      n += differencesOn(scene, a) ?? 0;
    }
    return n;
  }

  /// Amps of the show the scene has a snapshot of.
  int ampCount(ShowScene scene) {
    final show = session()?.show;
    if (show == null) return 0;
    return show.amps.where((a) => scene.amps[a.id]?.platform == a.platform).length;
  }

  /// The active scene (last recalled, stored or updated), or null.
  ShowScene? get active => session()?.show.activeSceneOrNull;

  /// When [active] became active.
  DateTime? get activeSince => active == null ? null : session()?.show.activeScene?.since;

  /// Member volume, mute and group bands that the groups [scene] changes
  /// explain, per amp id (these count as the group only).
  Map<String, Set<DeviceParameter>> _explained(ShowScene scene) {
    final byId = {for (final g in session()?.show.groups ?? const <ShowGroup>[]) g.id: g};
    final out = <String, Set<DeviceParameter>>{};
    for (final sg in scene.groups) {
      final cur = byId[sg.id];
      if (cur == null || _groupChange(cur, sg).unchanged) continue;
      for (final m in {...cur.members, ...sg.members}) {
        final set = out.putIfAbsent(m.ampId, () => {});
        set
          ..add(DeviceParameter.volume(m.channel, m.io))
          ..add(DeviceParameter.mute(m.channel, m.io));
        for (final slot in {...cur.peqBands.keys, ...sg.peqBands.keys}) {
          set.add(DeviceParameter.filterBand(m.channel, m.io, slot));
        }
      }
    }
    return out;
  }

  /// Per amp of the show with a fitting snapshot: the differences of
  /// [scene] to now (the amp's read-back or the show's snapshot).
  Iterable<(ShowAmp, AmpDiff)> _diffs(ShowScene scene) sync* {
    for (final a in session()?.show.amps ?? const <ShowAmp>[]) {
      final snap = scene.amps[a.id];
      final cur = _current(a);
      if (snap == null || cur == null || snap.platform != a.platform) continue;
      yield (a, ShowDiff.compare(snap, cur));
    }
  }

  /// Single values recalling [scene] changes, outside what its group
  /// changes explain (recall dialog "Einzelwerte", DECISIONS 8). Fields
  /// without a parameter of their own are not listed (they are counted in
  /// [differenceOf]).
  List<SceneValueChange> valueChanges(ShowScene scene) {
    final explained = _explained(scene);
    return [
      for (final (a, d) in _diffs(scene))
        for (final p in d.parameters)
          if (!p.notTaken &&
              p.parameter != DeviceParameter.sceneName &&
              !(explained[a.id]?.contains(p.parameter) ?? false))
            SceneValueChange(
              ampId: a.id,
              ampLabel: a.label,
              host: a.host,
              parameter: p.parameter,
              now: p.deviceValue,
              scene: p.showValue,
            ),
    ];
  }

  /// What recalling [scene] would make less safe: a limiter that rises or
  /// goes off, a high-pass that goes off (level 3, DECISIONS 8; same rule
  /// as the .sd import).
  List<SceneDanger> dangers(ShowScene scene) {
    final out = <SceneDanger>[];
    for (final (a, d) in _diffs(scene)) {
      final byParam = {for (final p in d.parameters) p.parameter: p};
      for (var ch = 0; ch < DeviceParameter.channelCount; ch++) {
        for (final peak in const [false, true]) {
          final bypass =
              byParam[DeviceParameter.limiter(
                peak ? ParameterKind.peakBypass : ParameterKind.rmsBypass,
                ch,
              )];
          final threshold =
              byParam[DeviceParameter.limiter(
                peak ? ParameterKind.peakThreshold : ParameterKind.rmsThreshold,
                ch,
              )];
          if (bypass != null && bypass.deviceValue == false && bypass.showValue == true) {
            out.add(SceneDanger(ampLabel: a.label, channel: ch, peak: peak, limiterOff: true));
            continue;
          }
          final nowOff = bypass?.deviceValue == true;
          if (threshold != null && !nowOff) {
            final from = threshold.deviceValue as double;
            final to = threshold.showValue as double;
            if (from.isFinite && to.isFinite && to > from + 0.05) {
              out.add(SceneDanger(ampLabel: a.label, channel: ch, peak: peak, from: from, to: to));
            }
          }
        }
        // The high-pass works only while it is on and the channel's filters
        // are not bridged.
        final hp = DeviceParameter.filterBand(ch, ChannelIo.output, highPassSlot);
        final bridge = DeviceParameter.channelBypass(ch, ChannelIo.output);
        bool active(Uint8List image) =>
            (hp.decode(image) as FilterBand).enabled && !(bridge.decode(image) as bool);
        if (active(_current(a)!) && !active(scene.amps[a.id]!.stateView)) {
          out.add(SceneDanger(ampLabel: a.label, channel: ch, highPassOff: true));
        }
      }
    }
    return out;
  }

  /// How [scene] differs from now, in the two kinds the live page and the
  /// scenes page name (DECISIONS 7/8): group values (level, mute, group
  /// EQ) and other values in the amps. Values a changed group explains
  /// (its members' level, mute and group bands) count as the group only.
  SceneDifference differenceOf(ShowScene scene) {
    if (session()?.show == null) return const SceneDifference();
    final changes = [
      for (final g in groupChanges(scene))
        if (!g.unchanged) g,
    ];
    final explained = _explained(scene);
    var values = 0;
    var amps = 0;
    for (final (a, d) in _diffs(scene)) {
      final skip = explained[a.id] ?? const <DeviceParameter>{};
      final n =
          d.parameters
              .where(
                (p) =>
                    !p.notTaken &&
                    p.parameter != DeviceParameter.sceneName &&
                    !skip.contains(p.parameter),
              )
              .length +
          d.otherFields.where((f) => !f.notTaken).length;
      if (n > 0) {
        values += n;
        amps++;
      }
    }
    return SceneDifference(
      groups: changes.length,
      groupLevelsOnly: changes.every((g) => g.toMuted == null && !g.peqChanged),
      values: values,
      amps: amps,
    );
  }

  /// What recalling [sceneId] would do.
  SceneRecallPreview? preview(String sceneId) {
    final s = scene(sceneId);
    final show = session()?.show;
    if (s == null || show == null) return null;
    _capture();
    final plans = <SceneAmpPlan>[];
    var signal = false;
    for (final a in show.amps) {
      final snap = s.amps[a.id];
      if (snap == null || snap.platform != a.platform) continue;
      final d = _device(a);
      final state = slotState(s, a);
      final method = d == null || !d.controllable
          ? SceneRecallMethod.skip
          : isOffline
          ? SceneRecallMethod.import
          : state == SceneSlotState.stored
          ? SceneRecallMethod.slot
          : SceneRecallMethod.import;
      final tel = d?.telemetry;
      if (d != null && tel != null && d.state?.telemetry == TelemetryFreshness.fresh) {
        for (final ch in tel.channels) {
          if ((ch.signalLevel ?? 0) >= signalFrom) signal = true;
        }
      }
      plans.add(
        SceneAmpPlan(
          ampId: a.id,
          label: a.label,
          host: a.host,
          method: method,
          slotState: state,
          differences: differencesOn(s, a),
        ),
      );
    }
    return SceneRecallPreview(
      scene: s,
      amps: plans,
      groups: groupChanges(s),
      signalPresent: signal,
    );
  }

  /// Per group: what recalling [scene] changes (recall sheet).
  List<SceneGroupChange> groupChanges(ShowScene scene) {
    final now = {for (final g in session()?.show.groups ?? const <ShowGroup>[]) g.id: g};
    return [
      for (final g in scene.groups)
        if (now[g.id] case final cur?) _groupChange(cur, g),
    ];
  }

  static SceneGroupChange _groupChange(ShowGroup cur, ShowGroup g) {
    final level = (cur.volumeOffsetDb - g.volumeOffsetDb).abs() >= 0.05;
    return SceneGroupChange(
      name: cur.name,
      fromDb: level ? cur.volumeOffsetDb : null,
      toDb: level ? g.volumeOffsetDb : null,
      fromMuted: cur.muted != g.muted ? cur.muted : null,
      toMuted: cur.muted != g.muted ? g.muted : null,
      peqChanged: !_sameBands(cur, g),
    );
  }

  static bool _sameBands(ShowGroup a, ShowGroup b) {
    if (a.peqBands.length != b.peqBands.length) return false;
    for (final e in a.peqBands.entries) {
      if (b.peqBands[e.key] != e.value) return false;
    }
    return true;
  }

  /// Amps whose slot for a new scene (or [sceneId]'s slot) holds a scene
  /// stored with other software, with that name: storing overwrites it.
  List<(String label, String name)> overwrites({String? sceneId}) {
    final s = sceneId == null ? null : scene(sceneId);
    final slot = s?.slot ?? _nextSlot();
    if (slot == null) return const [];
    final out = <(String, String)>[];
    for (final (a, d) in _reachable) {
      final dir = d.sceneDirectory;
      if (dir == null || slot >= dir.slotCount) continue;
      final name = dir[slot].name;
      if (name == null) continue;
      if (s != null && name == ShowEditor.deviceSlotName(s.name, slot)) continue;
      out.add((a.label, name));
    }
    return out;
  }

  /// The slot a new scene would get.
  int? _nextSlot() {
    final used = {
      for (final s in scenes)
        if (s.slot != null) s.slot!,
    };
    final count = slotCount;
    final free = _freeSlots(count);
    final candidates = [
      for (var i = 0; i < count; i++)
        if (!used.contains(i)) i,
    ];
    return candidates.where(free.contains).firstOrNull ?? candidates.firstOrNull;
  }

  /// Slots empty on every amp whose directory was read.
  Set<int> _freeSlots(int count) {
    final out = {for (var i = 0; i < count; i++) i};
    for (final (_, d) in _reachable) {
      final dir = d.sceneDirectory;
      if (dir == null) continue;
      out.removeWhere((i) => i < dir.slotCount && !dir[i].isEmpty);
    }
    return out;
  }

  /// Slots a new scene could take: free in every amp whose directory was
  /// read and not used by a scene of the show.
  int get freeSlotCount {
    final used = {
      for (final s in scenes)
        if (s.slot != null) s.slot!,
    };
    return _freeSlots(slotCount).where((i) => !used.contains(i)).length;
  }

  /// The slot a new scene would get, for the store dialog (shown from 1).
  int? get nextSlot => _nextSlot();

  // -- Store / update / rename / delete ---------------------------------------

  /// Stores the current state as a new scene named [name] and saves it in
  /// its device slot on every reachable amp.
  Future<SceneOutcome?> store(String name) async {
    final n = name.trim();
    final editor = _editor;
    if (editor == null || n.isEmpty || _busy != null || _locked) return null;
    _capture();
    final s = editor.storeScene(n);
    return _storeInSlots(s, SceneOperation.store);
  }

  /// Replaces [sceneId] with the current state and stores it in its slot
  /// again.
  Future<SceneOutcome?> update(String sceneId) async {
    final editor = _editor;
    if (editor == null || scene(sceneId) == null || _busy != null || _locked) return null;
    _capture();
    editor.updateScene(sceneId);
    return _storeInSlots(scene(sceneId)!, SceneOperation.update);
  }

  bool rename(String sceneId, String name) {
    final editor = _editor;
    if (editor == null || scene(sceneId) == null || _locked) return false;
    try {
      editor.renameScene(sceneId, name);
    } on ValidationException {
      return false;
    }
    _changed();
    return true;
  }

  /// Removes a scene from the show. The device slots keep their data and
  /// name (the device has no single-slot delete); the slot is free for the
  /// next scene.
  bool remove(String sceneId) {
    final editor = _editor;
    if (editor == null || scene(sceneId) == null || _locked || _busySceneOf(sceneId)) return false;
    editor.removeScene(sceneId);
    if (_last?.sceneId == sceneId) _last = null;
    _changed();
    return true;
  }

  bool _busySceneOf(String id) => _busy != null && _busyScene == id;

  Future<SceneOutcome> _storeInSlots(ShowScene s, SceneOperation op) async {
    final f = fleet();
    final editor = _editor!;
    _busy = op;
    _busyScene = s.id;
    _changed();
    try {
      await readDirectories();
      if (isOffline) {
        return _finish(
          SceneOutcome(operation: op, sceneId: s.id, sceneName: s.name, amps: const []),
        );
      }
      final count = slotCount;
      final slot = editor.assignSlot(s.id, count, free: _freeSlots(count));
      if (slot == null || f == null) {
        return _finish(
          SceneOutcome(
            operation: op,
            sceneId: s.id,
            sceneName: s.name,
            amps: const [],
            noSlot: slot == null,
          ),
        );
      }
      final name = ShowEditor.deviceSlotName(s.name, slot);
      final show = session()!.show;
      final results = await Future.wait([
        for (final a in show.amps)
          if (s.amps.containsKey(a.id)) _saveOne(f, s, a, slot, name),
      ]);
      return _finish(
        SceneOutcome(operation: op, sceneId: s.id, sceneName: s.name, slot: slot, amps: results),
      );
    } finally {
      _busy = null;
      _busyScene = null;
      _changed();
    }
  }

  Future<SceneAmpResult> _saveOne(Fleet f, ShowScene s, ShowAmp a, int slot, String name) async {
    final d = _device(a);
    if (d == null || !d.controllable) {
      return SceneAmpResult(ampId: a.id, label: a.label, ok: false, skippedOffline: true);
    }
    final r = await f.saveScene(d.host, slot, name);
    final ok = r?.ok ?? false;
    if (ok) s.storedIn.add(a.id);
    return SceneAmpResult(
      ampId: a.id,
      label: a.label,
      ok: ok,
      slotStored: ok,
      problem: r?.problem,
      skippedOffline: r == null,
    );
  }

  SceneOutcome _finish(SceneOutcome o) {
    _last = o;
    onOutcome?.call(o);
    session()?.dirty = true;
    return o;
  }

  // -- Recall -----------------------------------------------------------------

  /// Recalls [sceneId] on every reachable amp (the user confirmed with the
  /// hold button on the recall sheet). Amps that are offline are skipped
  /// and listed.
  Future<SceneOutcome?> recall(String sceneId) async {
    final s = scene(sceneId);
    final f = fleet();
    final show = session()?.show;
    if (s == null || f == null || show == null || _busy != null || _recallLocked) return null;
    final plan = preview(sceneId)!;
    _busy = SceneOperation.recall;
    _busyScene = s.id;
    _changed();
    final previous = <String, Uint8List>{};
    final previousActive = show.activeScene;
    final previousGroups = [for (final g in show.groups) g.copy()];
    try {
      for (final p in plan.reached) {
        final a = show.ampOrNull(p.ampId);
        final img = a == null ? null : _device(a)?.parameters?.store.image;
        if (img != null) previous[p.ampId] = PresetFile(state: img).encode(includeFir: false);
      }
      final results = await Future.wait([
        for (final p in plan.amps) _recallOne(f, s, show.amp(p.ampId), p.method),
      ]);
      _capture();
      if (results.isEmpty || results.any((r) => r.ok)) {
        _applyGroups(s.groups);
        show.activeScene = ActiveSceneRecord(sceneId: s.id, since: _clock());
      }
      return _finish(
        SceneOutcome(
          operation: SceneOperation.recall,
          sceneId: s.id,
          sceneName: s.name,
          slot: s.slot,
          amps: results,
          previous: previous,
          previousActive: previousActive,
          previousGroups: previousGroups,
        ),
      );
    } finally {
      _busy = null;
      _busyScene = null;
      _changed();
    }
  }

  Future<SceneAmpResult> _recallOne(
    Fleet f,
    ShowScene s,
    ShowAmp a,
    SceneRecallMethod method,
  ) async {
    final d = _device(a);
    final snap = s.amps[a.id]!;
    if (method == SceneRecallMethod.skip || d == null) {
      return SceneAmpResult(ampId: a.id, label: a.label, ok: false, skippedOffline: true);
    }
    final file = snap.toPresetFile().encode(includeFir: false);
    final peaks = <int>{};
    AppProblem? problem;
    var corrected = false;
    var slotStored = false;
    var used = method;
    if (method == SceneRecallMethod.slot) {
      final r = await f.recallScene(d.host, s.slot!, expectedFile: file);
      if (r == null) {
        return SceneAmpResult(ampId: a.id, label: a.label, ok: false, skippedOffline: true);
      }
      peaks.addAll(r.limiters?.peakUnverifiedChannels ?? const []);
      problem = r.problem;
      if (r.erasedSlotLoaded) s.storedIn.remove(a.id);
      // The slot may hold something else than the app thinks (changed with
      // other software): the read-back decides.
      if (!r.erasedSlotLoaded && r.recallSent && (_remaining(snap, d) ?? 1) > 0) {
        used = SceneRecallMethod.import;
        corrected = true;
        s.storedIn.remove(a.id);
      } else if (r.erasedSlotLoaded || !r.recallSent) {
        used = SceneRecallMethod.import;
      }
    }
    if (used == SceneRecallMethod.import) {
      final r = await f.importState(d.host, file);
      if (r == null) {
        return SceneAmpResult(ampId: a.id, label: a.label, ok: false, skippedOffline: true);
      }
      peaks.addAll(r.limiters?.peakUnverifiedChannels ?? const []);
      problem = r.problem;
      final slot = s.slot;
      if (!isOffline && r.error == null && slot != null && (_remaining(snap, d) ?? 1) == 0) {
        final saved = await f.saveScene(d.host, slot, ShowEditor.deviceSlotName(s.name, slot));
        if (saved?.ok ?? false) {
          s.storedIn.add(a.id);
          slotStored = true;
        }
      }
    }
    final remaining = _remaining(snap, d);
    return SceneAmpResult(
      ampId: a.id,
      label: a.label,
      ok: remaining == 0,
      method: method,
      corrected: corrected,
      slotStored: slotStored,
      peakUnverified: (peaks.toList()..sort()),
      remaining: remaining ?? 0,
      problem: remaining == 0
          ? null
          : problem ??
                AppProblem(
                  ProblemCode.writeDeviating,
                  technical: 'scene "${s.name}": $remaining values differ after recall',
                ),
    );
  }

  int? _remaining(ShowAmp snap, FleetDevice d) {
    final img = d.parameters?.store.image;
    if (img == null || img.length != snap.platform.stateLength) return null;
    return _count(ShowDiff.compare(snap, img));
  }

  /// The group values (relative level, mute, group EQ) of [from] for the
  /// groups that still exist; their effects are already in the amp states.
  void _applyGroups(List<ShowGroup> from) {
    final show = session()?.show;
    if (show == null) return;
    for (final g in from) {
      final cur = show.groups.where((x) => x.id == g.id).firstOrNull;
      if (cur == null) continue;
      cur
        ..volumeOffsetDb = g.volumeOffsetDb
        ..muted = g.muted;
      _editor!.setGroupEq(g.id, g);
    }
  }

  /// Sends the states from before the last recall back (the same verified
  /// import; offered in the result, addendum 8).
  Future<SceneOutcome?> restorePrevious() async {
    final last = _last;
    final f = fleet();
    final show = session()?.show;
    if (last == null || last.previous.isEmpty || f == null || show == null) return null;
    if (_busy != null || _recallLocked) return null;
    _busy = SceneOperation.restore;
    _busyScene = last.sceneId;
    _changed();
    try {
      final results = await Future.wait([
        for (final e in last.previous.entries)
          if (show.ampOrNull(e.key) case final a?) _restoreOne(f, a, e.value),
      ]);
      _capture();
      if (results.any((r) => r.ok)) {
        _applyGroups(last.previousGroups);
        final back = last.previousActive;
        show.activeScene = back != null && scene(back.sceneId) != null ? back : null;
      }
      return _finish(
        SceneOutcome(
          operation: SceneOperation.restore,
          sceneId: last.sceneId,
          sceneName: last.sceneName,
          amps: results,
        ),
      );
    } finally {
      _busy = null;
      _busyScene = null;
      _changed();
    }
  }

  Future<SceneAmpResult> _restoreOne(Fleet f, ShowAmp a, Uint8List file) async {
    final d = _device(a);
    if (d == null) {
      return SceneAmpResult(ampId: a.id, label: a.label, ok: false, skippedOffline: true);
    }
    final r = await f.importState(d.host, file);
    return SceneAmpResult(
      ampId: a.id,
      label: a.label,
      ok: r?.ok ?? false,
      method: SceneRecallMethod.import,
      peakUnverified: r?.limiters?.peakUnverifiedChannels ?? const [],
      problem: r?.problem,
      skippedOffline: r == null,
    );
  }

  /// Writes the peak limiters of the last result again (spec 5.5), every
  /// affected output in one step.
  Future<int> rewritePeaks() async {
    final last = _last;
    final f = fleet();
    final show = session()?.show;
    if (last == null || f == null || show == null || _recallLocked) return 0;
    var ok = 0;
    await Future.wait([
      for (final r in last.peakUnverified)
        if (show.ampOrNull(r.ampId)?.host case final host?)
          () async {
            for (final ch in r.peakUnverified) {
              if ((await f.refreshPeakThreshold(host, ch))?.ok ?? false) ok++;
            }
          }(),
    ]);
    notifyListeners();
    return ok;
  }
}
