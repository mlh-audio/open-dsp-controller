import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Horizontal level meter (section 11.1). [level] is linear with 1.0 = the
/// device's indicator threshold; the bar shows 0..[maxLevel]. Neutral fill
/// up to the threshold, `deviating` above it, `error` on [clip]. When
/// [stale] the bar is greyed and hatched so it never looks live. Meters are
/// not announced live to screen readers (section 12).
class LevelMeter extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final value = ((level ?? 0) / maxLevel).clamp(0.0, 1.0);
    final over = (level ?? 0) > 1.0;
    final fill = stale
        ? t.offline
        : clip
        ? t.error
        : over
        ? t.deviating
        : t.textSecondary;
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: CustomPaint(
          painter: _MeterPainter(
            value: value,
            threshold: 1.0 / maxLevel,
            fill: fill,
            track: t.bgElevated,
            mark: t.borderStrong,
            hatch: stale ? t.textSecondary.withValues(alpha: 0.35) : null,
          ),
        ),
      ),
    );
  }
}

class _MeterPainter extends CustomPainter {
  _MeterPainter({
    required this.value,
    required this.threshold,
    required this.fill,
    required this.track,
    required this.mark,
    this.hatch,
  });

  final double value;
  final double threshold;
  final Color fill;
  final Color track;
  final Color mark;
  final Color? hatch;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    canvas.drawRRect(r, Paint()..color = track);
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width * value, size.height), Paint()..color = fill);
    final h = hatch;
    if (h != null) {
      final p = Paint()
        ..color = h
        ..strokeWidth = 1;
      for (var x = -size.height; x < size.width; x += 4) {
        canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
      }
    }
    canvas.restore();
    final x = size.width * threshold;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()..color = mark);
  }

  @override
  bool shouldRepaint(_MeterPainter old) =>
      old.value != value || old.fill != fill || old.hatch != hatch || old.track != track;
}
