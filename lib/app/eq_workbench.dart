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
  EqPastePlan pastePlan(FleetDevice d, ChannelIo io, int ch, {required bool includeHpLp}) {
    final clip = _clipboard;
    if (clip == null) return EqPastePlan(const {});
    final now = bandsOf(d, io, ch);
    return EqPastePlan({
      for (var s = 0; s < filterSlotCount; s++)
        if ((includeHpLp || peqSlots.contains(s)) && now[s] != clip.bands[s])
          DeviceParameter.filterBand(ch, io, s): clip.bands[s],
    });
  }

  /// Forgets everything of a closed show.
  // -- Compare (crossover view) --------------------------------------------

  final Map<EqChannel, EqChannel> _compare = {};
  final Set<EqChannel> _sumOn = {};
  final Map<EqChannel, (ChannelEqResponse, ChannelEqResponse, double, double, FrequencyResponse)>
  _sums = {};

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

  /// The computed compare view of output [ch] of [d] (its response [own],
  /// a drag preview included) against output [och] of [od]: the other curve with its level relative to this channel, and
  /// (when [withSum]) the electrical sum of both, also relative to this
  /// channel's level. Output level, delay, polarity and FIR are included;
  /// input EQ, matrix, speakers and room are not. Null while values are
  /// unknown.
  ({ChannelEqResponse other, double otherLevelDb, FrequencyResponse? sum})? compareView(
    FleetDevice d,
    int ch,
    FleetDevice od,
    int och, {
    required ChannelEqResponse own,
    required bool withSum,
  }) {
    final a = own;
    final b = response(od, ChannelIo.output, och);
    final la = d.volume(ch, ChannelIo.output);
    final lb = od.volume(och, ChannelIo.output);
    if (la == null || lb == null) return null;
    final rel = lb - la;
    FrequencyResponse? sum;
    if (withSum) {
      final key = (host: d.host, io: ChannelIo.output, channel: ch);
      final c = _sums[key];
      if (c != null && identical(c.$1, a) && identical(c.$2, b) && c.$3 == la && c.$4 == lb) {
        sum = c.$5;
      } else {
        computations++;
        sum = FrequencyResponse.sum([
          (response: a.total, levelDb: 0, extraDelayMs: a.firLatencyMs),
          (response: b.total, levelDb: rel, extraDelayMs: b.firLatencyMs),
        ]);
        _sums[key] = (a, b, la, lb, sum);
      }
    }
    return (other: b, otherLevelDb: rel, sum: sum);
  }

  void clear() {
    _responses.clear();
    _partials.clear();
    _firOf.clear();
    _ab.clear();
    _clipboard = null;
    _compare.clear();
    _sumOn.clear();
    _sums.clear();
    notifyListeners();
  }
}
