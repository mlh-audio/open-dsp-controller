part of 'show_file.dart';

/// Limiter values of a speaker preset (thresholds in volts at the amp
/// output, so they mean the same on every class, as long as the Amp name
/// carries the right class).
class SpeakerLimiter {
  const SpeakerLimiter({
    required this.rmsThresholdVrms,
    required this.rmsAttackMs,
    required this.rmsRelease,
    required this.rmsBypass,
    required this.peakThresholdVp,
    required this.peakHoldMs,
    required this.peakDecayMs,
    required this.peakBypass,
  });

  final double rmsThresholdVrms;
  final int rmsAttackMs;
  final int rmsRelease;
  final bool rmsBypass;
  final double peakThresholdVp;
  final int peakHoldMs;
  final int peakDecayMs;
  final bool peakBypass;

  LimiterTarget toTarget() => LimiterTarget(
    rmsThresholdVrms: rmsThresholdVrms,
    rmsAttackMs: rmsAttackMs,
    rmsRelease: rmsRelease,
    rmsBypass: rmsBypass,
    peakThresholdVp: peakThresholdVp,
    peakHoldMs: peakHoldMs,
    peakDecayMs: peakDecayMs,
    peakBypass: peakBypass,
  );

  /// The values by limiter field kind (for comparisons with a device).
  Map<ParameterKind, Object> get values => {
    ParameterKind.rmsThreshold: rmsThresholdVrms,
    ParameterKind.rmsAttack: rmsAttackMs,
    ParameterKind.rmsRelease: rmsRelease,
    ParameterKind.rmsBypass: rmsBypass,
    ParameterKind.peakThreshold: peakThresholdVp,
    ParameterKind.peakHold: peakHoldMs,
    ParameterKind.peakDecay: peakDecayMs,
    ParameterKind.peakBypass: peakBypass,
  };

  Map<String, Object?> toJson() => {
    'rmsThresholdVrms': rmsThresholdVrms,
    'rmsAttackMs': rmsAttackMs,
    'rmsRelease': rmsRelease,
    'rmsBypass': rmsBypass,
    'peakThresholdVp': peakThresholdVp,
    'peakHoldMs': peakHoldMs,
    'peakDecayMs': peakDecayMs,
    'peakBypass': peakBypass,
  };

  factory SpeakerLimiter.fromJson(Object? json, String what) {
    final m = _map(json, what);
    double d(String k) {
      final v = m[k];
      if (v is! num || !v.isFinite || v <= 0) throw ShowFormatException('$what: invalid $k "$v"');
      return v.toDouble();
    }

    int i(String k) {
      final v = m[k];
      if (v is! int || v < 0 || v > 65535) throw ShowFormatException('$what: invalid $k "$v"');
      return v;
    }

    bool b(String k) {
      final v = m[k];
      if (v is! bool) throw ShowFormatException('$what: invalid $k "$v"');
      return v;
    }

    return SpeakerLimiter(
      rmsThresholdVrms: d('rmsThresholdVrms'),
      rmsAttackMs: i('rmsAttackMs'),
      rmsRelease: i('rmsRelease'),
      rmsBypass: b('rmsBypass'),
      peakThresholdVp: d('peakThresholdVp'),
      peakHoldMs: i('peakHoldMs'),
      peakDecayMs: i('peakDecayMs'),
      peakBypass: b('peakBypass'),
    );
  }

  @override
  bool operator ==(Object other) => other is SpeakerLimiter && _sameMap(other.values, values);

  @override
  int get hashCode => Object.hashAll(values.values);
}

bool _sameMap(Map<Object, Object> a, Map<Object, Object> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

/// A speaker preset (addendum 4.4): the named package of crossover (HP/LP),
/// limiters and optionally the output PEQ and the FIR for one speaker
/// type. Kept in the app library and copied into the show that uses it.
/// App-side only: the device does not know presets.
class SpeakerPreset {
  SpeakerPreset({
    required this.id,
    required this.name,
    required this.highPass,
    required this.lowPass,
    required this.limiter,
    List<FilterBand>? peq,
    this.fir,
    this.speakerLimit,
    this.levelDb,
    this.delayMs,
    this.inverted,
    this.note = '',
    this.modified,
  }) : peq = peq == null ? null : List.unmodifiable(peq) {
    if (peq != null && peq.length != peqSlotCount) {
      throw ShowFormatException(
        'preset "$name": $peqSlotCount PEQ bands expected, got ${peq.length}',
      );
    }
    if (name.trim().isEmpty) throw ShowFormatException('preset "$id": empty name');
    const limits = ChannelLimits.stored;
    try {
      if (levelDb case final v?) limits.volumeDb.check(v);
      if (delayMs case final v?) limits.checkDelay(v, input: false);
    } on ValidationException catch (e) {
      throw ShowFormatException('preset "$name": ${e.message}');
    }
  }

  /// PEQ slots 1–8 (wire slots between high-pass 0 and low-pass 9).
  static const int peqSlotCount = 8;
  static const int highPassSlot = 0;
  static const int lowPassSlot = 9;

  final String id;
  final String name;
  final FilterBand highPass;
  final FilterBand lowPass;
  final SpeakerLimiter limiter;

  /// The 8 PEQ bands, or null when the preset leaves the PEQ alone (the
  /// PEQ stays free for the room).
  final List<FilterBand>? peq;

  /// FIR of the speaker, or null when the preset leaves the FIR alone.
  final FirFilter? fir;

  /// Loudspeaker limit saved with the preset (limiter calculator), or null:
  /// then the preset's limiter thresholds are the limit.
  final SpeakerLimit? speakerLimit;

  /// Output level (dB), delay (ms) and polarity the speaker starts with, for
  /// the ways of a multi-way speaker. Null: the preset leaves the value
  /// alone. They are written when the preset is applied and stay free
  /// afterwards (trim and alignment on site), so they never count as a
  /// difference from the preset.
  final double? levelDb;
  final double? delayMs;
  final bool? inverted;

  /// The limit this preset stands for.
  SpeakerLimit get effectiveLimit => speakerLimit ?? SpeakerLimit.fromLimiter(limiter);
  final String note;
  final DateTime? modified;

  bool get hasPeq => peq != null;
  bool get hasFir => fir != null;

  /// Filter slots (0–9) the preset sets, with their bands.
  Map<int, FilterBand> get bands => {
    highPassSlot: highPass,
    if (peq != null)
      for (var i = 0; i < peqSlotCount; i++) i + 1: peq![i],
    lowPassSlot: lowPass,
  };

  SpeakerPreset copyWith({String? id, String? name, String? note, DateTime? modified}) =>
      SpeakerPreset(
        id: id ?? this.id,
        name: name ?? this.name,
        highPass: highPass,
        lowPass: lowPass,
        limiter: limiter,
        peq: peq,
        fir: fir,
        speakerLimit: speakerLimit,
        levelDb: levelDb,
        delayMs: delayMs,
        inverted: inverted,
        note: note ?? this.note,
        modified: modified ?? this.modified,
      );

  static Map<String, Object?> _bandJson(FilterBand b) => {
    'type': b.type,
    'on': b.enabled,
    'gainDb': b.gainDb,
    'freqHz': b.freqHz,
    'q': b.q,
  };

  static FilterBand _bandFrom(Object? json, String what) {
    final m = _map(json, what);
    final type = m['type'], on = m['on'], g = m['gainDb'], f = m['freqHz'], q = m['q'];
    if (type is! int || on is! bool || g is! num || f is! num || q is! num) {
      throw ShowFormatException('$what: invalid band');
    }
    if (!g.isFinite || !f.isFinite || !q.isFinite) throw ShowFormatException('$what: not finite');
    if (type < 0 || type > 127) throw ShowFormatException('$what: invalid type $type');
    return FilterBand(
      type: type,
      enabled: on,
      gainDb: g.toDouble(),
      freqHz: f.toDouble(),
      q: q.toDouble(),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (note.isNotEmpty) 'note': note,
    if (modified != null) 'modified': modified!.toUtc().toIso8601String(),
    'highPass': _bandJson(highPass),
    'lowPass': _bandJson(lowPass),
    if (peq != null) 'peq': [for (final b in peq!) _bandJson(b)],
    'limiter': limiter.toJson(),
    if (fir != null) 'fir': ShowAmp._firToJson(fir!),
    if (speakerLimit != null) 'speakerLimit': speakerLimit!.toJson(),
    'levelDb': ?levelDb,
    'delayMs': ?delayMs,
    'inverted': ?inverted,
  };

  factory SpeakerPreset.fromJson(Object? json) {
    final m = _map(json, 'speaker preset');
    final id = _string(m, 'id');
    final what = 'speaker preset "$id"';
    final peq = m['peq'];
    double? number(String k) => switch (m[k]) {
      null => null,
      final num v when v.isFinite => v.toDouble(),
      final v => throw ShowFormatException('$what: invalid $k "$v"'),
    };
    final inverted = m['inverted'];
    if (inverted is! bool?) throw ShowFormatException('$what: invalid inverted "$inverted"');
    return SpeakerPreset(
      levelDb: number('levelDb'),
      delayMs: number('delayMs'),
      inverted: inverted,
      id: id,
      name: _string(m, 'name'),
      note: m['note'] as String? ?? '',
      modified: _date(m, 'modified'),
      highPass: _bandFrom(m['highPass'], '$what high-pass'),
      lowPass: _bandFrom(m['lowPass'], '$what low-pass'),
      peq: peq == null
          ? null
          : [for (final b in _listOf(peq, '$what peq')) _bandFrom(b, '$what peq')],
      limiter: SpeakerLimiter.fromJson(m['limiter'], '$what limiter'),
      fir: m['fir'] == null ? null : ShowAmp._firFromJson(m['fir'], what),
      speakerLimit: m['speakerLimit'] == null
          ? null
          : SpeakerLimit.fromJson(m['speakerLimit'], '$what speaker limit'),
    );
  }

  /// Same settings (name, note and time aside).
  bool sameSettings(SpeakerPreset o) =>
      o.highPass == highPass &&
      o.lowPass == lowPass &&
      o.limiter == limiter &&
      o.speakerLimit == speakerLimit &&
      o.levelDb == levelDb &&
      o.delayMs == delayMs &&
      o.inverted == inverted &&
      _sameBands(o.peq, peq) &&
      sameFir(o.fir, fir);

  static bool _sameBands(List<FilterBand>? a, List<FilterBand>? b) {
    if (a == null || b == null) return a == b;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool sameFir(FirFilter? a, FirFilter? b) {
    if (a == null || b == null) return a == b;
    if (a.name != b.name || a.taps.length != b.taps.length) return false;
    for (var i = 0; i < a.taps.length; i++) {
      if (a.taps[i] != b.taps[i]) return false;
    }
    return true;
  }
}

/// An output channel of a show amp that uses a speaker preset. While
/// [locked], the app keeps the preset's blocks from being edited (an
/// app-side lock; changes from the device or another controller show as
/// "differs from preset").
class PresetBinding {
  PresetBinding({required this.presetId, this.locked = true});

  final String presetId;
  bool locked;

  Map<String, Object?> toJson() => {'preset': presetId, 'locked': locked};

  factory PresetBinding.fromJson(Object? json, String what) {
    final m = _map(json, what);
    final locked = m['locked'];
    if (locked is! bool) throw ShowFormatException('$what: invalid locked');
    return PresetBinding(presetId: _string(m, 'preset'), locked: locked);
  }
}
