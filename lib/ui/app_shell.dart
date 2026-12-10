import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../app/fleet.dart';
import 'keys.dart';
import 'l10n_ext.dart';
import 'screens/about_screen.dart';
import 'screens/channel_workspace_screen.dart';
import 'screens/overview_screen.dart';
import 'screens/placeholder_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_theme.dart';
import 'theme/tokens.dart';
import 'widgets/event_log_panel.dart';
import 'widgets/hold_button.dart';
import 'widgets/state_badges.dart';

enum ShellDestination { overview, groups, presets, settings }

/// Top bar, navigation (rail on wide screens, bottom bar on narrow ones),
/// mode frame, UI lock and event log around the current screen.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller, this.initial = ShellDestination.overview});

  final AppController controller;
  final ShellDestination initial;

  /// Narrower than this: bottom navigation bar (section 12, responsive).
  static const double railBreakpoint = 720;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  late ShellDestination _destination = widget.initial;

  /// Open channel workspace (shown in place of the overview), or null.
  ({String host, WorkspaceChannel channel})? _workspace;

  ShellDestination get destination => _destination;
  ({String host, WorkspaceChannel channel})? get workspace => _workspace;

  /// Navigating (also to the overview itself) closes the channel workspace.
  void go(ShellDestination d) => setState(() {
    _destination = d;
    _workspace = null;
  });

  /// Opens the channel workspace of [host] on [channel] (spec 5).
  void openWorkspace(String host, WorkspaceChannel channel) => setState(() {
    _destination = ShellDestination.overview;
    _workspace = (host: host, channel: channel);
  });

  AppController get _c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= AppShell.railBreakpoint;
    final demo = _c.mode == AppMode.demo;
    final locked = _c.uiLocked;

    final destinations = [
      (ShellDestination.overview, AppKeys.navOverview, Icons.dashboard_outlined, l10n.navOverview),
      (ShellDestination.groups, AppKeys.navGroups, Icons.join_inner, l10n.navGroups),
      (ShellDestination.presets, AppKeys.navPresets, Icons.folder_open, l10n.navPresets),
      (ShellDestination.settings, AppKeys.navSettings, Icons.settings_outlined, l10n.navSettings),
    ];

    final Widget screen = switch (_destination) {
      ShellDestination.overview when _workspace != null => ChannelWorkspaceScreen(
        controller: _c,
        host: _workspace!.host,
        channel: _workspace!.channel,
        onSelect: (ch) => openWorkspace(_workspace!.host, ch),
        onBack: () => go(ShellDestination.overview),
      ),
      ShellDestination.overview => OverviewScreen(controller: _c, onOpenChannel: openWorkspace),
      ShellDestination.groups => PlaceholderScreen(
        key: AppKeys.screenGroups,
        icon: Icons.join_inner,
        title: l10n.navGroups,
      ),
      ShellDestination.presets => PlaceholderScreen(
        key: AppKeys.screenPresets,
        icon: Icons.folder_open,
        title: l10n.navPresets,
      ),
      ShellDestination.settings => SettingsScreen(controller: _c),
    };

    final body = Column(
      children: [
        if (demo)
          _Banner(
            key: AppKeys.demoBanner,
            color: t.demoFrame,
            icon: Icons.science_outlined,
            text: l10n.demoBanner,
          ),
        if (locked)
          _Banner(
            key: AppKeys.uiLockedBanner,
            color: t.borderStrong,
            icon: Icons.lock_outline,
            text: l10n.uiLockedBanner,
          ),
        // View only: every control except navigation, meters and unlock is
        // disabled (section 3.1).
        Expanded(
          child: AbsorbPointer(
            absorbing: locked,
            child: ExcludeFocus(excluding: locked, child: screen),
          ),
        ),
        EventLogPanel(log: _c.eventLog),
      ],
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.comma, meta: true): () =>
            go(ShellDestination.settings),
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () =>
            go(ShellDestination.settings),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(l10n.appTitle),
            actions: [
              _FleetSummary(fleet: _c.fleet),
              const SizedBox(width: 12),
              IconButton(
                key: AppKeys.discoveryToggle,
                tooltip: l10n.discoveryToggle,
                isSelected: _c.fleet?.discoveryOpen ?? false,
                icon: const Icon(Icons.radar),
                onPressed: locked || _c.fleet == null
                    ? null
                    : () {
                        final f = _c.fleet!;
                        f.setDiscoveryOpen(!f.discoveryOpen);
                        if (f.discoveryOpen) go(ShellDestination.overview);
                      },
              ),
              _ModeSwitch(controller: _c, enabled: !locked),
              const SizedBox(width: 8),
              if (!locked) _MuteAllButton(controller: _c),
              if (locked)
                HoldButton(
                  key: AppKeys.uiUnlock,
                  icon: Icons.lock_open,
                  label: l10n.unlockHold,
                  onConfirmed: _c.unlockUi,
                )
              else
                IconButton(
                  key: AppKeys.uiLock,
                  tooltip: l10n.lockUi,
                  icon: const Icon(Icons.lock_outline),
                  onPressed: _c.lockUi,
                ),
              PopupMenuButton<String>(
                key: AppKeys.moreMenu,
                tooltip: l10n.moreMenu,
                onSelected: (v) =>
                    v == 'about' ? AboutScreen.open(context) : go(ShellDestination.settings),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    key: AppKeys.menuSettings,
                    value: 'settings',
                    child: Text(l10n.navSettings),
                  ),
                  PopupMenuItem(key: AppKeys.menuAbout, value: 'about', child: Text(l10n.about)),
                ],
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: DecoratedBox(
            // Demo mode has its own frame colour (section 3.1).
            decoration: BoxDecoration(
              border: demo ? Border.all(color: t.demoFrame, width: 3) : null,
            ),
            child: wide
                ? Row(
                    children: [
                      NavigationRail(
                        selectedIndex: _destination.index,
                        labelType: NavigationRailLabelType.all,
                        onDestinationSelected: (i) => go(ShellDestination.values[i]),
                        destinations: [
                          for (final (_, key, icon, label) in destinations)
                            NavigationRailDestination(
                              icon: Icon(icon, key: key),
                              label: Text(label),
                            ),
                        ],
                      ),
                      VerticalDivider(width: 1, color: t.borderHairline),
                      Expanded(child: body),
                    ],
                  )
                : body,
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _destination.index,
                  onDestinationSelected: (i) => go(ShellDestination.values[i]),
                  destinations: [
                    for (final (_, key, icon, label) in destinations)
                      NavigationDestination(
                        icon: Icon(icon, key: key),
                        label: label,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({super.key, required this.color, required this.icon, required this.text});
  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: color.withValues(alpha: 0.15),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: AppText.sectionLabel.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// `● 4/4 in sync`, or the worst state with its count (section 3.1).
class _FleetSummary extends StatelessWidget {
  const _FleetSummary({required this.fleet});
  final Fleet? fleet;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final summary = fleet?.summary;
    final total = fleet?.devices.length ?? 0;
    final String text;
    final FleetHealth? health;
    if (summary == null) {
      text = l10n.summaryNoDevices;
      health = null;
    } else if (summary.health == FleetHealth.inSync) {
      text = l10n.summaryAllInSync(summary.count, total);
      health = FleetHealth.inSync;
    } else {
      text = l10n.summaryWorst(summary.count, l10n.health(summary.health));
      health = summary.health;
    }
    final look = health == null ? null : healthLook(health, t);
    return Semantics(
      key: AppKeys.fleetSummary,
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (look != null) Icon(look.icon, size: 16, color: look.color),
          const SizedBox(width: 6),
          Text(text, style: AppText.label.copyWith(color: look?.color ?? t.textSecondary)),
        ],
      ),
    );
  }
}

/// Mute all / unmute all (spec 3.1, 9): press and hold 1 s, result per amp
/// in the log and summed up in a snack bar.
class _MuteAllButton extends StatelessWidget {
  const _MuteAllButton({required this.controller});
  final AppController controller;

  Future<void> _run(BuildContext context, bool muted) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final results = await controller.muteAll(muted: muted);
    final ok = results.where((r) => r.ok).length;
    final failed = [
      for (final r in results)
        if (!r.ok) r.device.displayName,
    ];
    final String text;
    if (results.isEmpty) {
      text = l10n.muteAllNone;
    } else {
      final head = muted
          ? l10n.muteAllResult(ok, results.length)
          : l10n.unmuteAllResult(ok, results.length);
      text = failed.isEmpty ? head : '$head. ${l10n.muteAllFailed(failed.join(', '))}';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text, key: AppKeys.muteAllResult)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final allMuted = controller.fleet?.allOutputsMuted ?? false;
    return allMuted
        ? HoldButton(
            key: AppKeys.unmuteAll,
            icon: Icons.volume_up_outlined,
            label: l10n.unmuteAllHold,
            onConfirmed: () => _run(context, false),
          )
        : HoldButton(
            key: AppKeys.muteAll,
            icon: Icons.volume_off_outlined,
            label: l10n.muteAllHold,
            onConfirmed: () => _run(context, true),
          );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.controller, required this.enabled});
  final AppController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mode = controller.mode;
    return Semantics(
      label: l10n.modeSwitchLabel,
      child: SegmentedButton<AppMode>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
            value: AppMode.live,
            label: Text(l10n.modeLive, key: AppKeys.modeLive),
          ),
          ButtonSegment(
            value: AppMode.demo,
            label: Text(l10n.modeDemo, key: AppKeys.modeDemo),
          ),
        ],
        selected: {?mode},
        emptySelectionAllowed: true,
        onSelectionChanged: enabled
            ? (s) {
                if (s.isNotEmpty) controller.setMode(s.first);
              }
            : null,
      ),
    );
  }
}
