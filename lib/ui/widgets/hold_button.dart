import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Press-and-hold button with a progress ring (section 3.1: unlock; mute
/// all with 2 s, addendum 8). Fires [onConfirmed] after [hold]; releasing
/// earlier cancels. Screen readers confirm with their long-press action.
/// With [text] it is a pill (ring, icon and word) in [color].
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onConfirmed,
    this.hold = const Duration(seconds: 1),
    this.text,
    this.color,
    this.filled = false,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onConfirmed;
  final Duration hold;

  /// Visible word: makes the button a pill.
  final String? text;

  /// Ring and pill colour; accent when null.
  final Color? color;

  /// Pill filled with [color] (an active state such as "muted").
  final bool filled;
  final bool enabled;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(vsync: this, duration: widget.hold)
    ..addStatusListener(_onStatus);

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed) {
      _progress.value = 0;
      widget.onConfirmed();
    }
  }

  /// The button can be gone already when the finger lifts (the confirmed
  /// action replaced it).
  void _release() {
    if (!mounted || _progress.isCompleted) return;
    _progress.reverse();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final c = widget.color ?? t.accent;
    final enabled = widget.enabled;
    Widget ring(double size) => AnimatedBuilder(
      animation: _progress,
      builder: (context, _) => SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          value: _progress.value,
          strokeWidth: widget.text == null ? 3 : 2,
          color: c,
          backgroundColor: widget.text == null ? t.borderHairline : c.withValues(alpha: 0.25),
        ),
      ),
    );
    final fg = enabled ? (widget.text == null ? t.textPrimary : c) : t.textTertiary;
    final Widget body = widget.text == null
        ? SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ring(32),
                Icon(widget.icon, size: 18, color: fg),
              ],
            ),
          )
        : SizedBox(
            height: 44,
            child: Center(
              child: Container(
                height: 30,
                padding: const EdgeInsets.only(left: 4, right: 12),
                decoration: BoxDecoration(
                  color: c.withValues(alpha: widget.filled ? 0.22 : 0.08),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: c.withValues(alpha: enabled ? 0.55 : 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        ring(22),
                        Icon(widget.icon, size: 12, color: fg),
                      ],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.text!,
                      style: AppText.label.copyWith(color: fg, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onLongPress: enabled ? widget.onConfirmed : null,
      child: Tooltip(
        message: widget.label,
        child: Listener(
          onPointerDown: enabled ? (_) => _progress.forward(from: 0) : null,
          onPointerUp: (_) => _release(),
          onPointerCancel: (_) => _release(),
          child: body,
        ),
      ),
    );
  }
}
