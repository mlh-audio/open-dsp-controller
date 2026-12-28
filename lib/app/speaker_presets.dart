import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'channel_clipboard.dart';
import 'event_log.dart';
import 'fleet.dart';
import 'quiet_after_dispose.dart';
import 'show_session.dart';
import 'undo_history.dart';

/// Where the app keeps its speaker preset library (addendum 4.4).
abstract class SpeakerPresetStore {
  Future<List<SpeakerPreset>> load();
  Future<void> save(List<SpeakerPreset> presets);
}

class MemorySpeakerPresetStore implements SpeakerPresetStore {
  MemorySpeakerPresetStore([List<SpeakerPreset>? presets]) : presets = [...?presets];
  List<SpeakerPreset> presets;
  int saves = 0;

  @override
  Future<List<SpeakerPreset>> load() async => [...presets];

  @override
  Future<void> save(List<SpeakerPreset> p) async {
    presets = [...p];
    saves++;
  }
}

/// `speaker_presets.json` in the app's support folder; written to a
/// temporary file first, then renamed. A damaged entry is skipped.
class FileSpeakerPresetStore implements SpeakerPresetStore {
  FileSpeakerPresetStore(this.file);
  final File file;

  @override
  Future<List<SpeakerPreset>> load() async {
    try {
      return decodeSpeakerPresets(await file.readAsString());
    } on Object {
      return [];
    }
  }

  @override
  Future<void> save(List<SpeakerPreset> presets) async {
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(encodeSpeakerPresets(presets), flush: true);
    await tmp.rename(file.path);
  }
}

/// Extension of an exported speaker preset library (settings, Übertragen).
const String speakerPresetFileExtension = 'dspspeakers';

/// Exported libraries are JSON text; four presets with FIR are well under
/// a megabyte. Larger files are refused unread.
const int speakerPresetFileMaxBytes = 32 << 20;

const String _presetFormat = 'open-dsp-speaker-presets';

/// The library file (also the export): format tag, version, presets.
String encodeSpeakerPresets(List<SpeakerPreset> presets) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': _presetFormat,
      'formatVersion': 1,
      'presets': [for (final p in presets) p.toJson()],
    });

/// Reads a library file. A damaged entry is skipped, the rest kept.
/// Throws [ShowFormatException] when the text is not such a file.
List<SpeakerPreset> decodeSpeakerPresets(String text) {
  final Object? json;
  try {
    json = jsonDecode(text);
  } on FormatException catch (e) {
    throw ShowFormatException('not JSON: ${e.message}');
  }
  if (json is! Map || json['format'] != _presetFormat || json['presets'] is! List) {
    throw ShowFormatException('not a speaker preset file');
  }
  final out = <SpeakerPreset>[];
  for (final p in json['presets'] as List) {
    try {
      out.add(SpeakerPreset.fromJson(p));
    } on ShowFormatException {
      // Skip a damaged entry, keep the rest.
    }
  }
  return out;
}

/// What importing a library file did.
class SpeakerPresetImport {
  const SpeakerPresetImport({this.added = 0, this.known = 0, this.renamed = 0});

  /// Presets new to this library (including [renamed]).
  final int added;

  /// Presets already in the library with the same content: left alone.
  final int known;

  /// Added under a new name: the library has another preset of that name.
  final int renamed;
}

/// What a speaker preset owns on one output while it is locked.
class PresetLock {
  const PresetLock(this.preset, {required this.locked});
  final SpeakerPreset preset;
  final bool locked;

  /// EQ slots the lock covers (HP/LP, plus the PEQ when the preset has it).
  Set<int> get slots => locked ? preset.bands.keys.toSet() : const {};
  bool get fir => locked && preset.hasFir;
  bool get limiter => locked;
}

/// One value where an output differs from its preset.
class PresetDifference {
  const PresetDifference(this.field, this.preset, this.device);
  final String field;
  final Object preset;
  final Object? device;
}

/// Result of applying a preset to one output.
class PresetApplyResult {
  const PresetApplyResult({this.bands, this.limiter, this.fir, this.error});
  final ParameterWriteResult? bands;
  final LimiterWriteResult? limiter;
  final FirWriteResult? fir;
  final String? error;

  bool get ok =>
      error == null &&
      (bands == null || bands!.ok) &&
      (limiter == null || limiter!.ok) &&
      (fir == null || fir!.ok);
}

/// Speaker presets (addendum 4.4): the app library, the copies in the
/// show, applying with verified writes, the app-side lock and the
/// "differs from preset" check. No I/O to the amps of its own: writes go
/// through [Fleet].
class SpeakerPresetController extends ChangeNotifier with QuietAfterDispose {
  SpeakerPresetController({
    required this.store,
    required this.session,
    required this.fleet,
    required this.log,
    required this.uiLocked,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SpeakerPresetStore store;
  final ShowSession? Function() session;
  final Fleet? Function() fleet;
  final EventLog log;
  final bool Function() uiLocked;
  final DateTime Function() _clock;

  List<SpeakerPreset> _library = [];
  bool _loaded = false;

  /// The library, sorted by name (loaded on first use).
  List<SpeakerPreset> get library => List.unmodifiable(_library);
  bool get loaded => _loaded;

  Future<void> load() async {
    _library = await store.load();
    _sort();
    _loaded = true;
    notifyListeners();
  }

  void _sort() => _library.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  String _newId() {
    final used = {
      ..._library.map((p) => p.id),
      ...?session()?.show.speakerPresets.map((p) => p.id),
    };
    var n = 1;
    while (used.contains('sp$n')) {
      n++;
    }
    return 'sp$n';
  }

  /// A preset from the read-back values of output [ch] of [d]; null while
  /// a value is unknown or [withFir] and the FIR was not read.
  SpeakerPreset? capture(
    FleetDevice d,
    int ch,
    String name, {
    required bool withPeq,
    required bool withFir,
    bool withLevel = false,
    bool withDelay = false,
    bool withPolarity = false,
  }) {
    FilterBand? band(int s) =>
        d.value(DeviceParameter.filterBand(ch, ChannelIo.output, s)) as FilterBand?;
    final hp = band(SpeakerPreset.highPassSlot), lp = band(SpeakerPreset.lowPassSlot);
    final peq = [for (var s = 1; s <= SpeakerPreset.peqSlotCount; s++) band(s)];
    Object? l(ParameterKind k) => d.value(DeviceParameter.limiter(k, ch));
    final values = [for (final k in ChannelCopy.limiterFields) l(k)];
    if (hp == null || lp == null || values.contains(null)) return null;
    if (withPeq && peq.contains(null)) return null;
    final fir = d.firs[ch]?.filter;
    if (withFir && fir == null) return null;
    final level = d.value(DeviceParameter.volume(ch, ChannelIo.output)) as double?;
    final delay = d.value(DeviceParameter.delay(ch, ChannelIo.output)) as double?;
    final inverted = d.value(DeviceParameter.polarity(ch)) as bool?;
    if (withLevel && level == null || withDelay && delay == null) return null;
    if (withPolarity && inverted == null) return null;
    return SpeakerPreset(
      id: _newId(),
      name: name.trim(),
      highPass: hp,
      lowPass: lp,
      peq: withPeq ? [for (final b in peq) b!] : null,
      fir: withFir ? fir : null,
      speakerLimit: speakerLimitOf(d.host, ch),
      levelDb: withLevel ? level : null,
      delayMs: withDelay ? delay : null,
      inverted: withPolarity ? inverted : null,
      modified: _clock(),
      limiter: SpeakerLimiter(
        rmsThresholdVrms: (l(ParameterKind.rmsThreshold) as num).toDouble(),
        rmsAttackMs: l(ParameterKind.rmsAttack) as int,
        rmsRelease: l(ParameterKind.rmsRelease) as int,
        rmsBypass: l(ParameterKind.rmsBypass) as bool,
        peakThresholdVp: (l(ParameterKind.peakThreshold) as num).toDouble(),
        peakHoldMs: l(ParameterKind.peakHold) as int,
        peakDecayMs: l(ParameterKind.peakDecay) as int,
        peakBypass: l(ParameterKind.peakBypass) as bool,
      ),
    );
  }

  /// Adds [p] to the library (or replaces the one with its id).
  Future<void> saveToLibrary(SpeakerPreset p) async {
    _library = [
      for (final x in _library)
        if (x.id != p.id) x,
      p,
    ];
    _sort();
    notifyListeners();
    await store.save(_library);
  }

  /// The library as a file for another computer or iPad.
  Uint8List exportLibrary() => utf8.encode(encodeSpeakerPresets(_library));

  /// Adds the presets of an exported library file. A preset with the same
  /// content (filters, limiters, FIR, note; name aside) as one in the
  /// library is skipped; one whose name is taken by
  /// another preset gets "(2)", "(3)" … Every added preset gets a new id
  /// (ids are only unique per library). Throws [ShowFormatException] when
  /// the file is not a speaker preset library.
  Future<SpeakerPresetImport> importLibrary(Uint8List bytes) async {
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw ShowFormatException('not text');
    }
    final incoming = decodeSpeakerPresets(text);
    String content(SpeakerPreset p) =>
        jsonEncode(p.toJson()..removeWhere((k, _) => k == 'id' || k == 'modified' || k == 'name'));
    final have = {for (final p in _library) content(p)};
    var added = 0, known = 0, renamed = 0;
    final next = [..._library];
    for (final p in incoming) {
      final c = content(p);
      if (have.contains(c)) {
        known++;
        continue;
      }
      final names = {for (final x in next) x.name.toLowerCase()};
      var name = p.name;
      for (var n = 2; names.contains(name.toLowerCase()); n++) {
        name = '${p.name} ($n)';
      }
      if (name != p.name) renamed++;
      final used = {
        for (final x in next) x.id,
        ...?session()?.show.speakerPresets.map((x) => x.id),
      };
      var i = 1;
      while (used.contains('sp$i')) {
        i++;
      }
      next.add(p.copyWith(id: 'sp$i', name: name));
      have.add(c);
      added++;
    }
    if (added > 0) {
      _library = next;
      _sort();
      notifyListeners();
      await store.save(_library);
    }
    return SpeakerPresetImport(added: added, known: known, renamed: renamed);
  }

  Future<void> deleteFromLibrary(String id) async {
    _library = [
      for (final x in _library)
        if (x.id != id) x,
    ];
    notifyListeners();
    await store.save(_library);
  }

  // -- Show bindings ----------------------------------------------------------

  /// Loudspeaker limit of output [ch] of [host] (DECISIONS 4f), or null
  /// when none was set (no show, no calculator, no preset).
  SpeakerLimit? speakerLimitOf(String host, int ch) {
    final amp = session()?.ampOf(host);
    if (amp == null) return null;
    final own = amp.speakerLimits[ch];
    if (own != null) return own;
    final b = amp.outputPresets[ch];
    return b == null ? null : session()?.show.speakerPreset(b.presetId)?.effectiveLimit;
  }

  /// Sets (or with null clears) the loudspeaker limit of output [ch]; one
  /// show undo step. False without a show or while the app is locked.
  bool setSpeakerLimit(String host, int ch, SpeakerLimit? limit) {
    final s = session();
    final f = fleet();
    final amp = s?.ampOf(host);
    if (s == null || f == null || amp == null || uiLocked()) return false;
    if (amp.speakerLimits[ch] == limit) return true;
    s.capture(f);
    if (limit == null) {
      amp.speakerLimits.remove(ch);
    } else {
      amp.speakerLimits[ch] = limit;
    }
    s.dirty = true;
    notifyListeners();
    return true;
  }

  PresetBinding? bindingOf(String host, int ch) => session()?.ampOf(host)?.outputPresets[ch];

  /// The preset output [ch] of [host] uses, with its lock; null when none.
  PresetLock? lockOf(String host, int ch) {
    final s = session();
    final b = bindingOf(host, ch);
    final p = b == null ? null : s?.show.speakerPreset(b.presetId);
    return p == null ? null : PresetLock(p, locked: b!.locked);
  }

  /// Values of output [ch] of [d] that differ from [p] (read-back against
  /// the preset). Unknown values are not counted, nor are level, delay and
  /// polarity: they are starting values.
  List<PresetDifference> differences(FleetDevice d, int ch, SpeakerPreset p) {
    final out = <PresetDifference>[];
    for (final e in p.bands.entries) {
      final v = d.value(DeviceParameter.filterBand(ch, ChannelIo.output, e.key));
      if (v is FilterBand && !sameFilterIn(e.key, v, e.value)) {
        out.add(PresetDifference('band ${e.key}', e.value, v));
      }
    }
    for (final e in p.limiter.values.entries) {
      final v = d.value(DeviceParameter.limiter(e.key, ch));
      if (v != null && v != e.value) out.add(PresetDifference(e.key.name, e.value, v));
    }
    final fir = p.fir;
    final read = d.firs[ch]?.filter;
    if (fir != null && read != null && !fir.sameAs(read)) {
      out.add(PresetDifference('fir', fir.name, read.name));
    }
    return out;
  }

  /// Applies [p] to output [ch] of [host]: the filter bands (with level,
  /// delay and polarity when the preset has them) in one verified write, the limiters through their engine, the FIR (muted during
  /// transfer when [muteFir]); then binds and locks the preset in the show.
  /// Stops at the first refused part. Everything that was confirmed is ONE
  /// undo step, together with the output's binding and speaker limit.
  Future<PresetApplyResult?> apply(
    String host,
    int ch,
    SpeakerPreset p, {
    bool muteFir = true,
  }) async {
    final f = fleet();
    final s = session();
    final d = f?.device(host);
    if (f == null || s == null || d == null || !d.controllable || uiLocked()) return null;
    final steps = UndoCollector();
    void Function(bool undo)? travel;
    try {
      return await _apply(f, s, d, ch, p, muteFir, steps, (t) => travel = t);
    } finally {
      f.recordCollected(steps, name: d.displayName, what: p.name, onTravel: travel);
    }
  }

  Future<PresetApplyResult> _apply(
    Fleet f,
    ShowSession s,
    FleetDevice d,
    int ch,
    SpeakerPreset p,
    bool muteFir,
    UndoCollector steps,
    void Function(void Function(bool undo)) onBound,
  ) async {
    final host = d.host;
    final bands = <DeviceParameter, Object>{
      for (final e in p.bands.entries)
        if (d.value(DeviceParameter.filterBand(ch, ChannelIo.output, e.key)) != e.value)
          DeviceParameter.filterBand(ch, ChannelIo.output, e.key): e.value,
      DeviceParameter.volume(ch, ChannelIo.output): ?p.levelDb,
      DeviceParameter.delay(ch, ChannelIo.output): ?p.delayMs,
      DeviceParameter.polarity(ch): ?p.inverted,
    }..removeWhere((k, v) => d.value(k) == v);
    ParameterWriteResult? w;
    if (bands.isNotEmpty) {
      w = await f.setChannelValues(host, bands, into: steps);
      if (w != null && !w.ok) return _done(d, ch, p, PresetApplyResult(bands: w));
    }
    final diff = <ParameterKind, Object>{
      for (final e in p.limiter.values.entries)
        if (d.value(DeviceParameter.limiter(e.key, ch)) != e.value) e.key: e.value,
    };
    LimiterWriteResult? l;
    if (diff.isNotEmpty) {
      final t = p.limiter.toTarget();
      l = await f.setLimiter(
        host,
        ch,
        LimiterTarget(
          rmsThresholdVrms: diff.containsKey(ParameterKind.rmsThreshold)
              ? t.rmsThresholdVrms
              : null,
          rmsAttackMs: diff.containsKey(ParameterKind.rmsAttack) ? t.rmsAttackMs : null,
          rmsRelease: diff.containsKey(ParameterKind.rmsRelease) ? t.rmsRelease : null,
          rmsBypass: diff.containsKey(ParameterKind.rmsBypass) ? t.rmsBypass : null,
          peakThresholdVp: diff.containsKey(ParameterKind.peakThreshold) ? t.peakThresholdVp : null,
          peakHoldMs: diff.containsKey(ParameterKind.peakHold) ? t.peakHoldMs : null,
          peakDecayMs: diff.containsKey(ParameterKind.peakDecay) ? t.peakDecayMs : null,
          peakBypass: diff.containsKey(ParameterKind.peakBypass) ? t.peakBypass : null,
          // RMS auto would replace attack and release: the preset's values win.
          rmsAuto:
              d.supportsRmsAuto &&
                  d.value(DeviceParameter.limiter(ParameterKind.rmsAuto, ch)) == true
              ? false
              : null,
        ),
        into: steps,
      );
      if (l != null && !l.ok) return _done(d, ch, p, PresetApplyResult(bands: w, limiter: l));
    }
    FirWriteResult? fr;
    final fir = p.fir;
    if (fir != null) {
      final now = d.firs[ch]?.filter;
      if (now == null || !now.sameAs(fir)) {
        fr = await f.loadFir(host, ch, fir, mute: muteFir, into: steps);
      }
    }
    final r = PresetApplyResult(bands: w, limiter: l, fir: fr);
    if (r.ok) {
      final before = _BindingState.of(s, host, ch, p.id);
      _bind(s, f, host, ch, p);
      onBound((undo) {
        if (session() != s) return;
        undo ? _unbind(s, host, ch, before) : _bind(s, f, host, ch, p);
        notifyListeners();
      });
    }
    return _done(d, ch, p, r);
  }

  /// Undo of [_bind]: the output has the preset (or none) and the speaker
  /// limit it had before.
  void _unbind(ShowSession s, String host, int ch, _BindingState before) {
    final amp = s.ampOf(host);
    if (amp == null) return;
    for (final p in before.presets) {
      s.show.speakerPresets.removeWhere((x) => x.id == p.id);
      s.show.speakerPresets.add(p);
    }
    final b = before.binding;
    if (b == null) {
      amp.outputPresets.remove(ch);
    } else {
      amp.outputPresets[ch] = PresetBinding(presetId: b.presetId, locked: b.locked);
    }
    final limit = before.limit;
    if (limit == null) {
      amp.speakerLimits.remove(ch);
    } else {
      amp.speakerLimits[ch] = limit;
    }
    _dropUnused(s.show);
    s.dirty = true;
  }

  PresetApplyResult _done(FleetDevice d, int ch, SpeakerPreset p, PresetApplyResult r) {
    log.add(
      EventKind.speakerPresetApplied,
      r.ok ? EventSeverity.info : EventSeverity.warning,
      device: d.displayName,
      host: d.host,
      detail: r.ok ? p.name : '${p.name}: ${r.error ?? 'not confirmed'}',
      subject: LogSubject(channel: ch, io: ChannelIo.output, name: p.name),
    );
    notifyListeners();
    return r;
  }

  void _bind(ShowSession s, Fleet f, String host, int ch, SpeakerPreset p) {
    s.capture(f);
    final amp = s.ampOf(host);
    if (amp == null) return;
    final show = s.show;
    final i = show.speakerPresets.indexWhere((x) => x.id == p.id);
    if (i < 0) {
      show.speakerPresets.add(p);
    } else {
      show.speakerPresets[i] = p;
    }
    amp.outputPresets[ch] = PresetBinding(presetId: p.id, locked: true);
    // The preset stands for the speaker: its limit becomes the output's.
    amp.speakerLimits[ch] = p.effectiveLimit;
    _dropUnused(show);
    s.dirty = true;
  }

  /// Ties [p] to output [ch] of [host] without sending (the output was
  /// just saved as this preset); locked like an applied preset.
  bool attach(String host, int ch, SpeakerPreset p) {
    final s = session();
    final f = fleet();
    if (s == null || f == null || uiLocked()) return false;
    _bind(s, f, host, ch, p);
    log.add(
      EventKind.speakerPresetLocked,
      EventSeverity.info,
      device: f.device(host)?.displayName ?? host,
      host: host,
      detail: 'out${ch + 1} ${p.name}',
      subject: LogSubject(channel: ch, io: ChannelIo.output, name: p.name),
    );
    notifyListeners();
    return true;
  }

  /// Library presets plus those only the open show carries (for example
  /// from someone else's show file).
  List<SpeakerPreset> get choices {
    final ids = {for (final p in _library) p.id};
    return [
      ..._library,
      for (final p in session()?.show.speakerPresets ?? const <SpeakerPreset>[])
        if (!ids.contains(p.id)) p,
    ];
  }

  bool inLibrary(String id) => _library.any((p) => p.id == id);

  /// Unlocks (or locks again) output [ch]; unlocking is logged
  /// (addendum 4.4).
  bool setLocked(String host, int ch, bool locked) {
    final s = session();
    final b = bindingOf(host, ch);
    if (s == null || b == null || uiLocked() || b.locked == locked) return false;
    b.locked = locked;
    s.dirty = true;
    final p = s.show.speakerPreset(b.presetId);
    log.add(
      locked ? EventKind.speakerPresetLocked : EventKind.speakerPresetUnlocked,
      EventSeverity.info,
      device: fleet()?.device(host)?.displayName ?? host,
      host: host,
      detail: 'out${ch + 1} ${p?.name ?? b.presetId}',
      subject: LogSubject(channel: ch, io: ChannelIo.output, name: p?.name),
    );
    notifyListeners();
    return true;
  }

  /// Removes the preset from output [ch] (the values stay on the amp).
  bool detach(String host, int ch) {
    final s = session();
    final amp = s?.ampOf(host);
    if (s == null || amp == null || uiLocked()) return false;
    if (amp.outputPresets.remove(ch) == null) return false;
    _dropUnused(s.show);
    s.dirty = true;
    notifyListeners();
    return true;
  }

  static void _dropUnused(ShowFile show) {
    final used = {
      for (final a in show.amps)
        for (final b in a.outputPresets.values) b.presetId,
    };
    show.speakerPresets.removeWhere((p) => !used.contains(p.id));
  }

  void reset() => notifyListeners();
}

/// What a preset apply replaces in the show, for undo: the binding and
/// speaker limit of one output, and the presets it needs in the show.
class _BindingState {
  _BindingState(this.binding, this.limit, this.presets);

  factory _BindingState.of(ShowSession s, String host, int ch, String newId) {
    final amp = s.ampOf(host);
    final b = amp?.outputPresets[ch];
    return _BindingState(
      b == null ? null : PresetBinding(presetId: b.presetId, locked: b.locked),
      amp?.speakerLimits[ch],
      [
        for (final p in s.show.speakerPresets)
          if (p.id == b?.presetId || p.id == newId) p,
      ],
    );
  }

  final PresetBinding? binding;
  final SpeakerLimit? limit;
  final List<SpeakerPreset> presets;
}
