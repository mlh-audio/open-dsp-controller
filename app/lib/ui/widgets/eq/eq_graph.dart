import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../keys.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';

/// Coordinates of the EQ graph: logarithmic frequency on x, dB on y. Tests
/// use it to find the handles (they are painted, not widgets).
class EqGeometry {
  const EqGeometry(
    this.size, {
    this.fMin = 20,
    this.fMax = 20000,
    this.dbRange = 12,
    double? dbTop,
    this.padding = const EdgeInsets.fromLTRB(left, top, right, bottom),
  }) : dbTop = dbTop ?? dbRange;

  /// Room for the dB labels left and the frequency labels below.
  static const double left = 34;
  static const double right = 8;
  static const double top = 10;
  static const double bottom = 22;

  /// Padding with room for the phase axis on the right.
  static const EdgeInsets phasePadding = EdgeInsets.fromLTRB(left, top, 40, bottom);

  final Size size;
  final double fMin;
  final double fMax;

  /// The axis runs from −[dbRange] to +[dbTop] (symmetric by default;
  /// the crossover page uses −30 … +6 dB).
  final double dbRange;
  final double dbTop;
  final EdgeInsets padding;

  Rect get plot => padding.deflateRect(Offset.zero & size);

  double xOf(double hz) {
    final p = plot;
    final t = (math.log(hz) - math.log(fMin)) / (math.log(fMax) - math.log(fMin));
    return p.left + t * p.width;
  }

  double fOf(double x) {
    final p = plot;
    final t = (x - p.left) / p.width;
    return math.exp(math.log(fMin) + t * (math.log(fMax) - math.log(fMin)));
  }

  double yOf(double db) {
    final p = plot;
    return p.top + (dbTop - db) / (dbTop + dbRange) * p.height;
  }

  double dbOf(double y) {
    final p = plot;
    return dbTop - (y - p.top) / p.height * (dbTop + dbRange);
  }

  /// Where the handle of [slot] sits: parametric bands with gain at their
  /// gain, every other band on the computed curve at its frequency.
  /// [on] is the curve the handles sit on when the graph draws another
  /// one than the channel total (crossover or PEQ page).
  Offset handle(int slot, FilterBand band, ChannelEqResponse r, {FrequencyResponse? on}) {
    final db = slot != highPassSlot && slot != lowPassSlot && _usesGain(band)
        ? band.gainDb
        : (on ?? r.total).magnitudeAt(band.freqHz);
    final p = plot;
    return Offset(xOf(band.freqHz).clamp(p.left, p.right), yOf(db).clamp(p.top + 9, p.bottom - 9));
  }

  static bool _usesGain(FilterBand b) => PeqType.fromCode(b.type)?.usesGain ?? false;
}

/// Callbacks of the graph. All values are what the user asks for; the
/// editor sends them and shows the read-back.
class EqGraphCallbacks {
  const EqGraphCallbacks({
    required this.onSelect,
    required this.onDrag,
    required this.onDragEnd,
    required this.onQ,
    required this.onEditValues,
    required this.onZoom,
  });

  final ValueChanged<int> onSelect;

  /// A drag moved [slot] to [band] (preview; sent rate-limited).
  final void Function(int slot, FilterBand band) onDrag;
  final ValueChanged<int> onDragEnd;

  /// Scroll on a handle (or the selected band) changed Q.
  final void Function(int slot, FilterBand band) onQ;
  final ValueChanged<int> onEditValues;

  /// Ctrl/Cmd + scroll: new frequency window.
  final void Function(double fMin, double fMax) onZoom;
}

/// The response graph (spec 5.3, addendum 9): grid, the computed curve
/// as one accent line, the single bands faintly, numbered handles.
/// Drag = frequency + gain, scroll or pinch = Q, Shift = fine, double-click
/// = values,
/// Ctrl/Cmd + scroll = frequency zoom.
class EqGraph extends StatefulWidget {
  const EqGraph({
    super.key,
    required this.response,
    required this.bands,
    required this.selected,
    required this.states,
    required this.callbacks,
    required this.semanticLabel,
    required this.formatCursor,
    this.fMin = 20,
    this.fMax = 20000,
    this.dbRange = 12,
    this.enabled = true,
    this.height = 300,
    this.groupSlots = const {},
    this.compare,
    this.compareLevelDb = 0,
    this.sum,
    this.slots,
    this.main,
    this.backdrop,
    this.backdropDashed = false,
    this.dbTop,
    this.phase,
  });

  /// Slots with handles and faint single curves; null = all ten. The
  /// crossover page shows HP/LP only, the PEQ page bands 1–8 (R6b).
  final Set<int>? slots;

  /// The accent curve instead of the channel total (crossover alone, PEQ
  /// alone); the handles sit on it.
  final FrequencyResponse? main;

  /// A context curve under [main], faint: solid (whole channel on the
  /// crossover page) or [backdropDashed] (crossover on the PEQ page).
  final FrequencyResponse? backdrop;
  final bool backdropDashed;

  /// Top of the dB axis (default +[dbRange]).
  final double? dbTop;

  /// Phase drawn over the level curves, with its own axis (±180°) on the
  /// right; null = no phase and no axis.
  final FrequencyResponse? phase;

  /// Slots owned by the channel's group: their handles get the group colour.
  final Set<int> groupSlots;

  /// Another output drawn dashed under this curve (crossover view), its
  /// level relative to this channel, and the computed sum of both.
  final FrequencyResponse? compare;
  final double compareLevelDb;
  final FrequencyResponse? sum;

  final ChannelEqResponse response;

  /// Bands as drawn (read-back plus the drag in progress).
  final List<FilterBand?> bands;
  final int selected;
  final List<ParameterSyncState> states;
  final EqGraphCallbacks callbacks;
  final String semanticLabel;

  /// Cursor read-out text for a frequency and a computed level.
  final String Function(double hz, double db) formatCursor;
  final double fMin;
  final double fMax;
  final double dbRange;
  final bool enabled;
  final double height;

  @override
  State<EqGraph> createState() => _EqGraphState();
}

EdgeInsets _paddingFor(FrequencyResponse? phase) =>
    phase == null ? const EqGeometry(Size.zero).padding : EqGeometry.phasePadding;

class _EqGraphState extends State<EqGraph> {
  static const FilterLimits _limits = FilterLimits();

  int? _drag;
  FilterBand? _dragStart;
  Offset? _dragOrigin;
  Offset? _hover;

  EqGeometry _geo(Size size) => EqGeometry(
    size,
    fMin: widget.fMin,
    fMax: widget.fMax,
    dbRange: widget.dbRange,
    dbTop: widget.dbTop,
    padding: _paddingFor(widget.phase),
  );

  bool _shown(int s) => widget.slots?.contains(s) ?? true;

  int? _hit(Offset pos, Size size) {
    final g = _geo(size);
    int? best;
    var bestD = 22.0;
    // Selected band first, then the others (later bands on top).
    final order = [widget.selected, for (var s = filterSlotCount - 1; s >= 0; s--) s];
    for (final s in order) {
      final b = widget.bands[s];
      if (b == null || !b.enabled || !_shown(s)) continue;
      final d = (g.handle(s, b, widget.response, on: widget.main) - pos).distance;
      if (d < bestD) {
        bestD = d;
        best = s;
      }
    }
    return best;
  }

  static bool get _fine => HardwareKeyboard.instance.isShiftPressed;
  static bool get _zoomKey =>
      HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;

  bool _pinch = false;

  void _panStart(ScaleStartDetails d, Size size) {
    final s = _hit(d.localFocalPoint, size) ?? (d.pointerCount >= 2 ? widget.selected : null);
    if (s == null) return;
    widget.callbacks.onSelect(s);
    setState(() {
      _drag = s;
      _dragStart = widget.bands[s];
      _dragOrigin = d.localFocalPoint;
      _pinch = false;
    });
  }

  void _panUpdate(ScaleUpdateDetails d, Size size) {
    final s = _drag, start = _dragStart, origin = _dragOrigin;
    if (s == null || start == null || origin == null) return;
    // Two fingers: pinch = Q (parametric bands only, spec 5.3).
    if (d.pointerCount >= 2 || _pinch) {
      _pinch = true;
      if (s == highPassSlot || s == lowPassSlot || d.scale == 1) return;
      final q = (start.q * d.scale).clamp(_limits.minQ, _limits.maxQFor(s, start.type));
      widget.callbacks.onDrag(s, _limits.edit(start, s, q: _round(q, 0.01)));
      return;
    }
    final g = _geo(size);
    final fine = _fine ? 0.1 : 1.0;
    final dx = (d.localFocalPoint.dx - origin.dx) * fine;
    final dy = (d.localFocalPoint.dy - origin.dy) * fine;
    final f = g.fOf(g.xOf(start.freqHz) + dx).clamp(_limits.minFreqHz, _limits.maxFreqHz);
    double? gain;
    if (s != highPassSlot &&
        s != lowPassSlot &&
        (PeqType.fromCode(start.type)?.usesGain ?? false)) {
      gain = _round(
        g.dbOf(g.yOf(start.gainDb) + dy).clamp(_limits.minGainDb, _limits.maxGainDb),
        0.1,
      );
    }
    widget.callbacks.onDrag(s, _limits.edit(start, s, gainDb: gain, freqHz: _roundFreq(f)));
  }

  void _panEnd() {
    final s = _drag;
    setState(() {
      _drag = null;
      _dragStart = null;
      _dragOrigin = null;
      _pinch = false;
    });
    if (s != null) widget.callbacks.onDragEnd(s);
  }

  void _scroll(PointerScrollEvent e, Size size) {
    if (_zoomKey) {
      final g = _geo(size);
      final at = g.fOf(e.localPosition.dx);
      final factor = e.scrollDelta.dy > 0 ? 1.25 : 0.8;
      final lo = math.exp(math.log(at) - (math.log(at) - math.log(widget.fMin)) * factor);
      final hi = math.exp(math.log(at) + (math.log(widget.fMax) - math.log(at)) * factor);
      widget.callbacks.onZoom(math.max(10, lo), math.min(24000, hi));
      return;
    }
    final s = _hit(e.localPosition, size) ?? widget.selected;
    final b = widget.bands[s];
    if (b == null || s == highPassSlot || s == lowPassSlot) return;
    final step = _fine ? 1.02 : 1.12;
    final q = (e.scrollDelta.dy < 0 ? b.q * step : b.q / step).clamp(
      _limits.minQ,
      _limits.maxQFor(s, b.type),
    );
    widget.callbacks.onQ(s, _limits.edit(b, s, q: _round(q, 0.01)));
  }

  static double _round(double v, double step) => (v / step).roundToDouble() * step;

  /// Three significant digits (20.3 Hz, 251 Hz, 3.15 kHz).
  static double _roundFreq(double f) {
    final mag = math.pow(10, (math.log(f) / math.ln10).floor() - 2).toDouble();
    return _round(f, mag);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: SizedBox(
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, c) {
            final size = Size(c.maxWidth, widget.height);
            final hoverText = _hover == null || !_geo(size).plot.contains(_hover!)
                ? null
                : () {
                    final g = _geo(size);
                    final hz = g.fOf(_hover!.dx);
                    return widget.formatCursor(
                      hz,
                      (widget.main ?? widget.response.total).magnitudeAt(hz),
                    );
                  }();
            return MouseRegion(
              cursor: _drag != null ? SystemMouseCursors.grabbing : SystemMouseCursors.precise,
              onHover: (e) => setState(() => _hover = e.localPosition),
              onExit: (_) => setState(() => _hover = null),
              child: Listener(
                onPointerSignal: widget.enabled
                    ? (e) {
                        if (e is PointerScrollEvent) {
                          GestureBinding.instance.pointerSignalResolver.register(
                            e,
                            (e) => _scroll(e as PointerScrollEvent, size),
                          );
                        }
                      }
                    : null,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: widget.enabled ? (d) => _panStart(d, size) : null,
                  onScaleUpdate: widget.enabled ? (d) => _panUpdate(d, size) : null,
                  onScaleEnd: widget.enabled ? (_) => _panEnd() : null,
                  onTapUp: (d) {
                    final s = _hit(d.localPosition, size);
                    if (s != null) widget.callbacks.onSelect(s);
                  },
                  onDoubleTapDown: widget.enabled
                      ? (d) {
                          final s = _hit(d.localPosition, size);
                          if (s != null) widget.callbacks.onEditValues(s);
                        }
                      : null,
                  onDoubleTap: () {},
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: EqGraphPainter(
                              response: widget.response,
                              bands: widget.bands,
                              selected: widget.selected,
                              states: widget.states,
                              fMin: widget.fMin,
                              fMax: widget.fMax,
                              dbRange: widget.dbRange,
                              tokens: t,
                              groupSlots: widget.groupSlots,
                              compare: widget.compare,
                              compareLevelDb: widget.compareLevelDb,
                              sum: widget.sum,
                              hpLabel: 'HP',
                              lpLabel: 'LP',
                              slots: widget.slots,
                              main: widget.main,
                              backdrop: widget.backdrop,
                              backdropDashed: widget.backdropDashed,
                              dbTop: widget.dbTop,
                              phase: widget.phase,
                            ),
                          ),
                        ),
                      ),
                      if (hoverText != null)
                        Positioned(
                          right: _paddingFor(widget.phase).right + 6,
                          top: EqGeometry.top + 4,
                          child: _CursorChip(text: hoverText),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CursorChip extends StatelessWidget {
  const _CursorChip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      key: AppKeys.eqCursor,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: t.bgElevated,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.borderHairline),
      ),
      child: Text(text, style: AppText.value.copyWith(color: t.textPrimary, fontSize: 12)),
    );
  }
}

/// Labels of the frequency axis.
const List<double> _freqLabels = [20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000];

String _freqLabel(double f) =>
    f >= 1000 ? '${(f / 1000).toStringAsFixed(0)}k' : f.toStringAsFixed(0);

void _paintFreqGrid(Canvas canvas, EqGeometry g, AppTokens t, {bool labels = true}) {
  final p = g.plot;
  final minor = Paint()
    ..color = t.borderHairline.withValues(alpha: t.borderHairline.a * 0.6)
    ..strokeWidth = 1;
  final major = Paint()
    ..color = t.borderHairline
    ..strokeWidth = 1;
  for (var decade = 1.0; decade <= 10000; decade *= 10) {
    for (var m = 1; m < 10; m++) {
      final f = decade * m;
      if (f < g.fMin || f > g.fMax) continue;
      final x = g.xOf(f);
      canvas.drawLine(Offset(x, p.top), Offset(x, p.bottom), m == 1 ? major : minor);
    }
  }
  if (!labels) return;
  final shown = [
    for (final f in _freqLabels)
      if (f >= g.fMin && f <= g.fMax) f,
  ];
  for (final f in shown) {
    // The last label carries the unit (design v4: unit at the axis end).
    final last = f == shown.last;
    final text = last ? '${_freqLabel(f)}Hz' : _freqLabel(f);
    _text(
      canvas,
      text,
      Offset(g.xOf(f), p.bottom + 5),
      t.textTertiary,
      center: !last,
      endAt: last ? math.min(g.xOf(f) + 8, g.size.width) : null,
    );
  }
}

/// Unit of the value axis, top left inside the plot.
void _paintUnit(Canvas canvas, Rect plot, String unit, AppTokens t) =>
    _text(canvas, unit, Offset(plot.left + 4, plot.top + 2), t.textTertiary);

void _text(
  Canvas canvas,
  String s,
  Offset at,
  Color c, {
  bool center = false,
  bool right = false,
  bool middle = false,
  double? endAt,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: AppText.label.copyWith(
        color: c,
        fontSize: 10,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  var o = at;
  if (center) o = Offset(at.dx - tp.width / 2, at.dy);
  if (middle) o = Offset(at.dx, at.dy - tp.height / 2);
  if (right) o = Offset(at.dx - tp.width, at.dy - tp.height / 2);
  if (endAt != null) o = Offset(endAt - tp.width, at.dy);
  tp.paint(canvas, o);
}

Path _curve(EqGeometry g, FrequencyResponse r, List<double> values) {
  final path = Path();
  final p = g.plot;
  var started = false;
  for (var i = 0; i < r.freqs.length; i++) {
    final f = r.freqs[i];
    if (f < g.fMin * 0.98 || f > g.fMax * 1.02) continue;
    final y = values[i].clamp(-1000.0, 1000.0);
    final o = Offset(g.xOf(f), y.clamp(p.top - 40, p.bottom + 40));
    if (!started) {
      path.moveTo(o.dx, o.dy);
      started = true;
    } else {
      path.lineTo(o.dx, o.dy);
    }
  }
  return path;
}

/// Dots along [path], every 5 px.
void _dotted(Canvas canvas, Path path, Paint paint) {
  for (final m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += 5) {
      final tan = m.getTangentForOffset(d);
      if (tan != null) canvas.drawCircle(tan.position, 1.1, paint);
    }
  }
}

/// Dashes along [path]: 6 px on, 4 px off.
void _dashed(Canvas canvas, Path path, Paint paint) {
  for (final m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += 10) {
      canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
    }
  }
}

const List<double> _phaseTicks = [-180, -90, 0, 90, 180];

String _phaseLabel(double deg) {
  final n = deg.round();
  return n > 0 ? '+$n°' : (n < 0 ? '\u2212${-n}°' : '0°');
}

/// −180° at the bottom of [plot], +180° at the top.
double _phaseY(Rect plot, double deg) => plot.bottom - (deg + 180) / 360 * plot.height;

/// The phase of [r] over the full height of the plot. It is wrapped to
/// ±180°: the line breaks where it jumps.
void _wrappedPhase(
  Canvas canvas,
  EqGeometry g,
  FrequencyResponse r,
  Paint paint, {
  bool dashed = false,
}) {
  Path? path;
  double? prev;
  void flush() {
    if (path == null) return;
    dashed ? _dashed(canvas, path, paint) : canvas.drawPath(path, paint);
  }

  for (var i = 0; i < r.freqs.length; i++) {
    final f = r.freqs[i];
    if (f < g.fMin * 0.98 || f > g.fMax * 1.02) continue;
    final v = r.phaseDeg[i];
    final o = Offset(g.xOf(f), _phaseY(g.plot, v));
    if (path == null || (prev != null && (v - prev).abs() > 180)) {
      flush();
      path = Path()..moveTo(o.dx, o.dy);
    } else {
      path.lineTo(o.dx, o.dy);
    }
    prev = v;
  }
  flush();
}

/// Paints the magnitude graph. Repaints only when its inputs change.
class EqGraphPainter extends CustomPainter {
  EqGraphPainter({
    required this.response,
    required this.bands,
    required this.selected,
    required this.states,
    required this.fMin,
    required this.fMax,
    required this.dbRange,
    required this.tokens,
    required this.hpLabel,
    required this.lpLabel,
    this.groupSlots = const {},
    this.compare,
    this.compareLevelDb = 0,
    this.sum,
    this.slots,
    this.main,
    this.backdrop,
    this.backdropDashed = false,
    this.dbTop,
    this.phase,
  });

  final FrequencyResponse? phase;
  final Set<int> groupSlots;
  final FrequencyResponse? compare;
  final double compareLevelDb;
  final FrequencyResponse? sum;
  final Set<int>? slots;
  final FrequencyResponse? main;
  final FrequencyResponse? backdrop;
  final bool backdropDashed;
  final double? dbTop;

  final ChannelEqResponse response;
  final List<FilterBand?> bands;
  final int selected;
  final List<ParameterSyncState> states;
  final double fMin;
  final double fMax;
  final double dbRange;
  final AppTokens tokens;
  final String hpLabel;
  final String lpLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final t = tokens;
    final g = EqGeometry(
      size,
      fMin: fMin,
      fMax: fMax,
      dbRange: dbRange,
      dbTop: dbTop,
      padding: _paddingFor(phase),
    );
    final p = g.plot;
    bool shown(int s) => slots?.contains(s) ?? true;
    canvas.drawRRect(
      RRect.fromRectAndRadius(p.inflate(1), const Radius.circular(AppRadii.tile)),
      Paint()..color = t.bgWell,
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, size.height));
    _paintFreqGrid(canvas, g, t);
    // dB grid.
    final step = dbRange <= 3 ? 1.0 : (dbRange <= 6 ? 2.0 : (dbRange <= 12 ? 6.0 : 6.0));
    for (var db = -dbRange; db <= g.dbTop + 0.01; db += step) {
      final y = g.yOf(db);
      canvas.drawLine(
        Offset(p.left, y),
        Offset(p.right, y),
        Paint()
          ..color = db.abs() < 0.01 ? t.textTertiary.withValues(alpha: 0.45) : t.borderHairline
          ..strokeWidth = 1,
      );
      final label = db > 0 ? '+${db.toStringAsFixed(0)}' : db.toStringAsFixed(0);
      _text(canvas, label, Offset(p.left - 6, y), t.textTertiary, right: true);
    }
    _paintUnit(canvas, p, 'dB', t);
    if (phase != null) {
      for (final deg in _phaseTicks) {
        final y = _phaseY(p, deg);
        canvas.drawLine(Offset(p.right, y), Offset(p.right + 4, y), Paint()..color = t.phase);
        _text(canvas, _phaseLabel(deg), Offset(p.right + 7, y), t.phase, middle: true);
      }
    }
    canvas.restore();

    canvas.save();
    canvas.clipRect(p);
    // Single PEQ bands, faint; the selected one filled lightly. HP/LP have
    // no curve of their own: the total already is their shape (mac_31/42).
    for (var s = 0; s < response.perSlot.length; s++) {
      final r = response.perSlot[s];
      if (r == null || !shown(s) || s == highPassSlot || s == lowPassSlot) continue;
      final ys = [for (final v in r.magnitudeDb) g.yOf(v)];
      final path = _curve(g, r, ys);
      final sel = s == selected;
      if (sel) {
        final fill = Path.from(path)
          ..lineTo(g.xOf(math.min(fMax, r.freqs.last)), g.yOf(0))
          ..lineTo(g.xOf(math.max(fMin, r.freqs.first)), g.yOf(0))
          ..close();
        canvas.drawPath(fill, Paint()..color = t.accent.withValues(alpha: 0.10));
      }
      // Bands a group owns (DECISIONS 4c): dotted, in the group colour.
      if (groupSlots.contains(s) && !sel) {
        _dotted(canvas, path, Paint()..color = t.group.withValues(alpha: 0.7));
        continue;
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = sel ? 1.4 : 1
          ..color = (sel ? t.accent : t.textTertiary).withValues(alpha: sel ? 0.7 : 0.35),
      );
    }

    // FIR (outputs): dotted, faint when bypassed (spec 5.3 legend).
    final fir = response.fir;
    if (fir != null) {
      final firPath = _curve(g, fir, [for (final v in fir.magnitudeDb) g.yOf(v)]);
      _dotted(
        canvas,
        firPath,
        Paint()..color = t.hint.withValues(alpha: response.firActive ? 0.9 : 0.4),
      );
    }

    // Compared output: dashed; sum of both: thin solid line (computed).
    final cmp = compare;
    if (cmp != null) {
      final path = _curve(g, cmp, [for (final v in cmp.magnitudeDb) g.yOf(v + compareLevelDb)]);
      _dashed(
        canvas,
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = t.textSecondary.withValues(alpha: 0.85),
      );
    }
    final sm = sum;
    if (sm != null) {
      canvas.drawPath(
        _curve(g, sm, [for (final v in sm.magnitudeDb) g.yOf(v)]),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = t.textPrimary.withValues(alpha: 0.85),
      );
    }

    // Context curve (whole channel / crossover), faint.
    final bd = backdrop;
    if (bd != null) {
      final path = _curve(g, bd, [for (final v in bd.magnitudeDb) g.yOf(v)]);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = t.textSecondary.withValues(alpha: backdropDashed ? 0.7 : 0.55);
      if (backdropDashed) {
        _dashed(canvas, path, paint);
      } else {
        canvas.drawPath(path, paint);
      }
    }

    final ph = phase;
    if (ph != null) {
      _wrappedPhase(
        canvas,
        g,
        ph,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = t.phase,
      );
    }

    // Total: one accent line (design v4: no fill under it, no glow).
    final total = main ?? response.total;
    final ys = [for (final v in total.magnitudeDb) g.yOf(v)];
    final path = _curve(g, total, ys);
    final color = response.bypassed ? t.textTertiary : t.accent;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    canvas.restore();

    // Handles.
    for (final s in [
      for (var i = 0; i < bands.length; i++)
        if (i != selected) i,
      selected,
    ]) {
      final b = bands[s];
      if (b == null || !b.enabled || !shown(s)) continue;
      final o = g.handle(s, b, response, on: main);
      final sel = s == selected;
      final state = states[s];
      final ring = state == ParameterSyncState.deviating
          ? t.deviating
          : (groupSlots.contains(s) ? t.group : (sel ? t.accent : t.textSecondary));
      final isPass = s == highPassSlot || s == lowPassSlot;
      if (isPass) {
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: o, width: 24, height: 16),
          const Radius.circular(4),
        );
        canvas.drawRRect(r, Paint()..color = t.bgElevated);
        canvas.drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = ring,
        );
        _label(canvas, s == highPassSlot ? hpLabel : lpLabel, o, t.textPrimary, 9);
      } else if (groupSlots.contains(s)) {
        // Group bands: square handles (DECISIONS 4c), so the shape tells
        // them apart, not only the colour.
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: o, width: 18, height: 18),
          const Radius.circular(3),
        );
        canvas.drawRRect(r, Paint()..color = sel ? t.group : t.bgElevated);
        canvas.drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = ring,
        );
        _label(canvas, '$s', o, sel ? t.onAccent : t.textPrimary, 10);
      } else {
        canvas.drawCircle(o, 9, Paint()..color = sel ? t.accent : t.bgElevated);
        canvas.drawCircle(
          o,
          9,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = ring,
        );
        _label(canvas, '$s', o, sel ? t.onAccent : t.textPrimary, 10);
      }
      if (state == ParameterSyncState.sending) {
        canvas.drawCircle(
          o,
          12,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = t.textSecondary.withValues(alpha: 0.6),
        );
      }
    }
  }

  void _label(Canvas canvas, String s, Offset c, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: AppText.label.copyWith(color: color, fontSize: size, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(EqGraphPainter old) =>
      !identical(old.response, response) ||
      old.selected != selected ||
      !_sameList(old.states, states) ||
      !_sameList(old.bands, bands) ||
      old.fMin != fMin ||
      old.fMax != fMax ||
      old.dbRange != dbRange ||
      !setEquals(old.groupSlots, groupSlots) ||
      !identical(old.compare, compare) ||
      old.compareLevelDb != compareLevelDb ||
      !identical(old.sum, sum) ||
      !identical(old.main, main) ||
      !identical(old.backdrop, backdrop) ||
      old.backdropDashed != backdropDashed ||
      old.dbTop != dbTop ||
      !identical(old.phase, phase) ||
      !setEquals(old.slots, slots) ||
      old.tokens != tokens;

  static bool _sameList(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Phase (−180…180°) or delay (group delay, ms) of a computed signal path,
/// same frequency axis as the magnitude graph (DECISIONS 4b: view only, no
/// handles). [compare] is drawn dashed; [markerHz] draws a dashed vertical
/// line with [markerText] (crossover between the two).
class EqPhaseGraph extends StatelessWidget {
  const EqPhaseGraph({
    super.key,
    required this.main,
    required this.groupDelay,
    required this.semanticLabel,
    this.compare,
    this.markerHz,
    this.markerText,
    this.dimmed = false,
    this.fMin = 20,
    this.fMax = 20000,
    this.height = 120,
  });

  final FrequencyResponse main;
  final FrequencyResponse? compare;
  final bool groupDelay;
  final String semanticLabel;
  final double? markerHz;
  final String? markerText;

  /// Filters bypassed: the main curve in grey.
  final bool dimmed;
  final double fMin;
  final double fMax;
  final double height;

  /// Top of the delay scale for [main] and [compare] (ms, rounded up).
  static double delayTop(
    FrequencyResponse main,
    FrequencyResponse? compare,
    double fMin,
    double fMax,
  ) {
    var maxGd = 1.0;
    for (final r in [main, ?compare]) {
      for (var i = 0; i < r.freqs.length; i++) {
        if (r.freqs[i] >= fMin && r.freqs[i] <= fMax) maxGd = math.max(maxGd, r.groupDelayMs[i]);
      }
    }
    final step = maxGd > 20 ? 5.0 : (maxGd > 8 ? 2.0 : 1.0);
    return math.min(((maxGd * 1.1) / step).ceilToDouble() * step, 200);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      label: semanticLabel,
      image: true,
      child: SizedBox(
        height: height,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _PhasePainter(
              main,
              compare,
              groupDelay,
              fMin,
              fMax,
              t,
              markerHz,
              markerText,
              dimmed,
            ),
          ),
        ),
      ),
    );
  }
}

class _PhasePainter extends CustomPainter {
  _PhasePainter(
    this.main,
    this.compare,
    this.groupDelay,
    this.fMin,
    this.fMax,
    this.t,
    this.markerHz,
    this.markerText,
    this.dimmed,
  );

  final FrequencyResponse main;
  final FrequencyResponse? compare;
  final bool groupDelay;
  final double fMin;
  final double fMax;
  final AppTokens t;
  final double? markerHz;
  final String? markerText;
  final bool dimmed;

  @override
  void paint(Canvas canvas, Size size) {
    final g = EqGeometry(size, fMin: fMin, fMax: fMax);
    final p = g.plot;
    canvas.drawRRect(
      RRect.fromRectAndRadius(p.inflate(1), const Radius.circular(AppRadii.tile)),
      Paint()..color = t.bgWell,
    );
    _paintFreqGrid(canvas, g, t);
    final double lo, hi;
    final List<double> ticks;
    if (groupDelay) {
      lo = 0;
      hi = EqPhaseGraph.delayTop(main, compare, fMin, fMax);
      final step = hi > 40 ? 10.0 : (hi > 20 ? 5.0 : (hi > 8 ? 2.0 : 1.0));
      ticks = [for (var v = 0.0; v <= hi + 0.001; v += step) v];
    } else {
      lo = -180;
      hi = 180;
      ticks = _phaseTicks;
    }
    double yOf(double v) => p.bottom - (v - lo) / (hi - lo) * p.height;
    for (final v in ticks) {
      final y = yOf(v);
      canvas.drawLine(Offset(p.left, y), Offset(p.right, y), Paint()..color = t.borderHairline);
      final n = v.round();
      final text = groupDelay ? (v == hi ? '$n ms' : '$n') : _phaseLabel(v);
      _text(canvas, text, Offset(p.left - 6, y), t.textTertiary, right: true);
    }
    canvas.save();
    canvas.clipRect(p);
    void draw(FrequencyResponse r, Paint paint, {bool dashed = false}) {
      if (groupDelay) {
        final path = _curve(g, r, [for (final v in r.groupDelayMs) yOf(v)]);
        dashed ? _dashed(canvas, path, paint) : canvas.drawPath(path, paint);
        return;
      }
      _wrappedPhase(canvas, g, r, paint, dashed: dashed);
    }

    final cmp = compare;
    if (cmp != null) {
      draw(
        cmp,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = t.textSecondary.withValues(alpha: 0.85),
        dashed: true,
      );
    }
    draw(
      main,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = dimmed ? t.textTertiary : t.accent,
    );
    canvas.restore();

    final m = markerHz;
    if (m != null && m >= fMin && m <= fMax) {
      final x = g.xOf(m);
      final line = Path()
        ..moveTo(x, p.top)
        ..lineTo(x, p.bottom);
      _dashed(
        canvas,
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = t.textSecondary,
      );
      final label = markerText;
      if (label != null) {
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: AppText.label.copyWith(color: t.textPrimary, fontSize: 11),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final w = tp.width + 16, h = tp.height + 8;
        var left = x + 8;
        if (left + w > p.right) left = x - 8 - w;
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, p.bottom - h - 8, w, h),
          const Radius.circular(4),
        );
        canvas.drawRRect(r, Paint()..color = t.bgElevated);
        canvas.drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = t.borderHairline,
        );
        tp.paint(canvas, Offset(left + 8, p.bottom - h - 4));
      }
    }
  }

  @override
  bool shouldRepaint(_PhasePainter old) =>
      !identical(old.main, main) ||
      !identical(old.compare, compare) ||
      old.groupDelay != groupDelay ||
      old.fMin != fMin ||
      old.fMax != fMax ||
      old.markerHz != markerHz ||
      old.markerText != markerText ||
      old.dimmed != dimmed ||
      old.t != t;
}

/// The small computed curve in the inspector (addendum 4.4).
class EqMiniCurve extends StatelessWidget {
  const EqMiniCurve({super.key, required this.response, this.height = 84, this.axes = false});

  final ChannelEqResponse response;
  final double height;

  /// Labelled axes: dB on the left, Hz below (design v4 rule: every curve
  /// has a grid with labelled Hz and dB axes, the unit at the axis end).
  final bool axes;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SizedBox(
      height: height,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _MiniPainter(response, t, axes: axes),
        ),
      ),
    );
  }
}

class _MiniPainter extends CustomPainter {
  _MiniPainter(this.response, this.t, {required this.axes});
  final ChannelEqResponse response;
  final AppTokens t;
  final bool axes;

  static const _dbMarks = [12.0, 6.0, 0.0, -6.0, -12.0];
  static const _hzMarks = [(100.0, '100'), (1000.0, '1k'), (10000.0, '10k Hz')];

  @override
  void paint(Canvas canvas, Size size) {
    final geo = EqGeometry(
      size,
      dbRange: 15,
      padding: axes ? const EdgeInsets.fromLTRB(40, 6, 6, 18) : EdgeInsets.zero,
    );
    final rect = Offset.zero & size;
    final radius = const Radius.circular(AppRadii.tile);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), Paint()..color = t.bgWell);
    final plot = geo.plot;
    final grid = Paint()..color = t.borderHairline;
    if (axes) {
      // Fine grid: every decade step and every 6 dB.
      for (final decade in const [10.0, 100.0, 1000.0, 10000.0]) {
        for (var k = 1; k <= 9; k++) {
          final f = decade * k;
          if (f < geo.fMin || f > geo.fMax) continue;
          final x = geo.xOf(f);
          canvas.drawLine(
            Offset(x, plot.top),
            Offset(x, plot.bottom),
            k == 1
                ? grid
                : (Paint()..color = t.borderHairline.withValues(alpha: t.borderHairline.a * 0.45)),
          );
        }
      }
      for (final db in _dbMarks) {
        final y = geo.yOf(db);
        canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
        _label(canvas, _dbText(db), Offset(plot.left - 4, y), alignRight: true);
      }
      for (final (f, text) in _hzMarks) {
        _label(canvas, text, Offset(geo.xOf(f), plot.bottom + 9), centre: true);
      }
    } else {
      for (final f in const [100.0, 1000.0, 10000.0]) {
        final x = geo.xOf(f);
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
      }
      canvas.drawLine(Offset(0, geo.yOf(0)), Offset(size.width, geo.yOf(0)), grid);
    }
    canvas.save();
    canvas.clipRect(axes ? plot : rect);
    final r = response.total;
    final path = _curve(geo, r, [for (final v in r.magnitudeDb) geo.yOf(v)]);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = response.bypassed ? t.textTertiary : t.accent,
    );
    canvas.restore();
  }

  static String _dbText(double db) {
    final n = db.round();
    if (n == 0) return '0';
    final s = n > 0 ? '+$n' : '\u2212${-n}';
    return n == 12 ? '$s dB' : s;
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    bool alignRight = false,
    bool centre = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: AppText.label.copyWith(
          fontSize: 9.5,
          color: t.textTertiary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = alignRight ? at.dx - tp.width : (centre ? at.dx - tp.width / 2 : at.dx);
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(_MiniPainter old) =>
      !identical(old.response, response) || old.t != t || old.axes != axes;
}
