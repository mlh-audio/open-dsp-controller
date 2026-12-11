import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'group_widgets.dart';
import 'inline_name.dart';
import 'panel.dart';
import 'state_badges.dart';

/// Where the sidebar points to (design addendum 3).
enum SidebarTarget { livePage, overview, scenes, groups, settings }

/// Sidebar (addendum 3): Show (live page, overview, scenes), amps with a
/// status dot (`+` opens the discovery list), groups, settings at the
/// bottom. The operating mode switch (Setup / Operate) waits until its
/// effect is specified.
class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.controller,
    required this.selected,
    required this.selectedHost,
    required this.onGo,
    required this.onOpenAmp,
    required this.enabled,
    this.selectedGroup,
    this.onOpenGroup,
  });

  /// The group open on the groups screen.
  final String? selectedGroup;

  /// Opens a group (null: the list of groups).
  final ValueChanged<String?>? onOpenGroup;

  final AppController controller;

  /// The screen shown, or null while an amp page is open.
  final SidebarTarget? selected;

  /// The amp whose page is open.
  final String? selectedHost;
  final ValueChanged<SidebarTarget> onGo;
  final ValueChanged<String> onOpenAmp;

  /// False while the UI is locked: navigation stays, `+` does not.
  final bool enabled;

  static const double width = 232;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final fleet = controller.fleet;
    final devices = fleet?.devices ?? const <FleetDevice>[];

    Widget nav(SidebarTarget target, Key key, IconData icon, String label) => SidebarItem(
      key: key,
      icon: Icon(icon, size: 18),
      label: label,
      selected: selected == target,
      onTap: () => onGo(target),
    );

    return Container(
      width: width,
      color: t.bgBase,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.l, AppSpace.m, AppSpace.m),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.s, 0, AppSpace.s, AppSpace.l),
                  child: _ShowHeader(controller: controller, enabled: enabled),
                ),
                _Heading(l10n.sidebarShow),
                nav(
                  SidebarTarget.livePage,
                  AppKeys.navLivePage,
                  Icons.space_dashboard_outlined,
                  l10n.navLivePage,
                ),
                nav(
                  SidebarTarget.overview,
                  AppKeys.navOverview,
                  Icons.grid_view_rounded,
                  l10n.navOverview,
                ),
                nav(SidebarTarget.scenes, AppKeys.navScenes, Icons.history_rounded, l10n.navScenes),
                const SizedBox(height: AppSpace.l),
                _Heading(
                  l10n.sidebarAmps,
                  action: IconButton(
                    key: AppKeys.discoveryToggle,
                    tooltip: l10n.discoveryToggle,
                    isSelected: fleet?.discoveryOpen ?? false,
                    iconSize: 16,
                    visualDensity: VisualDensity.compact,
                    color: t.textTertiary,
                    selectedIcon: Icon(Icons.close_rounded, color: t.accent),
                    icon: const Icon(Icons.add_rounded),
                    onPressed: !enabled || fleet == null
                        ? null
                        : () {
                            fleet.setDiscoveryOpen(!fleet.discoveryOpen);
                            if (fleet.discoveryOpen) onGo(SidebarTarget.overview);
                          },
                  ),
                ),
                if (devices.isEmpty)
                  _Hint(l10n.sidebarNoAmps)
                else
                  for (final d in devices)
                    SidebarItem(
                      key: AppKeys.sidebarAmp(d.host),
                      icon: StatusDot(
                        controller.mode == AppMode.offline
                            ? t.textTertiary
                            : healthLook(d.health, t).color,
                      ),
                      label: d.displayName,
                      trailing: d.host,
                      selected: selectedHost == d.host,
                      semanticsLabel: '${d.displayName}, ${l10n.health(d.health)}',
                      onTap: () => onOpenAmp(d.host),
                    ),
                const SizedBox(height: AppSpace.l),
                _Heading(
                  l10n.navGroups,
                  action: IconButton(
                    key: AppKeys.sidebarNewGroup,
                    tooltip: l10n.groupNewEmpty,
                    iconSize: 16,
                    visualDensity: VisualDensity.compact,
                    color: t.textTertiary,
                    icon: const Icon(Icons.add_rounded),
                    onPressed: !enabled || controller.show == null
                        ? null
                        : () async {
                            final groups = controller.groups;
                            final name = await askGroupName(
                              context,
                              suggested: l10n.groupDefaultName(groups.groups.length + 1),
                            );
                            if (name == null) return;
                            final g = groups.create(name, const []);
                            if (g != null) onOpenGroup?.call(g.id);
                          },
                  ),
                ),
                if (controller.groups.groups.isEmpty)
                  SidebarItem(
                    key: AppKeys.navGroups,
                    icon: const Icon(Icons.layers_outlined, size: 18),
                    label: l10n.sidebarNoGroups,
                    muted: true,
                    selected: selected == SidebarTarget.groups,
                    onTap: () => onGo(SidebarTarget.groups),
                  )
                else
                  for (final g in controller.groups.groups)
                    SidebarItem(
                      key: AppKeys.sidebarGroup(g.id),
                      icon: const Icon(Icons.layers_outlined, size: 18),
                      label: g.name,
                      trailing: formatOffset(context, g.volumeOffsetDb),
                      selected: selectedGroup == g.id,
                      semanticsLabel: l10n.sidebarGroupSemantics(
                        g.name,
                        formatOffset(context, g.volumeOffsetDb),
                      ),
                      onTap: () => onOpenGroup?.call(g.id),
                    ),
                if (controller.groups.groups.isNotEmpty)
                  SidebarItem(
                    key: AppKeys.navGroups,
                    icon: const Icon(Icons.more_horiz_rounded, size: 18),
                    label: l10n.sidebarAllGroups,
                    muted: true,
                    selected: selected == SidebarTarget.groups && selectedGroup == null,
                    onTap: () => onOpenGroup?.call(null),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: t.borderHairline),
          Padding(
            padding: const EdgeInsets.all(AppSpace.m),
            child: nav(
              SidebarTarget.settings,
              AppKeys.navSettings,
              Icons.settings_outlined,
              l10n.navSettings,
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.action});
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s, 0, 0, AppSpace.xs),
    child: SizedBox(height: 28, child: SectionLabel(text, trailing: action)),
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: AppSpace.xs),
    child: Text(text, style: AppText.label.copyWith(color: AppTokens.of(context).textTertiary)),
  );
}

/// One row of the sidebar: icon or status dot, label, optional secondary
/// text on the right; the selected row is raised.
class SidebarItem extends StatelessWidget {
  const SidebarItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailing,
    this.muted = false,
    this.semanticsLabel,
  });

  final Widget icon;
  final String label;
  final String? trailing;
  final bool selected;
  final bool muted;
  final VoidCallback onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final r = BorderRadius.circular(AppRadii.control);
    return Semantics(
      label: semanticsLabel ?? label,
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Material(
          color: selected ? t.bgElevated : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: r,
            side: BorderSide(color: selected ? t.borderHairline : Colors.transparent),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: r,
            child: SizedBox(
              height: 34,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      child: IconTheme(
                        data: IconThemeData(color: selected ? t.accent : t.textSecondary),
                        child: Center(child: icon),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s + 2),
                    Expanded(
                      child: Text(
                        label,
                        style: AppText.body.copyWith(
                          color: muted ? t.textTertiary : t.textPrimary,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: AppSpace.s),
                      Text(
                        trailing!,
                        style: AppText.label.copyWith(
                          color: t.textTertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Show name (double-click or long press renames it) and its save state
/// (addendum decision 3: autosave every 30 s; the demo show is not saved).
class _ShowHeader extends StatelessWidget {
  const _ShowHeader({required this.controller, required this.enabled});
  final AppController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final show = controller.show;
    final saved = show?.savedAt;
    final state = show == null
        ? ''
        : show.demo
        ? l10n.showDemoNotSaved
        : saved == null
        ? l10n.showAutosave
        : l10n.showSavedAt(
            DateFormat.Hm(Localizations.localeOf(context).toLanguageTag()).format(saved.toLocal()),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.appTitle.toUpperCase(),
          style: AppText.sectionLabel.copyWith(color: t.textTertiary),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpace.xs),
        InlineName(
          key: AppKeys.showName,
          fieldKey: AppKeys.showNameField,
          value: show == null ? '' : (show.demo ? l10n.connectionDemo : show.name),
          enabled: enabled && show != null && !show.demo,
          maxLength: 60,
          semanticsLabel: l10n.showNameSemantics(show?.name ?? ''),
          style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 15),
          onSubmit: controller.renameShow,
        ),
        const SizedBox(height: 2),
        Text(
          state,
          key: AppKeys.showSaveState,
          style: AppText.label.copyWith(color: t.textTertiary),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
