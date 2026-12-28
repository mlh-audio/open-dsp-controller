import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/show_library.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'state_badges.dart';

/// "Ältere Stände …": the earlier versions the library kept of a show.
/// Opening one replaces the show's content; the content it had until then
/// is kept as a version, too. Nothing is sent: the show opens offline.
Future<void> showVersionsWithDialog(
  BuildContext context,
  AppController c, {
  required String id,
  required String name,
}) async {
  final versions = await c.library.versions(id);
  if (!context.mounted) return;
  final picked = await showDialog<ShowVersion>(
    context: context,
    builder: (_) => TouchButtons(
      child: _VersionsDialog(name: name, versions: versions),
    ),
  );
  if (picked == null) return;
  await c.restoreShowVersion(id, picked.key);
}

class _VersionsDialog extends StatefulWidget {
  const _VersionsDialog({required this.name, required this.versions});
  final String name;
  final List<ShowVersion> versions;

  @override
  State<_VersionsDialog> createState() => _VersionsDialogState();
}

class _VersionsDialogState extends State<_VersionsDialog> {
  ShowVersion? _selected;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String when(DateTime d) {
      final x = d.toLocal();
      return '${DateFormat.yMMMEd(locale).format(x)}, ${DateFormat.Hm(locale).format(x)}';
    }

    return AppDialog(
      key: AppKeys.showVersionsDialog,
      title: Row(
        children: [
          Flexible(child: Text(l10n.showVersionsTitle(widget.name))),
          const SizedBox(width: AppSpace.xs),
          InfoTip(l10n.showVersionsTip),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.versions.isEmpty)
              Text(l10n.showVersionsNone, style: AppText.body.copyWith(color: t.textSecondary))
            else
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final v in widget.versions)
                        ListTile(
                          key: AppKeys.showVersion(v.key),
                          dense: true,
                          selected: v == _selected,
                          selectedTileColor: t.selectedFill,
                          selectedColor: t.textPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.control),
                          ),
                          leading: Icon(
                            v == _selected ? Icons.check_rounded : Icons.history_rounded,
                            size: 18,
                            color: v == _selected ? t.accent : t.textTertiary,
                          ),
                          title: Text(when(v.saved)),
                          subtitle: Text(
                            [
                              l10n.ampsInShow(v.ampCount),
                              l10n.groupsInShow(v.groupCount),
                              l10n.scenesInShow(v.sceneCount),
                            ].join(' · '),
                          ),
                          onTap: () => setState(() => _selected = v),
                        ),
                    ],
                  ),
                ),
              ),
            if (widget.versions.isNotEmpty) ...[
              const SizedBox(height: AppSpace.m),
              Text(l10n.showVersionsOffline, style: AppText.body.copyWith(color: t.textPrimary)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: AppKeys.showVersionOpen,
          onPressed: _selected == null ? null : () => Navigator.pop(context, _selected),
          child: Text(l10n.showVersionsOpen),
        ),
      ],
    );
  }
}
