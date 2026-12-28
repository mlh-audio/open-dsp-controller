import 'package:material_ui/material_ui.dart';

import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'inset_slider_track.dart';

/// Mixer-style taper over the channel level range −80..+12 dB (design v4
/// global rules: "fader −80..+12 dB with fader taper"): fine near 0 dB,
/// coarse at the bottom. Fader position 0..1 per dB value, piecewise linear
/// between these points.
abstract final class FaderTaper {
  static const List<(double db, double pos)> points = [
    (-80, 0),
    (-60, 0.08),
    (-40, 0.2),
    (-30, 0.3),
    (-20, 0.45),
    (-10, 0.64),
    (0, 0.85),
    (12, 1),
  ];

  /// Labelled marks under a horizontal fader (mockup mac_30 / mac_34).
  static const List<double> marks = [-80, -20, -10, 0, 12];

  static double posOf(double db) {
    final d = db.clamp(points.first.$1, points.last.$1);
    for (var i = 1; i < points.length; i++) {
      final (d0, p0) = points[i - 1];
      final (d1, p1) = points[i];
      if (d <= d1) return p0 + (d - d0) / (d1 - d0) * (p1 - p0);
    }
    return 1;
  }

  static double dbOf(double pos) {
    final p = pos.clamp(0.0, 1.0);
    for (var i = 1; i < points.length; i++) {
      final (d0, p0) = points[i - 1];
      final (d1, p1) = points[i];
      if (p <= p1) return d0 + (p - p0) / (p1 - p0) * (d1 - d0);
    }
    return points.last.$1;
  }
}

/// `−80 dB`, `−20`, `0`, `+12`: the scale text of a level mark.
String levelMarkText(double db, {bool unit = false}) {
  final n = db.round();
  final s = n > 0 ? '+$n' : (n < 0 ? '−${-n}' : '0');
  return unit ? '$s dB' : s;
}

/// Horizontal level fader with the taper of [FaderTaper] and a labelled dB
/// scale under it (design v4: every level control has a scale with unit).
/// Drags in 0.5 dB steps and reports once when the drag ends, so one drag
/// is one write and one undo step.
class LevelFader extends StatefulWidget {
  const LevelFader({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.semanticsLabel,
    required this.onChanged,
    this.enabled = true,
    this.width,
  });

  /// Read-back value in dB (null: unknown, the fader rests at the bottom).
  final double? value;
  final double min;
  final double max;
  final String semanticsLabel;
  final ValueChanged<double> onChanged;
  final bool enabled;

  /// Fixed width; null fills the width it gets (inside a bounded parent).
  final double? width;

  @override
  State<LevelFader> createState() => _LevelFaderState();
}

class _LevelFaderState extends State<LevelFader> {
  /// The slider's own padding: the thumb centre never reaches the ends.
  static const double _inset = 10;

  /// Position (0..1) while dragging.
  double? _drag;

  double _snap(double pos) {
    final db = (FaderTaper.dbOf(pos) * 2).round() / 2;
    return db.clamp(widget.min, widget.max);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final w = widget;
    final usable = w.enabled && w.value != null;
    final pos = _drag ?? FaderTaper.posOf(w.value ?? w.min);
    final shown = _drag == null ? w.value : _snap(_drag!);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Semantics(
      label: w.semanticsLabel,
      value: shown == null ? '–' : '${formatNumber(shown, locale, decimals: 1)} dB',
      excludeSemantics: true,
      slider: true,
      child: SizedBox(
        width: w.width,
        height: 40,
        child: LayoutBuilder(
          builder: (context, box) => _track(context, t, box.maxWidth, pos, usable),
        ),
      ),
    );
  }

  Widget _track(BuildContext context, AppTokens t, double width, double pos, bool usable) {
    final w = widget;
    const inset = _inset;
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 26,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
              padding: EdgeInsets.zero,
              trackShape: const InsetSliderTrack(inset),
            ),
            child: Slider(
              value: pos.clamp(0.0, 1.0),
              onChanged: usable ? (v) => setState(() => _drag = v) : null,
              onChangeEnd: usable
                  ? (v) {
                      final db = _snap(v);
                      setState(() => _drag = null);
                      if (db != w.value) w.onChanged(db);
                    }
                  : null,
            ),
          ),
        ),
        for (final m in FaderTaper.marks)
          if (m >= w.min && m <= w.max)
            Positioned(
              top: 26,
              left: m == FaderTaper.marks.first
                  ? inset - 4
                  : inset + FaderTaper.posOf(m) * (width - 2 * inset) - 20,
              width: m == FaderTaper.marks.first ? 48 : 40,
              child: Text(
                levelMarkText(m, unit: m == FaderTaper.marks.first),
                textAlign: m == FaderTaper.marks.first ? TextAlign.left : TextAlign.center,
                style: AppText.label.copyWith(
                  fontSize: 10,
                  color: t.textTertiary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                maxLines: 1,
                overflow: TextOverflow.visible,
                softWrap: false,
              ),
            ),
      ],
    );
  }
}

/// Linear slider with a labelled scale under it (design v4: every level
/// control shows its scale with the unit at the first mark), e.g. the gate
/// threshold −100..0 dB. Snaps to [step]; reports once when the drag ends,
/// so one drag is one write and one undo step.
class ScaleSlider extends StatefulWidget {
  const ScaleSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.marks,
    required this.unit,
    required this.semanticsLabel,
    required this.onChanged,
    this.step = 1,
    this.decimals = 0,
    this.enabled = true,
    this.width,
  });

  /// Read-back value (null: unknown, the thumb rests at [min]).
  final double? value;
  final double min;
  final double max;

  /// Labelled values; the unit is written after the last one.
  final List<double> marks;
  final String unit;
  final String semanticsLabel;
  final ValueChanged<double> onChanged;
  final double step;
  final int decimals;
  final bool enabled;

  /// Fixed width; null fills the width it gets (inside a bounded parent).
  final double? width;

  @override
  State<ScaleSlider> createState() => _ScaleSliderState();
}

class _ScaleSliderState extends State<ScaleSlider> {
  static const double _inset = 10;
  double? _drag;

  double _snap(double v) => ((v / widget.step).round() * widget.step).clamp(widget.min, widget.max);

  double _pos(double v) => ((v - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  String _mark(double v) {
    final n = v.round();
    return n < 0 ? '−${-n}' : '$n';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final w = widget;
    final usable = w.enabled && w.value != null;
    final shown = _drag ?? w.value;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Semantics(
      label: w.semanticsLabel,
      value: shown == null ? '–' : '${formatNumber(shown, locale, decimals: w.decimals)} ${w.unit}',
      excludeSemantics: true,
      slider: true,
      child: SizedBox(
        width: w.width,
        height: 40,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 26,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                      padding: EdgeInsets.zero,
                      trackShape: const InsetSliderTrack(_inset),
                    ),
                    child: Slider(
                      value: _pos(shown ?? w.min),
                      onChanged: usable
                          ? (p) => setState(() => _drag = _snap(w.min + p * (w.max - w.min)))
                          : null,
                      onChangeEnd: usable
                          ? (p) {
                              final v = _snap(w.min + p * (w.max - w.min));
                              setState(() => _drag = null);
                              if (v != w.value) w.onChanged(v);
                            }
                          : null,
                    ),
                  ),
                ),
                for (final (i, m) in w.marks.indexed)
                  Positioned(
                    top: 26,
                    left: _inset + _pos(m) * (width - 2 * _inset) - 24,
                    width: 48,
                    child: Text(
                      i == w.marks.length - 1 ? '${_mark(m)} ${w.unit}' : _mark(m),
                      textAlign: TextAlign.center,
                      style: AppText.label.copyWith(
                        fontSize: 10,
                        color: t.textTertiary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.visible,
                      softWrap: false,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
