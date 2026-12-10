import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// A card of the design language (addendum 9): slight top-to-bottom
/// gradient, hairline border, 1 pt highlight on the top edge and a soft
/// shadow. [selected] draws the accent outline and fill.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.l),
    this.radius = AppRadii.card,
    this.selected = false,
    this.borderColor,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool selected;

  /// Overrides the hairline (for example `error` for a faulty amp).
  final Color? borderColor;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final r = BorderRadius.circular(radius);
    final border = selected ? t.accent.withValues(alpha: 0.7) : (borderColor ?? t.borderHairline);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: selected
              ? [
                  Color.alphaBlend(t.selectedFill, t.bgSurfaceTop),
                  Color.alphaBlend(t.selectedFill, t.bgSurface),
                ]
              : [t.bgSurfaceTop, t.bgSurface],
        ),
        border: Border.all(color: border, width: borderColor != null ? 1.5 : 1),
        boxShadow: shadow
            ? [BoxShadow(color: t.shadow, blurRadius: 18, offset: const Offset(0, 8))]
            : null,
      ),
      child: Stack(
        children: [
          // Highlight on the top edge, inset by the corner radius.
          Positioned(
            top: 0,
            left: radius,
            right: radius,
            child: Container(height: 1, color: t.highlight),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Small capitals with letter spacing: section and column headers.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color, this.trailing});

  final String text;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final label = Text(
      text.toUpperCase(),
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

/// Status dot with a subtle glow (addendum 9).
class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 6)],
    ),
  );
}

/// Rounded pill with a hairline border, used for compact status in the top
/// bar (sync summary, connection state).
class Pill extends StatelessWidget {
  const Pill({super.key, required this.child, this.color, this.filled = false});

  final Widget child;

  /// Tint of border and fill; neutral when null.
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final c = color;
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m - 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c == null ? t.bgSurface : c.withValues(alpha: filled ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c == null ? t.borderHairline : c.withValues(alpha: 0.35)),
      ),
      child: child,
    );
  }
}
