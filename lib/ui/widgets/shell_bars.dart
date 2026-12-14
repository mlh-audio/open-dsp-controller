import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Look of a bar under the top bar (design v4 R4).
enum ShellBarTone {
  /// A mode or a note (offline, view only): toolbar grey, no hue.
  neutral,

  /// Needs a look (show and amps differ): orange glyph on grey.
  warning,

  /// A state that affects the sound (all outputs muted): red bar.
  alert,
}

/// One full-width bar under the top bar: glyph, bold title, a sentence and
/// an action on the right. Only one sentence; it never asks for anything
/// the action does not do.
class ShellBar extends StatelessWidget {
  const ShellBar({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.shortText,
    this.action,
    this.tone = ShellBarTone.neutral,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? text;

  /// Used instead of [text] on narrow windows (iPad portrait).
  final String? shortText;
  final Widget? action;
  final ShellBarTone tone;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final alert = tone == ShellBarTone.alert;
    final bg = alert ? t.mute : t.bgToolbar;
    final fg = alert ? Colors.white : t.textPrimary;
    final fg2 = alert ? Colors.white.withValues(alpha: 0.9) : t.textSecondary;
    final glyph =
        iconColor ??
        switch (tone) {
          ShellBarTone.neutral => t.textSecondary,
          ShellBarTone.warning => t.deviating,
          ShellBarTone.alert => Colors.white,
        };
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 760;
        final sentence = narrow ? (shortText ?? text) : text;
        return Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: bg,
            border: alert ? null : Border(bottom: BorderSide(color: t.borderHairline)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: AppSpace.xs),
          child: Row(
            children: [
              Icon(icon, size: 16, color: glyph),
              const SizedBox(width: AppSpace.s),
              Text(
                title,
                style: AppText.body.copyWith(color: fg, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: sentence == null
                    ? const SizedBox.shrink()
                    : Text(
                        sentence,
                        style: AppText.body.copyWith(color: fg2),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
              if (action != null) ...[const SizedBox(width: AppSpace.m), action!],
            ],
          ),
        );
      },
    );
  }
}
