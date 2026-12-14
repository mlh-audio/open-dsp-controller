import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Horizontal level meter (spec 11.1, addendum 9). [level] is linear with
/// 1.0 = the device's indicator threshold; the bar shows 0..[maxLevel].
/// Flat fill (design v4 sheet ds2): green up to the threshold, `deviating`
/// above it, `error` on [clip]; a peak marker holds the highest of the last updates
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
        : t.ok;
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
              track: t.bgWell,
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
  final double? threshold;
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
    canvas.drawRect(filled, Paint()..color = fill);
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
    final th = threshold;
    if (th != null) {
      final x = size.width * th;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = mark
          ..strokeWidth = 1,
      );
    }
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

/// Signal meter on a dBFS scale (design v4 overview, DECISIONS 2 and the
/// global scale rule): −48 … 0 dBFS, linear in dB, with a peak marker and
/// no fixed threshold line (the indicator threshold is a per-amp factory
/// value). The scale is derived ([ChannelTelemetry.signalDbfs]); the
/// column header carries the violet "?".
class DbfsMeter extends StatefulWidget {
  const DbfsMeter({
    super.key,
    required this.dbfs,
    required this.semanticsLabel,
    this.stale = false,
    this.clip = false,
    this.height = 6,
  });

  /// Level in dBFS; null = no value.
  final double? dbfs;
  final String semanticsLabel;
  final bool stale;
  final bool clip;
  final double height;

  static const double floorDb = -48;

  /// Labelled marks of the scale.
  static const List<double> marks = [-24, -12, 0];

  /// Position 0 … 1 of [db] on the meter.
  static double position(double db) => ((db - floorDb) / -floorDb).clamp(0.0, 1.0);

  @override
  State<DbfsMeter> createState() => _DbfsMeterState();
}

class _DbfsMeterState extends State<DbfsMeter> {
  double _peak = 0;
  int _age = 0;

  double get _value => widget.dbfs == null ? 0 : DbfsMeter.position(widget.dbfs!);

  @override
  void initState() {
    super.initState();
    _peak = _value;
  }

  @override
  void didUpdateWidget(DbfsMeter old) {
    super.didUpdateWidget(old);
    if (widget.dbfs == old.dbfs) return;
    final v = _value;
    if (v >= _peak || ++_age > LevelMeter.peakHoldUpdates) {
      _peak = v;
      _age = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final w = widget;
    final fill = w.stale ? t.offline : (w.clip ? t.error : t.ok);
    return Semantics(
      label: w.semanticsLabel,
      value: w.dbfs == null || w.stale || w.dbfs!.isInfinite
          ? null
          : '${w.dbfs!.toStringAsFixed(0)} dBFS',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: SizedBox(
          height: w.height + 4,
          child: CustomPaint(
            painter: _MeterPainter(
              value: _value,
              peak: w.stale || w.dbfs == null ? null : _peak,
              barHeight: w.height,
              threshold: null,
              fill: fill,
              track: t.bgWell,
              edge: t.borderHairline,
              mark: t.textTertiary,
              peakColor: w.clip ? fill : t.textPrimary,
              hatch: w.stale ? t.textSecondary.withValues(alpha: 0.35) : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// The clip box next to a meter: red and filled while the amp reports
/// clip, an empty well otherwise (shape + colour, with a tooltip word).
class ClipBox extends StatelessWidget {
  const ClipBox({super.key, required this.clip, required this.label, this.size = 10});

  final bool clip;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      label: clip ? label : null,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: clip ? t.error : t.bgWell,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: clip ? t.error : t.borderHairline),
          ),
        ),
      ),
    );
  }
}
