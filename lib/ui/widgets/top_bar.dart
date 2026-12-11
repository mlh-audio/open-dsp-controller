import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../app_shell.dart' show runUndo;
import '../keys.dart';
import 'show_sync_dialog.dart' show openShowFileWithMessage, saveShowFileWithMessage;
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'hold_button.dart';
import 'panel.dart';
import 'problems.dart';
import 'state_badges.dart';

/// Top bar (design addendum 3): screen title, sync summary, undo/redo,
/// connection state, mute all, UI lock, inspector toggle and the menu
/// (settings, about, demo show).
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
  });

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
        // iPad portrait and small windows: pills without words.
        final narrow = box.maxWidth < 900;
        // The connection state needs the room of a wide window.
        final roomy = box.maxWidth >= 1080;
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: t.bgCanvas,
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
              const SizedBox(width: AppSpace.m),
              _FleetSummary(fleet: fleet, compact: narrow, offline: c.mode == AppMode.offline),
              const SizedBox(width: AppSpace.s),
              ProblemCounter(
                controller: c,
                onJump: onJump ?? (_) {},
                onOpenLog: onOpenLog ?? () {},
              ),
              const Spacer(),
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
              if (roomy) ...[_ConnectionState(controller: c), const SizedBox(width: AppSpace.s)],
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

/// `● 4/4 in sync`, or the worst state with its count (section 3.1).
class _FleetSummary extends StatelessWidget {
  const _FleetSummary({required this.fleet, required this.compact, this.offline = false});
  final Fleet? fleet;
  final bool compact;

  /// Offline stand-ins are never "in sync" with anything: say offline instead.
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final summary = fleet?.summary;
    final total = fleet?.devices.length ?? 0;
    final String text;
    final FleetHealth? health;
    if (offline) {
      text = l10n.summaryOffline(total);
      health = null;
    } else if (summary == null) {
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
      child: Tooltip(
        message: text,
        child: Pill(
          color: look?.color,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (look != null) StatusDot(look.color, size: 7) else const SizedBox.shrink(),
              if (!compact || look == null) ...[
                const SizedBox(width: 6),
                Text(
                  text,
                  style: AppText.label.copyWith(
                    color: look?.color ?? t.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Connection state of the show (addendum decision 4): connected amps, or
/// the demo show.
class _ConnectionState extends StatelessWidget {
  const _ConnectionState({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final fleet = controller.fleet;
    final demo = controller.mode == AppMode.demo;
    final offline = controller.mode == AppMode.offline;
    final online = fleet?.controllableDevices.length ?? 0;
    final text = demo
        ? l10n.connectionDemo
        : offline
        ? l10n.connectionOffline
        : online == 0
        ? l10n.connectionNone
        : l10n.connectionConnected(online);
    final tint = demo ? t.demoFrame : (offline ? t.offlineFrame : null);
    return Semantics(
      key: AppKeys.connectionState,
      label: text,
      excludeSemantics: true,
      child: Pill(
        color: tint,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              demo
                  ? Icons.science_outlined
                  : offline
                  ? Icons.cloud_off_rounded
                  : Icons.link_rounded,
              size: 14,
              color: tint ?? t.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(text, style: AppText.label.copyWith(color: tint ?? t.textSecondary)),
          ],
        ),
      ),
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
    final t = AppTokens.of(context);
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
        color: t.error,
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
      color: t.error,
      enabled: enabled,
      text: compact ? null : l10n.muteAllShort,
      label: l10n.muteAllHold,
      onConfirmed: () => _run(context, controller.muteAll, muted: true),
    );
  }
}
