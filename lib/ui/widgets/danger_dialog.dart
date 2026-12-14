import 'package:material_ui/material_ui.dart';

import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'hold_button.dart';

/// Level 3 question (DECISIONS global rules, 14): title, one sentence on the
/// consequence, red 2 s hold. Cancel has the focus; Esc cancels, Enter never
/// triggers the hold. Pops `true` when the hold completes.
class DangerDialog extends StatelessWidget {
  const DangerDialog({
    super.key,
    required this.title,
    required this.warning,
    required this.holdText,
    this.body,
    this.unverified,
    this.footer,
    this.extra,
  });

  /// Replaces the standard footer (Esc cancels, Enter does nothing).
  final String? footer;

  /// More content under the warning (e.g. a mute checkbox).
  final Widget? extra;

  final String title;
  final String? body;
  final String warning;
  final String? unverified;
  final String holdText;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    Widget line(IconData icon, Color c, String s) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: c),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(s, style: AppText.body.copyWith(color: t.textPrimary)),
          ),
        ],
      ),
    );
    return AppDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (body != null) Text(body!, style: AppText.body.copyWith(color: t.textSecondary)),
            line(Icons.warning_amber_rounded, t.deviating, warning),
            if (unverified != null) line(Icons.help_outline, t.unverified, unverified!),
            if (extra != null) ...[const SizedBox(height: AppSpace.s), extra!],
            const SizedBox(height: AppSpace.m),
            Text(footer ?? l10n.dangerFooter, style: AppText.label.copyWith(color: t.textTertiary)),
          ],
        ),
      ),
      actions: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              key: AppKeys.eqDangerCancel,
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancel),
            ),
            const SizedBox(width: AppSpace.s),
            HoldButton(
              key: AppKeys.eqDangerHold,
              icon: Icons.touch_app_outlined,
              label: holdText,
              text: holdText,
              level: HoldLevel.danger,
              hold: const Duration(seconds: 2),
              onConfirmed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ],
    );
  }
}
