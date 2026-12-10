import 'package:material_ui/material_ui.dart';

import '../../core/core.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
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
  });

  final String label;
  final double? value;
  final ParameterSyncState state;
  final String unit;
  final int decimals;
  final double? min;
  final double? max;
  final ValueChanged<double>? onSubmitted;
  final bool enabled;

  @override
  State<SyncParameterField> createState() => _SyncParameterFieldState();
}

class _SyncParameterFieldState extends State<SyncParameterField> {
  bool _editing = false;
  bool _invalid = false;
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

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final v = widget.value;
    final valueText = v == null ? '–' : _format(context, v);
    final unit = widget.unit.isEmpty ? '' : ' ${widget.unit}';
    final semantics = '${widget.label}, $valueText$unit, ${l10n.parameterState(widget.state)}';
    final canEdit = widget.enabled && widget.onSubmitted != null;

    final valueWidget = _editing
        ? SizedBox(
            width: 96,
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              autofocus: true,
              style: AppText.value.copyWith(color: t.textPrimary),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(suffixText: widget.unit, errorText: _invalid ? '' : null),
              onSubmitted: _submit,
              onTapOutside: (_) => setState(() => _editing = false),
            ),
          )
        : Text('$valueText$unit', style: AppText.value.copyWith(color: t.textPrimary));

    return Semantics(
      label: semantics,
      button: canEdit,
      excludeSemantics: !_editing,
      child: InkWell(
        onTap: canEdit && !_editing ? _startEdit : null,
        borderRadius: BorderRadius.circular(4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(widget.label, style: AppText.label.copyWith(color: t.textSecondary)),
                valueWidget,
                ParameterStateGlyph(widget.state),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
