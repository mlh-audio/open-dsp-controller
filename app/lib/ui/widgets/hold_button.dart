import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Guard level of a hold (design v4 dialog patterns, DECISIONS 14):
/// [confirm] = level 2 (whole amp suddenly loud or silent, blue), [danger]
/// = level 3 (possible speaker damage, red, with a consequence sentence
/// next to it). Level 1 needs no hold.
enum HoldLevel { confirm, danger }

/// Press-and-hold button (unlock, scene recall, mute all, risky changes).
/// Fires [onConfirmed] after [hold]; releasing earlier cancels. Screen
/// readers confirm with their long-press action. Enter never triggers a
/// hold.
///
/// Without [text] it is an icon with a progress ring. With [text] it is a
/// button in the level colour (blue or red) that fills from left to right
/// while held; [quiet] keeps it neutral until then.
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onConfirmed,
    this.hold = const Duration(seconds: 1),
    this.text,
    this.level = HoldLevel.confirm,
    this.filled = false,
    this.enabled = true,
    this.onHolding,
    this.onAlert = false,
    this.quiet = false,
  });

  /// Called with true when the hold starts and false when it ends (done
  /// or let go): popovers that explain what the hold does (DECISIONS 17).
  final ValueChanged<bool>? onHolding;

  /// Drawn on the red state bar: a light button that fills white.
  final bool onAlert;

  /// In a bar or toolbar: neutral at rest. In a dialog the button is the
  /// main action and stands in its level colour from the start.
  final bool quiet;

  final IconData icon;
  final String label;
  final VoidCallback onConfirmed;
  final Duration hold;

  /// Visible word: makes the button a text button.
  final String? text;

  /// Colour of ring and fill: accent ([HoldLevel.confirm]) or error
  /// ([HoldLevel.danger]).
  final HoldLevel level;

  /// Button filled with the level colour (an active state).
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
      _holding(false);
      widget.onConfirmed();
    }
  }

  bool _isHolding = false;

  void _holding(bool on) {
    if (_isHolding == on) return;
    _isHolding = on;
    widget.onHolding?.call(on);
  }

  void _press() {
    _holding(true);
    _progress.forward(from: 0);
  }

  /// The button can be gone already when the finger lifts (the confirmed
  /// action replaced it).
  void _release() {
    if (!mounted) return;
    _holding(false);
    if (_progress.isCompleted) return;
    _progress.reverse();
  }

  @override
  void didUpdateWidget(HoldButton old) {
    super.didUpdateWidget(old);
    if (old.hold != widget.hold) _progress.duration = widget.hold;
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final c = widget.onAlert
        ? Colors.white
        : widget.level == HoldLevel.danger
        ? t.error
        : t.accent;
    final enabled = widget.enabled;
    final Widget body;
    if (widget.text == null) {
      body = SizedBox(
        width: 44,
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _progress,
              builder: (context, _) => SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  value: _progress.value,
                  strokeWidth: 3,
                  color: c,
                  backgroundColor: t.borderHairline,
                ),
              ),
            ),
            Icon(widget.icon, size: 18, color: enabled ? t.textPrimary : t.textTertiary),
          ],
        ),
      );
    } else {
      // The darker red and the button colours of the theme keep the word at
      // 4.5:1 or better on the fill.
      final danger = widget.level == HoldLevel.danger;
      final fill = danger ? t.mute : t.accent;
      final onFill = danger ? Colors.white : t.onAccent;
      final solid = !widget.onAlert && enabled && (widget.filled || !widget.quiet);
      body = SizedBox(
        height: 44,
        // Only as wide as the pill: a dialog's action bar stays one row.
        child: Center(
          widthFactor: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.control),
            child: Container(
              height: 32,
              color: widget.onAlert
                  ? Colors.white.withValues(alpha: 0.22)
                  : solid
                  ? fill
                  : t.bgControl,
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, child) => Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_progress.value > 0)
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: _progress.value,
                          child: ColoredBox(
                            // Away from the word's colour, so it stays readable.
                            color: solid
                                ? (onFill.computeLuminance() > 0.5 ? Colors.black : Colors.white)
                                      .withValues(alpha: 0.35)
                                : c,
                          ),
                        ),
                      ),
                    child!,
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
                  child: AnimatedBuilder(
                    animation: _progress,
                    builder: (context, _) {
                      final fg = widget.onAlert
                          ? (_progress.value > 0.5 ? t.mute : Colors.white)
                          : !enabled
                          ? t.textTertiary
                          : (solid || _progress.value > 0.5)
                          ? onFill
                          : t.textPrimary;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(widget.icon, size: 14, color: fg),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              widget.text!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body.copyWith(
                                color: fg,
                                fontWeight: solid ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onLongPress: enabled ? widget.onConfirmed : null,
      child: Tooltip(
        message: widget.label,
        child: Listener(
          onPointerDown: enabled ? (_) => _press() : null,
          onPointerUp: (_) => _release(),
          onPointerCancel: (_) => _release(),
          child: body,
        ),
      ),
    );
  }
}
