import 'dart:async';
import 'dart:ui' show AppExitType;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../app/fleet.dart';
import '../app/host_system.dart' show toggleFullScreen;
import '../core/core.dart' show DeviceParameter;
import 'app_shell.dart';
import 'keys.dart';
import 'l10n_ext.dart';
import 'screens/about_screen.dart';
import 'screens/channel_workspace_screen.dart';
import 'screens/groups_screen.dart' show renameGroup;
import 'screens/overview_screen.dart';
import 'screens/scenes_screen.dart';
import 'screens/start_screen.dart';
import 'theme/app_theme.dart';
import 'theme/tokens.dart';
import 'widgets/channel_copy.dart';
import 'widgets/device_tools.dart';
import 'widgets/mute_all.dart';
import 'widgets/network_setup_dialog.dart';
import 'widgets/problems.dart' show saveDiagnostics;
import 'widgets/show_sync_dialog.dart';
import 'widgets/show_versions_dialog.dart';

/// Where the menus show (DECISIONS 13): in the macOS menu bar, as a bar at
/// the top of the window (Windows), in the menu bar and the ⌘ overview of
/// iPadOS, or not at all (tests; the shortcuts work there, too).
enum AppMenuBar { none, system, window, tablet }

/// The menus of iPadOS (`ios/Runner/AppDelegate.swift`): "set" gives them
/// to the system, "run" comes back with the id of the chosen entry.
/// Flutter's own menu channel only exists on macOS.
const MethodChannel tabletMenuChannel = MethodChannel('open_dsp/menu');

/// One menu entry. [run] null: greyed, never hidden. The shortcuts work on
/// every platform: [mac] on macOS and iPadOS, [other] elsewhere.
class MenuCommand {
  const MenuCommand(
    this.id,
    this.label, {
    this.run,
    this.mac,
    this.other,
    this.checked = false,
    this.children,
    this.text = false,
    this.provided,
  });

  final String id;
  final String label;
  final VoidCallback? run;
  final SingleActivator? mac;
  final SingleActivator? other;
  final bool checked;
  final List<MenuCommand>? children;

  /// Works on the focused text field, so also while a dialog is open.
  final bool text;

  /// macOS does this one itself (hide, quit, full screen, window).
  final PlatformProvidedMenuItemType? provided;

  bool get enabled => run != null || (children?.isNotEmpty ?? false);
}

class AppMenu {
  const AppMenu(this.id, this.label, this.groups);
  final String id;
  final String label;
  final List<List<MenuCommand>> groups;

  Iterable<MenuCommand> get commands sync* {
    for (final g in groups) {
      for (final c in g) {
        yield c;
        yield* c.children ?? const [];
      }
    }
  }
}

SingleActivator _mac(LogicalKeyboardKey k, {bool shift = false, bool alt = false}) =>
    SingleActivator(k, meta: true, shift: shift, alt: alt, includeRepeats: false);
SingleActivator _ctrl(LogicalKeyboardKey k, {bool shift = false, bool alt = false}) =>
    SingleActivator(k, control: true, shift: shift, alt: alt, includeRepeats: false);

BuildContext? _focusedText() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return null;
  if (context.widget is EditableText) return context;
  return context.findAncestorWidgetOfExactType<EditableText>() == null ? null : context;
}

/// Whether the keyboard is in a text field.
bool get editingText => _focusedText() != null;

void _textIntent(Intent intent) {
  final context = _focusedText();
  if (context != null) Actions.maybeInvoke(context, intent);
}

/// Undo and redo belong to the text field while one has the focus.
void _undoOr(Intent intent, VoidCallback run) => editingText ? _textIntent(intent) : run();

/// The menus of the app (DECISIONS 13, mockup mac_57). No entry changes
/// the sound directly: "…" opens a dialog first, with the guard of the
/// page. Locked levels grey everything but view, mute all and recall;
/// offline greys what reads from or sends to an amp.
List<AppMenu> buildAppMenus(BuildContext context, AppShellState shell, AppMenuBar bar) {
  final mac = bar == AppMenuBar.system;
  final tablet = bar == AppMenuBar.tablet;
  final l10n = context.l10n;
  final c = shell.widget.controller;
  final fleet = c.fleet;
  final open = c.show != null;
  final edit = !c.uiLocked;
  final live = c.mode == AppMode.live;
  final offline = c.mode == AppMode.offline;
  VoidCallback? when(bool on, VoidCallback run) => on ? run : null;

  // The amp and the channel the entries are about: the open page, else the
  // selection of the overview.
  final host = shell.workspace?.host ?? shell.selection?.host;
  final d = host == null ? null : fleet?.device(host);
  final readable = d?.parameters?.store.image != null;
  final channel = shell.workspace != null
      ? (shell.devicePage || shell.matrixPage ? null : shell.workspace!.channel)
      : shell.destination == ShellDestination.overview
      ? shell.selection?.channel
      : null;
  final reach = d != null && d.controllable && !offline;
  final tools = reach && edit && d.sceneJob == null;
  final scenes = c.scenes;
  final active = scenes.active;
  final copy = c.clipboard.copy;
  final group = shell.destination == ShellDestination.groups && shell.workspace == null
      ? c.groups.groups.where((g) => g.id == shell.groupId).firstOrNull
      : null;
  final net = d?.networkConfig;
  final ampId = host == null
      ? null
      : c.show?.show.amps.where((a) => a.host == host).firstOrNull?.id;

  final settings = MenuCommand(
    'settings',
    l10n.menuSettingsItem,
    run: shell.openSettings,
    mac: _mac(LogicalKeyboardKey.comma),
    other: _ctrl(LogicalKeyboardKey.comma),
  );
  final about = MenuCommand('about', l10n.menuAboutApp, run: () => AboutScreen.open(context));

  VoidCallback? rename() {
    if (!edit) return null;
    if (group != null) return () => renameGroup(context, c, group);
    if (d == null || !readable) return null;
    if (channel == null) return when(open, () => renameAmpWithDialog(context, c, d));
    final p = channel.isInput
        ? DeviceParameter.sourceName(channel.index)
        : DeviceParameter.speakerName(channel.index);
    return when(
      d.canWrite(p),
      () => ChannelNameField.editName(
        context,
        fleet!,
        d,
        p,
        channel.isInput
            ? l10n.channelInLong(channel.index + 1)
            : l10n.channelOutLong(channel.index + 1),
      ),
    );
  }

  return [
    if (mac)
      AppMenu('app', l10n.appTitle, [
        [about],
        [settings],
        [
          const MenuCommand('hide', '', provided: PlatformProvidedMenuItemType.hide),
          const MenuCommand(
            'hideOthers',
            '',
            provided: PlatformProvidedMenuItemType.hideOtherApplications,
          ),
          const MenuCommand(
            'showAll',
            '',
            provided: PlatformProvidedMenuItemType.showAllApplications,
          ),
        ],
        [const MenuCommand('quit', '', provided: PlatformProvidedMenuItemType.quit)],
      ]),
    AppMenu('show', l10n.menuBarShow, [
      [
        MenuCommand(
          'newShow',
          l10n.newShowButton,
          run: when(edit, () => unawaited(newShowWithDialog(context, c))),
          mac: _mac(LogicalKeyboardKey.keyN),
          other: _ctrl(LogicalKeyboardKey.keyN),
        ),
        MenuCommand(
          'openShow',
          l10n.menuBarOpenShow,
          run: when(edit, () => unawaited(openShowFileWithMessage(context, c))),
          mac: _mac(LogicalKeyboardKey.keyO),
          other: _ctrl(LogicalKeyboardKey.keyO),
        ),
        MenuCommand(
          'recent',
          l10n.recentShows,
          children: [
            for (final e in c.recentShows.where((e) => e.id != c.show?.id).take(10))
              MenuCommand(
                'recent_${e.id}',
                e.name,
                run: when(edit, () => unawaited(openShowEntry(context, c, e))),
              ),
          ],
        ),
      ],
      [
        MenuCommand(
          'save',
          l10n.save,
          run: when(open && !c.show!.demo, () => unawaited(saveShowNow(context, c))),
          mac: _mac(LogicalKeyboardKey.keyS),
          other: _ctrl(LogicalKeyboardKey.keyS),
        ),
        MenuCommand(
          'saveAs',
          l10n.menuBarSaveAs,
          run: when(open, () => unawaited(saveShowFileWithMessage(context, c))),
          mac: _mac(LogicalKeyboardKey.keyS, shift: true),
          other: _ctrl(LogicalKeyboardKey.keyS, shift: true),
        ),
        MenuCommand(
          'versions',
          l10n.showVersionsMenu,
          run: when(
            open && edit && !c.show!.demo,
            () => unawaited(showVersionsWithDialog(context, c, id: c.show!.id, name: c.show!.name)),
          ),
        ),
        MenuCommand(
          'close',
          l10n.menuCloseShow,
          run: when(open && edit, () => unawaited(c.closeShow())),
          mac: _mac(LogicalKeyboardKey.keyW),
          other: _ctrl(LogicalKeyboardKey.keyW),
        ),
      ],
      [
        MenuCommand(
          'offline',
          l10n.menuWorkOffline,
          run: when(
            edit && live && !(c.show?.demo ?? true) && c.show!.show.amps.isNotEmpty,
            () => unawaited(c.workOffline()),
          ),
        ),
        MenuCommand(
          'connect',
          l10n.offlineConnect,
          run: when(edit && offline, () => unawaited(c.connectShow())),
        ),
        MenuCommand(
          'differences',
          l10n.menuBarDifferences,
          run: when(
            edit && live && c.showSync.pending.isNotEmpty,
            () => unawaited(shell.openShowSync()),
          ),
        ),
        MenuCommand(
          'demo',
          l10n.menuOpenDemo,
          run: when(
            edit && c.mode != AppMode.demo,
            () => unawaited(c.openDemoShow(l10n.connectionDemo)),
          ),
        ),
      ],
      if (!mac)
        [
          settings,
          if (!tablet)
            MenuCommand(
              'quit',
              l10n.menuBarQuit,
              run: () => unawaited(
                ServicesBinding.instance.exitApplication(AppExitType.cancelable).then((_) {}),
              ),
            ),
        ],
    ]),
    AppMenu('edit', l10n.menuBarEdit, [
      [
        MenuCommand(
          'undo',
          l10n.menuBarUndo,
          text: true,
          run: when(
            shell.covered || (edit && fleet?.history.nextUndo != null),
            () => _undoOr(
              const UndoTextIntent(SelectionChangedCause.keyboard),
              () => shell.covered ? null : runUndo(context, true),
            ),
          ),
          mac: const SingleActivator(LogicalKeyboardKey.keyZ, meta: true),
          other: const SingleActivator(LogicalKeyboardKey.keyZ, control: true),
        ),
        MenuCommand(
          'redo',
          l10n.menuBarRedo,
          text: true,
          run: when(
            shell.covered || (edit && fleet?.history.nextRedo != null),
            () => _undoOr(
              const RedoTextIntent(SelectionChangedCause.keyboard),
              () => shell.covered ? null : runUndo(context, false),
            ),
          ),
          mac: const SingleActivator(LogicalKeyboardKey.keyZ, meta: true, shift: true),
          other: const SingleActivator(LogicalKeyboardKey.keyY, control: true),
        ),
      ],
      [
        for (final (id, label, key, intent) in <(String, String, LogicalKeyboardKey, Intent)>[
          (
            'cut',
            l10n.menuBarCut,
            LogicalKeyboardKey.keyX,
            const CopySelectionTextIntent.cut(SelectionChangedCause.keyboard),
          ),
          ('copy', l10n.menuBarCopy, LogicalKeyboardKey.keyC, CopySelectionTextIntent.copy),
          (
            'paste',
            l10n.menuBarPaste,
            LogicalKeyboardKey.keyV,
            const PasteTextIntent(SelectionChangedCause.keyboard),
          ),
          (
            'selectAll',
            l10n.menuBarSelectAll,
            LogicalKeyboardKey.keyA,
            const SelectAllTextIntent(SelectionChangedCause.keyboard),
          ),
        ])
          MenuCommand(
            id,
            label,
            text: true,
            run: () => _textIntent(intent),
            mac: _mac(key),
            other: _ctrl(key),
          ),
      ],
      [
        MenuCommand(
          'copyChannel',
          l10n.menuBarCopyChannel,
          run: when(
            edit && d != null && readable && channel != null,
            () => copyChannelValues(context, c, d!, channel!),
          ),
          mac: _mac(LogicalKeyboardKey.keyC, alt: true),
          other: _ctrl(LogicalKeyboardKey.keyC, alt: true),
        ),
        MenuCommand(
          'pasteChannel',
          l10n.menuBarPasteChannel,
          run: when(
            edit && d != null && readable && channel != null && copy?.io == channel.io,
            () => unawaited(pasteChannelValues(context, c, d!, channel!)),
          ),
          mac: _mac(LogicalKeyboardKey.keyV, alt: true),
          other: _ctrl(LogicalKeyboardKey.keyV, alt: true),
        ),
        MenuCommand(
          'rename',
          l10n.ampMenuRename,
          run: rename(),
          other: const SingleActivator(LogicalKeyboardKey.f2, includeRepeats: false),
        ),
      ],
    ]),
    AppMenu('view', l10n.menuBarView, [
      [
        for (final (id, label, key, to) in [
          ('live', l10n.navLivePage, LogicalKeyboardKey.digit1, ShellDestination.livePage),
          ('overview', l10n.navOverview, LogicalKeyboardKey.digit2, ShellDestination.overview),
          ('scenes', l10n.navScenes, LogicalKeyboardKey.digit3, ShellDestination.scenes),
        ])
          MenuCommand(
            id,
            label,
            checked: open && shell.workspace == null && shell.destination == to,
            run: when(open, () => shell.go(to)),
            mac: _mac(key),
            other: _ctrl(key),
          ),
      ],
      [
        MenuCommand(
          'sidebar',
          l10n.menuBarSidebar,
          checked: open && shell.sidebarShown,
          run: when(open, shell.toggleSidebar),
          mac: const SingleActivator(
            LogicalKeyboardKey.keyS,
            meta: true,
            control: true,
            includeRepeats: false,
          ),
          other: _ctrl(LogicalKeyboardKey.keyS, alt: true),
        ),
        MenuCommand(
          'inspector',
          l10n.menuBarInspector,
          checked: open && shell.inspectorShown,
          run: when(open && shell.hasInspector, shell.toggleInspectorHere),
          mac: _mac(LogicalKeyboardKey.keyI, alt: true),
          other: _ctrl(LogicalKeyboardKey.keyI, alt: true),
        ),
        MenuCommand(
          'log',
          l10n.menuBarLog,
          checked: open && shell.logOpen.value,
          run: when(open, () => shell.logOpen.value = !shell.logOpen.value),
          mac: _mac(LogicalKeyboardKey.keyL, shift: true),
          other: _ctrl(LogicalKeyboardKey.keyL, shift: true),
        ),
        MenuCommand(
          'problems',
          l10n.menuBarProblems,
          run: when(open, shell.toggleProblems),
          mac: _mac(LogicalKeyboardKey.digit0, alt: true),
          other: _ctrl(LogicalKeyboardKey.digit0, alt: true),
        ),
      ],
      if (!tablet)
        [
          if (mac)
            const MenuCommand(
              'fullScreen',
              '',
              provided: PlatformProvidedMenuItemType.toggleFullScreen,
            )
          else
            MenuCommand(
              'fullScreen',
              l10n.menuBarFullScreen,
              run: () => unawaited(toggleFullScreen()),
              other: const SingleActivator(LogicalKeyboardKey.f11, includeRepeats: false),
            ),
        ],
    ]),
    AppMenu('amp', l10n.menuBarAmp, [
      [
        MenuCommand(
          'findAmps',
          l10n.menuBarFindAmps,
          run: when(edit && fleet != null && !offline, () {
            fleet!.setDiscoveryOpen(true);
            shell.go(ShellDestination.overview);
          }),
          mac: _mac(LogicalKeyboardKey.keyF, shift: true),
          other: _ctrl(LogicalKeyboardKey.keyF, shift: true),
        ),
        MenuCommand(
          'addIp',
          l10n.menuBarAddIp,
          run: when(edit && live, () => unawaited(AddIpDialog.open(context, c))),
        ),
      ],
      [
        MenuCommand(
          'identify',
          d?.identify == true ? l10n.ampMenuIdentifyStop : l10n.ampMenuIdentify,
          run: when(
            edit && reach && d.hasDeviceFunctions && !d.identifyBusy,
            () => unawaited(fleet!.setIdentify(d!.host, d.identify != true)),
          ),
        ),
        MenuCommand(
          'readAgain',
          l10n.menuBarReadAgain,
          run: when(reach && edit, () => unawaited(fleet!.refresh(d!.host))),
          mac: _mac(LogicalKeyboardKey.keyR),
          other: const SingleActivator(LogicalKeyboardKey.f5, includeRepeats: false),
        ),
        MenuCommand(
          'location',
          l10n.ampMenuLocation,
          run: when(
            edit && open && readable,
            () => unawaited(changeLocationWithDialog(context, c, d!)),
          ),
        ),
        MenuCommand(
          'network',
          l10n.menuBarNetwork,
          run: when(
            tools && d.hasDeviceFunctions && net?.mode != null,
            () => unawaited(_changeNetwork(context, shell, d!)),
          ),
        ),
        MenuCommand(
          'standby',
          d?.standby == true ? l10n.ampMenuWake : l10n.ampMenuStandby,
          run: when(edit && reach, () => unawaited(openStandbyDialog(context, c, d!))),
        ),
      ],
      [
        MenuCommand(
          'importSd',
          l10n.menuBarImportSd,
          run: when(tools, () => unawaited(importPresetWithDialog(context, c, d!))),
        ),
        MenuCommand(
          'exportSd',
          l10n.menuBarExportSd,
          run: when(tools, () => unawaited(exportPresetWithDialog(context, c, d!))),
        ),
        MenuCommand(
          'slots',
          l10n.menuBarSlots,
          run: when(tools, () => unawaited(showDeviceSlotsDialog(context, c, host!))),
        ),
      ],
      [
        MenuCommand(
          'assign',
          l10n.menuBarAssign,
          run: when(
            edit && live && ampId != null,
            () => unawaited(assignAmpWithDialog(context, c, ampId!)),
          ),
        ),
        MenuCommand(
          'remove',
          l10n.ampMenuRemove,
          run: when(
            edit && live && d != null,
            () => unawaited(removeAmpWithDialog(context, c, d!)),
          ),
        ),
      ],
    ]),
    AppMenu('control', l10n.menuBarControl, [
      [
        MenuCommand(
          'muteAll',
          l10n.menuBarMuteAll,
          run: when(
            open && MuteAllButton.canMute(c),
            () => unawaited(MuteAllButton.openHoldDialog(context, c)),
          ),
          mac: _mac(LogicalKeyboardKey.keyM, shift: true),
          other: _ctrl(LogicalKeyboardKey.keyM, shift: true),
        ),
        MenuCommand(
          'restoreMutes',
          l10n.menuBarRestoreMutes,
          run: when(
            open && !c.operateLocked && MuteAllFacts.of(c).active,
            () => unawaited(openRestoreMutesDialog(context, c)),
          ),
        ),
      ],
      [
        MenuCommand(
          'recall',
          l10n.menuBarRecall,
          children: [
            for (final s in scenes.scenes)
              MenuCommand(
                'recall_${s.id}',
                l10n.menuBarRecallItem(s.name),
                checked: s.id == active?.id,
                run: when(
                  !c.operateLocked && scenes.busy == null,
                  () => unawaited(showSceneRecallSheet(context, c, s.id)),
                ),
              ),
          ],
        ),
        MenuCommand(
          'updateScene',
          l10n.menuBarUpdateScene,
          run: when(
            edit && active != null && scenes.busy == null,
            () => unawaited(updateSceneWithDialog(context, c, active!)),
          ),
        ),
        MenuCommand(
          'newScene',
          l10n.menuBarNewScene,
          run: when(open && edit && scenes.busy == null, () => unawaited(storeScene(context, c))),
        ),
      ],
      [
        // Only stricter levels; back is the 2 s hold in the bar.
        MenuCommand('levelEdit', l10n.levelEdit, checked: c.level == OperatingLevel.edit),
        MenuCommand(
          'levelOperate',
          l10n.levelOperate,
          checked: c.level == OperatingLevel.operate,
          run: when(
            open && c.level.index < OperatingLevel.operate.index,
            () => c.setLevel(OperatingLevel.operate),
          ),
          mac: _mac(LogicalKeyboardKey.keyL),
          other: _ctrl(LogicalKeyboardKey.keyL),
        ),
        MenuCommand(
          'levelLocked',
          l10n.menuBarLocked,
          checked: c.level == OperatingLevel.locked,
          run: when(
            open && c.level.index < OperatingLevel.locked.index,
            () => c.setLevel(OperatingLevel.locked),
          ),
          mac: _mac(LogicalKeyboardKey.keyL, alt: true),
          other: _ctrl(LogicalKeyboardKey.keyL, alt: true),
        ),
      ],
    ]),
    if (mac)
      AppMenu('window', l10n.menuBarWindow, [
        [
          const MenuCommand('minimize', '', provided: PlatformProvidedMenuItemType.minimizeWindow),
          const MenuCommand('zoom', '', provided: PlatformProvidedMenuItemType.zoomWindow),
        ],
        [
          const MenuCommand(
            'front',
            '',
            provided: PlatformProvidedMenuItemType.arrangeWindowsInFront,
          ),
        ],
      ]),
    AppMenu('help', l10n.menuBarHelp, [
      [
        MenuCommand(
          'diagnostics',
          l10n.menuBarDiagnostics,
          run: () => unawaited(saveDiagnostics(context, c)),
        ),
        MenuCommand('licences', l10n.menuBarLicences, run: () => AboutScreen.openLicences(context)),
      ],
      if (!mac) [about],
    ]),
  ];
}

Future<void> _changeNetwork(BuildContext context, AppShellState shell, FleetDevice d) async {
  final current = d.networkConfig;
  if (current == null) return;
  final devicePage = shell.devicePage;
  final at = await showNetworkSetupDialog(
    context,
    controller: shell.widget.controller,
    host: d.host,
    name: d.displayName,
    mac: current.mac,
    current: current,
  );
  if (at != null && at != d.host && devicePage && shell.mounted) shell.openDevice(at);
}

/// Shows [menus] (as [bar] says) around [child] and runs their shortcuts.
class AppMenuHost extends StatefulWidget {
  const AppMenuHost({
    super.key,
    required this.menus,
    required this.bar,
    required this.covered,
    required this.child,
  });

  final List<AppMenu> menus;
  final AppMenuBar bar;

  /// A dialog or a page lies over the shell: only the text entries work.
  final bool covered;
  final Widget child;

  @override
  State<AppMenuHost> createState() => _AppMenuHostState();
}

class _AppMenuHostState extends State<AppMenuHost> {
  /// The native menu is rebuilt only when it looks different: the shell
  /// rebuilds with every confirmed value.
  String _signature = '';
  List<PlatformMenuItem> _native = const [];

  VoidCallback? _runOf(MenuCommand c) => widget.covered && !c.text ? null : c.run;

  @override
  void initState() {
    super.initState();
    if (widget.bar == AppMenuBar.tablet) {
      tabletMenuChannel.setMethodCallHandler((call) async {
        if (call.method == 'run' && mounted) _runId('${call.arguments}');
      });
    }
  }

  @override
  void dispose() {
    if (widget.bar == AppMenuBar.tablet) tabletMenuChannel.setMethodCallHandler(null);
    super.dispose();
  }

  void _runId(String id) {
    for (final m in widget.menus) {
      for (final c in m.commands) {
        if (c.id == id) return _runOf(c)?.call();
      }
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    // Not both everywhere: Ctrl+N or Ctrl+O move the cursor on a Mac.
    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    for (final m in widget.menus) {
      for (final c in m.commands) {
        for (final a in [apple ? c.mac : c.other, if (!apple) _more[c.id]]) {
          if (a == null || !a.accepts(event, keys)) continue;
          // AltGr arrives as Ctrl+Alt: in a text field it types "}" or "@".
          // Copy, paste and select all are the field's own.
          if (editingText && (a.control && a.alt || c.text)) return KeyEventResult.ignored;
          if (_textOnly.contains(c.id)) return KeyEventResult.ignored;
          final run = _runOf(c);
          if (run == null) return KeyEventResult.ignored;
          run();
          return KeyEventResult.handled;
        }
      }
    }
    return KeyEventResult.ignored;
  }

  static const _textOnly = {'cut', 'copy', 'paste', 'selectAll'};

  /// Second shortcuts that no menu shows.
  static const _more = {
    'redo': SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true),
  };

  @override
  Widget build(BuildContext context) {
    final body = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: widget.child,
    );
    if (widget.bar == AppMenuBar.tablet) _sendTabletMenus();
    return switch (widget.bar) {
      AppMenuBar.none || AppMenuBar.tablet => body,
      AppMenuBar.system => PlatformMenuBar(menus: _nativeMenus(), child: body),
      AppMenuBar.window => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _windowBar(context),
          Expanded(child: body),
        ],
      ),
    };
  }

  // ----------------------------------------------------------- macOS

  /// Whether the menus look different from the ones given out last.
  bool _changed() {
    final signature = [
      for (final m in widget.menus) ...[
        m.label,
        for (final c in m.commands) '${c.id}|${c.label}|${c.checked}|${_runOf(c) != null}',
      ],
    ].join('\n');
    if (signature == _signature) return false;
    _signature = signature;
    return true;
  }

  List<PlatformMenuItem> _nativeMenus() {
    if (!_changed()) return _native;
    PlatformMenuItem item(MenuCommand c) {
      if (c.provided case final p?) return PlatformProvidedMenuItem(type: p);
      final label = c.checked ? '✓ ${c.label}' : c.label;
      if (c.children case final list? when list.isNotEmpty) {
        return PlatformMenu(label: label, menus: [for (final x in list) item(x)]);
      }
      return PlatformMenuItem(
        label: label,
        shortcut: c.mac,
        onSelected: _runOf(c) == null ? null : () => _runId(c.id),
      );
    }

    return _native = [
      for (final m in widget.menus)
        PlatformMenu(
          label: m.label,
          menus: [
            for (final g in m.groups)
              if ([
                    for (final c in g)
                      if (c.provided == null || PlatformProvidedMenuItem.hasMenu(c.provided!)) c,
                  ]
                  case final list when list.isNotEmpty)
                PlatformMenuItemGroup(members: [for (final c in list) item(c)]),
          ],
        ),
    ];
  }

  // ------------------------------------------------------------ iPad

  void _sendTabletMenus() {
    if (!_changed()) return;
    Map<String, Object?> item(MenuCommand c) => {
      'id': c.id,
      'title': c.label,
      'enabled': _runOf(c) != null,
      'checked': c.checked,
      if (c.mac case final a?) ...{
        'key': a.trigger.keyLabel.toLowerCase(),
        'shift': a.shift,
        'alt': a.alt,
        'control': a.control,
      },
      if (c.children case final list?) 'children': [for (final x in list) item(x)],
    };
    final menus = [
      for (final m in widget.menus)
        {
          'id': m.id,
          'title': m.label,
          'groups': [
            for (final g in m.groups)
              // Cut, copy and paste are the system's own there.
              if ([
                    for (final c in g)
                      if (!_textOnly.contains(c.id)) item(c),
                  ]
                  case final list when list.isNotEmpty)
                list,
          ],
        },
    ];
    unawaited(
      tabletMenuChannel
          .invokeMethod<void>('set', menus)
          .catchError((Object _) {}, test: (e) => e is MissingPluginException),
    );
  }

  // --------------------------------------------------------- Windows

  Widget _windowBar(BuildContext context) {
    final t = AppTokens.of(context);
    final style = MenuItemButton.styleFrom(
      minimumSize: const Size(0, 30),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
      textStyle: AppText.body,
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    Widget item(MenuCommand c) {
      final mark = c.checked
          ? Icon(Icons.check_rounded, size: 16, color: t.accent)
          : const SizedBox(width: 16);
      if (c.children case final list?) {
        return SubmenuButton(
          key: AppKeys.menuBarItem(c.id),
          style: style,
          leadingIcon: mark,
          menuChildren: [for (final x in list) item(x)],
          child: Text(c.label),
        );
      }
      return MenuItemButton(
        key: AppKeys.menuBarItem(c.id),
        style: style,
        leadingIcon: mark,
        shortcut: c.other,
        onPressed: _runOf(c) == null ? null : () => _runId(c.id),
        child: Text(c.label),
      );
    }

    return Container(
      key: AppKeys.menuBar,
      height: 32,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: t.bgToolbar,
        border: Border(bottom: BorderSide(color: t.borderHairline)),
      ),
      child: MenuBar(
        style: const MenuStyle(
          elevation: WidgetStatePropertyAll(0),
          backgroundColor: WidgetStatePropertyAll(Colors.transparent),
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpace.xs)),
        ),
        children: [
          for (final m in widget.menus)
            SubmenuButton(
              key: AppKeys.menuBarItem(m.id),
              style: style,
              menuChildren: [
                for (final (i, g) in m.groups.indexed) ...[
                  if (i > 0) const Divider(height: 9),
                  for (final c in g) item(c),
                ],
              ],
              child: Text(m.label),
            ),
        ],
      ),
    );
  }
}
