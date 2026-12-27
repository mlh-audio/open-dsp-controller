import '../core/core.dart';
import 'eq_workbench.dart';
import 'fleet.dart';
import 'undo_history.dart';

/// One output of one amp that gets a phase correction.
typedef PhaseWay = ({String host, int channel});

/// How far a phase correction got.
enum CrossoverPhaseResult {
  done,

  /// Nothing was sent (offline, locked, another transfer running).
  unavailable,

  /// Something was not confirmed; everything is back as it was.
  reverted,

  /// Something was not confirmed and could not be put back either.
  inconsistent,
}

/// Two ways that meet at a crossover, before and after the correction.
class PhasePair {
  const PhasePair({
    required this.low,
    required this.high,
    required this.hz,
    required this.before,
    required this.after,
  });

  final PhaseWay low;
  final PhaseWay high;
  final double hz;
  final ({double levelDb, double lossDb}) before;
  final ({double levelDb, double lossDb}) after;

  /// The ways work against each other now, and did not before: one of them
  /// is not corrected, or its polarity made up for the crossover's phase.
  bool get cancels => after.lossDb < -3 && after.lossDb < before.lossDb - 1;

  /// How much louder the two get together at the crossover: ways that were
  /// a quarter circle apart (Butterworth 18) add up fully once in phase.
  double get riseDb => after.levelDb - before.levelDb;

  /// Worth a warning. A cancellation that goes away is louder too, but wanted.
  bool get rises => riseDb > 1 && before.lossDb > -4;
}

/// What a phase correction would change, computed before anything is sent.
class CrossoverPhasePlan {
  const CrossoverPhasePlan._({
    required this.designs,
    required this.delays,
    required this.shiftMs,
    required this.unreachable,
    required this.outOfRange,
    required this.replaced,
    required this.unread,
    required this.pairs,
  });

  final Map<PhaseWay, PhaseCorrection> designs;

  /// New output delays that keep the timing between all outputs.
  final Map<PhaseWay, double> delays;

  /// How much later every output plays afterwards.
  final double shiftMs;

  /// Amps that would need a delay but take no writes now.
  final List<FleetDevice> unreachable;

  /// Outputs whose delay would leave the amp's range.
  final List<PhaseWay> outOfRange;

  /// Loaded FIRs that go away, by output.
  final Map<PhaseWay, FirFilter> replaced;

  /// Chosen outputs whose present FIR is not read yet.
  final List<PhaseWay> unread;

  /// Crossovers between two ways of which at least one is corrected.
  final List<PhasePair> pairs;

  bool get timingPossible => unreachable.isEmpty && outOfRange.isEmpty;
}

/// Phase correction of the crossover by FIR: every chosen output gets a FIR
/// that takes the phase of its own high-pass and low-pass back
/// ([CrossoverPhase]); the filters stay in the EQ. The FIRs are latency, so
/// all other outputs are delayed to match.
abstract final class CrossoverPhaseFir {
  static const Set<int> passSlots = {highPassSlot, lowPassSlot};

  /// The crossover filters of output [ch] that work now; empty when there
  /// is nothing to correct.
  static Map<int, FilterBand> passesOf(FleetDevice d, int ch) =>
      d.value(DeviceParameter.channelBypass(ch, ChannelIo.output)) != false
      ? const {}
      : {
          for (final s in passSlots)
            if (d.value(DeviceParameter.filterBand(ch, ChannelIo.output, s)) case final FilterBand b
                when FilterDesign.biquads(b, s).isNotEmpty)
              s: b,
        };

  /// The FIR working on output [ch] now, null for pass-through.
  static FirFilter? activeFir(FleetDevice d, int ch) {
    final f = d.firs[ch]?.filter;
    return f == null || f.isUnitImpulse || d.value(DeviceParameter.firBypass(ch)) != false
        ? null
        : f;
  }

  static double _delayOf(FleetDevice d, int ch) =>
      (d.value(DeviceParameter.delay(ch, ChannelIo.output)) as double?) ?? 0;

  static CrossoverPhasePlan plan(
    Fleet fleet,
    EqWorkbench eq,
    Map<PhaseWay, PhaseCorrection> designs, {
    required bool keepTiming,
  }) {
    // How much later each output plays by its new FIR. A FIR that is there
    // already counts, so a second correction does not delay twice.
    final shifts = <PhaseWay, double>{};
    final unreachable = <FleetDevice>[];
    for (final d in fleet.devices) {
      if (!d.controllable) {
        unreachable.add(d);
        continue;
      }
      for (var ch = 0; ch < DeviceParameter.channelCount; ch++) {
        final way = (host: d.host, channel: ch);
        final now = activeFir(d, ch);
        final design = designs[way];
        shifts[way] = design == null
            ? 0
            : design.latencyMs - (now == null ? 0 : ChannelEqResponse.firLatencyOf(now.taps));
      }
    }
    var latest = 0.0;
    for (final s in shifts.values) {
      if (s > latest) latest = s;
    }
    final delays = <PhaseWay, double>{};
    final outOfRange = <PhaseWay>[];
    if (keepTiming && designs.isNotEmpty) {
      for (final e in shifts.entries) {
        final add = latest - e.value;
        if (add < 0.001) continue;
        final d = fleet.device(e.key.host)!;
        final to = _delayOf(d, e.key.channel) + add;
        delays[e.key] = to;
        // Also when the amp holds no number there.
        if (!(to <= d.limits.delayMs(input: false).max)) outOfRange.add(e.key);
      }
    }
    return CrossoverPhasePlan._(
      designs: designs,
      delays: delays,
      shiftMs: latest,
      unreachable: keepTiming && designs.isNotEmpty && latest > 0 ? unreachable : const [],
      outOfRange: outOfRange,
      replaced: {
        for (final way in designs.keys)
          if (fleet.device(way.host)?.firs[way.channel]?.filter case final FirFilter f
              when !f.isUnitImpulse)
            way: f,
      },
      unread: [
        for (final way in designs.keys)
          if (fleet.device(way.host)?.firs[way.channel]?.filter == null) way,
      ],
      pairs: _pairs(fleet, eq, designs, delays),
    );
  }

  /// Outputs whose low-pass meets another one's high-pass (within an
  /// octave), with their electrical sum there before and after.
  static List<PhasePair> _pairs(
    Fleet fleet,
    EqWorkbench eq,
    Map<PhaseWay, PhaseCorrection> designs,
    Map<PhaseWay, double> delays,
  ) {
    final passes = <PhaseWay, Map<int, FilterBand>>{
      for (final d in fleet.controllableDevices)
        for (var ch = 0; ch < DeviceParameter.channelCount; ch++)
          if (eq.path(d, ch).input != null) (host: d.host, channel: ch): passesOf(d, ch),
    };
    final before = <PhaseWay, OutputPath>{}, after = <PhaseWay, OutputPath>{};
    OutputPath now(PhaseWay w) => before[w] ??= eq.path(fleet.device(w.host)!, w.channel);
    OutputPath then(PhaseWay w) => after[w] ??= () {
      final d = fleet.device(w.host)!;
      final own = eq.response(d, ChannelIo.output, w.channel);
      final design = designs[w];
      now(w); // the path before, before its cache entry goes
      return eq.path(
        d,
        w.channel,
        own: ChannelEqResponse.of(
          own.bands,
          bypassed: own.bypassed,
          delayMs: delays[w] ?? own.delayMs,
          inverted: own.inverted,
          firTaps: design?.taps ?? d.firs[w.channel]?.filter?.taps,
          firActive: design != null || own.firActive,
        ),
      );
    }();
    SumPart part(OutputPath p) =>
        (response: p.total, levelDb: p.levelDb ?? 0, extraDelayMs: p.firLatencyMs);
    final out = <PhasePair>[];
    for (final low in passes.keys) {
      final lp = passes[low]![lowPassSlot];
      if (lp == null) continue;
      for (final high in passes.keys) {
        final hp = passes[high]![highPassSlot];
        if (hp == null || high == low) continue;
        if (!designs.containsKey(low) && !designs.containsKey(high)) continue;
        final ratio = hp.freqHz / lp.freqHz;
        if (ratio < 0.5 || ratio > 2) continue;
        final a = now(low), b = now(high);
        if (a.levelDb == null || b.levelDb == null) continue;
        final hz = crossoverHz(a.total, b.total, b.levelDb! - a.levelDb!);
        if (hz == null) continue;
        out.add(
          PhasePair(
            low: low,
            high: high,
            hz: hz,
            before: CrossoverPhase.sumAt(hz, part(a), part(b)),
            after: CrossoverPhase.sumAt(hz, part(then(low)), part(then(high))),
          ),
        );
      }
    }
    return out;
  }

  /// Loads the FIRs, switches them on, then sets the delays: ONE undo step.
  /// With [mute] the chosen outputs are silent from start to end. If a part
  /// is not confirmed everything goes back: ways of one crossover must not
  /// stay half corrected.
  static Future<CrossoverPhaseResult> apply(
    Fleet fleet,
    CrossoverPhasePlan plan, {
    required String Function(PhaseWay way) nameOf,
    required String undoName,
    bool mute = true,
  }) async {
    final hosts = {...plan.designs.keys, ...plan.delays.keys}.map((w) => w.host).toSet();
    if (plan.designs.isEmpty || hosts.any((h) => fleet.device(h)?.controllable != true)) {
      return CrossoverPhaseResult.unavailable;
    }
    final steps = UndoCollector();
    final muted = <PhaseWay>[];
    Future<bool> setMute(PhaseWay w, bool on) async =>
        (await fleet.setChannelValues(w.host, {
          DeviceParameter.mute(w.channel, ChannelIo.output): on,
        }, into: UndoCollector()))?.ok ??
        false;

    Future<bool> send(String host) async {
      final d = fleet.device(host)!;
      final ways = [
        for (final w in plan.designs.keys)
          if (w.host == host) w,
      ];
      for (final w in ways) {
        if (!await fleet.whenReady(d.host)) return false;
        final old = d.firs[w.channel]?.filter;
        final filter = FirFilter(name: nameOf(w), taps: plan.designs[w]!.taps);
        final r = await fleet.loadFir(
          host,
          w.channel,
          filter,
          mute: mute && !muted.contains(w),
          into: steps,
        );
        if (r == null || !r.ok) {
          // The amp may hold anything now: the old FIR has to go back.
          if (r != null && r.attempts > 0 && old != null) {
            steps.add(
              UndoStep(
                host: host,
                deviceName: d.displayName,
                before: const {},
                after: const {},
                firBefore: {w.channel: old},
                firAfter: {w.channel: filter},
              ),
            );
          }
          return false;
        }
      }
      final values = <DeviceParameter, Object>{
        for (final w in ways)
          if (d.value(DeviceParameter.firBypass(w.channel)) != false)
            DeviceParameter.firBypass(w.channel): false,
        for (final e in plan.delays.entries)
          if (e.key.host == host) DeviceParameter.delay(e.key.channel, ChannelIo.output): e.value,
      };
      if (values.isEmpty) return true;
      if (!await fleet.whenReady(d.host)) return false;
      return (await fleet.setChannelValues(host, values, into: steps))?.ok ?? false;
    }

    var result = CrossoverPhaseResult.done;
    try {
      if (mute) {
        for (final w in plan.designs.keys) {
          final now = fleet
              .device(w.host)
              ?.value(DeviceParameter.mute(w.channel, ChannelIo.output));
          if (now == false && await setMute(w, true)) muted.add(w);
        }
      }
      final ok = await Future.wait([for (final h in hosts) send(h)]);
      if (ok.contains(false)) {
        result = await fleet.revert(steps)
            ? CrossoverPhaseResult.reverted
            : CrossoverPhaseResult.inconsistent;
      }
    } finally {
      // "Mute all" pressed meanwhile stays in force.
      if (!fleet.muteAllActive) {
        for (final w in muted) {
          final d = fleet.device(w.host);
          if (d == null || !await fleet.whenReady(d.host) || !await setMute(w, false)) {
            result = CrossoverPhaseResult.inconsistent;
          }
        }
      }
      if (result != CrossoverPhaseResult.reverted) {
        fleet.recordCollected(steps, name: undoName, what: UndoWhat.crossoverPhase);
      }
    }
    return result;
  }
}
