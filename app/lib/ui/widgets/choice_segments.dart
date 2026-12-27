import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';

/// One choice of [ChoiceSegments].
class ChoiceSegment<T> {
  const ChoiceSegment(this.value, this.label, {this.enabled = true, this.tooltip, this.key});

  final T value;
  final String label;

  /// False: shown greyed (the amp has no such option here).
  final bool enabled;

  /// Why it is greyed, or what it means.
  final String? tooltip;
  final Key? key;
}

/// `Analog | Dante | AES | Automatisch` (design v4 segmented control):
/// one choice of a few, the chosen one raised. Greyed choices stay visible
/// so the user sees what the amp does not offer here.
class ChoiceSegments<T> extends StatelessWidget {
  const ChoiceSegments({
    super.key,
    required this.label,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.stateText,
  });

  /// Spoken name of the control.
  final String label;
  final List<ChoiceSegment<T>> segments;
  final T? value;
  final ValueChanged<T>? onChanged;
  final bool enabled;

  /// Spoken sync state (`confirmed`, …), appended to the label.
  final String? stateText;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final touch = TouchLayout.of(context);
    final h = touch ? 40.0 : 26.0;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: t.bgControl,
        borderRadius: BorderRadius.circular(AppRadii.control + 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (final s in segments) _segment(context, t, s, h)],
      ),
    );
  }

  Widget _segment(BuildContext context, AppTokens t, ChoiceSegment<T> s, double h) {
    final on = s.value == value;
    final usable = enabled && s.enabled && onChanged != null;
    final color = !s.enabled
        ? t.textTertiary.withValues(alpha: 0.55)
        : on
        ? t.textPrimary
        : (enabled ? t.textSecondary : t.textTertiary);
    Widget child = Semantics(
      label: [label, s.label, if (on && stateText != null) stateText].join(', '),
      button: true,
      selected: on,
      enabled: usable,
      excludeSemantics: true,
      child: InkWell(
        key: s.key,
        onTap: usable && !on ? () => onChanged!(s.value) : null,
        borderRadius: BorderRadius.circular(AppRadii.control - 1),
        child: Container(
          height: h,
          constraints: BoxConstraints(minWidth: h),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? t.bgElevated : null,
            borderRadius: BorderRadius.circular(AppRadii.control - 1),
          ),
          child: Text(
            s.label,
            style: AppText.body.copyWith(
              color: color,
              fontWeight: on ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
    final tip = s.tooltip;
    if (tip != null) child = Tooltip(message: tip, child: child);
    return child;
  }
}
