import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Horizontal level meter (spec 11.1, addendum 9). [level] is linear with
/// 1.0 = the device's indicator threshold; the bar shows 0..[maxLevel].
/// Gradient fill, neutral up to the threshold, `deviating` above it,
/// `error` on [clip]; a peak marker holds the highest of the last updates
/// and a threshold mark crosses the bar. When [stale] the bar is greyed and
/// hatched so it never looks live. Meters are never animated and not
/// announced live to screen readers (section 12).
class LevelMeter extends StatefulWidget {
  const LevelMeter({
    super.key,
    required this.level,
    required this.semanticsLabel,
    this.stale = false,
    this.clip = false,
    this.maxLevel = 1.5,
    this.height = 6,
  });

  final double? level;
  final String semanticsLabel;
  final bool stale;
  final bool clip;
  final double maxLevel;
  final double height;

  /// Updates the peak marker holds a lower level before it falls back
  /// (counted in updates, not time: no timer, deterministic in tests).
  static const int peakHoldUpdates = 8;

  @override
  State<LevelMeter> createState() => _LevelMeterState();
}

class _LevelMeterState extends State<LevelMeter> {
  double _peak = 0;
  int _age = 0;

  @override
  void initState() {
    super.initState();
    _peak = widget.level ?? 0;
  }

  @override
  void didUpdateWidget(LevelMeter old) {
    super.didUpdateWidget(old);
    final l = widget.level ?? 0;
    if (widget.level == old.level) return;
    if (l >= _peak || ++_age > LevelMeter.peakHoldUpdates) {
      _peak = l;
      _age = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final w = widget;
    final value = ((w.level ?? 0) / w.maxLevel).clamp(0.0, 1.0);
    final peak = w.stale || w.level == null ? null : (_peak / w.maxLevel).clamp(0.0, 1.0);
    final over = (w.level ?? 0) > 1.0;
    final fill = w.stale
        ? t.offline
        : w.clip
        ? t.error
        : over
        ? t.deviating
        : t.textSecondary;
    return Semantics(
      label: w.semanticsLabel,
      excludeSemantics: true,
      // Own layer: a meter repaints at heartbeat rate without repainting
      // the row around it.
      child: RepaintBoundary(
        child: SizedBox(
          height: w.height + 4,
          child: CustomPaint(
            painter: _MeterPainter(
              value: value,
              peak: peak,
              barHeight: w.height,
              threshold: 1.0 / w.maxLevel,
              fill: fill,
              track: t.bgCanvas,
              edge: t.borderHairline,
              mark: t.textTertiary,
              peakColor: over || w.clip ? fill : t.textPrimary,
              hatch: w.stale ? t.textSecondary.withValues(alpha: 0.35) : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _MeterPainter extends CustomPainter {
  _MeterPainter({
    required this.value,
    required this.peak,
    required this.barHeight,
    required this.threshold,
    required this.fill,
    required this.track,
    required this.edge,
    required this.mark,
    required this.peakColor,
    this.hatch,
  });

  final double value;
  final double? peak;
  final double barHeight;
  final double threshold;
  final Color fill;
  final Color track;
  final Color edge;
  final Color mark;
  final Color peakColor;
  final Color? hatch;

  @override
  void paint(Canvas canvas, Size size) {
    final top = (size.height - barHeight) / 2;
    final bar = Rect.fromLTWH(0, top, size.width, barHeight);
    final r = RRect.fromRectAndRadius(bar, Radius.circular(barHeight / 2));
    canvas.drawRRect(r, Paint()..color = track);
    canvas.drawRRect(
      r,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke,
    );
    canvas.save();
    canvas.clipRRect(r);
    final filled = Rect.fromLTWH(0, top, size.width * value, barHeight);
    canvas.drawRect(
      filled,
      Paint()
        ..shader = LinearGradient(colors: [fill.withValues(alpha: 0.35), fill])
            .createShader(Rect.fromLTWH(0, top, size.width, barHeight)),
    );
    final h = hatch;
    if (h != null) {
      final p = Paint()
        ..color = h
        ..strokeWidth = 1;
      for (var x = -barHeight; x < size.width; x += 4) {
        canvas.drawLine(Offset(x, top + barHeight), Offset(x + barHeight, top), p);
      }
    }
    canvas.restore();
    // Threshold mark: taller than the bar.
    final x = size.width * threshold;
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, size.height),
      Paint()
        ..color = mark
        ..strokeWidth = 1,
    );
    final pk = peak;
    if (pk != null && pk > 0.01) {
      final px = (size.width * pk).clamp(1.0, size.width - 1);
      canvas.drawLine(
        Offset(px, top - 1),
        Offset(px, top + barHeight + 1),
        Paint()
          ..color = peakColor
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_MeterPainter old) =>
      old.value != value ||
      old.peak != peak ||
      old.fill != fill ||
      old.hatch != hatch ||
      old.track != track ||
      old.peakColor != peakColor;
}
