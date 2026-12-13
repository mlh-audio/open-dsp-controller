import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../app_shell.dart' show runUndo;
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'hold_button.dart';
import 'problems.dart';
import 'show_sync_dialog.dart' show openShowFileWithMessage, saveShowFileWithMessage;
import 'sidebar.dart' show ModeBadge;

/// Top bar (design v4 R4): screen title and subtitle on the left; undo,
/// redo, the problem counter, mute all, the lock, the inspector toggle and
/// the menu (settings, about, demo show, show files) on the right. The amps
/// summary lives in the status bar, the mode label (DEMO / OFFLINE) in the
/// sidebar; without the sidebar it sits next to the title
/// ([showModeBadge]).
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.controller,
    required this.title,
    required this.onToggleInspector,
    required this.inspectorOpen,
    required this.onSettings,
    required this.onAbout,
    this.subtitle,
    this.onBack,
    this.onMenu,
    this.onJump,
    this.onOpenLog,
    this.showModeBadge = false,
  });

  /// Shows `DEMO` / `OFFLINE` next to the title (sidebar hidden).
  final bool showModeBadge;

  final AppController controller;
  final String title;
  final String? subtitle;

  /// Set on the amp page: back to the overview.
  final VoidCallback? onBack;

  /// Set on narrow windows: opens the sidebar drawer.
  final VoidCallback? onMenu;
  final bool inspectorOpen;
  final VoidCallback onToggleInspector;
  final VoidCallback onSettings;
  final VoidCallback onAbout;

  /// Problem list: go to a problem's spot, open the full log.
  final ProblemJump? onJump;
  final VoidCallback? onOpenLog;

  static const double height = 60;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final c = controller;
    final locked = c.uiLocked;
    final fleet = c.fleet;
    final history = fleet?.history;

    final undoStep = history?.nextUndo;
    final redoStep = history?.nextRedo;

    return LayoutBuilder(
      builder: (context, box) {
        // iPad portrait and small windows: counter without words.
        final narrow = box.maxWidth < 900;
        final badge = !showModeBadge
            ? null
            : switch (c.mode) {
                AppMode.demo => l10n.badgeDemo,
                AppMode.offline => l10n.badgeOffline,
                _ => null,
              };
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: t.bgToolbar,
            border: Border(bottom: BorderSide(color: t.borderHairline)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          child: Row(
            children: [
              if (onMenu != null)
                IconButton(
                  key: AppKeys.sidebarToggle,
                  tooltip: l10n.sidebarOpen,
                  onPressed: onMenu,
                  icon: const Icon(Icons.menu_rounded),
                ),
              if (onBack != null)
                IconButton(
                  key: AppKeys.workspaceBack,
                  tooltip: l10n.workspaceBack,
                  onPressed: onBack,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
              const SizedBox(width: AppSpace.xs),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            key: AppKeys.topBarTitle,
                            style: AppText.screenTitle.copyWith(color: t.textPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: AppText.label.copyWith(color: t.textTertiary),
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: AppSpace.s),
                      ModeBadge(
                        badge,
                        key: c.mode == AppMode.demo ? AppKeys.demoBanner : AppKeys.offlineBadge,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                key: AppKeys.undo,
                tooltip: undoStep == null
                    ? l10n.undoNothing
                    : l10n.undoTooltip('${undoStep.deviceName} · ${undoStep.what}'),
                onPressed: locked || undoStep == null ? null : () => runUndo(context, true),
                icon: const Icon(Icons.undo_rounded, size: 20),
              ),
              IconButton(
                key: AppKeys.redo,
                tooltip: redoStep == null
                    ? l10n.redoNothing
                    : l10n.redoTooltip('${redoStep.deviceName} · ${redoStep.what}'),
                onPressed: locked || redoStep == null ? null : () => runUndo(context, false),
                icon: const Icon(Icons.redo_rounded, size: 20),
              ),
              const SizedBox(width: AppSpace.s),
              ProblemCounter(
                controller: c,
                compact: narrow,
                onJump: onJump ?? (_) {},
                onOpenLog: onOpenLog ?? () {},
              ),
              const SizedBox(width: AppSpace.s),
              MuteAllButton(controller: c, compact: narrow),
              const SizedBox(width: AppSpace.xs),
              if (locked)
                HoldButton(
                  key: AppKeys.uiUnlock,
                  icon: Icons.lock_open_rounded,
                  label: l10n.unlockHold,
                  onConfirmed: c.unlockUi,
                )
              else
                IconButton(
                  key: AppKeys.uiLock,
                  tooltip: l10n.lockUi,
                  icon: const Icon(Icons.lock_outline_rounded, size: 20),
                  onPressed: c.lockUi,
                ),
              IconButton(
                key: AppKeys.inspectorToggle,
                tooltip: l10n.inspectorToggle,
                isSelected: inspectorOpen,
                selectedIcon: Icon(Icons.view_sidebar_rounded, size: 20, color: t.accent),
                icon: const Icon(Icons.view_sidebar_outlined, size: 20),
                onPressed: onToggleInspector,
              ),
              PopupMenuButton<String>(
                key: AppKeys.moreMenu,
                tooltip: l10n.moreMenu,
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (v) => switch (v) {
                  'about' => onAbout(),
                  'settings' => onSettings(),
                  'demo' => c.openDemoShow(l10n.connectionDemo),
                  'live' || 'close' => c.closeShow(),
                  'offline' => c.workOffline(),
                  'connect' => c.connectShow(),
                  'saveFile' => saveShowFileWithMessage(context, c),
                  'openFile' => openShowFileWithMessage(context, c),
                  _ => null,
                },
                itemBuilder: (context) => [
                  // Demo is a show of its own (addendum decision 4).
                  if (c.mode == AppMode.demo)
                    PopupMenuItem(
                      key: AppKeys.modeLive,
                      value: 'live',
                      enabled: !locked,
                      child: Text(l10n.menuLeaveDemo),
                    )
                  else
                    PopupMenuItem(
                      key: AppKeys.modeDemo,
                      value: 'demo',
                      enabled: !locked,
                      child: Text(l10n.menuOpenDemo),
                    ),
                  if (c.mode == AppMode.live && c.show != null && !c.show!.demo)
                    PopupMenuItem(
                      key: AppKeys.menuWorkOffline,
                      value: 'offline',
                      enabled: !locked && (c.show?.show.amps.isNotEmpty ?? false),
                      child: Text(l10n.menuWorkOffline),
                    ),
                  if (c.mode == AppMode.offline)
                    PopupMenuItem(
                      key: AppKeys.menuConnect,
                      value: 'connect',
                      enabled: !locked,
                      child: Text(l10n.offlineConnect),
                    ),
                  PopupMenuItem(
                    key: AppKeys.menuSaveShowFile,
                    value: 'saveFile',
                    child: Text(l10n.menuSaveShowFile),
                  ),
                  PopupMenuItem(
                    key: AppKeys.menuOpenShowFile,
                    value: 'openFile',
                    enabled: !locked,
                    child: Text(l10n.menuOpenShowFile),
                  ),
                  if (c.mode != AppMode.demo)
                    PopupMenuItem(
                      key: AppKeys.menuCloseShow,
                      value: 'close',
                      enabled: !locked,
                      child: Text(l10n.menuCloseShow),
                    ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    key: AppKeys.menuSettings,
                    value: 'settings',
                    child: Text(l10n.navSettings),
                  ),
                  PopupMenuItem(key: AppKeys.menuAbout, value: 'about', child: Text(l10n.about)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Mute all (addendum 8): compact pill, hold 2 s with a progress ring;
/// releasing early cancels; disabled while the UI is locked. Afterwards
/// the same 2 s hold unmutes by restoring the previous mute states. Without
/// a stored state (all outputs muted otherwise) it says `Unmute all`.
/// Result per amp in the log, summed up in a snack bar.
class MuteAllButton extends StatelessWidget {
  const MuteAllButton({super.key, required this.controller, this.compact = false});
  final AppController controller;
  final bool compact;

  static const Duration hold = Duration(seconds: 2);

  Future<void> _run(
    BuildContext context,
    Future<List<FleetMuteResult>> Function() action, {
    required bool muted,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final results = await action();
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
    final fleet = controller.fleet;
    final enabled = !controller.uiLocked && fleet != null;
    final restore = fleet?.canRestoreMutes ?? false;
    final allMuted = fleet?.allOutputsMuted ?? false;
    if (restore || allMuted) {
      return HoldButton(
        key: AppKeys.unmuteAll,
        icon: Icons.volume_up_rounded,
        hold: hold,
        level: HoldLevel.danger,
        filled: true,
        enabled: enabled,
        text: compact ? null : (restore ? l10n.unmuteRestore : l10n.unmuteAllShort),
        label: restore ? l10n.unmuteRestoreHold : l10n.unmuteAllHold,
        onConfirmed: () => _run(
          context,
          restore ? controller.restoreMutes : () => controller.muteAll(muted: false),
          muted: false,
        ),
      );
    }
    return HoldButton(
      key: AppKeys.muteAll,
      icon: Icons.volume_off_rounded,
      hold: hold,
      level: HoldLevel.danger,
      enabled: enabled,
      text: compact ? null : l10n.muteAllShort,
      label: l10n.muteAllHold,
      onConfirmed: () => _run(context, controller.muteAll, muted: true),
    );
  }
}
