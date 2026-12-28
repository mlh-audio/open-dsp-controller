import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// A panel of design v4: one flat surface with a hairline border; no
/// gradient, light edge or shadow. [selected] draws the accent outline and
/// a light accent fill.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.l),
    this.radius = AppRadii.card,
    this.selected = false,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool selected;

  /// Overrides the hairline (for example `error` for a faulty amp).
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final border = selected ? t.accent.withValues(alpha: 0.7) : (borderColor ?? t.borderHairline);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: selected ? Color.alphaBlend(t.selectedFill, t.bgSurface) : t.bgSurface,
        border: Border.all(color: border, width: borderColor != null ? 1.5 : 1),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Section and column headers: semibold, normal case, text3.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color, this.trailing});

  final String text;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final label = Text(
      text,
      style: AppText.sectionLabel.copyWith(color: color ?? t.textTertiary),
      overflow: TextOverflow.ellipsis,
    );
    if (trailing == null) return label;
    return Row(
      children: [
        Expanded(child: label),
        trailing!,
      ],
    );
  }
}

/// Small flat status dot (design v4: no glow).
class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Compact status in the top bar (sync summary, connection state, problem
/// counter). Design v4 shows status as glyph + text, not as a coloured
/// capsule: the container is a plain control-height row; [color] tints only
/// a light background when [filled] (an active error).
class Pill extends StatelessWidget {
  const Pill({super.key, required this.child, this.color, this.filled = false});

  final Widget child;

  /// Status colour; neutral when null.
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = color;
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled && c != null ? c.withValues(alpha: 0.14) : null,
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
      child: child,
    );
  }
}
