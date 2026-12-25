import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';
import 'undo_history.dart';

/// Parts of a channel that copy and paste can carry (addendum 10, open
/// since U3). Mute, names, routing and the matrix are never copied: they
/// belong to the place, not to the speaker.
enum ChannelSection {
  /// All 10 filter slots: HP/LP and the parametric bands.
  eq,
  level,
  delay,

  /// Outputs only.
  polarity,

  /// Outputs only: noise gate switch (and threshold where both amps have
  /// one).
  noiseGate,

  /// Outputs only: RMS and peak limiter (written by the limiter engine).
  limiters;

  bool get outputOnly => this == polarity || this == noiseGate || this == limiters;

  /// Sections a paste offers for [io].
  static List<ChannelSection> of(ChannelIo io) => [
    for (final s in values)
      if (io == ChannelIo.output || !s.outputOnly) s,
  ];

  /// Ticked by default: everything but the level (levels are set per place;
  /// a grouped channel's level also carries its group offset).
  static Set<ChannelSection> defaults(ChannelIo io) => {
    for (final s in of(io))
      if (s != level) s,
  };
}

/// One copied channel (app clipboard). Holds the read-back values of the
/// source channel as they were when copying.
class ChannelCopy {
  ChannelCopy._({
    required this.source,
    required this.host,
    required this.io,
    required this.channel,
    required this.values,
    required this.limiter,
    required this.rmsAuto,
  });

  /// `Amp 1 · Top L` as the user saw it when copying.
  final String source;
  final String host;
  final ChannelIo io;
  final int channel;

  /// Read-back values by section, parameters on the source channel.
  final Map<ChannelSection, Map<DeviceParameter, Object>> values;

  /// Limiter values of the source (outputs), all fields; null for inputs.
  final Map<ParameterKind, Object>? limiter;

  /// RMS limiter auto flag of the source; null when the source amp has none.
  final bool? rmsAuto;

  static const List<ParameterKind> limiterFields = [
    ParameterKind.rmsThreshold,
    ParameterKind.rmsAttack,
    ParameterKind.rmsRelease,
    ParameterKind.rmsBypass,
    ParameterKind.peakThreshold,
    ParameterKind.peakHold,
    ParameterKind.peakDecay,
    ParameterKind.peakBypass,
  ];

  /// Reads the copy from [d]; null while any part is still unknown.
  static ChannelCopy? read(FleetDevice d, ChannelIo io, int ch, String source) {
    final values = <ChannelSection, Map<DeviceParameter, Object>>{};
    Map<DeviceParameter, Object>? take(List<DeviceParameter> ps) {
      final out = <DeviceParameter, Object>{};
      for (final p in ps) {
        final v = d.value(p);
        if (v == null) return null;
        out[p] = v;
      }
      return out;
    }

    for (final s in ChannelSection.of(io)) {
      if (s == ChannelSection.limiters) continue;
      final ps = _parametersOf(s, io, ch, newerPlatform: d.generation == PlatformGeneration.v119);
      final v = take(ps);
      if (v == null) return null;
      values[s] = v;
    }
    Map<ParameterKind, Object>? limiter;
    if (io == ChannelIo.output) {
      limiter = {};
      for (final k in limiterFields) {
        final v = d.value(DeviceParameter.limiter(k, ch));
        if (v == null) return null;
        limiter[k] = v;
      }
    }
    final auto = io == ChannelIo.output && d.supportsRmsAuto
        ? d.value(DeviceParameter.limiter(ParameterKind.rmsAuto, ch)) as bool?
        : null;
    return ChannelCopy._(
      source: source,
      host: d.host,
      io: io,
      channel: ch,
      values: values,
      limiter: limiter,
      rmsAuto: auto,
    );
  }

  static List<DeviceParameter> _parametersOf(
    ChannelSection s,
    ChannelIo io,
    int ch, {
    required bool newerPlatform,
  }) => switch (s) {
    ChannelSection.eq => [
      for (var slot = 0; slot < filterSlotCount; slot++) DeviceParameter.filterBand(ch, io, slot),
    ],
    ChannelSection.level => [DeviceParameter.volume(ch, io)],
    ChannelSection.delay => [DeviceParameter.delay(ch, io)],
    ChannelSection.polarity => [DeviceParameter.polarity(ch)],
    ChannelSection.noiseGate => [
      DeviceParameter.noiseGate(ch),
      if (newerPlatform) DeviceParameter.noiseGateThreshold(ch),
    ],
    ChannelSection.limiters => const [],
  };
}

/// One value a paste changes.
class PasteChange {
  const PasteChange(this.section, this.parameter, this.from, this.to);
  final ChannelSection section;

  /// The field on the target channel.
  final DeviceParameter parameter;
  final Object? from;
  final Object to;
}

/// Why part of a copy is not pasted on a target.
enum PasteSkip {
  /// EQ slots a group writes on the target (U6); they stay as they are.
  groupBands,

  /// The source has a value the target amp does not have (noise gate
  /// threshold, RMS auto on the older platform).
  notOnPlatform,

  /// Parts a locked speaker preset owns on the target (EQ slots, limiters).
  presetLocked,
}

/// What a paste would do on one target channel: only values that differ
/// from the target's read-back.
class ChannelPastePlan {
  ChannelPastePlan._(this.host, this.channel, this.changes, this.writes, this.limiter, this.skips);

  final String host;
  final int channel;
  final List<PasteChange> changes;

  /// Single-command writes (one verified write, one undo step).
  final Map<DeviceParameter, Object> writes;

  /// Limiter fields to write (limiter engine, not an undo step), or null.
  final LimiterTarget? limiter;
  final Set<PasteSkip> skips;

  bool get isEmpty => writes.isEmpty && limiter == null;
}

/// Result of pasting on one target.
class ChannelPasteResult {
  const ChannelPasteResult(this.plan, this.write, this.limiter);
  final ChannelPastePlan plan;
  final ParameterWriteResult? write;
  final LimiterWriteResult? limiter;

  bool get ok =>
      (plan.writes.isEmpty || (write?.ok ?? false)) &&
      (plan.limiter == null || (limiter?.ok ?? false));
}

/// The app's channel clipboard (copy/paste of a channel's settings with a
/// preview of the changes, addendum 10). No I/O of its own: a paste writes
/// through [Fleet] with the normal verified writes.
class ChannelClipboard extends ChangeNotifier {
  ChannelCopy? _copy;
  ChannelCopy? get copy => _copy;

  /// Copies [ch] of [d]. False while its values are not all known.
  bool copyFrom(FleetDevice d, ChannelIo io, int ch, String source) {
    final c = ChannelCopy.read(d, io, ch, source);
    if (c == null) return false;
    _copy = c;
    notifyListeners();
    return true;
  }

  void clear() {
    if (_copy == null) return;
    _copy = null;
    notifyListeners();
  }

  /// The changes pasting [sections] onto output/input [ch] of [target]
  /// would make. [reservedSlots] are EQ slots a group writes there;
  /// [lockedSlots] and [limiterLocked] are owned by a locked speaker preset.
  ChannelPastePlan plan(
    FleetDevice target,
    int ch,
    Set<ChannelSection> sections, {
    Set<int> reservedSlots = const {},
    Set<int> lockedSlots = const {},
    bool limiterLocked = false,
  }) {
    final c = _copy;
    final changes = <PasteChange>[];
    final writes = <DeviceParameter, Object>{};
    final skips = <PasteSkip>{};
    if (c == null) return ChannelPastePlan._(target.host, ch, changes, writes, null, skips);
    final newer = target.generation == PlatformGeneration.v119;
    for (final s in ChannelSection.of(c.io)) {
      if (!sections.contains(s) || s == ChannelSection.limiters) continue;
      for (final e in (c.values[s] ?? const <DeviceParameter, Object>{}).entries) {
        final p = e.key.onChannel(ch);
        if (p.newerPlatformOnly && !newer) {
          skips.add(PasteSkip.notOnPlatform);
          continue;
        }
        if (p.kind == ParameterKind.filterBand && lockedSlots.contains(p.index)) {
          if (target.value(p) != e.value) skips.add(PasteSkip.presetLocked);
          continue;
        }
        if (p.kind == ParameterKind.filterBand && reservedSlots.contains(p.index)) {
          if (target.value(p) != e.value) skips.add(PasteSkip.groupBands);
          continue;
        }
        final now = target.value(p);
        if (now == e.value) continue;
        writes[p] = e.value;
        changes.add(PasteChange(s, p, now, e.value));
      }
    }
    LimiterTarget? limiter;
    final lim = c.limiter;
    if (sections.contains(ChannelSection.limiters) && lim != null && limiterLocked) {
      final differs = lim.entries.any(
        (e) => target.value(DeviceParameter.limiter(e.key, ch)) != e.value,
      );
      if (differs) skips.add(PasteSkip.presetLocked);
    } else if (sections.contains(ChannelSection.limiters) && lim != null) {
      final diff = <ParameterKind, Object>{};
      for (final e in lim.entries) {
        final now = target.value(DeviceParameter.limiter(e.key, ch));
        if (now != e.value) {
          diff[e.key] = e.value;
          changes.add(
            PasteChange(ChannelSection.limiters, DeviceParameter.limiter(e.key, ch), now, e.value),
          );
        }
      }
      bool? auto;
      if (c.rmsAuto != null) {
        if (target.supportsRmsAuto) {
          final now = target.value(DeviceParameter.limiter(ParameterKind.rmsAuto, ch));
          if (now != c.rmsAuto) {
            auto = c.rmsAuto;
            changes.add(
              PasteChange(
                ChannelSection.limiters,
                DeviceParameter.limiter(ParameterKind.rmsAuto, ch),
                now,
                c.rmsAuto!,
              ),
            );
          }
        } else if (c.rmsAuto == true) {
          skips.add(PasteSkip.notOnPlatform);
        }
      }
      if (diff.isNotEmpty || auto != null) {
        // Auto on locks attack and release to its own values: send them only
        // without auto.
        final autoOn =
            auto == true ||
            (auto == null &&
                target.supportsRmsAuto &&
                target.value(DeviceParameter.limiter(ParameterKind.rmsAuto, ch)) == true);
        limiter = LimiterTarget(
          rmsThresholdVrms: (diff[ParameterKind.rmsThreshold] as num?)?.toDouble(),
          rmsAttackMs: autoOn ? null : diff[ParameterKind.rmsAttack] as int?,
          rmsRelease: autoOn ? null : diff[ParameterKind.rmsRelease] as int?,
          rmsBypass: diff[ParameterKind.rmsBypass] as bool?,
          peakThresholdVp: (diff[ParameterKind.peakThreshold] as num?)?.toDouble(),
          peakHoldMs: diff[ParameterKind.peakHold] as int?,
          peakDecayMs: diff[ParameterKind.peakDecay] as int?,
          peakBypass: diff[ParameterKind.peakBypass] as bool?,
          rmsAuto: auto,
        );
        if (limiter.isEmpty) limiter = null;
      }
    }
    return ChannelPastePlan._(target.host, ch, changes, writes, limiter, skips);
  }

  /// Pastes [plans] one after the other; everything confirmed is ONE undo
  /// step. The results are in the order of [plans], null where nothing was
  /// sent.
  static Future<List<ChannelPasteResult?>> paste(Fleet fleet, List<ChannelPastePlan> plans) async {
    final steps = UndoCollector();
    try {
      return [for (final p in plans) await _paste(fleet, p, steps)];
    } finally {
      fleet.recordCollected(
        steps,
        name: steps.parts.map((p) => p.deviceName).join(', '),
        what: UndoWhat.paste,
      );
    }
  }

  /// One verified write for the channel values, then the limiter engine.
  static Future<ChannelPasteResult?> _paste(
    Fleet fleet,
    ChannelPastePlan plan,
    UndoCollector steps,
  ) async {
    if (plan.isEmpty) return null;
    final w = plan.writes.isEmpty
        ? null
        : await fleet.setChannelValues(plan.host, plan.writes, into: steps);
    final l = plan.limiter == null
        ? null
        : await fleet.setLimiter(plan.host, plan.channel, plan.limiter!, into: steps);
    return ChannelPasteResult(plan, w, l);
  }
}
