import 'package:material_ui/material_ui.dart';

import '../../core/core.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'state_badges.dart';

/// A parameter value as the device confirmed it (principle 1): label, value
/// in the locale's number format, unit and the sync glyph. With
/// [onSubmitted] a tap opens numeric entry (`,` and `.` accepted) limited to
/// [min]..[max]; the field keeps showing the read-back value, never the
/// requested one. Semantics: name + value + unit + state (section 12).
class SyncParameterField extends StatefulWidget {
  const SyncParameterField({
    super.key,
    required this.label,
    required this.value,
    required this.state,
    this.unit = '',
    this.decimals = 1,
    this.min,
    this.max,
    this.onSubmitted,
    this.enabled = true,
    this.showLabel = true,
    this.dragStep,
    this.semanticLabel,
    this.valueStyle,
    this.showUnit = true,
    this.tableCell = false,
    this.dense = false,
  });

  /// False: the unit is only in the semantics and the edit field (table
  /// cells whose header names it, e.g. "Pegel dB").
  final bool showUnit;

  /// Narrow table column: hardly any inset, the value gets the room.
  final bool tableCell;

  /// Row of a dense desktop table (28 px).
  final bool dense;

  final String label;
  final double? value;
  final ParameterSyncState state;
  final String unit;
  final int decimals;
  final double? min;
  final double? max;
  final ValueChanged<double>? onSubmitted;
  final bool enabled;

  /// False: the label is only in the semantics (table cells with a header).
  final bool showLabel;

  /// Set: a horizontal drag changes the value by this step per 8 px and
  /// sends it once when the drag ends (no write per pixel). While dragging
  /// the field shows the requested value with the sending glyph.
  final double? dragStep;

  /// Name in the semantics label when the visible [label] is too short on
  /// its own (`Level` → `In 1 level`).
  final String? semanticLabel;

  /// Large display of the value (inspector level); the unit is drawn
  /// smaller next to it.
  final TextStyle? valueStyle;

  @override
  State<SyncParameterField> createState() => _SyncParameterFieldState();
}

class _SyncParameterFieldState extends State<SyncParameterField> {
  bool _editing = false;
  bool _invalid = false;
  double? _dragValue;
  double _dragDx = 0;
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _format(BuildContext context, double v) =>
      formatNumber(v, Localizations.localeOf(context).toLanguageTag(), decimals: widget.decimals);

  void _startEdit() {
    final v = widget.value;
    setState(() {
      _editing = true;
      _invalid = false;
      _controller.text = v == null ? '' : _format(context, v).replaceAll('−', '-');
    });
    _focus.requestFocus();
  }

  void _submit(String text) {
    final v = parseNumber(text);
    final lo = widget.min;
    final hi = widget.max;
    if (v == null || (lo != null && v < lo) || (hi != null && v > hi)) {
      setState(() => _invalid = true);
      return;
    }
    setState(() => _editing = false);
    widget.onSubmitted?.call(v);
  }

  double _clamp(double v) {
    var r = v;
    if (widget.min != null && r < widget.min!) r = widget.min!;
    if (widget.max != null && r > widget.max!) r = widget.max!;
    return r;
  }

  void _dragStart(DragStartDetails _) {
    final v = widget.value;
    if (v == null) return;
    setState(() {
      _dragValue = v;
      _dragDx = 0;
    });
  }

  void _dragUpdate(DragUpdateDetails d) {
    final start = widget.value;
    if (_dragValue == null || start == null) return;
    _dragDx += d.delta.dx;
    final step = widget.dragStep!;
    setState(() => _dragValue = _clamp(start + (_dragDx / 8).truncate() * step));
  }

  void _dragEnd([DragEndDetails? _]) {
    final v = _dragValue;
    setState(() => _dragValue = null);
    if (v != null && v != widget.value) widget.onSubmitted?.call(v);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final dragging = _dragValue != null;
    final v = _dragValue ?? widget.value;
    final valueText = v == null ? '–' : _format(context, v);
    final unit = widget.unit.isEmpty ? '' : ' ${widget.unit}';
    final state = dragging ? ParameterSyncState.sending : widget.state;
    final semantics =
        '${widget.semanticLabel ?? widget.label}, $valueText$unit, ${l10n.parameterState(state)}';
    final canEdit = widget.enabled && widget.onSubmitted != null;
    final canDrag = canEdit && widget.dragStep != null && !_editing;

    final large = widget.valueStyle != null;
    final Widget valueWidget;
    if (_editing) {
      valueWidget = SizedBox(
        // Room for the longest value the field takes ("14.966 Hz").
        width: large ? 104 : 88,
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          autofocus: true,
          textAlign: TextAlign.right,
          style: AppText.value.copyWith(color: t.textPrimary),
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          // The field around it draws fill and outline.
          decoration: const InputDecoration(
            isCollapsed: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
          onSubmitted: _submit,
          onTapOutside: (_) => setState(() => _editing = false),
        ),
      );
    } else if (large) {
      valueWidget = Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: valueText,
              style: widget.valueStyle!.copyWith(
                color: widget.enabled ? t.textPrimary : t.textSecondary,
              ),
            ),
            if (widget.unit.isNotEmpty)
              TextSpan(
                text: ' ${widget.unit}',
                style: AppText.body.copyWith(color: t.textTertiary),
              ),
          ],
        ),
        softWrap: false,
      );
    } else {
      valueWidget = Text(
        widget.showUnit ? '$valueText$unit' : valueText,
        style: AppText.value.copyWith(color: widget.enabled ? t.textPrimary : t.textSecondary),
        // A value never breaks after its decimal sign.
        softWrap: false,
      );
    }

    // One look for every value that can be changed: a recessed field. Plain
    // text is display only.
    final touch = TouchLayout.of(context);
    final height = widget.dense
        ? 24.0
        : large
        ? 40.0
        : touch
        ? 40.0
        : 28.0;
    final glyph = state != ParameterSyncState.confirmed;
    final box = Container(
      height: height,
      constraints: BoxConstraints(minWidth: widget.tableCell ? 0 : (large ? 104 : 72)),
      padding: EdgeInsets.symmetric(horizontal: widget.tableCell ? 5 : AppSpace.s),
      decoration: BoxDecoration(
        color: widget.onSubmitted == null
            ? null
            : canEdit
            ? t.bgWell
            : t.bgWell.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: widget.onSubmitted == null
            ? null
            : Border.all(
                color: _editing ? (_invalid ? t.error : t.accent) : t.borderHairline,
                width: _editing ? 1.5 : 1,
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (glyph && !_editing) ...[
            SizedBox.square(dimension: 14, child: FittedBox(child: ParameterStateGlyph(state))),
            const SizedBox(width: 4),
          ],
          Flexible(child: valueWidget),
          if (_editing && widget.unit.isNotEmpty && widget.showUnit)
            Text(unit, style: AppText.value.copyWith(color: t.textSecondary)),
        ],
      ),
    );

    return Semantics(
      label: semantics,
      button: canEdit,
      excludeSemantics: !_editing,
      child: GestureDetector(
        onHorizontalDragStart: canDrag ? _dragStart : null,
        onHorizontalDragUpdate: canDrag ? _dragUpdate : null,
        onHorizontalDragEnd: canDrag ? _dragEnd : null,
        onHorizontalDragCancel: canDrag ? _dragEnd : null,
        child: InkWell(
          onTap: canEdit && !_editing ? _startEdit : null,
          borderRadius: BorderRadius.circular(4),
          child: ConstrainedBox(
            // The finger gets 44 pt; the pointer the dense desktop height.
            constraints: BoxConstraints(
              minHeight: widget.dense
                  ? 28
                  : touch
                  ? 44
                  : 36,
            ),
            child: Align(
              alignment: widget.showLabel || large ? Alignment.centerLeft : Alignment.centerRight,
              widthFactor: 1,
              heightFactor: 1,
              child: widget.showLabel
                  ? Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(widget.label, style: AppText.label.copyWith(color: t.textSecondary)),
                        box,
                      ],
                    )
                  : box,
            ),
          ),
        ),
      ),
    );
  }
}
