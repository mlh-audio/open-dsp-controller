import 'package:material_ui/material_ui.dart';

import '../../core/core.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'state_badges.dart';

/// An on/off parameter as the device confirmed it (principle 1): a chip
/// with the read-back value and the sync glyph. The chip changes only when
/// the read-back does; while a write is on its way the glyph shows it.
/// Semantics: name + value + state (section 12).
class SyncToggle extends StatelessWidget {
  const SyncToggle({
    super.key,
    required this.label,
    required this.value,
    required this.state,
    required this.onChanged,
    this.semanticLabel,
    this.icon,
    this.activeColor,
    this.onText,
    this.offText,
    this.enabled = true,
    this.valueOnly = false,
  });

  /// The chip shows only the value word (the row already names the field).
  final bool valueOnly;

  final String label;
  final String? semanticLabel;
  final bool? value;
  final ParameterSyncState state;
  final ValueChanged<bool> onChanged;
  final IconData? icon;

  /// Colour of the icon while on (mute: error red; polarity: orange).
  final Color? activeColor;

  /// Words for the value in the chip; without them the chip shows [label]
  /// and its selection.
  final String? onText;
  final String? offText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final on = value == true;
    final valueWord = on ? (onText ?? l10n.valueOn) : (offText ?? l10n.valueOff);
    final usable = enabled && value != null;
    final text = valueOnly ? valueWord : (onText == null ? label : '$label: $valueWord');
    return Semantics(
      label: l10n.toggleSemantics(semanticLabel ?? label, valueWord, l10n.parameterState(state)),
      button: true,
      toggled: value,
      enabled: usable,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: FilterChip(
                selected: on,
                showCheckmark: false,
                avatar: icon == null
                    ? null
                    : Icon(icon, size: 16, color: on ? (activeColor ?? t.accent) : null),
                label: Text(text, style: AppText.body),
                onSelected: usable ? (_) => onChanged(!on) : null,
              ),
            ),
          ),
          const SizedBox(width: 4),
          ParameterStateGlyph(state),
        ],
      ),
    );
  }
}
