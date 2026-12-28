import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../../demo/demo_fleet.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/discovery_panel.dart';
import '../widgets/group_widgets.dart';
import '../widgets/hold_button.dart';
import '../widgets/inline_name.dart';
import '../widgets/level_meter.dart';
import '../widgets/operate_gate.dart';
import '../widgets/problems.dart';
import '../widgets/state_badges.dart';
import '../widgets/sync_parameter_field.dart';
import 'channel_workspace_screen.dart';

/// Opens the channel workspace of an amp on one channel.
typedef OpenChannel = void Function(String host, WorkspaceChannel channel);

/// Selects a channel for the inspector.
typedef SelectChannel = void Function(String host, WorkspaceChannel channel);

/// Multi-select of output channels (addendum 4.2): on with the `Select`
/// button (iPad) or ⌘/Ctrl/Shift-click on a row; an action bar offers
/// `Group from selection`, `Add to group` and `Cancel`.
class OverviewSelection {
  const OverviewSelection({
    required this.active,
    required this.picked,
    required this.onToggle,
    required this.onActive,
  });

  final bool active;
  final Set<GroupChannel> picked;
  final ValueChanged<GroupChannel> onToggle;

  /// Turns selection mode on or off (off clears the selection).
  final ValueChanged<bool> onActive;
}

/// Fleet overview, the start screen (UI spec section 4): discovery list,
/// one card per opened amp with live telemetry, channel status and the
/// quick controls (volume and mute per output, standby per amp).
///
/// Every value comes from the device: telemetry from the heartbeat,
/// volume/mute/standby from the last read-back (principle 1).
class OverviewScreen extends StatelessWidget {
  /// A live show without amps, discovery closed and no network problem:
  /// the overview is only the centred "Noch keine Amps" (mockup mac_01e);
  /// the frame then leaves out the inspector and the next-step bar, which
  /// would only repeat it.
  static bool showsEmptyState(AppController controller) {
    final fleet = controller.fleet;
    if (controller.mode != AppMode.live || (fleet?.devices.isNotEmpty ?? false)) return false;
    if (fleet?.discoveryOpen ?? false) return false;
    return !controller.problems.current.any((p) => p.place == ProblemPlace.network);
  }

  const OverviewScreen({
    super.key,
    required this.controller,
    this.onOpenChannel,
    this.selected,
    this.onSelectChannel,
    this.selection,
    this.onOpenGroup,
  });

  final AppController controller;

  /// Multi-select state (kept by the shell); null: no multi-select.
  final OverviewSelection? selection;

  /// Tap on a group tag, or a group made from the selection.
  final ValueChanged<String>? onOpenGroup;

  /// Tap on a channel name or the workspace button of a card.
  final OpenChannel? onOpenChannel;

  /// The channel shown in the inspector (its row is marked).
  final ({String host, WorkspaceChannel channel})? selected;

  /// Tap on a channel row.
  final SelectChannel? onSelectChannel;

  /// Narrower than this (available width): compact cards in a grid
  /// (iPad portrait); wider: one table row per channel (desktop).
  static const double tableBreakpoint = 660;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fleet = controller.fleet;
    final devices = fleet?.devices ?? const <FleetDevice>[];
    final live = controller.mode == AppMode.live;
    final sel = selection;
    if (showsEmptyState(controller)) {
      return KeyedSubtree(
        key: AppKeys.screenOverview,
        child: TouchButtons(child: _EmptyLive(controller: controller)),
      );
    }
    final touch = TouchLayout.of(context);
    final groups = controller.groups.groups.isNotEmpty;
    final top = <Widget>[
      // Network problems (port in use, socket lost) with what to do.
      for (final p in controller.problems.current)
        if (p.place == ProblemPlace.network)
          Padding(
            key: p.code == controller.transportProblem?.code
                ? AppKeys.transportError
                : AppKeys.networkProblem,
            padding: const EdgeInsets.only(bottom: 12),
            child: ProblemNotice(
              controller: controller,
              problem: p,
              actionLabel: live ? l10n.problemRetry : null,
              actionKey: AppKeys.networkRetry,
              onAction: live ? controller.retryNetwork : null,
            ),
          ),
      if (fleet != null && fleet.discoveryOpen) ...[
        DiscoveryPanel(controller: controller, fleet: fleet),
        const SizedBox(height: 16),
      ],
    ];
    final scroll = LayoutBuilder(
      builder: (context, c) {
        // Every width keeps the header row; narrower windows leave out
        // columns, least needed first (design v4: never a table without
        // labels).
        final cols = OverviewColumns.fit(c.maxWidth, groups: groups, touch: touch);
        return CustomScrollView(
          key: AppKeys.screenOverview,
          slivers: [
            if (top.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.xl, AppSpace.xl, 0),
                sliver: SliverList.list(children: top),
              ),
            if (devices.isNotEmpty)
              SliverPersistentHeader(
                pinned: true,
                delegate: _HeaderDelegate(cols: cols, picking: sel?.active ?? false),
              ),
            // All amps built at once (a show has a few dozen at most):
            // every row stays reachable for focus, find and screen readers.
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, d) in devices.indexed)
                    _AmpSection(
                      key: AppKeys.device(d.host),
                      controller: controller,
                      device: d,
                      cols: cols,
                      last: i == devices.length - 1,
                      onRemove: live ? () => controller.removeManualHost(d.host) : null,
                      onOpenChannel: d.parameters?.store.image != null ? onOpenChannel : null,
                      selected: selected?.host == d.host && !selected!.channel.isInput
                          ? selected!.channel.index
                          : null,
                      onSelect: onSelectChannel == null || d.parameters?.store.image == null
                          ? null
                          : (ch) => onSelectChannel!(d.host, WorkspaceChannel.output(ch)),
                      selection: d.parameters?.store.image != null ? sel : null,
                      onOpenGroup: onOpenGroup,
                    ),
                ],
              ),
            ),
            if (live && fleet != null)
              SliverToBoxAdapter(
                child: TouchButtons(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      _Cols.pad,
                      AppSpace.l,
                      _Cols.pad,
                      AppSpace.xl,
                    ),
                    child: Wrap(
                      spacing: AppSpace.s,
                      runSpacing: AppSpace.s,
                      children: [
                        if (!fleet.discoveryOpen)
                          OutlinedButton.icon(
                            key: AppKeys.overviewFindAmps,
                            onPressed: () => fleet.setDiscoveryOpen(true),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(l10n.ovFindAmps),
                          ),
                        OutlinedButton(
                          key: AppKeys.overviewAddIp,
                          onPressed: () => AddIpDialog.open(context, controller),
                          child: Text(l10n.emptyLiveAddIp),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (controller.mode == AppMode.offline)
              SliverToBoxAdapter(
                child: Padding(
                  key: AppKeys.offlineAddHint,
                  padding: const EdgeInsets.fromLTRB(_Cols.pad, AppSpace.l, _Cols.pad, AppSpace.xl),
                  child: Row(
                    children: [
                      StatusIcon(statusLook(StatusLevel.info, AppTokens.of(context)), size: 13),
                      const SizedBox(width: AppSpace.s),
                      Expanded(
                        child: Text(
                          l10n.offlineAddHint,
                          style: AppText.label.copyWith(color: AppTokens.of(context).textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xl)),
          ],
        );
      },
    );
    if (sel == null || !sel.active) return scroll;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SelectionBar(controller: controller, selection: sel, onOpenGroup: onOpenGroup),
        Expanded(child: scroll),
      ],
    );
  }
}

/// "Auswählen" next to the page title (mockup mac_01): turns on the
/// multi-select of channels (addendum 4.2; iPad has no ⌘-click). While
/// selecting, the selection bar carries "Abbrechen".
class OverviewSelectButton extends StatelessWidget {
  const OverviewSelectButton({super.key, required this.selection});
  final OverviewSelection selection;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final on = selection.active;
    final icon = Icon(on ? Icons.close_rounded : Icons.check_box_outlined, size: 18);
    final label = on ? l10n.selectDone : l10n.selectChannels;
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth < 140
          ? IconButton(
              key: AppKeys.overviewSelect,
              tooltip: label,
              isSelected: on,
              onPressed: () => selection.onActive(!on),
              icon: icon,
            )
          : Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: AppKeys.overviewSelect,
                onPressed: () => selection.onActive(!on),
                icon: icon,
                label: Text(label),
              ),
            ),
    );
  }
}

/// `n channels selected · Group from selection · Add to group · Cancel`.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.controller, required this.selection, this.onOpenGroup});

  final AppController controller;
  final OverviewSelection selection;
  final ValueChanged<String>? onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final picked = selection.picked.toList()
      ..sort((a, b) {
        final h = a.host.compareTo(b.host);
        return h != 0 ? h : a.channel.compareTo(b.channel);
      });
    final groups = controller.groups;
    final none = picked.isEmpty;
    // Mockup mac_01d: a bar across the table, above its header.
    return Container(
      key: AppKeys.selectionBar,
      padding: const EdgeInsets.symmetric(horizontal: _Cols.pad, vertical: AppSpace.s),
      decoration: BoxDecoration(
        color: Color.alphaBlend(t.accent.withValues(alpha: 0.10), t.bgSurface),
        border: Border(bottom: BorderSide(color: t.borderHairline)),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpace.s,
        runSpacing: AppSpace.s,
        children: [
          Wrap(
            spacing: AppSpace.m,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.channelsSelected(picked.length),
                style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
              ),
              Text(l10n.ovSelectHint, style: AppText.body.copyWith(color: t.textSecondary)),
            ],
          ),
          Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.s,
            children: [
              FilledButton.icon(
                key: AppKeys.selectionGroup,
                onPressed: none
                    ? null
                    : () async {
                        final id = await createGroupFlow(context, controller, picked);
                        if (id == null) return;
                        selection.onActive(false);
                        onOpenGroup?.call(id);
                      },
                icon: const Icon(Icons.layers_outlined, size: 18),
                label: Text(l10n.groupFromSelection),
              ),
              MenuAnchor(
                menuChildren: [
                  for (final g in groups.groups)
                    MenuItemButton(
                      key: AppKeys.addToGroupItem(g.id),
                      onPressed: () async {
                        if (!await confirmMoveToGroup(context, groups, picked, except: g.id)) {
                          return;
                        }
                        groups.addMembers(g.id, picked);
                        selection.onActive(false);
                      },
                      child: Text(g.name),
                    ),
                ],
                builder: (context, menu, _) => OutlinedButton.icon(
                  key: AppKeys.selectionAddToGroup,
                  onPressed: none || groups.groups.isEmpty
                      ? null
                      : () => menu.isOpen ? menu.close() : menu.open(),
                  icon: const Icon(Icons.playlist_add_rounded, size: 18),
                  label: Text(l10n.addToGroup),
                ),
              ),
              TextButton(
                key: AppKeys.selectionCancel,
                onPressed: () => selection.onActive(false),
                child: Text(l10n.cancel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A new show without amps (mockup mac_01e): what to do next, centred.
/// "Netzwerk durchsuchen" opens the discovery list, "Per IP-Adresse
/// hinzufügen …" asks for an address; both only read.
class _EmptyLive extends StatelessWidget {
  const _EmptyLive({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Center(
      key: AppKeys.emptyLive,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.speaker_outlined, size: 40, color: t.textSecondary),
              const SizedBox(height: AppSpace.m),
              Text(
                l10n.emptyLiveTitle,
                style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 18),
              ),
              const SizedBox(height: AppSpace.s),
              Text(
                l10n.emptyLiveBody,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: t.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: AppSpace.l),
              Wrap(
                spacing: AppSpace.s,
                runSpacing: AppSpace.s,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    key: AppKeys.emptySearch,
                    onPressed: () => controller.fleet?.setDiscoveryOpen(true),
                    icon: const Icon(Icons.wifi_find_rounded, size: 18),
                    label: Text(l10n.emptyLiveSearch),
                  ),
                  OutlinedButton(
                    key: AppKeys.emptyAddIp,
                    onPressed: () => AddIpDialog.open(context, controller),
                    child: Text(l10n.emptyLiveAddIp),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.m),
              TextButton(
                key: AppKeys.emptyTryDemo,
                style: TextButton.styleFrom(foregroundColor: t.accent),
                onPressed: () => controller.openDemoShow(l10n.connectionDemo),
                child: Text(l10n.emptyLiveTryDemo),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Amp per IP-Adresse hinzufügen" (DECISIONS 16, mac_60d/e): the app
/// first asks the address once (discovery probe only, nothing is written)
/// and shows what answers. Without an answer the amp can still be added;
/// the app connects as soon as it answers.
class AddIpDialog extends StatefulWidget {
  const AddIpDialog({super.key, required this.controller});
  final AppController controller;

  static Future<void> open(BuildContext context, AppController controller) => showDialog<void>(
    context: context,
    builder: (_) => TouchButtons(child: AddIpDialog(controller: controller)),
  );

  @override
  State<AddIpDialog> createState() => _AddIpDialogState();
}

enum _ProbeState { idle, checking, answered, silent }

class _AddIpDialogState extends State<AddIpDialog> {
  final _text = TextEditingController();
  String? _error;
  _ProbeState _state = _ProbeState.idle;
  DiscoveredDevice? _found;
  String? _checked;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final l10n = context.l10n;
    final ip = _text.text.trim();
    if (!DeviceDiscovery.isValidIpv4(ip)) {
      setState(() => _error = l10n.invalidIp);
      return;
    }
    if (widget.controller.hasHost(ip)) {
      setState(() => _error = l10n.ampAddIpInShow);
      return;
    }
    setState(() {
      _error = null;
      _state = _ProbeState.checking;
      _checked = ip;
    });
    final found = await widget.controller.probeHost(ip);
    if (!mounted || _checked != ip || _text.text.trim() != ip) return;
    setState(() {
      _found = found;
      _state = found == null ? _ProbeState.silent : _ProbeState.answered;
    });
  }

  void _add() {
    if (widget.controller.addManualHost(_text.text)) Navigator.of(context).pop();
  }

  void _edited(String _) {
    if (_state == _ProbeState.idle && _error == null) return;
    setState(() {
      _state = _ProbeState.idle;
      _error = null;
      _found = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final note = AppText.label.copyWith(color: t.textSecondary);
    final id = _found?.identity;
    final firmware = switch (id?.generation) {
      PlatformGeneration.v118 => '1.18',
      PlatformGeneration.v119 => '1.19',
      _ => '–',
    };
    Widget status(StatusLevel level, String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: StatusText(level, text, size: 13),
    );
    return AppDialog(
      title: Text(l10n.addIpTitle),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.ampAddIpIntro, style: note),
            const SizedBox(height: AppSpace.m),
            TextField(
              key: AppKeys.addIpField,
              controller: _text,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.ampAddIpLabel,
                hintText: l10n.manualIpHint,
                errorText: _error,
              ),
              onChanged: _edited,
              onSubmitted: (_) => _state == _ProbeState.answered ? _add() : _check(),
            ),
            if (_state == _ProbeState.checking)
              status(StatusLevel.sending, l10n.ampAddIpChecking)
            else if (_state == _ProbeState.answered)
              KeyedSubtree(
                key: AppKeys.addIpAnswer,
                child: status(
                  StatusLevel.ok,
                  (id?.inputs ?? 0) > 0 && (id?.outputs ?? 0) > 0
                      ? l10n.ampAddIpAnswers(firmware, id!.inputs!, id.outputs!)
                      : l10n.ampAddIpAnswersShort(firmware),
                ),
              )
            else if (_state == _ProbeState.silent)
              KeyedSubtree(
                key: AppKeys.addIpNoAnswer,
                child: status(StatusLevel.offline, l10n.ampAddIpNoAnswer),
              ),
            const SizedBox(height: AppSpace.m),
            Text(
              _state == _ProbeState.silent ? l10n.ampAddIpAnywayNote : l10n.addIpBody,
              style: note,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        switch (_state) {
          _ProbeState.answered => FilledButton(
            key: AppKeys.addIpConfirm,
            onPressed: _add,
            child: Text(l10n.addIpConfirm),
          ),
          _ProbeState.silent => OutlinedButton(
            key: AppKeys.addIpAnyway,
            onPressed: _add,
            child: Text(l10n.ampAddIpAnyway),
          ),
          _ => FilledButton(
            key: AppKeys.addIpCheck,
            onPressed: _state == _ProbeState.checking ? null : _check,
            child: Text(l10n.ampAddIpCheck),
          ),
        },
      ],
    );
  }
}

String _fmt(BuildContext context, double v, {int decimals = 1}) =>
    formatNumber(v, Localizations.localeOf(context).toLanguageTag(), decimals: decimals);

/// Columns of the overview table for one width (design v4 overview,
/// DECISIONS 2). Narrower windows leave out columns, least needed first:
/// °C, Last Ω, GR, Vp, Gruppe, Status. The header always shows.
class OverviewColumns {
  const OverviewColumns({
    required this.gr,
    required this.vp,
    required this.load,
    required this.temp,
    required this.status,
    required this.group,
    required this.touch,
  });

  final bool gr, vp, load, temp, status, group;
  final bool touch;

  static OverviewColumns fit(double width, {required bool groups, required bool touch}) {
    var c = OverviewColumns(
      gr: true,
      vp: true,
      load: true,
      temp: true,
      status: true,
      group: groups,
      touch: touch,
    );
    OverviewColumns drop(String which) => OverviewColumns(
      gr: c.gr && which != 'gr',
      vp: c.vp && which != 'vp',
      load: c.load && which != 'load',
      temp: c.temp && which != 'temp',
      status: c.status && which != 'status',
      group: c.group && which != 'group',
      touch: touch,
    );
    for (final which in const ['temp', 'load', 'gr', 'vp', 'group', 'status']) {
      if (c.width <= width) break;
      c = drop(which);
    }
    return c;
  }

  /// Width the columns need (the meter at its minimum).
  double get width =>
      _Cols.pad * 2 +
      _Cols.ch +
      _Cols.name +
      _Cols.meterMin +
      _Cols.clip +
      (gr ? _Cols.gr : 0) +
      (vp ? _Cols.vp : 0) +
      (load ? _Cols.load : 0) +
      (temp ? _Cols.temp : 0) +
      (status ? _Cols.gap + _Cols.status : 0) +
      _Cols.level +
      (group ? _Cols.gap + _Cols.group : 0) +
      _Cols.mute;

  double get rowHeight => touch ? 48 : 40;
}

/// Column widths of the overview table.
abstract final class _Cols {
  static const double pad = AppSpace.m;
  static const double ch = 26;
  static const double name = 112;
  static const double meterMin = 104;

  /// Gap plus clip box after the meter.
  static const double clip = 18;
  static const double gr = 52;
  static const double vp = 48;
  static const double load = 54;
  static const double temp = 46;
  static const double status = 100;
  static const double level = 68;
  static const double group = 76;
  static const double mute = 46;
  static const double gap = AppSpace.m;

  /// The darker gap between two amps (DECISIONS 2: 10 px).
  static const double ampGap = 10;
}

/// The header row stays put while the table scrolls (mockup mac_01).
class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate({required this.cols, required this.picking});
  final OverviewColumns cols;
  final bool picking;

  static const double height = 34;

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      _TableHeader(cols: cols, picking: picking);

  @override
  bool shouldRebuild(_HeaderDelegate old) =>
      old.picking != picking ||
      old.cols.width != cols.width ||
      old.cols.touch != cols.touch ||
      old.cols.group != cols.group;
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.cols, required this.picking});
  final OverviewColumns cols;
  final bool picking;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final style = AppText.label.copyWith(color: t.textSecondary, fontWeight: FontWeight.w500);
    final small = style.copyWith(fontSize: 11, color: t.textTertiary);
    Widget cell(double w, String text, {String? tip, TextAlign align = TextAlign.right}) {
      final label = Text(text, style: style, textAlign: align, maxLines: 1, softWrap: false);
      return SizedBox(
        width: w,
        child: tip == null ? label : Tooltip(message: tip, child: label),
      );
    }

    Widget unverified(String tip) => Tooltip(
      message: tip,
      child: Padding(
        padding: const EdgeInsets.only(left: 3),
        child: Icon(Icons.help_outline, size: 12, color: t.unverified),
      ),
    );

    final meterHead = LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth - _Cols.clip;
        return Tooltip(
          message: l10n.ovMeterUnverified,
          child: SizedBox(
            height: 20,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  top: 3,
                  child: Row(
                    children: [
                      Text(l10n.ovColSignal, style: small),
                      Icon(Icons.help_outline, size: 12, color: t.unverified),
                    ],
                  ),
                ),
                for (final m in DbfsMeter.marks)
                  if (DbfsMeter.position(m) * w > 48)
                    Positioned(
                      left: DbfsMeter.position(m) * w - 20,
                      width: 40,
                      top: 3,
                      child: Text(
                        m == 0 ? '0' : '−${(-m).toStringAsFixed(0)}',
                        style: small.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        textAlign: TextAlign.center,
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );

    return Container(
      key: AppKeys.overviewHeader,
      height: _HeaderDelegate.height,
      padding: const EdgeInsets.symmetric(horizontal: _Cols.pad),
      decoration: BoxDecoration(
        color: t.bgCanvas,
        border: Border(bottom: BorderSide(color: t.borderHairline)),
      ),
      child: ExcludeSemantics(
        child: Row(
          children: [
            cell(_Cols.ch, picking ? '' : '#', align: TextAlign.left),
            cell(_Cols.name, l10n.ovColChannel, align: TextAlign.left),
            Expanded(child: meterHead),
            if (cols.gr) cell(_Cols.gr, l10n.ovColGr, tip: l10n.ovColGrHint),
            if (cols.vp) cell(_Cols.vp, l10n.ovColVp, tip: l10n.ovColVpHint),
            if (cols.load) cell(_Cols.load, l10n.ovColLoad, tip: l10n.ovColLoadHint),
            if (cols.temp)
              SizedBox(
                width: _Cols.temp,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(l10n.ovColTemp, style: style),
                    unverified(l10n.ovTempUnverified),
                  ],
                ),
              ),
            if (cols.status) ...[
              const SizedBox(width: _Cols.gap),
              cell(_Cols.status, l10n.ovColStatus, align: TextAlign.left),
            ],
            cell(_Cols.level, l10n.ovColLevel),
            if (cols.group) ...[
              const SizedBox(width: _Cols.gap),
              cell(_Cols.group, l10n.ovColGroup, align: TextAlign.left),
            ],
            const SizedBox(width: _Cols.mute),
          ],
        ),
      ),
    );
  }
}

/// One amp in the table: its header row, its own problems, its four
/// outputs and the darker gap below (DECISIONS 2).
class _AmpSection extends StatelessWidget {
  const _AmpSection({
    super.key,
    required this.controller,
    required this.device,
    required this.cols,
    required this.last,
    this.onRemove,
    this.onOpenChannel,
    this.selected,
    this.onSelect,
    this.selection,
    this.onOpenGroup,
  });

  final AppController controller;
  final FleetDevice device;
  final OverviewColumns cols;
  final bool last;
  final VoidCallback? onRemove;
  final OpenChannel? onOpenChannel;
  final int? selected;
  final ValueChanged<int>? onSelect;
  final OverviewSelection? selection;
  final ValueChanged<String>? onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final health = device.health;
    final rows = switch (health) {
      FleetHealth.connecting || FleetHealth.noAnswer || FleetHealth.unsupported => false,
      FleetHealth.offline => controller.mode == AppMode.offline,
      _ => true,
    };
    final dark = Theme.of(context).brightness == Brightness.dark;
    final stale = device.state?.telemetry != TelemetryFreshness.fresh;
    // Offline mode: the stand-ins have no live values (design v4 11).
    final offline = health == FleetHealth.offline || controller.mode == AppMode.offline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AmpHeader(
          controller: controller,
          device: device,
          onRemove: onRemove,
          onOpenChannel: onOpenChannel,
        ),
        // The amp's own problems under its header (F1b): what happened and
        // what to do. Channel and value problems show at the channel.
        for (final p in controller.problems.ofDevice(device.host))
          // Offline / no answer: the amp row itself says so and offers
          // "Erneut verbinden" (mockup mac_01); the problem list keeps
          // the details.
          if (p.place == ProblemPlace.device &&
              p.code != ProblemCode.devTelemetryStale &&
              !_canRetry(p.code))
            Padding(
              key: AppKeys.problemNotice(device.host),
              padding: const EdgeInsets.fromLTRB(_Cols.pad, AppSpace.s, _Cols.pad, AppSpace.s),
              child: ProblemNotice(controller: controller, problem: p, dense: true),
            ),
        if (rows)
          for (var ch = 0; ch < 4; ch++)
            _ChannelRow(
              controller: controller,
              device: device,
              channel: ch,
              cols: cols,
              offline: offline,
              stale: stale,
              stripe: ch.isOdd,
              selected: selected == ch,
              onSelect: onSelect == null ? null : () => onSelect!(ch),
              selection: selection,
              onOpenGroup: onOpenGroup,
              onOpen: onOpenChannel == null
                  ? null
                  : () => onOpenChannel!(device.host, WorkspaceChannel.output(ch)),
            ),
        if (!last)
          Container(
            height: _Cols.ampGap,
            decoration: BoxDecoration(
              color: dark ? t.bgWell : t.bgBase,
              border: Border.symmetric(horizontal: BorderSide(color: t.borderHairline)),
            ),
          ),
      ],
    );
  }
}

bool _canRetry(ProblemCode c) => c == ProblemCode.devNoAnswer || c == ProblemCode.devOffline;

/// Amp row (DECISIONS 2): state glyph, name, location (only when set), IP
/// and PSU temperature; Standby and the "…" menu on the right. Offline:
/// since when and "Erneut verbinden"; connecting: what happens.
class _AmpHeader extends StatelessWidget {
  const _AmpHeader({
    required this.controller,
    required this.device,
    this.onRemove,
    this.onOpenChannel,
  });

  final AppController controller;
  final FleetDevice device;
  final VoidCallback? onRemove;
  final OpenChannel? onOpenChannel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final health = device.health;
    final offline = health == FleetHealth.offline;
    final offlineMode = controller.mode == AppMode.offline;
    final freshTelemetry = device.state?.telemetry == TelemetryFreshness.fresh;
    final since = offline ? controller.wallTime(device.state?.offlineSince) : null;
    // Amp names belong to the show: known once the state is read.
    final renamable = device.parameters?.store.image != null && controller.show != null;
    final location = controller.locationOf(device.host);
    final dimmed = offline || health == FleetHealth.connecting || health == FleetHealth.noAnswer;
    final info = AppText.body.copyWith(color: t.textTertiary);

    final Widget line = switch (health) {
      FleetHealth.offline when !offlineMode => Text(
        l10n.ovOfflineLine(since == null ? '–' : _hm(context, since), device.host, 4),
        key: AppKeys.offlineSince(device.host),
        style: info,
        overflow: TextOverflow.ellipsis,
      ),
      FleetHealth.connecting => Text(
        l10n.ovConnectingLine,
        key: AppKeys.connecting(device.host),
        style: info,
        overflow: TextOverflow.ellipsis,
      ),
      FleetHealth.noAnswer || FleetHealth.unsupported => Text(
        '${device.host} · ${l10n.health(health)}',
        key: AppKeys.deviceInfo(device.host),
        style: info.copyWith(color: healthLook(health, t).color),
        overflow: TextOverflow.ellipsis,
      ),
      // The PSU temperature is live: only this text follows the heartbeats.
      _ => ListenableBuilder(
        listenable: device.telemetryListenable,
        builder: (context, _) {
          final psu = device.telemetry?.supplyTemperature;
          final prepared = offlineMode ? controller.preparedChanges(device.host) : 0;
          return Text(
            [
              device.host,
              if (psu != null && freshTelemetry && !offline && !offlineMode)
                l10n.ovPsu(_fmt(context, psu, decimals: 0)),
              if (prepared > 0) l10n.ovPrepared(prepared),
            ].join(' · '),
            key: AppKeys.deviceInfo(device.host),
            style: info,
            overflow: TextOverflow.ellipsis,
          );
        },
      ),
    };

    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: _Cols.pad, right: AppSpace.s),
      decoration: BoxDecoration(
        color: t.bgSurface,
        border: Border(bottom: BorderSide(color: t.borderHairline)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _Cols.ch,
            child: Semantics(
              key: AppKeys.health(device.host),
              label: offlineMode ? l10n.connectionOffline : l10n.health(health),
              excludeSemantics: true,
              child: Tooltip(
                message: offlineMode ? l10n.connectionOffline : l10n.health(health),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: StatusIcon(
                    offlineMode ? statusLook(StatusLevel.offline, t) : healthLook(health, t),
                    size: 14,
                  ),
                ),
              ),
            ),
          ),
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: InlineName(
                key: AppKeys.ampName(device.host),
                fieldKey: AppKeys.ampNameField(device.host),
                value: device.displayName,
                enabled: renamable,
                maxLength: 40,
                semanticsLabel: l10n.ampNameSemantics(device.displayName),
                style: AppText.cardHeader.copyWith(
                  color: dimmed ? t.textSecondary : t.textPrimary,
                  fontSize: 15,
                ),
                onSubmit: (v) => controller.renameAmp(device.host, v),
              ),
            ),
          ),
          if (location.isNotEmpty) ...[
            const SizedBox(width: AppSpace.m),
            Flexible(
              flex: 0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Text(
                  location,
                  key: AppKeys.ampLocation(device.host),
                  style: AppText.body.copyWith(color: t.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          const SizedBox(width: AppSpace.m),
          Expanded(child: line),
          const SizedBox(width: AppSpace.s),
          if (device.parameters != null &&
              !offline &&
              health != FleetHealth.connecting &&
              !offlineMode)
            _StandbyButton(controller: controller, device: device),
          if ((offline && !offlineMode) || health == FleetHealth.noAnswer)
            OutlinedButton(
              key: AppKeys.retryHost(device.host),
              onPressed: () => controller.fleet?.retry(device.host),
              child: Text(l10n.ovReconnect),
            ),
          _AmpMenu(
            controller: controller,
            device: device,
            onRemove: onRemove,
            onOpenChannel: onOpenChannel,
          ),
        ],
      ),
    );
  }
}

String _hm(BuildContext context, DateTime t) =>
    DateFormat.Hm(Localizations.localeOf(context).toLanguageTag()).format(t);

Future<void> renameAmpWithDialog(
  BuildContext context,
  AppController controller,
  FleetDevice device,
) async {
  final l10n = context.l10n;
  final name = await TextEntryDialog.open(
    context,
    TextEntryDialog(
      title: l10n.renameAmpTitle,
      label: l10n.ampNameLabel,
      confirm: l10n.renameShowConfirm,
      initial: device.displayName,
      fieldKey: AppKeys.renameAmpField,
      confirmKey: AppKeys.renameAmpConfirm,
    ),
  );
  if (name != null) controller.renameAmp(device.host, name);
}

Future<void> changeLocationWithDialog(
  BuildContext context,
  AppController controller,
  FleetDevice device,
) async {
  final l10n = context.l10n;
  final v = await TextEntryDialog.open(
    context,
    TextEntryDialog(
      title: l10n.locationTitle,
      label: l10n.locationLabel,
      hint: l10n.locationHint,
      confirm: l10n.save,
      initial: controller.locationOf(device.host),
      allowEmpty: true,
      fieldKey: AppKeys.locationField,
      confirmKey: AppKeys.locationConfirm,
    ),
  );
  if (v != null) controller.setAmpLocation(device.host, v);
}

/// "Aus der Show entfernen" (DECISIONS 16, mac_60f): what the show
/// loses, nothing changes on the amp, one undo step brings it back, so a
/// normal blue button (no red, no hold).
Future<void> removeAmpWithDialog(
  BuildContext context,
  AppController controller,
  FleetDevice device,
) async {
  final l10n = context.l10n;
  final preview = controller.removalPreview(device.host);
  final platform = Theme.of(context).platform;
  final mac = platform == TargetPlatform.macOS || platform == TargetPlatform.iOS;
  final groups = [
    for (final (i, e) in preview.groups.entries.indexed)
      i == 0 ? l10n.ampRemoveGroupFirst(e.key, e.value) : l10n.ampRemoveGroupMore(e.key, e.value),
  ];
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => TouchButtons(
      child: AppDialog(
        key: AppKeys.removeHostDialog,
        title: Text(l10n.removeAmpTitle(device.displayName)),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.ampRemoveIntro),
              const SizedBox(height: AppSpace.s),
              _RemoveLine(l10n.ampRemoveChannels(DeviceParameter.channelCount)),
              if (groups.isNotEmpty) _RemoveLine(l10n.ampRemoveGroups(groups.join(', '))),
              if (preview.scenes.isNotEmpty) _RemoveLine(l10n.ampRemoveScenes(device.displayName)),
              const SizedBox(height: AppSpace.s),
              Text(l10n.ampRemoveUndo(mac ? '⌘Z' : '${l10n.keyCtrl}+Z')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.removeHostConfirm,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.removeAmpConfirm),
          ),
        ],
      ),
    ),
  );
  if (ok ?? false) controller.removeManualHost(device.host);
}

/// Standby on or off for the amp, with the 2 s hold.
Future<void> openStandbyDialog(BuildContext context, AppController c, FleetDevice d) =>
    _StandbyDialog.open(context, c, d);

/// The amp's "…" menu (mockup mac_01g).
class _AmpMenu extends StatelessWidget {
  const _AmpMenu({
    required this.controller,
    required this.device,
    this.onRemove,
    this.onOpenChannel,
  });

  final AppController controller;
  final FleetDevice device;
  final VoidCallback? onRemove;
  final OpenChannel? onOpenChannel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final fleet = controller.fleet;
    final readable = device.parameters?.store.image != null && controller.show != null;
    final online =
        device.parameters != null &&
        device.health != FleetHealth.offline &&
        device.health != FleetHealth.connecting &&
        controller.mode != AppMode.offline;
    final identifyOn = device.identify == true;
    final demo = controller.mode == AppMode.demo ? controller.demoFleet : null;
    final generation = device.generation;
    final hint = AppText.label.copyWith(color: t.textTertiary);
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          key: AppKeys.openWorkspace(device.host),
          onPressed: onOpenChannel == null
              ? null
              : () => onOpenChannel!(device.host, const WorkspaceChannel.input(0)),
          child: Text(l10n.ampMenuOpenPage),
        ),
        MenuItemButton(
          key: AppKeys.ampMenuRename(device.host),
          onPressed: readable ? () => renameAmpWithDialog(context, controller, device) : null,
          child: Text(l10n.ampMenuRename),
        ),
        MenuItemButton(
          key: AppKeys.ampMenuLocation(device.host),
          onPressed: readable ? () => changeLocationWithDialog(context, controller, device) : null,
          child: Text(l10n.ampMenuLocation),
        ),
        MenuItemButton(
          key: AppKeys.ampMenuIdentify(device.host),
          onPressed: online && device.hasDeviceFunctions && device.controllable
              ? () => fleet?.setIdentify(device.host, !identifyOn)
              : null,
          trailingIcon: Text(
            device.hasDeviceFunctions || device.parameters == null
                ? l10n.ampMenuIdentifyHint
                : l10n.ampMenuIdentifyOlder,
            style: hint,
          ),
          child: Text(identifyOn ? l10n.ampMenuIdentifyStop : l10n.ampMenuIdentify),
        ),
        const Divider(height: 1),
        MenuItemButton(
          key: AppKeys.ampMenuStandby(device.host),
          onPressed: online && device.controllable
              ? () => _StandbyDialog.open(context, controller, device)
              : null,
          child: Text(device.standby == true ? l10n.ampMenuWake : l10n.ampMenuStandby),
        ),
        if (demo != null && generation != null) ...[
          const Divider(height: 1),
          SubmenuButton(
            key: AppKeys.scenario(device.host),
            menuChildren: [
              for (final s in DemoScenario.available(generation))
                MenuItemButton(
                  key: AppKeys.scenarioItem(device.host, s.id),
                  leadingIcon: Icon(
                    demo.scenario(device.host) == s ? Icons.check_rounded : null,
                    size: 16,
                  ),
                  onPressed: () => demo.setScenario(device.host, s),
                  child: Text(l10n.scenario(s, generation)),
                ),
            ],
            child: Text(l10n.ampMenuScenario),
          ),
        ],
        if (onRemove != null) ...[
          const Divider(height: 1),
          MenuItemButton(
            key: AppKeys.removeHost(device.host),
            onPressed: () => removeAmpWithDialog(context, controller, device),
            child: Text(l10n.ampMenuRemove, style: TextStyle(color: t.error)),
          ),
        ],
      ],
      builder: (context, menu, _) => IconButton(
        key: AppKeys.ampMenu(device.host),
        tooltip: l10n.ampMenuSemantics(device.displayName),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: Icon(Icons.more_horiz_rounded, size: 20, color: t.textSecondary),
      ),
    );
  }
}

/// Standby in the amp row: the state, and a 2 s hold dialog both ways
/// (DECISIONS 2 and guard level 2: the whole amp gets silent or loud).
class _StandbyButton extends StatelessWidget {
  const _StandbyButton({required this.controller, required this.device});
  final AppController controller;
  final FleetDevice device;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final on = device.standby == true;
    final state = device.stateOf(DeviceParameter.standby);
    final enabled = device.controllable && device.standby != null;
    return Semantics(
      label: l10n.standbySemantics(
        device.displayName,
        on ? l10n.valueOn : l10n.valueOff,
        l10n.parameterState(state),
      ),
      button: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ParameterStateGlyph(state),
          const SizedBox(width: AppSpace.xs),
          OutlinedButton.icon(
            key: AppKeys.standby(device.host),
            style: on
                ? OutlinedButton.styleFrom(
                    backgroundColor: Color.alphaBlend(
                      t.deviating.withValues(alpha: 0.16),
                      t.bgControl,
                    ),
                  )
                : null,
            onPressed: enabled ? () => _StandbyDialog.open(context, controller, device) : null,
            icon: Icon(Icons.power_settings_new, size: 16, color: on ? t.deviating : null),
            label: Text(on ? l10n.ovStandbyOn : l10n.standby),
          ),
        ],
      ),
    );
  }
}

/// "Demo Amp 1 in Standby schalten?" (mockup mac_01h): what goes silent,
/// a 2 s hold; Esc cancels and Return never triggers it. Ending standby
/// asks the same way (the amp gets loud).
class _StandbyDialog extends StatelessWidget {
  const _StandbyDialog({required this.controller, required this.device});
  final AppController controller;
  final FleetDevice device;

  static Future<void> open(BuildContext context, AppController c, FleetDevice d) =>
      showDialog<void>(
        context: context,
        builder: (_) => TouchButtons(
          child: _StandbyDialog(controller: c, device: d),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final on = device.standby == true;
    final tel = device.telemetry?.channels ?? const <ChannelTelemetry>[];
    final loud = [
      for (final c in tel)
        if ((c.outputVoltage ?? 0) > 0.5 || (c.signalLevel ?? 0) > 0.01)
          channelDisplayName(context, device, WorkspaceChannel.output(c.channel)),
    ];
    final body = on
        ? l10n.wakeBody
        : (loud.isEmpty ? l10n.standbyBodyQuiet : l10n.standbyConfirmBody);
    return AppDialog(
      title: Text(
        on ? l10n.wakeTitle(device.displayName) : l10n.standbyConfirmTitle(device.displayName),
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(body),
            if (!on && loud.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s),
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 16, color: t.deviating),
                  const SizedBox(width: AppSpace.xs),
                  Expanded(child: Text(l10n.standbyAffected(loud.join(', ')))),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        // One row: the hold pill must not wrap under "Abbrechen" (as the
        // scene recall dialog).
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              key: AppKeys.standbyCancel,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            const SizedBox(width: AppSpace.s),
            HoldButton(
              key: AppKeys.standbyConfirm,
              icon: Icons.power_settings_new,
              hold: const Duration(seconds: 2),
              text: on ? l10n.wakeHold : l10n.standbyHold,
              label: on ? l10n.wakeHold : l10n.standbyHold,
              onConfirmed: () {
                Navigator.of(context).pop();
                controller.fleet?.setStandby(device.host, !on);
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _ChannelRow extends StatelessWidget {
  const _ChannelRow({
    required this.controller,
    required this.device,
    required this.channel,
    required this.cols,
    required this.offline,
    required this.stale,
    required this.stripe,
    this.selected = false,
    this.onSelect,
    this.onOpen,
    this.selection,
    this.onOpenGroup,
  });

  final AppController controller;
  final FleetDevice device;
  final int channel;
  final OverviewColumns cols;

  /// Offline: values are not shown as live (spec 4, 7.2).
  final bool offline;
  final bool stale;
  final bool stripe;

  /// Shown in the inspector.
  final bool selected;

  /// Tap on the row: show it in the inspector.
  final VoidCallback? onSelect;

  /// Opens the amp page on this output (tap on the name).
  final VoidCallback? onOpen;
  final OverviewSelection? selection;
  final ValueChanged<String>? onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = device.host;
    final out = l10n.channelOut(channel + 1);
    final speaker = device.speakerName(channel);
    final name = speaker == null || speaker.isEmpty ? out : speaker;
    final valueColor = stale ? t.textSecondary : t.textPrimary;
    final valueStyle = AppText.value.copyWith(color: valueColor);

    String num(double? v, {int decimals = 1}) =>
        v == null ? '–' : _fmt(context, v, decimals: decimals);

    // Live values: rebuilt per heartbeat of this amp, each cell on its own.
    ChannelTelemetry? current() {
      final tel = device.telemetry;
      return offline || tel?.channels.length != 4 ? null : tel!.channels[channel];
    }

    Widget live(Widget Function(ChannelTelemetry? tel) build) => ListenableBuilder(
      listenable: device.telemetryListenable,
      builder: (context, _) => build(current()),
    );

    Widget value(
      double w,
      String Function(ChannelTelemetry? tel) text, {
      Key? key,
      Color? Function(ChannelTelemetry? tel)? color,
    }) => SizedBox(
      width: w,
      child: live(
        (tel) => Text(
          text(tel),
          key: key,
          style: valueStyle.copyWith(color: color?.call(tel) ?? valueColor),
          textAlign: TextAlign.right,
          maxLines: 1,
          softWrap: false,
        ),
      ),
    );

    final nameText = Text(
      name,
      style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
      overflow: TextOverflow.ellipsis,
    );
    final p = DeviceParameter.speakerName(channel);
    final nameCell = SizedBox(
      width: _Cols.name,
      child: onOpen == null
          ? nameText
          : InlineName(
              key: AppKeys.openChannel(host, channel),
              fieldKey: AppKeys.channelNameField(host, channel),
              value: speaker ?? '',
              enabled: device.canWrite(p),
              maxLength: p.length,
              allowEmpty: true,
              semanticsLabel: l10n.openChannel(name),
              onTap: onOpen,
              onSubmit: (v) => controller.fleet?.setParameter(host, p, v),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Align(alignment: Alignment.centerLeft, child: nameText),
              ),
            ),
    );

    bool clipOf(ChannelTelemetry? tel) =>
        tel?.status.condition == ChannelCondition.clip || (tel?.inputClip ?? false);

    final meter = live(
      (tel) => Row(
        children: [
          Expanded(
            child: DbfsMeter(
              key: AppKeys.meter(host, channel),
              dbfs: tel?.signalDbfs,
              stale: stale,
              clip: clipOf(tel),
              semanticsLabel: l10n.meterSemantics(name),
            ),
          ),
          const SizedBox(width: _Cols.clip - 10),
          ClipBox(key: AppKeys.clipBox(host, channel), clip: clipOf(tel), label: l10n.ovClip),
        ],
      ),
    );

    final status = live(
      (tel) => tel == null
          ? Text('–', style: AppText.label.copyWith(color: t.textSecondary))
          : ChannelStatusChip(
              tel.status,
              key: AppKeys.channelStatus(host, channel),
              hadLoad: device.hadLoad(channel),
            ),
    );

    // Group tag and multi-select (U6, addendum 4.2).
    final ref = (host: host, io: ChannelIo.output, channel: channel);
    final group = controller.groups.groupOf(ref);
    final sel = selection;
    final picking = sel?.active ?? false;
    final picked = sel?.picked.contains(ref) ?? false;
    final groupTag = group == null
        ? const SizedBox.shrink()
        : Align(
            alignment: Alignment.centerLeft,
            child: GroupTag(
              group.name,
              key: AppKeys.rowGroup(host, channel),
              onTap: onOpenGroup == null ? null : () => onOpenGroup!(group.id),
            ),
          );
    final pickBox = Semantics(
      label: l10n.selectChannelSemantics(name),
      checked: picked,
      excludeSemantics: true,
      child: Checkbox(
        key: AppKeys.rowSelect(host, channel),
        value: picked,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onChanged: (_) => sel!.onToggle(ref),
      ),
    );
    // ⌘/Ctrl/Shift-click picks the row instead of selecting it.
    final VoidCallback? tap = sel == null
        ? onSelect
        : () {
            final k = HardwareKeyboard.instance;
            if (picking || k.isMetaPressed || k.isControlPressed || k.isShiftPressed) {
              if (!picking) sel.onActive(true);
              sel.onToggle(ref);
            } else {
              onSelect?.call();
            }
          };

    final base = stripe
        ? Color.alphaBlend(t.textPrimary.withValues(alpha: 0.025), t.bgCanvas)
        : t.bgCanvas;
    return Material(
      key: AppKeys.channelRow(host, channel),
      color: selected || picked ? Color.alphaBlend(t.selectedFill, t.bgCanvas) : base,
      child: InkWell(
        onTap: tap,
        child: SizedBox(
          height: cols.rowHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _Cols.pad),
            child: Row(
              children: [
                SizedBox(
                  width: _Cols.ch,
                  child: picking
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: OverflowBox(maxWidth: 32, child: pickBox),
                        )
                      : Text(
                          '${channel + 1}',
                          style: AppText.label.copyWith(color: t.textTertiary),
                        ),
                ),
                nameCell,
                Expanded(child: meter),
                if (cols.gr)
                  value(
                    _Cols.gr,
                    (tel) => num(tel?.limiterReductionDb),
                    key: AppKeys.gainReduction(host, channel),
                    color: (tel) => (tel?.limiterReductionDb ?? 0) < -0.05 ? t.deviating : null,
                  ),
                if (cols.vp)
                  value(
                    _Cols.vp,
                    (tel) => num(tel?.outputVoltage),
                    key: AppKeys.outputVoltage(host, channel),
                  ),
                if (cols.load)
                  value(
                    _Cols.load,
                    (tel) => tel?.status.condition == ChannelCondition.openLoad
                        ? l10n.ovLoadOpen
                        : num(tel?.loadEstimateOhm),
                    key: AppKeys.loadEstimate(host, channel),
                    // Lost load = warning; a spare channel that never
                    // had load stays grey (DECISIONS 9).
                    color: (tel) => tel?.status.condition == ChannelCondition.openLoad
                        ? (device.hadLoad(channel) ? t.deviating : t.textTertiary)
                        : null,
                  ),
                if (cols.temp) value(_Cols.temp, (tel) => num(tel?.temperature, decimals: 0)),
                if (cols.status) ...[
                  const SizedBox(width: _Cols.gap),
                  SizedBox(width: _Cols.status, child: status),
                ],
                SizedBox(
                  width: _Cols.level,
                  child: _VolumeField(
                    device: device,
                    channel: channel,
                    name: out,
                    fleet: controller.fleet,
                  ),
                ),
                if (cols.group) ...[
                  const SizedBox(width: _Cols.gap),
                  SizedBox(width: _Cols.group, child: groupTag),
                ],
                SizedBox(
                  width: _Cols.mute,
                  child: _MuteButton(
                    device: device,
                    channel: channel,
                    name: out,
                    fleet: controller.fleet,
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

class _VolumeField extends StatelessWidget {
  const _VolumeField({
    required this.device,
    required this.channel,
    required this.name,
    required this.fleet,
  });

  final FleetDevice device;
  final int channel;
  final String name;
  final Fleet? fleet;

  static final ValueRange range = const ChannelLimits().volumeDb;

  @override
  Widget build(BuildContext context) {
    final p = DeviceParameter.volume(channel, ChannelIo.output);
    return OperateAllowed(
      child: SyncParameterField(
        key: AppKeys.volume(device.host, channel),
        label: context.l10n.volumeLabel(name),
        showLabel: false,
        value: device.outputVolume(channel),
        state: device.stateOf(p),
        unit: 'dB',
        // The column header says "Pegel dB".
        showUnit: false,
        tableCell: true,
        min: range.min,
        max: range.max,
        dragStep: 0.5,
        enabled: device.controllable,
        onSubmitted: (v) => fleet?.setOutputVolume(device.host, channel, v),
      ),
    );
  }
}

class _MuteButton extends StatelessWidget {
  const _MuteButton({
    required this.device,
    required this.channel,
    required this.name,
    required this.fleet,
  });

  final FleetDevice device;
  final int channel;
  final String name;
  final Fleet? fleet;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final muted = device.outputMuted(channel);
    final state = device.stateOf(DeviceParameter.mute(channel, ChannelIo.output));
    final enabled = device.controllable && muted != null;
    final look = parameterLook(state, t);
    final outline = switch (state) {
      ParameterSyncState.sending ||
      ParameterSyncState.deviating ||
      ParameterSyncState.unverified ||
      ParameterSyncState.changedOnDevice => look.color,
      _ => muted == true ? t.mute : t.borderHairline,
    };
    return OperateAllowed(
      child: Semantics(
        label: l10n.muteSemantics(
          name,
          muted == true ? l10n.valueOn : l10n.valueOff,
          l10n.parameterState(state),
        ),
        button: true,
        toggled: muted,
        excludeSemantics: true,
        child: Tooltip(
          message: l10n.muteSemantics(
            name,
            muted == true ? l10n.valueOn : l10n.valueOff,
            l10n.parameterState(state),
          ),
          child: InkWell(
            key: AppKeys.mute(device.host, channel),
            onTap: enabled ? () => fleet?.setOutputMute(device.host, channel, !muted) : null,
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Container(
                  width: 32,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: muted == true ? t.mute : t.bgControl,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(
                      color: outline,
                      width: state == ParameterSyncState.confirmed ? 1 : 2,
                    ),
                  ),
                  child: Text(
                    l10n.colMute,
                    style: AppText.cardHeader.copyWith(
                      fontSize: 13,
                      color: muted == true
                          ? Colors.white
                          : (enabled ? t.textSecondary : t.textSecondary.withValues(alpha: 0.5)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of what the show loses (info glyph + text).
class _RemoveLine extends StatelessWidget {
  const _RemoveLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.xs),
    child: StatusText(StatusLevel.info, text, size: 13),
  );
}
