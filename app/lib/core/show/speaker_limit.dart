part of 'show_file.dart';

/// How a loudspeaker data sheet states its power handling.
enum PowerRating {
  /// Continuous power (AES / RMS): the base of the limiter thresholds.
  continuous,

  /// Program power, by convention twice the continuous power.
  program,

  /// Peak power, by convention four times the continuous power.
  peak;

  /// Divisor that turns this rating into continuous power.
  double get toContinuous => switch (this) {
    continuous => 1,
    program => 2,
    peak => 4,
  };
}

/// The loudspeaker limit of one output (design v4, DECISIONS 4f): the
/// highest limiter thresholds the connected speaker tolerates, from the
/// calculator or a speaker preset. App-side only (the amp does not know
/// it). The limiter page draws it as a white marker; raising a threshold
/// above it asks first.
class SpeakerLimit {
  const SpeakerLimit({
    required this.rmsVrms,
    required this.peakVp,
    this.watts,
    this.ohms,
    this.rating,
  });

  /// Peak threshold = RMS threshold × this (sine crest factor, √2 rounded;
  /// decided 2026-12-14).
  static const double peakFactor = 1.41;

  /// Impedances the calculator offers.
  static const List<int> impedances = [2, 4, 8, 16];

  /// From a data sheet: [watts] at [ohms] with its [rating]. The power is
  /// turned into continuous power first; Vrms = √(P · R), Vp = Vrms × 1.41.
  factory SpeakerLimit.fromPower(double watts, int ohms, PowerRating rating) {
    final continuous = watts / rating.toContinuous;
    final vrms = _round1(math.sqrt(continuous * ohms));
    return SpeakerLimit(
      rmsVrms: vrms,
      peakVp: _round1(vrms * peakFactor),
      watts: watts,
      ohms: ohms,
      rating: rating,
    );
  }

  /// A limit from limiter thresholds alone (a speaker preset without its
  /// own limit).
  factory SpeakerLimit.fromLimiter(SpeakerLimiter l) =>
      SpeakerLimit(rmsVrms: l.rmsThresholdVrms, peakVp: l.peakThresholdVp);

  static double _round1(double v) => (v * 10).roundToDouble() / 10;

  /// Continuous power that [vrms] drives into [ohms].
  static double powerAt(double vrms, num ohms) => vrms * vrms / ohms;

  final double rmsVrms;
  final double peakVp;

  /// Data sheet values the limit was calculated from, when it was.
  final double? watts;
  final int? ohms;
  final PowerRating? rating;

  Map<String, Object?> toJson() => {
    'rmsVrms': rmsVrms,
    'peakVp': peakVp,
    if (watts != null) 'watts': watts,
    if (ohms != null) 'ohms': ohms,
    if (rating != null) 'rating': rating!.name,
  };

  factory SpeakerLimit.fromJson(Object? json, String what) {
    final m = _map(json, what);
    double volts(String k) {
      final v = m[k];
      if (v is! num || !v.isFinite || v <= 0 || v > 1000) {
        throw ShowFormatException('$what: invalid $k "$v"');
      }
      return v.toDouble();
    }

    final w = m['watts'], o = m['ohms'], r = m['rating'];
    if (w != null && (w is! num || !w.isFinite || w <= 0)) {
      throw ShowFormatException('$what: invalid watts "$w"');
    }
    if (o != null && (o is! int || o <= 0 || o > 1000)) {
      throw ShowFormatException('$what: invalid ohms "$o"');
    }
    final rating = r == null ? null : PowerRating.values.where((x) => x.name == r).firstOrNull;
    if (r != null && rating == null) throw ShowFormatException('$what: invalid rating "$r"');
    return SpeakerLimit(
      rmsVrms: volts('rmsVrms'),
      peakVp: volts('peakVp'),
      watts: (w as num?)?.toDouble(),
      ohms: o as int?,
      rating: rating,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SpeakerLimit &&
      other.rmsVrms == rmsVrms &&
      other.peakVp == peakVp &&
      other.watts == watts &&
      other.ohms == ohms &&
      other.rating == rating;

  @override
  int get hashCode => Object.hash(rmsVrms, peakVp, watts, ohms, rating);

  @override
  String toString() => 'SpeakerLimit($rmsVrms Vrms, $peakVp Vp)';
}
