import '../core/core.dart';

/// One confirmed change the app wrote to one amp: the read-back values
/// before and after (design addendum 8). Undo writes [before], redo writes
/// [after], both verified like any other write.
class UndoStep {
  UndoStep({
    required this.host,
    required this.deviceName,
    required Map<DeviceParameter, Object> before,
    required Map<DeviceParameter, Object> after,
    Map<int, FirFilter> firBefore = const {},
    Map<int, FirFilter> firAfter = const {},
  }) : before = Map.unmodifiable(before),
       after = Map.unmodifiable(after),
       firBefore = Map.unmodifiable(firBefore),
       firAfter = Map.unmodifiable(firAfter),
       parts = const [],
       onTravel = null,
       showOnly = false,
       _what = null;

  /// One step over several amps (a group change, U6): undo and redo write
  /// every part, each verified on its own amp. [name] is the group name,
  /// [what] what changed (`volume`, `mute`, `PEQ`).
  UndoStep.compound({
    required String name,
    required String this._what,
    required List<UndoStep> parts,
    this.onTravel,
  }) : host = '',
       deviceName = name,
       before = const {},
       after = const {},
       firBefore = const {},
       firAfter = const {},
       showOnly = false,
       parts = List.unmodifiable(parts);

  /// A change of the show alone (delete a group, remove a channel from a
  /// group; design v4 DECISIONS 6 and 14): nothing is written to an amp,
  /// [onTravel] puts the show back (true) or forward (false).
  UndoStep.showOnly({
    required String name,
    required String this._what,
    required void Function(bool undo) this.onTravel,
  }) : host = '',
       deviceName = name,
       before = const {},
       after = const {},
       firBefore = const {},
       firAfter = const {},
       showOnly = true,
       parts = const [];

  final String host;

  /// Amp name when the step was made, for tooltips and the event log
  /// (group name for a compound step).
  final String deviceName;
  final Map<DeviceParameter, Object> before;
  final Map<DeviceParameter, Object> after;

  /// FIR filters by output channel (the FIR is not part of the state image,
  /// so it is no [DeviceParameter]).
  final Map<int, FirFilter> firBefore;
  final Map<int, FirFilter> firAfter;

  /// The per-amp steps of a compound step; empty for a single-amp step.
  final List<UndoStep> parts;

  /// Called after undo (true) or redo (false) of a compound step was
  /// confirmed, so app-side values (the group's offset) follow.
  final void Function(bool undo)? onTravel;

  /// True for [UndoStep.showOnly]: no amp is involved.
  final bool showOnly;
  final String? _what;

  bool get isCompound => parts.isNotEmpty;

  /// The per-amp steps to write: [parts], or this step itself.
  List<UndoStep> get writes => showOnly
      ? const []
      : isCompound
      ? parts
      : [this];

  /// What the step is called when it has a name of its own (compound and
  /// show steps); null when it is named by its parameters.
  String? get ownName => _what;

  /// `out1.volume, out1.mute` (field names as in the event log).
  String get what =>
      _what ??
      [
        ...before.keys.map((p) => p.name),
        ...firBefore.keys.map((ch) => 'out${ch + 1}.fir'),
      ].join(', ');

  /// The parameters whose value on the device is no longer [expected]
  /// (changed outside the app, spec 7.4). Empty: safe to write.
  static List<DeviceParameter> changedSince(
    Map<DeviceParameter, Object> expected,
    Object? Function(DeviceParameter p) current,
  ) => [
    for (final e in expected.entries)
      if (!_same(e.key, current(e.key), e.value)) e.key,
  ];

  static bool _same(DeviceParameter p, Object? a, Object b) {
    if (a == null) return false;
    final x = p.encode(a);
    final y = p.encode(b);
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }
}

/// Names of steps that are not named by their parameters; the UI has a text
/// for each (any other name is shown as it is, e.g. a speaker preset's).
abstract final class UndoWhat {
  static const paste = 'paste';
  static const eqAsFir = 'EQ as FIR';
  static const crossoverPhase = 'crossover phase';
  static const removeAmp = 'remove amp';
  static const deleteGroup = 'delete group';
  static const removeChannel = 'remove channel';
  static const volume = 'volume';
  static const mute = 'mute';
  static const peq = 'PEQ';
}

/// Gathers the confirmed changes of an action that needs several writes
/// (speaker preset: filters, limiters, FIR; paste into several channels),
/// so it becomes ONE undo step. Hand it to the write calls as `into`, then
/// to `Fleet.recordCollected`.
class UndoCollector {
  final Map<String, UndoStep> _byHost = {};

  bool get isEmpty => _byHost.isEmpty;
  List<UndoStep> get parts => List.unmodifiable(_byHost.values);

  /// Adds a confirmed change. The first value before and the last value
  /// after of a parameter win.
  void add(UndoStep s) {
    final old = _byHost[s.host];
    _byHost[s.host] = old == null
        ? s
        : UndoStep(
            host: s.host,
            deviceName: s.deviceName,
            before: {...s.before, ...old.before},
            after: {...old.after, ...s.after},
            firBefore: {...s.firBefore, ...old.firBefore},
            firAfter: {...old.firAfter, ...s.firAfter},
          );
  }
}

/// Undo and redo stacks of one show session (addendum 8). The history ends
/// when the app quits or the show (fleet) changes. Mute all and its
/// restore are not part of it: they have their own hold-to-confirm
/// button.
class UndoHistory {
  UndoHistory({this.limit = 200});

  /// Oldest steps are dropped beyond this.
  final int limit;

  final List<UndoStep> _undo = [];
  final List<UndoStep> _redo = [];

  UndoStep? get nextUndo => _undo.isEmpty ? null : _undo.last;
  UndoStep? get nextRedo => _redo.isEmpty ? null : _redo.last;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoCount => _undo.length;

  /// A new change: it goes on the undo stack and clears redo.
  void record(UndoStep step) {
    _undo.add(step);
    if (_undo.length > limit) _undo.removeAt(0);
    _redo.clear();
  }

  /// [nextUndo] was written back: move it to the redo stack.
  void undone() {
    if (_undo.isNotEmpty) _redo.add(_undo.removeLast());
  }

  /// [nextRedo] was written again: move it back to the undo stack.
  void redone() {
    if (_redo.isNotEmpty) _undo.add(_redo.removeLast());
  }

  /// [nextUndo] cannot be written: forget it.
  void dropUndo() {
    if (_undo.isNotEmpty) _undo.removeLast();
  }

  /// [nextRedo] cannot be written: forget it.
  void dropRedo() {
    if (_redo.isNotEmpty) _redo.removeLast();
  }

  void clear() {
    _undo.clear();
    _redo.clear();
  }
}

/// What [Fleet.undo] / [Fleet.redo] did.
enum UndoOutcome {
  /// Written and confirmed by the read-back.
  done,

  /// Nothing to undo or redo.
  empty,

  /// The amp is offline, locked or gone; nothing was sent.
  unavailable,

  /// The value was changed outside the app since; nothing was sent. Ask the
  /// user, then call again with `force: true`.
  conflict,

  /// A value of the step is outside the ranges the app sends (it was set
  /// outside the app). Nothing was sent and the step is gone.
  refused,

  /// Sent, but the read-back did not confirm it; the step stays.
  failed,
}
