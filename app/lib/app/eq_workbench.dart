import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';

/// One channel EQ of one amp.
typedef EqChannel = ({String host, ChannelIo io, int channel});

/// A/B of the parametric bands (slots 1–8) of one channel (addendum 8).
/// The device has no A/B memory: the inactive set lives here, the active
/// one is what the amp holds.
class EqAb {
  EqAb._(this.inactive, this.activeIsA);

  /// The set that is not on the amp, slot order 1–8.
  final List<FilterBand> inactive;

  /// True while A is on the amp.
  final bool activeIsA;
}

/// What a paste would change on one channel.
class EqPastePlan {
  EqPastePlan(this.bands);

  /// Slots that differ, with the band from the clipboard.
  final Map<DeviceParameter, FilterBand> bands;
  bool get isEmpty => bands.isEmpty;
}

/// A copied channel EQ (app clipboard; copy/paste between channels).
class EqClipboard {
  const EqClipboard({required this.source, required this.bands});

  /// `Amp 1 · Out 3` as the user saw it when copying.
  final String source;

  /// All 10 slots.
  final List<FilterBand> bands;
}

/// The whole signal path into one output (DECISIONS 4b): which input feeds
/// it (the loudest route when several are mixed), the series response from
/// that input's filters to the output's, and the path level (input level +
/// matrix level + output level; null while unknown).
@immutable
class OutputPath {
  const OutputPath({
    required this.input,
    required this.inputCount,
    required this.total,
    required this.levelDb,
    required this.firLatencyMs,
    required this.output,
  });

  /// The feeding input (index), null when no input is routed.
  final int? input;

  /// How many inputs are routed into the output.
  final int inputCount;
  final FrequencyResponse total;
  final double? levelDb;

  /// FIR latency left out of [total]'s phase (as in [ChannelEqResponse]).
  final double firLatencyMs;

  /// The output's own response (its part of the path).
  final ChannelEqResponse output;
}

/// App-side EQ tools (UI U4): the computed response per channel (cached
/// here, never computed in a widget's build), A/B sets and the EQ
/// clipboard. No I/O: writes go through [Fleet.setBands].
class EqWorkbench extends ChangeNotifier {
  final Map<EqChannel, ChannelEqResponse> _responses = {};
  final Map<EqChannel, FirFilter?> _firOf = {};
  final Map<EqChannel, EqAb> _ab = {};
  EqClipboard? _clipboard;

  /// Response computations so far (tests prove the cache).
  int computations = 0;

  /// The read-back bands of [ch] (null before the first read).
  static List<FilterBand?> bandsOf(FleetDevice d, ChannelIo io, int ch) => [
    for (var s = 0; s < filterSlotCount; s++)
      d.value(DeviceParameter.filterBand(ch, io, s)) as FilterBand?,
  ];

  /// The computed response of a channel EQ from the device's read-back
  /// values, with the channel's bypass, delay and (outputs) polarity. With
  /// [preview] the given slots replace the read-back (a drag in progress);
  /// previews are not cached.
  ChannelEqResponse response(FleetDevice d, ChannelIo io, int ch, {Map<int, FilterBand>? preview}) {
    final bands = bandsOf(d, io, ch);
    if (preview != null) {
      for (final e in preview.entries) {
        bands[e.key] = e.value;
      }
    }
    final bypass = d.value(DeviceParameter.channelBypass(ch, io)) == true;
    final delay = (d.value(DeviceParameter.delay(ch, io)) as double?) ?? 0;
    final inverted = io == ChannelIo.output && d.value(DeviceParameter.polarity(ch)) == true;
    // Outputs: the FIR as last read (or verified after a load). A unit
    // impulse is pass-through and not drawn.
    final firFilter = io == ChannelIo.output ? d.firs[ch]?.filter : null;
    final fir = firFilter == null || firFilter.isUnitImpulse ? null : firFilter;
    final firActive = fir != null && d.value(DeviceParameter.firBypass(ch)) == false;
    final key = (host: d.host, io: io, channel: ch);
    final cached = preview == null ? _responses[key] : null;
    if (cached != null &&
        listEquals(cached.bands, bands) &&
        cached.bypassed == bypass &&
        cached.delayMs == delay &&
        cached.inverted == inverted &&
        identical(_firOf[key], fir) &&
        cached.firActive == firActive) {
      return cached;
    }
    computations++;
    final r = ChannelEqResponse.of(
      bands,
      bypassed: bypass,
      delayMs: delay,
      inverted: inverted,
      firTaps: fir?.taps,
      firActive: firActive,
    );
    if (preview == null) {
      _responses[key] = r;
      _firOf[key] = fir;
    }
    return r;
  }

  final Map<(EqChannel, String), ChannelEqResponse> _partials = {};

  /// The computed response of only [slots] of a channel (crossover page:
  /// HP + LP; PEQ page: bands 1–8), with the channel's bypass. Delay and
  /// polarity are left out: these pages show magnitude only. Cached like
  /// [response]; previews are not cached.
  ChannelEqResponse partial(
    FleetDevice d,
    ChannelIo io,
    int ch,
    Set<int> slots, {
    Map<int, FilterBand>? preview,
  }) {
    final all = bandsOf(d, io, ch);
    if (preview != null) {
      for (final e in preview.entries) {
        all[e.key] = e.value;
      }
    }
    final bands = [for (var s = 0; s < all.length; s++) slots.contains(s) ? all[s] : null];
    final bypass = d.value(DeviceParameter.channelBypass(ch, io)) == true;
    final key = ((host: d.host, io: io, channel: ch), (slots.toList()..sort()).join(','));
    final cached = preview == null ? _partials[key] : null;
    if (cached != null && listEquals(cached.bands, bands) && cached.bypassed == bypass) {
      return cached;
    }
    computations++;
    final r = ChannelEqResponse.of(bands, bypassed: bypass);
    if (preview == null) _partials[key] = r;
    return r;
  }

  final Expando<ChannelEqResponse> _firCurves = Expando('firCurve');

  /// The computed magnitude of [filter] alone (FIR panel, load dialog);
  /// cached per filter object.
  ChannelEqResponse firCurve(FirFilter filter) => _firCurves[filter] ??= () {
    computations++;
    return ChannelEqResponse.of(const [], firTaps: filter.taps, firActive: true);
  }();

  // -- A/B -------------------------------------------------------------------

  EqAb? ab(EqChannel key) => _ab[key];

  /// Starts A/B: B is a copy of A (the amp's current bands), A is active.
  void startAb(FleetDevice d, ChannelIo io, int ch) {
    final bands = _peqOf(d, io, ch);
    if (bands == null) return;
    _ab[(host: d.host, io: io, channel: ch)] = EqAb._(bands, true);
    notifyListeners();
  }

  /// Writes the inactive set to the amp (verified like every write) and
  /// keeps the amp's current set as the inactive one. Not click-free: the
  /// bands change one after the other.
  Future<ParameterWriteResult?> switchAb(Fleet fleet, FleetDevice d, ChannelIo io, int ch) async {
    final key = (host: d.host, io: io, channel: ch);
    final state = _ab[key];
    final current = _peqOf(d, io, ch);
    if (state == null || current == null) return null;
    final target = state.inactive;
    _ab[key] = EqAb._(current, !state.activeIsA);
    notifyListeners();
    final changes = <DeviceParameter, FilterBand>{
      for (final (i, s) in peqSlots.indexed)
        if (current[i] != target[i]) DeviceParameter.filterBand(ch, io, s): target[i],
    };
    if (changes.isEmpty) return null;
    return fleet.setBands(d.host, changes);
  }

  /// Ends A/B and keeps what the amp holds now.
  void keepAb(EqChannel key) {
    if (_ab.remove(key) != null) notifyListeners();
  }

  List<FilterBand>? _peqOf(FleetDevice d, ChannelIo io, int ch) {
    final all = bandsOf(d, io, ch);
    final out = [for (final s in peqSlots) all[s]];
    return out.any((b) => b == null) ? null : out.cast<FilterBand>();
  }

  // -- Copy / paste -----------------------------------------------------------

  EqClipboard? get clipboard => _clipboard;

  /// Copies the read-back bands of a channel. False if not all are known.
  bool copy(FleetDevice d, ChannelIo io, int ch, String source) {
    final all = bandsOf(d, io, ch);
    if (all.any((b) => b == null)) return false;
    _clipboard = EqClipboard(source: source, bands: all.cast<FilterBand>());
    notifyListeners();
    return true;
  }

  /// The bands a paste onto [ch] would write. HP/LP only with
  /// [includeHpLp] (a crossover is not copied by accident).
  /// [from] replaces the clipboard (an EQ file).
  EqPastePlan pastePlan(
    FleetDevice d,
    ChannelIo io,
    int ch, {
    required bool includeHpLp,
    EqClipboard? from,
  }) {
    final clip = from ?? _clipboard;
    if (clip == null) return EqPastePlan(const {});
    final now = bandsOf(d, io, ch);
    return EqPastePlan({
      for (var s = 0; s < filterSlotCount; s++)
        if ((includeHpLp || peqSlots.contains(s)) && now[s] != clip.bands[s])
          DeviceParameter.filterBand(ch, io, s): clip.bands[s],
    });
  }

  /// The bands a reset of the parametric bands would write: every band flat
  /// and off. [keep] stays (group bands, locked by a speaker preset), and
  /// so does the crossover: it protects the speaker.
  EqPastePlan resetPlan(FleetDevice d, ChannelIo io, int ch, {Set<int> keep = const {}}) {
    final now = bandsOf(d, io, ch);
    return EqPastePlan({
      for (final s in peqSlots)
        if (!keep.contains(s) && now[s] != null && now[s] != neutralPeqBand(s))
          DeviceParameter.filterBand(ch, io, s): neutralPeqBand(s),
    });
  }

  /// The phase is drawn over the level curve on the output pages (a view
  /// setting for all channels, kept while the app runs).
  bool get phaseOverlay => _phaseOverlay;
  bool _phaseOverlay = false;

  void setPhaseOverlay(bool on) {
    if (on == _phaseOverlay) return;
    _phaseOverlay = on;
    notifyListeners();
  }

  /// The curve fills the page and the list under it is folded into one row
  /// (a view setting for all channels, kept while the app runs).
  bool get largeGraph => _largeGraph;
  bool _largeGraph = false;

  void setLargeGraph(bool on) {
    if (on == _largeGraph) return;
    _largeGraph = on;
    notifyListeners();
  }

  // -- Compare (crossover view) --------------------------------------------

  final Map<EqChannel, EqChannel> _compare = {};
  final Set<EqChannel> _sumOn = {};
  final Map<EqChannel, (FrequencyResponse, FrequencyResponse, double, FrequencyResponse)> _sums =
      {};

  /// The output shown under [key]'s curve, or null.
  EqChannel? compareOf(EqChannel key) => _compare[key];

  /// Shows [other]'s curve under [key]'s (null: none). Set per channel and
  /// kept for the show session.
  void setCompare(EqChannel key, EqChannel? other) {
    if (other == null || other == key) {
      if (_compare.remove(key) == null) return;
      _sumOn.remove(key);
    } else {
      _compare[key] = other;
      _sumOn.add(key);
    }
    _sums.remove(key);
    notifyListeners();
  }

  /// The sum of [key] and its compared channel is drawn.
  bool sumOn(EqChannel key) => _sumOn.contains(key);

  void setSum(EqChannel key, bool on) {
    if (on == _sumOn.contains(key)) return;
    on ? _sumOn.add(key) : _sumOn.remove(key);
    notifyListeners();
  }

  // -- Whole signal path (DECISIONS 4b, R7) ------------------------------------

  final Map<EqChannel, (ChannelEqResponse, ChannelEqResponse?, OutputPath)> _paths = {};

  /// The whole path into output [ch] of [d] (DECISIONS 4b, decided
  /// 2026-12-13): the feeding input's Weiche + PEQ (with its bypass and
  /// delay), the matrix level, then the output's own filters, FIR, delay
  /// and polarity ([own]: the output response, a drag preview included).
  /// Several inputs mixed into one output: the loudest route (input level +
  /// matrix level) is used and named. No input routed: the output alone.
  OutputPath path(FleetDevice d, int ch, {ChannelEqResponse? own}) {
    final out = own ?? response(d, ChannelIo.output, ch);
    final feeding = [
      for (var i = 0; i < PresetV118.channelCount; i++)
        if (d.value(DeviceParameter.matrixMute(ch, i)) == false) i,
    ];
    int? best;
    double? bestLevel;
    for (final i in feeding) {
      final g = d.value(DeviceParameter.matrixGain(ch, i)) as double?;
      final v = d.volume(i, ChannelIo.input);
      if (g == null || v == null) continue;
      if (bestLevel == null || v + g > bestLevel) {
        best = i;
        bestLevel = v + g;
      }
    }
    final input = best == null ? null : response(d, ChannelIo.input, best);
    final outLevel = d.volume(ch, ChannelIo.output);
    final level = outLevel == null ? null : outLevel + (bestLevel ?? 0);
    final key = (host: d.host, io: ChannelIo.output, channel: ch);
    final c = _paths[key];
    if (c != null &&
        identical(c.$1, out) &&
        identical(c.$2, input) &&
        c.$3.input == best &&
        c.$3.levelDb == level &&
        c.$3.inputCount == feeding.length) {
      return c.$3;
    }
    if (input != null) computations++;
    final p = OutputPath(
      input: best,
      inputCount: feeding.length,
      total: input == null ? out.total : FrequencyResponse.series([input.total, out.total]),
      levelDb: level,
      firLatencyMs: out.firLatencyMs,
      output: out,
    );
    _paths[key] = (out, input, p);
    return p;
  }

  /// The compare view of output [ch] of [d] (its response [own], a drag
  /// preview included) against output [och] of [od], both as whole paths
  /// ([path]): the other path with its level relative to this one, and
  /// (when [withSum]) the electrical sum of both. Output and matrix levels,
  /// input and output filters, delay, polarity and FIR are included;
  /// speakers and room are not. Null while levels are unknown.
  ({OutputPath own, OutputPath other, double otherLevelDb, FrequencyResponse? sum})? compareView(
    FleetDevice d,
    int ch,
    FleetDevice od,
    int och, {
    required ChannelEqResponse own,
    required bool withSum,
  }) {
    final a = path(d, ch, own: own);
    final b = path(od, och);
    final la = a.levelDb, lb = b.levelDb;
    if (la == null || lb == null) return null;
    final rel = lb - la;
    FrequencyResponse? sum;
    if (withSum) {
      final key = (host: d.host, io: ChannelIo.output, channel: ch);
      final c = _sums[key];
      if (c != null && identical(c.$1, a.total) && identical(c.$2, b.total) && c.$3 == rel) {
        sum = c.$4;
      } else {
        computations++;
        sum = FrequencyResponse.sum([
          (response: a.total, levelDb: 0, extraDelayMs: a.firLatencyMs),
          (response: b.total, levelDb: rel, extraDelayMs: b.firLatencyMs),
        ]);
        _sums[key] = (a.total, b.total, rel, sum);
      }
    }
    return (own: a, other: b, otherLevelDb: rel, sum: sum);
  }

  /// Forgets everything of a closed show.
  void clear() {
    _responses.clear();
    _partials.clear();
    _firOf.clear();
    _ab.clear();
    _clipboard = null;
    _compare.clear();
    _sumOn.clear();
    _sums.clear();
    _paths.clear();
    notifyListeners();
  }
}
