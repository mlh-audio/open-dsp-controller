import 'package:material_ui/material_ui.dart';

import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Navigation target whose content follows in a later milestone.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.icon, required this.title, this.message});

  final IconData icon;
  final String title;

  /// What is missing and what comes next; defaults to "comes later".
  final String? message;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: t.textTertiary),
            const SizedBox(height: 12),
            Text(title, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
            const SizedBox(height: 4),
            Text(
              message ?? context.l10n.comingLater,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: t.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
