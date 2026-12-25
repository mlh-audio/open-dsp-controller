import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../app/event_log.dart' show LogSubject;
import '../app/undo_danger.dart';
import '../core/core.dart' show ShowGroup;
import 'keys.dart';
import 'l10n_ext.dart';
import 'log_texts.dart';
import 'screens/about_screen.dart';
import 'screens/channel_workspace_screen.dart';
import 'screens/groups_screen.dart';
import 'screens/live_screen.dart';
import 'screens/overview_screen.dart';
import 'screens/scenes_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/start_screen.dart';
import 'theme/layout.dart';
import 'theme/tokens.dart';
import 'widgets/app_dialog.dart';
import 'widgets/block_chain.dart';
import 'widgets/danger_dialog.dart';
import 'widgets/event_log_panel.dart';
import 'widgets/group_widgets.dart' show groupSubtitle;
import 'widgets/hold_button.dart';
import 'widgets/inspector.dart';
import 'widgets/mute_all.dart';
import 'widgets/next_step_bar.dart';
import 'widgets/operate_gate.dart';
import 'widgets/shell_bars.dart';
import 'widgets/show_sync_dialog.dart';
import 'widgets/sidebar.dart';
import 'widgets/top_bar.dart';

enum ShellDestination { livePage, overview, scenes, groups, settings }

/// The selected channel: the inspector shows it (design addendum 3).
typedef ShellSelection = ({String host, WorkspaceChannel channel});

/// The open amp page: amp, channel and open block (addendum 4.3).
typedef ShellWorkspace = ({String host, WorkspaceChannel channel, ChainBlock block});

/// Three columns (addendum 3): sidebar, the selected screen under the top
/// bar, and the inspector with the details of the selection. Narrow
/// windows put the sidebar into a drawer and the inspector into a bottom
/// sheet. Mode frame, UI lock and event log as before.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller, this.initial = ShellDestination.overview});

  final AppController controller;
  final ShellDestination initial;

  /// Narrower than this: the sidebar becomes a drawer.
  static const double sidebarBreakpoint = 720;

  /// At least this wide: the inspector is docked on the right; narrower
  /// (iPad portrait) it opens as a bottom sheet.
  static const double inspectorBreakpoint = 1180;

  static const double inspectorWidth = 320;

  /// The iPad overview's inspector that slides in from the right.
  static const double slideInWidth = 380;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  late ShellDestination _destination = widget.initial;
  ShellWorkspace? _workspace;
  ShellSelection? _selection;

  /// The group shown on the groups screen (null: the list).
  String? _groupId;

  /// The group selected on the live page (its inspector shows).
  String? _liveGroup;

  /// Overview multi-select (addendum 4.2).
  bool _picking = false;
  final Set<GroupChannel> _picked = {};

  /// The amp page shows its `Device` page instead of a channel (U5).
  bool _devicePage = false;

  /// The amp page shows the central matrix page (DECISIONS 3d), with the
  /// channel it was opened from marked.
  bool _matrixPage = false;
  WorkspaceChannel? _matrixHighlight;
  bool _inspectorOpen = true;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  /// The show the navigation state belongs to; another show starts fresh.
  String? _showId;

  /// Saves the show when the app goes to the background or quits
  /// (addendum decision 3, in addition to the 30 s autosave).
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: _background,
    onPause: _background,
    onShow: _c.onResumed,
    onResume: _c.onResumed,
    onExitRequested: () async {
      await _c.saveShow();
      return AppExitResponse.exit;
    },
  );

  /// Saves the show and notes the time, so the amps are read again when
  /// the app comes back (iPad suspends the app and its network).
  void _background() {
    _c.onPaused();
    unawaited(_c.saveShow());
  }

  /// Open state of the event log (the problem list's "Full log").
  final ValueNotifier<bool> logOpen = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    logOpen.dispose();
    super.dispose();
  }

  /// Opens the full event log (problem list footer).
  void openLog() => logOpen.value = true;

  bool _syncOpen = false;

  /// "Show und Amps unterscheiden sich" (design v4 12).
  Future<void> openShowSync() async {
    _syncOpen = true;
    try {
      await ShowSyncDialog.open(context, _c);
    } finally {
      _syncOpen = false;
    }
  }

  /// Goes to the spot of a problem (problem list, help page): the channel
  /// on the amp page, the amp's card on the overview, or the overview for
  /// network and app problems.
  void jumpTo(ActiveProblem p) {
    final host = p.host;
    final d = host == null ? null : _c.fleet?.device(host);
    final ch = p.channel;
    final io = p.io;
    if (d != null && ch != null && io != null && d.parameters?.store.image != null) {
      openWorkspace(host!, WorkspaceChannel(io, ch));
      return;
    }
    go(ShellDestination.overview);
    if (host == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final card = _findByKey(context, AppKeys.device(host));
      if (card != null) {
        Scrollable.ensureVisible(card, duration: const Duration(milliseconds: 250), alignment: 0.1);
      }
    });
  }

  static BuildContext? _findByKey(BuildContext root, Key key) {
    BuildContext? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget.key == key) {
        found = e;
        return;
      }
      e.visitChildElements(visit);
    }

    root.visitChildElements(visit);
    return found;
  }

  ShellDestination get destination => _destination;
  String? get groupId => _groupId;

  /// Opens the groups screen on [id] (null: the list of groups).
  void openGroup(String? id) {
    setState(() {
      _destination = ShellDestination.groups;
      _workspace = null;
      _devicePage = false;
      _matrixPage = false;
      _groupId = id;
    });
    _closeDrawer();
  }

  /// Selects [id] on the live page; the docked inspector shows the group.
  /// Narrow windows keep the faders in view: the inspector button opens
  /// the group as a sheet.
  void selectLiveGroup(String id) => setState(() {
    _liveGroup = id;
    _inspectorOpen = true;
  });

  /// The overview in selection mode (to build or fill a group).
  void selectOnOverview() {
    setState(() {
      _destination = ShellDestination.overview;
      _workspace = null;
      _devicePage = false;
      _matrixPage = false;
      _picking = true;
    });
    _closeDrawer();
  }

  void _setPicking(bool on) => setState(() {
    _picking = on;
    if (!on) _picked.clear();
  });

  /// "Auswählen" next to the title on the overview, once an amp's state
  /// is read (only those channels can join groups).
  Widget? _selectAction() {
    if (_destination != ShellDestination.overview || _workspace != null) return null;
    final devices = _c.fleet?.devices ?? const [];
    if (!devices.any((d) => d.parameters?.store.image != null)) return null;
    return OverviewSelectButton(
      selection: OverviewSelection(
        active: _picking,
        picked: _picked,
        onToggle: _togglePick,
        onActive: _setPicking,
      ),
    );
  }

  ShowGroup? get _openGroup =>
      _destination == ShellDestination.groups && _workspace == null && _groupId != null
      ? _c.groups.group(_groupId!)
      : null;

  /// The "…" of the open group next to its name (DECISIONS 6).
  Widget? _groupAction() {
    final g = _openGroup;
    if (g == null) return null;
    return GroupMenuButton(
      controller: _c,
      group: g,
      onOverview: selectOnOverview,
      onDeleted: () => openGroup(null),
    );
  }

  /// Double click on the group name renames it (DECISIONS 6).
  VoidCallback? _groupTitleRename() {
    final g = _openGroup;
    if (g == null || _c.uiLocked) return null;
    return () => renameGroup(context, _c, g);
  }

  void _togglePick(GroupChannel c) => setState(() {
    if (!_picked.remove(c)) _picked.add(c);
  });
  ShellWorkspace? get workspace => _workspace;
  ShellSelection? get selection => _selection;
  bool get devicePage => _devicePage && _workspace != null;
  bool get inspectorOpen => _inspectorOpen;

  AppController get _c => widget.controller;

  /// Navigating (also to the overview itself) closes the amp page.
  void go(ShellDestination d) {
    setState(() {
      if (d != ShellDestination.overview) {
        _picking = false;
        _picked.clear();
      }
      if (d == ShellDestination.groups && _destination != ShellDestination.groups) _groupId = null;
      _destination = d;
      _workspace = null;
      _devicePage = false;
      _matrixPage = false;
    });
    _closeDrawer();
  }

  /// Opens the amp page of [host] on [channel] (spec 5, addendum 4.3) with
  /// [block] open, or the channel's default block. Selects the channel.
  void openWorkspace(String host, WorkspaceChannel channel, {ChainBlock? block}) {
    // The matrix junction has no page of its own: the matrix page opens.
    if (block == ChainBlock.matrix) {
      openMatrix(host, highlight: channel);
      return;
    }
    final keep = _workspace?.block;
    final chain = ChainBlock.chainOf(channel, dynamicEq: _dynamicEq(host, channel));
    final open = block ?? (keep != null && chain.contains(keep) ? keep : null);
    setState(() {
      _devicePage = false;
      _matrixPage = false;
      _destination = ShellDestination.overview;
      _workspace = (
        host: host,
        channel: channel,
        block: open != null && open.hasPage ? open : ChainBlock.defaultOf(channel),
      );
      _selection = (host: host, channel: channel);
    });
    _closeDrawer();
  }

  /// Opens the `Device` page of [host]'s amp page (identify, device info,
  /// rotary lock, standby). Keeps the channel selection for the inspector.
  void openDevice(String host) {
    final ws = _workspace;
    final channel = ws != null && ws.host == host ? ws.channel : const WorkspaceChannel.input(0);
    setState(() {
      _destination = ShellDestination.overview;
      _workspace = (
        host: host,
        channel: channel,
        block: ws != null && ws.host == host ? ws.block : ChainBlock.defaultOf(channel),
      );
      _devicePage = true;
      _matrixPage = false;
    });
    _closeDrawer();
  }

  /// Opens the central matrix page of [host] (DECISIONS 3d) with
  /// [highlight] marked: the channel it was opened from, or none (the
  /// `Matrix` button). Keeps the channel and block to come back to.
  void openMatrix(String host, {WorkspaceChannel? highlight}) {
    final ws = _workspace;
    final same = ws != null && ws.host == host;
    final channel = highlight ?? (same ? ws.channel : const WorkspaceChannel.input(0));
    setState(() {
      _destination = ShellDestination.overview;
      _workspace = (
        host: host,
        channel: channel,
        block: same && ws.channel == channel ? ws.block : ChainBlock.defaultOf(channel),
      );
      _devicePage = false;
      _matrixPage = true;
      _matrixHighlight = highlight;
    });
    _closeDrawer();
  }

  bool get matrixPage => _matrixPage && _workspace != null;

  /// The dynamic EQ block shows for [host]/[channel] (DECISIONS 4e).
  bool _dynamicEq(String host, WorkspaceChannel channel) => ChainBlock.showsDynamicEq(
    _c.fleet?.device(host),
    channel,
    unconfirmed: _c.settings.showUnconfirmedFunctions,
  );

  /// Selects a channel for the inspector without leaving the screen.
  void select(String host, WorkspaceChannel channel) =>
      setState(() => _selection = (host: host, channel: channel));

  void toggleInspector(bool docked) {
    if (docked) {
      setState(() => _inspectorOpen = !_inspectorOpen);
    } else {
      _openInspectorSheet();
    }
  }

  void _closeDrawer() {
    final s = _scaffoldKey.currentState;
    if (s != null && s.isDrawerOpen) s.closeDrawer();
  }

  void _openInspectorSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTokens.of(context).bgBase,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: ListenableBuilder(listenable: _c, builder: (context, _) => _inspectorContent()),
      ),
    );
  }

  Widget _inspectorContent({VoidCallback? onDone}) {
    final live = _destination == ShellDestination.livePage && _liveGroup != null
        ? _c.groups.group(_liveGroup!)
        : null;
    if (live != null) {
      return LiveInspector(
        key: ValueKey('group_inspector_${live.id}'),
        controller: _c,
        group: live,
        onOpenGroup: () => openGroup(live.id),
      );
    }
    final sel = _selection;
    final fleet = _c.fleet;
    final device = sel == null ? null : fleet?.device(sel.host);
    if (sel == null || fleet == null || device == null || device.parameters?.store.image == null) {
      return InspectorEmpty(
        overview: _destination == ShellDestination.overview && _workspace == null,
      );
    }
    final ws = _workspace;
    return ChannelInspector(
      key: ValueKey('inspector_${sel.host}_${sel.channel.id}'),
      fleet: fleet,
      eq: _c.eq,
      device: device,
      channel: sel.channel,
      openBlock: ws != null && !_devicePage && ws.host == sel.host && ws.channel == sel.channel
          ? ws.block
          : null,
      dynamicEq: _dynamicEq(sel.host, sel.channel),
      groups: _c.groups,
      onOpenGroup: openGroup,
      onDone: onDone,
      onOpenBlock: (b) {
        if (Navigator.of(context).canPop()) Navigator.of(context).maybePop();
        openWorkspace(sel.host, sel.channel, block: b);
      },
    );
  }

  /// The open block, or the channel's default when the block left the
  /// chain (dynamic EQ switched off in the settings).
  ChainBlock _validBlock(ShellWorkspace ws) =>
      ws.block.hasPage &&
          ChainBlock.chainOf(
            ws.channel,
            dynamicEq: _dynamicEq(ws.host, ws.channel),
          ).contains(ws.block)
      ? ws.block
      : ChainBlock.defaultOf(ws.channel);

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= AppShell.sidebarBreakpoint;
    final docked = width >= AppShell.inspectorBreakpoint;
    final show = _c.show;
    if (show == null) {
      _showId = null;
      return StartScreen(controller: _c);
    }
    if (show.id != _showId) {
      _showId = show.id;
      _destination = widget.initial;
      _workspace = null;
      _selection = null;
      _groupId = null;
      _liveGroup = null;
      _picking = false;
      _picked.clear();
    }
    // A group deleted meanwhile (or undone show) drops back to the list.
    if (_groupId != null && _c.groups.group(_groupId!) == null) _groupId = null;
    if (_liveGroup != null && _c.groups.group(_liveGroup!) == null) _liveGroup = null;
    final locked = _c.uiLocked;
    final fleet = _c.fleet;
    // Connected and the show differs from amps nobody asked about yet:
    // the dialog asks once (design v4 12); "Später" leaves the bar.
    if (_c.mode == AppMode.live && !locked && !_syncOpen && _c.showSync.shouldAsk) {
      _syncOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_c.showSync.shouldAsk) {
          _syncOpen = false;
          return;
        }
        unawaited(openShowSync());
      });
    }

    // A selected amp that left the show drops the selection.
    final sel = _selection;
    if (sel != null && fleet?.device(sel.host) == null) _selection = null;
    final ws = _workspace;

    final Widget screen = switch (_destination) {
      ShellDestination.overview when ws != null => ChannelWorkspaceScreen(
        controller: _c,
        host: ws.host,
        channel: ws.channel,
        block: _validBlock(ws),
        devicePage: _devicePage,
        onDevice: () => openDevice(ws.host),
        matrixPage: _matrixPage,
        matrixHighlight: _matrixHighlight,
        onMatrix: (ch) => openMatrix(ws.host, highlight: ch),
        dynamicEq: _dynamicEq(ws.host, ws.channel),
        onSelect: (ch) => openWorkspace(ws.host, ch),
        onBlock: (b) => openWorkspace(ws.host, ws.channel, block: b),
        onOpenGroup: openGroup,
      ),
      ShellDestination.overview => OverviewScreen(
        controller: _c,
        onOpenChannel: openWorkspace,
        selected: _selection,
        onSelectChannel: select,
        selection: OverviewSelection(
          active: _picking,
          picked: _picked,
          onToggle: _togglePick,
          onActive: _setPicking,
        ),
        onOpenGroup: openGroup,
      ),
      ShellDestination.livePage => LiveScreen(
        controller: _c,
        selectedGroup: _liveGroup,
        onSelectGroup: selectLiveGroup,
        onOpenGroup: openGroup,
        onOverview: selectOnOverview,
      ),
      ShellDestination.scenes => ScenesScreen(controller: _c),
      ShellDestination.groups => GroupsScreen(
        controller: _c,
        groupId: _groupId,
        onOpenGroup: openGroup,
        onOpenChannel: openWorkspace,
        onOverview: selectOnOverview,
      ),
      ShellDestination.settings => SettingsScreen(controller: _c),
    };

    final sidebar = Sidebar(
      controller: _c,
      enabled: !locked,
      selected: ws != null
          ? null
          : switch (_destination) {
              ShellDestination.livePage => SidebarTarget.livePage,
              ShellDestination.overview => SidebarTarget.overview,
              ShellDestination.scenes => SidebarTarget.scenes,
              ShellDestination.groups => SidebarTarget.groups,
              ShellDestination.settings => SidebarTarget.settings,
            },
      selectedHost: ws?.host,
      selectedGroup: ws == null && _destination == ShellDestination.groups ? _groupId : null,
      onOpenGroup: openGroup,
      onGo: (target) => go(switch (target) {
        SidebarTarget.livePage => ShellDestination.livePage,
        SidebarTarget.overview => ShellDestination.overview,
        SidebarTarget.scenes => ShellDestination.scenes,
        SidebarTarget.groups => ShellDestination.groups,
        SidebarTarget.settings => ShellDestination.settings,
      }),
      onOpenAmp: (host) {
        final d = fleet?.device(host);
        if (d?.parameters?.store.image == null) {
          go(ShellDestination.overview);
        } else {
          openWorkspace(host, const WorkspaceChannel.input(0));
        }
      },
    );

    final offline = _c.mode == AppMode.offline;
    final pending = _c.mode == AppMode.live ? _c.showSync.pending.length : 0;
    // Bars under the top bar, over the whole width (screen and inspector).
    // Demo has no bar and no frame any more: the sidebar says DEMO (F15).
    final bars = <Widget>[
      if (offline)
        ShellBar(
          key: AppKeys.offlineBanner,
          icon: Icons.radio_button_unchecked,
          title: l10n.offlineBarTitle,
          text: l10n.offlineBarText,
          shortText: l10n.offlineBarShort,
          action: FilledButton.tonalIcon(
            key: AppKeys.offlineConnect,
            onPressed: locked ? null : () => unawaited(_c.connectShow()),
            icon: const Icon(Icons.link_rounded, size: 16),
            label: Text(l10n.offlineConnect),
          ),
        ),
      if (pending > 0)
        ShellBar(
          key: AppKeys.syncBanner,
          tone: ShellBarTone.warning,
          icon: Icons.warning_amber_rounded,
          title: l10n.syncBanner(pending),
          action: FilledButton.tonal(
            key: AppKeys.syncReview,
            onPressed: () => unawaited(openShowSync()),
            child: Text(l10n.syncReview),
          ),
        ),
      // "Alle stummschalten" is active: the red state bar (DECISIONS 17).
      MuteAllBar(controller: _c),
      // Operating lock (DECISIONS 10): what still works, and the way back.
      if (locked)
        ShellBar(
          key: AppKeys.uiLockedBanner,
          icon: _c.level == OperatingLevel.operate ? Icons.tune_rounded : Icons.lock_outline,
          title: _c.level == OperatingLevel.operate ? l10n.levelOperate : l10n.levelLocked,
          text: _c.level == OperatingLevel.operate ? l10n.levelOperateBar : l10n.levelLockedBar,
          shortText: _c.level == OperatingLevel.operate
              ? l10n.levelOperateShort
              : l10n.levelLockedShort,
          action: HoldButton(
            key: AppKeys.uiUnlock,
            icon: Icons.lock_open_rounded,
            hold: const Duration(seconds: 2),
            text: l10n.levelUnlockHold,
            label: l10n.levelUnlockHold,
            onConfirmed: _c.unlockUi,
          ),
        ),
    ];
    final emptyOverview =
        _destination == ShellDestination.overview && OverviewScreen.showsEmptyState(_c);
    // iPad overview (DECISIONS 2): the table keeps the full width; a tap on
    // a channel slides the inspector in from the right, "Fertig" closes it.
    final slideIn =
        TouchLayout.of(context) && _destination == ShellDestination.overview && ws == null;
    final slideOpen =
        slideIn && sel != null && fleet?.device(sel.host)?.parameters?.store.image != null;
    final centre = Column(
      children: [
        // View only: every control except navigation, meters and unlock is
        // disabled (section 3.1).
        Expanded(
          child: slideIn
              ? _SlideInInspector(
                  open: slideOpen,
                  width: math.min(AppShell.slideInWidth, width * 0.48),
                  screen: _gate(locked, screen),
                  inspector: slideOpen
                      ? _gate(
                          locked,
                          _inspectorContent(onDone: () => setState(() => _selection = null)),
                        )
                      : null,
                )
              : _gate(locked, screen),
        ),
        // The hint is about building the show, so it stays on the overview
        // and does not follow into every page.
        if (_destination == ShellDestination.overview && ws == null && !emptyOverview)
          NextStepBar(controller: _c),
      ],
    );

    // Design v4: the inspector belongs to the overview (channel) and the
    // live page (group); the group page shows everything itself.
    // No inspector on the group and scenes pages (DECISIONS 6, mac_52).
    // Settings have no channel either (mac_54).
    final hasInspector =
        ws == null &&
        !slideIn &&
        _destination != ShellDestination.groups &&
        _destination != ShellDestination.scenes &&
        _destination != ShellDestination.settings;
    final topBar = TopBar(
      controller: _c,
      title: _title(context),
      subtitle: _subtitle(context),
      onBack: ws == null ? null : () => go(ShellDestination.overview),
      onMenu: wide ? null : () => _scaffoldKey.currentState?.openDrawer(),
      inspectorOpen: docked && _inspectorOpen,
      // Amp pages have the channel bar instead (design v4); the iPad
      // overview opens its inspector by a tap on a channel.
      onToggleInspector: hasInspector ? () => toggleInspector(docked) : null,
      onSettings: () => go(ShellDestination.settings),
      // Without the sidebar the mode label sits next to the title.
      showModeBadge: !wide,
      onAbout: () => AboutScreen.open(context),
      onJump: jumpTo,
      onOpenLog: openLog,
      // Narrow window: no room next to the title (⌘/Ctrl-click still selects).
      titleAction: _groupAction() ?? (wide ? _selectAction() : null),
      onTitleDoubleTap: _groupTitleRename(),
    );

    final main = Column(
      children: [
        topBar,
        ...bars,
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: centre),
              if (docked && _inspectorOpen && hasInspector && !emptyOverview) ...[
                Container(width: 1, color: t.edge),
                Container(
                  width: AppShell.inspectorWidth,
                  color: t.bgBase,
                  child: _gate(locked, _inspectorContent()),
                ),
              ],
            ],
          ),
        ),
        // One status bar at the bottom (F16): the log with its latest
        // entry, and the amps summary on the right.
        EventLogPanel(log: _c.eventLog, open: logOpen, controller: _c),
      ],
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.comma, meta: true): () =>
            go(ShellDestination.settings),
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () =>
            go(ShellDestination.settings),
        // Undo / redo of the app's writes; text fields keep their own.
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): () => runUndo(context, true),
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): () => runUndo(context, true),
        const SingleActivator(LogicalKeyboardKey.keyZ, meta: true, shift: true): () =>
            runUndo(context, false),
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true): () =>
            runUndo(context, false),
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): () =>
            runUndo(context, false),
        // Operating lock (DECISIONS 13): ⌘L Betrieb, ⌥⌘L Gesperrt; only
        // towards stricter, back to Bearbeiten is the 2 s hold.
        const SingleActivator(LogicalKeyboardKey.keyL, meta: true): () =>
            _stricter(OperatingLevel.operate),
        const SingleActivator(LogicalKeyboardKey.keyL, control: true): () =>
            _stricter(OperatingLevel.operate),
        const SingleActivator(LogicalKeyboardKey.keyL, meta: true, alt: true): () =>
            _stricter(OperatingLevel.locked),
        const SingleActivator(LogicalKeyboardKey.keyL, control: true, alt: true): () =>
            _stricter(OperatingLevel.locked),
        // The log (design v4 9): ⇧⌘L opens and closes it.
        const SingleActivator(LogicalKeyboardKey.keyL, meta: true, shift: true): () =>
            logOpen.value = !logOpen.value,
        const SingleActivator(LogicalKeyboardKey.keyL, control: true, shift: true): () =>
            logOpen.value = !logOpen.value,
        // Mute all (⇧⌘M) never mutes directly: it opens the 1 s hold.
        const SingleActivator(LogicalKeyboardKey.keyM, meta: true, shift: true): () =>
            MuteAllButton.openHoldDialog(context, _c),
        const SingleActivator(LogicalKeyboardKey.keyM, control: true, shift: true): () =>
            MuteAllButton.openHoldDialog(context, _c),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          key: _scaffoldKey,
          drawer: wide ? null : Drawer(width: Sidebar.width, child: sidebar),
          body: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    sidebar,
                    Container(width: 1, color: t.edge),
                    Expanded(child: main),
                  ],
                )
              : main,
        ),
      ),
    );
  }

  void _stricter(OperatingLevel l) {
    if (l.index > _c.level.index) _c.setLevel(l);
  }

  /// Operating lock over a part of the window (DECISIONS 10): Betrieb lets
  /// level, mute and scene recall through ([OperateAllowed]), Gesperrt
  /// nothing; scrolling works in both. The keyboard follows the same
  /// rule ([OperateFocus]).
  Widget _gate(bool locked, Widget child) => OperateGate(
    active: locked,
    allowOperate: _c.level == OperatingLevel.operate,
    onBlocked: _sayLocked,
    child: OperateFocus(
      locked: locked,
      allowOperate: _c.level == OperatingLevel.operate,
      child: child,
    ),
  );

  /// A press on a locked control says why nothing happens.
  void _sayLocked() {
    final l10n = context.l10n;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: AppKeys.lockedHint,
          duration: const Duration(seconds: 3),
          // Floating and narrow: the sidebar stays reachable (navigation
          // works while locked).
          behavior: SnackBarBehavior.floating,
          width: 440,
          content: Text(
            _c.level == OperatingLevel.operate ? l10n.levelOperateHint : l10n.levelLockedHint,
          ),
        ),
      );
  }

  String _title(BuildContext context) {
    final l10n = context.l10n;
    final ws = _workspace;
    if (ws != null) {
      final d = _c.fleet?.device(ws.host);
      if (d == null) return l10n.navOverview;
      // Amp page: the amp's name alone (design v4, mac_48).
      if (devicePage) return d.displayName;
      if (_matrixPage && !_devicePage) return '${d.displayName} · ${l10n.blockMatrix}';
      return '${d.displayName} · ${channelDisplayName(context, d, ws.channel)}';
    }
    return switch (_destination) {
      ShellDestination.livePage => l10n.navLivePage,
      ShellDestination.overview => l10n.navOverview,
      ShellDestination.scenes => l10n.navScenes,
      ShellDestination.groups => switch (_groupId) {
        final id? => _c.groups.group(id)?.name ?? l10n.navGroups,
        null => l10n.navGroups,
      },
      ShellDestination.settings => l10n.navSettings,
    };
  }

  String? _subtitle(BuildContext context) {
    final l10n = context.l10n;
    final ws = _workspace;
    final fleet = _c.fleet;
    if (ws != null) {
      final d = fleet?.device(ws.host);
      if (d == null) return null;
      // No gain class or other internals in the header (design v4). The
      // amp page says "Amp · IP · Standort" (DECISIONS 5).
      if (devicePage) {
        final location = _c.locationOf(ws.host);
        return [l10n.deviceSegment, d.host, if (location.isNotEmpty) location].join(' · ');
      }
      if (_matrixPage && !_devicePage) return d.host;
      final ch = ws.channel;
      final long = ch.isInput
          ? l10n.channelInLong(ch.index + 1)
          : l10n.channelOutLong(ch.index + 1);
      return [long, d.host].join(' · ');
    }
    if (_openGroup case final g?) return groupSubtitle(context, _c, g);
    if (_destination == ShellDestination.scenes && _c.show != null) {
      return l10n.scenesSubtitle(_c.scenes.scenes.length, _c.show!.show.amps.length);
    }
    if (_destination == ShellDestination.livePage && _c.groups.groups.isNotEmpty) {
      return liveSubtitle(context, _c);
    }
    if (_destination == ShellDestination.overview && fleet != null) {
      final amps = fleet.devices.length;
      return amps == 0 ? l10n.ampsInShow(0) : l10n.overviewSubtitle(amps, amps * 4);
    }
    if (_destination == ShellDestination.settings) {
      return TouchLayout.of(context) ? l10n.settingsSubtitleIpad : l10n.settingsSubtitleComputer;
    }
    return null;
  }
}

/// One sentence per danger, naming its channels.
List<String> _dangerTexts(AppLocalizations l10n, LogTexts texts, List<UndoDanger> dangers) => [
  for (final kind in UndoDangerKind.values)
    if (dangers.where((d) => d.kind == kind).toList() case final ds when ds.isNotEmpty)
      () {
        final ch = {
          for (final d in ds)
            texts.subject(LogSubject(channel: d.channel, io: d.io), d.device.host) ??
                d.device.displayName,
        }.join(', ');
        return switch (kind) {
          UndoDangerKind.limiterRaise => l10n.syncDangerRaise(ch),
          UndoDangerKind.limiterOff => l10n.syncDangerLimiterOff(ch),
          UndoDangerKind.highPassOff => l10n.syncDangerHpOff(ch),
          UndoDangerKind.bypass => l10n.syncDangerBypass(ch),
          UndoDangerKind.outputMode => l10n.syncDangerOutputMode(ch),
          UndoDangerKind.firOff => l10n.undoDangerFirOff(ch),
        };
      }(),
];

/// Undo or redo with the conflict question of addendum 8: a value changed
/// outside the app since is not overwritten without asking.
Future<void> runUndo(BuildContext context, bool undo) async {
  final shell =
      context.findAncestorStateOfType<AppShellState>() ??
      (context is StatefulElement && context.state is AppShellState
          ? context.state as AppShellState
          : null);
  final c = shell?.widget.controller;
  if (c == null || c.uiLocked) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  final fleet = c.fleet;
  final step = undo ? fleet?.history.nextUndo : fleet?.history.nextRedo;
  if (fleet != null && step != null) {
    // Level 3 like the same change by hand (DECISIONS 14). Offline nothing
    // reaches a speaker.
    final dangers = c.mode == AppMode.offline
        ? const <UndoDanger>[]
        : undoDangers(fleet, undo: undo, limitOf: c.speakerPresets.speakerLimitOf);
    if (dangers.isNotEmpty) {
      final texts = LogTexts.of(context, fleet: fleet);
      final what = texts.undoStep(step);
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => DangerDialog(
          key: AppKeys.undoDangerDialog,
          title: undo ? l10n.undoDangerTitle(what) : l10n.redoDangerTitle(what),
          warning: _dangerTexts(l10n, texts, dangers).join('\n'),
          holdText: undo ? l10n.undoDangerHold : l10n.redoDangerHold,
        ),
      );
      if (ok != true || !context.mounted) return;
      // The step on top may have changed while the question was open.
      if ((undo ? fleet.history.nextUndo : fleet.history.nextRedo) != step) return;
    }
  }
  var r = undo ? await c.undo() : await c.redo();
  if (r == UndoOutcome.conflict && context.mounted) {
    final changed = c.fleet?.conflictsOf(undo: undo) ?? const [];
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.undoConflictTitle),
        content: Text(
          l10n.undoConflictBody(
            {
              for (final p in changed)
                LogTexts.of(
                      context,
                      fleet: c.fleet,
                    ).subject(LogSubject.ofValues({p: null}), null) ??
                    p.name,
            }.join(', '),
          ),
        ),
        actions: [
          TextButton(
            key: AppKeys.undoConflictCancel,
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: AppKeys.undoConflictOverwrite,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.undoConflictOverwrite),
          ),
        ],
      ),
    );
    if (ok != true) return;
    r = undo ? await c.undo(force: true) : await c.redo(force: true);
  }
  if (r == UndoOutcome.failed || r == UndoOutcome.unavailable) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.undoFailed, key: AppKeys.undoResult)));
  }
}

/// The iPad overview's inspector: slides in from the right over the table
/// (mockup ipad_01b) and out again with "Fertig".
class _SlideInInspector extends StatefulWidget {
  const _SlideInInspector({
    required this.open,
    required this.width,
    required this.screen,
    required this.inspector,
  });

  final bool open;
  final double width;
  final Widget screen;
  final Widget? inspector;

  @override
  State<_SlideInInspector> createState() => _SlideInInspectorState();
}

class _SlideInInspectorState extends State<_SlideInInspector> {
  /// The last content, kept while the panel slides out.
  Widget? _last;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    if (widget.inspector != null) _last = widget.inspector;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(child: widget.screen),
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: widget.width,
            child: AnimatedSlide(
              offset: widget.open ? Offset.zero : const Offset(1, 0),
              duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              onEnd: () {
                if (!widget.open && _last != null) setState(() => _last = null);
              },
              child: Offstage(
                offstage: !widget.open && _last == null,
                child: Container(
                  key: AppKeys.inspectorSlideIn,
                  decoration: BoxDecoration(
                    color: t.bgBase,
                    border: Border(left: BorderSide(color: t.edge)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(-4, 0)),
                    ],
                  ),
                  child: _last ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
