import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/panel.dart';
import '../widgets/show_sync_dialog.dart' show openShowFileWithMessage;

/// Start screen (addendum 4.1): new show, find amps (creates a new show),
/// the shows of the library with their counts, and the demo show as a
/// small link. Templates (Top/Sub, Monitor) start a show with empty
/// groups that fill from the channel names (U6); `Open show file…` opens a
/// file with a file dialog (U7). App name and icon are placeholders until
/// the product owner decides them.
class StartScreen extends StatelessWidget {
  const StartScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final shows = controller.recentShows;
    final untitled = l10n.untitledShow;
    return Scaffold(
      key: AppKeys.screenStart,
      backgroundColor: t.bgCanvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(AppSpace.xl),
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.tile),
                        color: t.accent.withValues(alpha: 0.14),
                        border: Border.all(color: t.accent.withValues(alpha: 0.4)),
                      ),
                      child: Icon(Icons.graphic_eq_rounded, color: t.accent),
                    ),
                    const SizedBox(width: AppSpace.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.appTitle,
                            style: AppText.displayTitle.copyWith(color: t.textPrimary),
                          ),
                          Text(
                            l10n.startSubtitle,
                            style: AppText.body.copyWith(color: t.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xl),
                LayoutBuilder(
                  builder: (context, c) {
                    final tiles = [
                      _ActionTile(
                        key: AppKeys.startNewShow,
                        icon: Icons.add_rounded,
                        title: l10n.newShow,
                        subtitle: l10n.newShowHint,
                        primary: true,
                        onTap: () => unawaited(controller.newShow(untitled, findAmps: false)),
                      ),
                      _ActionTile(
                        key: AppKeys.startFindAmps,
                        icon: Icons.radar_rounded,
                        title: l10n.findAmps,
                        subtitle: l10n.findAmpsHint,
                        onTap: () => unawaited(controller.newShow(untitled)),
                      ),
                    ];
                    if (c.maxWidth < 460) {
                      return Column(
                        children: [
                          tiles[0],
                          const SizedBox(height: AppSpace.m),
                          tiles[1],
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[0]),
                          const SizedBox(width: AppSpace.m),
                          Expanded(child: tiles[1]),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpace.m),
                Wrap(
                  key: AppKeys.startTemplates,
                  spacing: AppSpace.s,
                  runSpacing: AppSpace.s,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.startFromTemplate,
                      style: AppText.label.copyWith(color: t.textTertiary),
                    ),
                    OutlinedButton.icon(
                      key: AppKeys.startTemplateTopSub,
                      icon: const Icon(Icons.speaker_group_outlined, size: 16),
                      label: Text(l10n.templateTopSub),
                      onPressed: () => unawaited(
                        controller.newShow(
                          l10n.templateTopSub,
                          groups: [l10n.templateGroupSubs, l10n.templateGroupTops],
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      key: AppKeys.startTemplateMonitor,
                      icon: const Icon(Icons.surround_sound_outlined, size: 16),
                      label: Text(l10n.templateMonitor),
                      onPressed: () => unawaited(
                        controller.newShow(
                          l10n.templateMonitor,
                          groups: [l10n.templateGroupWedges, l10n.templateGroupSidefills],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xl),
                SectionLabel(
                  l10n.recentShows,
                  trailing: TextButton.icon(
                    key: AppKeys.startOpenShowFile,
                    onPressed: () => unawaited(openShowFileWithMessage(context, controller)),
                    icon: const Icon(Icons.file_open_outlined, size: 16),
                    label: Text(l10n.menuOpenShowFile),
                  ),
                ),
                const SizedBox(height: AppSpace.s),
                if (shows.isEmpty)
                  Padding(
                    key: AppKeys.startNoShows,
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.m),
                    child: Text(
                      l10n.noShowsYet,
                      style: AppText.body.copyWith(color: t.textTertiary),
                    ),
                  )
                else
                  for (final e in shows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s),
                      child: _RecentShow(controller: controller, entry: e),
                    ),
                const SizedBox(height: AppSpace.l),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: AppKeys.startDemo,
                    onPressed: () => unawaited(controller.openDemoShow(l10n.connectionDemo)),
                    icon: const Icon(Icons.science_outlined, size: 16),
                    label: Text(l10n.menuOpenDemo),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final r = BorderRadius.circular(AppRadii.card);
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Panel(
            selected: primary,
            child: Row(
              children: [
                Icon(icon, color: primary ? t.accent : t.textSecondary),
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: AppText.label.copyWith(color: t.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentShow extends StatelessWidget {
  const _RecentShow({required this.controller, required this.entry});
  final AppController controller;
  final ShowEntry entry;

  Future<void> _delete(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.deleteShowTitle(entry.name)),
        content: Text(l10n.deleteShowBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.recentShowDeleteConfirm,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteShow),
          ),
        ],
      ),
    );
    if (ok ?? false) await controller.deleteShow(entry.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final when = entry.modified.toLocal();
    final date = '${DateFormat.yMMMd(locale).format(when)}, ${DateFormat.Hm(locale).format(when)}';
    final counts = [
      l10n.ampsInShow(entry.ampCount),
      l10n.groupsInShow(entry.groupCount),
      l10n.scenesInShow(entry.sceneCount),
    ].join(' · ');
    final r = BorderRadius.circular(AppRadii.card);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: AppKeys.recentShow(entry.id),
        borderRadius: r,
        onTap: () => unawaited(controller.openShow(entry.id)),
        child: Panel(
          padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.s, AppSpace.m),
          child: Row(
            children: [
              Icon(Icons.description_outlined, size: 20, color: t.textSecondary),
              const SizedBox(width: AppSpace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      style: AppText.cardHeader.copyWith(color: t.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$date · $counts',
                      style: AppText.label.copyWith(color: t.textTertiary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                key: AppKeys.recentShowDelete(entry.id),
                tooltip: l10n.deleteShow,
                onPressed: () => _delete(context),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
