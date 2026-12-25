import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../app_shell.dart' show runUndo;
import '../keys.dart';
import '../l10n_ext.dart';
import '../log_texts.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'mute_all.dart';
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
    this.onToggleInspector,
    required this.inspectorOpen,
    required this.onSettings,
    required this.onAbout,
    this.subtitle,
    this.onBack,
    this.onMenu,
    this.onJump,
    this.onOpenLog,
    this.showModeBadge = false,
    this.titleAction,
    this.onTitleDoubleTap,
    this.problemMenu,
  });

  /// Opens the problem list from the menu (⌥⌘0).
  final MenuController? problemMenu;

  /// Double click on the title (group page: rename, DECISIONS 6).
  final VoidCallback? onTitleDoubleTap;

  /// A button right of the title (overview: "Auswählen", mockup mac_01).
  final Widget? titleAction;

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

  /// Null: no inspector on this page (amp pages, design v4), no button.
  final VoidCallback? onToggleInspector;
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
                          GestureDetector(
                            onDoubleTap: onTitleDoubleTap,
                            child: Text(
                              title,
                              key: AppKeys.topBarTitle,
                              style: AppText.screenTitle.copyWith(color: t.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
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
                    if (titleAction != null) ...[const SizedBox(width: AppSpace.m), titleAction!],
                  ],
                ),
              ),
              IconButton(
                key: AppKeys.undo,
                tooltip: undoStep == null
                    ? l10n.undoNothing
                    : l10n.undoTooltip(LogTexts.of(context, fleet: fleet).undoStep(undoStep)),
                onPressed: locked || undoStep == null ? null : () => runUndo(context, true),
                icon: const Icon(Icons.undo_rounded, size: 20),
              ),
              IconButton(
                key: AppKeys.redo,
                tooltip: redoStep == null
                    ? l10n.redoNothing
                    : l10n.redoTooltip(LogTexts.of(context, fleet: fleet).undoStep(redoStep)),
                onPressed: locked || redoStep == null ? null : () => runUndo(context, false),
                icon: const Icon(Icons.redo_rounded, size: 20),
              ),
              const SizedBox(width: AppSpace.s),
              ProblemCounter(
                controller: c,
                menu: problemMenu,
                compact: narrow,
                onJump: onJump ?? (_) {},
                onOpenLog: onOpenLog ?? () {},
              ),
              const SizedBox(width: AppSpace.s),
              MuteAllButton(controller: c, compact: narrow),
              const SizedBox(width: AppSpace.xs),
              LockMenu(controller: c),
              if (onToggleInspector != null)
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

/// The operating lock in the top bar (DECISIONS 10, 13): its icon shows the
/// level; the menu switches to a stricter level at once (Betrieb ⌘L,
/// Gesperrt ⌥⌘L). Back to Bearbeiten is the 2 s hold in the bar under the
/// top bar, so the menu shows Bearbeiten only as the current state.
class LockMenu extends StatelessWidget {
  const LockMenu({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final level = controller.level;
    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    String name(OperatingLevel l) => switch (l) {
      OperatingLevel.edit => l10n.levelEdit,
      OperatingLevel.operate => l10n.levelOperate,
      OperatingLevel.locked => l10n.levelLocked,
    };
    String? shortcut(OperatingLevel l) => switch (l) {
      OperatingLevel.edit => null,
      OperatingLevel.operate => apple ? '⌘L' : '${l10n.keyCtrl}+L',
      OperatingLevel.locked => apple ? '⌥⌘L' : '${l10n.keyCtrl}+Alt+L',
    };
    String info(OperatingLevel l) => switch (l) {
      OperatingLevel.edit => l10n.levelEditInfo,
      OperatingLevel.operate => l10n.levelOperateBar,
      OperatingLevel.locked => l10n.levelLockedBar,
    };
    return PopupMenuButton<OperatingLevel>(
      key: AppKeys.uiLock,
      tooltip: l10n.lockMenuTooltip(name(level)),
      icon: Icon(
        switch (level) {
          OperatingLevel.edit => Icons.lock_open_rounded,
          OperatingLevel.operate => Icons.tune_rounded,
          OperatingLevel.locked => Icons.lock_rounded,
        },
        size: 20,
        color: level == OperatingLevel.edit ? null : t.accent,
      ),
      onSelected: controller.setLevel,
      itemBuilder: (context) => [
        for (final l in OperatingLevel.values)
          PopupMenuItem(
            key: AppKeys.lockLevel(l.name),
            value: l,
            // Only stricter levels from here; looser needs the hold.
            enabled: l.index > level.index,
            child: SizedBox(
              width: 300,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: l == level ? Icon(Icons.check_rounded, size: 16, color: t.accent) : null,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name(l),
                          style: AppText.body.copyWith(
                            color: l == level || l.index > level.index
                                ? t.textPrimary
                                : t.textTertiary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(info(l), style: AppText.label.copyWith(color: t.textTertiary)),
                      ],
                    ),
                  ),
                  if (shortcut(l) case final s?)
                    Text(s, style: AppText.label.copyWith(color: t.textTertiary)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
