import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Press-and-hold button with a progress ring (section 3.1: unlock, mute
/// all). Fires [onConfirmed] after [hold]; releasing earlier cancels.
/// Screen readers confirm with their long-press action.
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onConfirmed,
    this.hold = const Duration(seconds: 1),
  });

  final IconData icon;
  final String label;
  final VoidCallback onConfirmed;
  final Duration hold;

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
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onLongPress: widget.onConfirmed,
      child: Tooltip(
        message: widget.label,
        child: Listener(
          onPointerDown: (_) => _progress.forward(from: 0),
          onPointerUp: (_) => _release(),
          onPointerCancel: (_) => _release(),
          child: SizedBox(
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
                      color: t.accent,
                      backgroundColor: t.borderHairline,
                    ),
                  ),
                ),
                Icon(widget.icon, size: 18, color: t.textPrimary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
