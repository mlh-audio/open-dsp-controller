import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Next-step hint (addendum section 3): a single line at the bottom of the
/// work area, never a dialog. `Hide` dismisses this step for the show; the
/// setting `Show next-step hints` turns all of them off.
class NextStepBar extends StatelessWidget {
  const NextStepBar({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final step = controller.nextStep;
    if (step == null) return const SizedBox.shrink();
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final fleet = controller.fleet;
    final text = switch (step) {
      NextStep.findAmps => l10n.hintFindAmps,
      NextStep.nameAmps => l10n.hintNameAmps,
      NextStep.addLocations => l10n.hintAddLocations,
      NextStep.nameOutputs => l10n.hintNameOutputs,
      NextStep.buildGroups => l10n.hintBuildGroups,
    };
    final VoidCallback? action = switch (step) {
      NextStep.findAmps when controller.mode == AppMode.live && fleet != null =>
        () => fleet.setDiscoveryOpen(true),
      _ => null,
    };
    return Semantics(
      key: AppKeys.nextStepHint,
      container: true,
      label: l10n.nextStepSemantics(text),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: t.hint.withValues(alpha: 0.08),
          border: Border(top: BorderSide(color: t.hint.withValues(alpha: 0.25))),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpace.l, 2, AppSpace.s, 2),
        child: Row(
          children: [
            Icon(Icons.lightbulb_outline_rounded, size: 16, color: t.hint),
            const SizedBox(width: AppSpace.s),
            Text(
              l10n.nextStep,
              style: AppText.label.copyWith(color: t.hint, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: AppSpace.s),
            Expanded(
              child: Text(
                text,
                style: AppText.label.copyWith(color: t.textSecondary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (action != null)
              TextButton(
                key: AppKeys.nextStepAction,
                onPressed: action,
                child: Text(l10n.findAmps),
              ),
            IconButton(
              key: AppKeys.nextStepDismiss,
              tooltip: l10n.nextStepDismiss,
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              onPressed: () => controller.dismissHint(step),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
