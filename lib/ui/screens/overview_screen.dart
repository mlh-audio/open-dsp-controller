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
import '../widgets/inline_name.dart';
import '../widgets/level_meter.dart';
import '../widgets/operate_gate.dart';
import '../widgets/panel.dart';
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
    final canPick = sel != null && devices.any((d) => d.parameters?.store.image != null);
    if (showsEmptyState(controller)) {
      return KeyedSubtree(
        key: AppKeys.screenOverview,
        child: TouchButtons(child: _EmptyLive(controller: controller)),
      );
    }
    final list = ListView(
      key: AppKeys.screenOverview,
      padding: const EdgeInsets.all(AppSpace.xl),
      children: [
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
        LayoutBuilder(
          builder: (context, c) {
            final table = c.maxWidth >= tableBreakpoint;
            final columns = table ? 1 : (c.maxWidth / 360).floor().clamp(1, 3);
            final width = (c.maxWidth - (columns - 1) * AppSpace.m) / columns;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // One header for every card (addendum 9: small capitals).
                if (table && devices.isNotEmpty)
                  _TableHeader(
                    groups: controller.groups.groups.isNotEmpty,
                    selectButton: canPick ? _SelectButton(selection: sel, compact: true) : null,
                  )
                else if (canPick)
                  Align(
                    alignment: Alignment.centerRight,
                    child: _SelectButton(selection: sel, compact: false),
                  ),
                Wrap(
                  spacing: AppSpace.m,
                  runSpacing: AppSpace.m,
                  children: [
                    for (final d in devices)
                      SizedBox(
                        width: width,
                        child: _DeviceCard(
                          controller: controller,
                          device: d,
                          table: table,
                          onRemove: live ? () => controller.removeManualHost(d.host) : null,
                          onOpenChannel: onOpenChannel,
                          selected: selected?.host == d.host && !selected!.channel.isInput
                              ? selected!.channel.index
                              : null,
                          onSelect: onSelectChannel == null
                              ? null
                              : (ch) => onSelectChannel!(d.host, WorkspaceChannel.output(ch)),
                          selection: sel,
                          onOpenGroup: onOpenGroup,
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
    if (sel == null || !sel.active) return list;
    return Column(
      children: [
        Expanded(child: list),
        _SelectionBar(controller: controller, selection: sel, onOpenGroup: onOpenGroup),
      ],
    );
  }
}

/// `Select` / `Done` (addendum 4.2; iPad has no ⌘-click).
class _SelectButton extends StatelessWidget {
  const _SelectButton({required this.selection, required this.compact});
  final OverviewSelection selection;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final on = selection.active;
    final icon = Icon(on ? Icons.close_rounded : Icons.checklist_rounded, size: 18);
    final label = on ? l10n.selectDone : l10n.selectChannels;
    if (compact) {
      return IconButton(
        key: AppKeys.overviewSelect,
        tooltip: label,
        visualDensity: VisualDensity.compact,
        isSelected: on,
        onPressed: () => selection.onActive(!on),
        icon: icon,
      );
    }
    return TextButton.icon(
      key: AppKeys.overviewSelect,
      onPressed: () => selection.onActive(!on),
      icon: icon,
      label: Text(label),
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
    return Container(
      key: AppKeys.selectionBar,
      margin: const EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.m),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
      decoration: BoxDecoration(
        color: t.bgElevated,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.borderHairline),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpace.s,
        runSpacing: AppSpace.s,
        children: [
          Text(
            l10n.channelsSelected(picked.length),
            style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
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

/// "Amp per IP-Adresse hinzufügen?": the address joins the show and the amp
/// is read (never written). The answer check before adding is step R9.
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

class _AddIpDialogState extends State<AddIpDialog> {
  final _text = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add() {
    if (widget.controller.addManualHost(_text.text)) {
      Navigator.of(context).pop();
    } else {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return AppDialog(
      title: Text(l10n.addIpTitle),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: AppKeys.addIpField,
              controller: _text,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.manualIpLabel,
                hintText: l10n.manualIpHint,
                errorText: _invalid ? l10n.invalidIp : null,
              ),
              onSubmitted: (_) => _add(),
            ),
            const SizedBox(height: AppSpace.s),
            Text(l10n.addIpBody, style: AppText.label.copyWith(color: t.textSecondary)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(key: AppKeys.addIpConfirm, onPressed: _add, child: Text(l10n.addIpConfirm)),
      ],
    );
  }
}

String _fmt(BuildContext context, double v, {int decimals = 1}) =>
    formatNumber(v, Localizations.localeOf(context).toLanguageTag(), decimals: decimals);

String _time(BuildContext context, DateTime t) =>
    DateFormat.Hms(Localizations.localeOf(context).toLanguageTag()).format(t);

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.controller,
    required this.device,
    required this.table,
    this.onRemove,
    this.onOpenChannel,
    this.selected,
    this.onSelect,
    this.selection,
    this.onOpenGroup,
  });

  final AppController controller;
  final FleetDevice device;
  final bool table;
  final VoidCallback? onRemove;
  final OpenChannel? onOpenChannel;
  final int? selected;
  final ValueChanged<int>? onSelect;
  final OverviewSelection? selection;
  final ValueChanged<String>? onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final health = device.health;
    final dimmed = health == FleetHealth.offline || health == FleetHealth.noAnswer;
    final error = health == FleetHealth.error;
    final demo = controller.mode == AppMode.demo ? controller.demoFleet : null;
    // The workspace needs the device state (read once after connecting).
    final open = device.parameters?.store.image != null ? onOpenChannel : null;
    final Widget body = switch (health) {
      FleetHealth.connecting => _Message(
        key: AppKeys.connecting(device.host),
        busy: true,
        text: l10n.connectingBody,
      ),
      FleetHealth.noAnswer || FleetHealth.unsupported => const SizedBox.shrink(),
      _ => _ChannelTable(
        controller: controller,
        device: device,
        table: table,
        onOpenChannel: open,
        selected: selected,
        onSelect: device.parameters?.store.image != null ? onSelect : null,
        selection: device.parameters?.store.image != null ? selection : null,
        onOpenGroup: onOpenGroup,
      ),
    };
    return Opacity(
      key: AppKeys.device(device.host),
      opacity: dimmed ? 0.6 : 1,
      child: Panel(
        borderColor: error ? t.error : null,
        padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.s, AppSpace.m, AppSpace.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              controller: controller,
              device: device,
              onRemove: onRemove,
              onOpenChannel: open,
            ),
            const SizedBox(height: 8),
            // The amp's own problems at its card (F1b): what happened and
            // what to do. Channel and value problems show at the channel.
            for (final p in controller.problems.ofDevice(device.host))
              if (p.place == ProblemPlace.device && p.code != ProblemCode.devTelemetryStale)
                Padding(
                  key: AppKeys.problemNotice(device.host),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ProblemNotice(
                    controller: controller,
                    problem: p,
                    dense: table,
                    actionLabel: _canRetry(p.code) ? l10n.problemRetry : null,
                    actionKey: AppKeys.problemNoticeRetry(device.host),
                    onAction: _canRetry(p.code) ? () => controller.fleet?.retry(device.host) : null,
                  ),
                ),
            body,
            if (demo != null && device.generation != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: table ? 360 : double.infinity,
                  child: _ScenarioPicker(demo: demo, device: device),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

bool _canRetry(ProblemCode c) => c == ProblemCode.devNoAnswer || c == ProblemCode.devOffline;

class _Message extends StatelessWidget {
  const _Message({super.key, required this.text, this.busy = false});
  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          if (busy) ...[
            SizedBox(
              width: 16,
              height: 16,
              // A still glyph in tests and goldens would be nicer, but the
              // indicator is what the user expects; goldens never show it.
              child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(text, style: AppText.body.copyWith(color: t.textSecondary)),
          ),
        ],
      ),
    );
  }
}

/// Sync dot, label, identity line, scene, PSU temperature, standby, actions.
class _Header extends StatelessWidget {
  const _Header({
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
    final id = device.identity;
    final health = device.health;
    final offline = health == FleetHealth.offline;
    final scene = device.sceneName;
    final freshTelemetry = device.state?.telemetry == TelemetryFreshness.fresh;
    final since = offline ? controller.wallTime(device.state?.offlineSince) : null;
    // Amp names and locations belong to the show: known once the state is read.
    final renamable = device.parameters?.store.image != null && controller.show != null;
    final location = controller.locationOf(device.host);
    final parts = <String>[
      if (id?.maxGainDb != null) l10n.gainClass(id!.gainClass!),
      if (id?.inputs != null && id?.outputs != null) l10n.ioLayout(id!.inputs!, id.outputs!),
      device.host,
      if (scene != null && scene.isNotEmpty) l10n.sceneLabel(scene),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          key: AppKeys.health(device.host),
          label: l10n.health(health),
          excludeSemantics: true,
          child: Tooltip(
            message: l10n.health(health),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.xs),
              child: StatusDot(
                controller.mode == AppMode.offline ? t.textTertiary : healthLook(health, t).color,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: InlineName(
                      key: AppKeys.ampName(device.host),
                      fieldKey: AppKeys.ampNameField(device.host),
                      value: device.displayName,
                      enabled: renamable,
                      maxLength: 40,
                      semanticsLabel: l10n.ampNameSemantics(device.displayName),
                      style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 15),
                      onSubmit: (v) => controller.renameAmp(device.host, v),
                    ),
                  ),
                  if (renamable) ...[
                    const SizedBox(width: AppSpace.m),
                    Flexible(
                      child: InlineName(
                        key: AppKeys.ampLocation(device.host),
                        fieldKey: AppKeys.ampLocationField(device.host),
                        value: location,
                        placeholder: l10n.addLocation,
                        allowEmpty: true,
                        maxLength: 40,
                        semanticsLabel: l10n.ampLocationSemantics(
                          location.isEmpty ? l10n.addLocation : location,
                        ),
                        style: AppText.body.copyWith(color: t.textSecondary),
                        onSubmit: (v) => controller.setAmpLocation(device.host, v),
                      ),
                    ),
                  ],
                ],
              ),
              // The PSU temperature is live: only this line follows the
              // amp's heartbeats.
              ListenableBuilder(
                listenable: device.telemetryListenable,
                builder: (context, _) {
                  final psu = device.telemetry?.supplyTemperature;
                  return Text(
                    [
                      ...parts,
                      if (psu != null && freshTelemetry)
                        l10n.psuTemp(_fmt(context, psu, decimals: 0)),
                    ].join(' · '),
                    key: AppKeys.deviceInfo(device.host),
                    style: AppText.label.copyWith(color: t.textTertiary),
                    overflow: TextOverflow.ellipsis,
                  );
                },
              ),
              if (since != null)
                Text(
                  l10n.offlineSince(_time(context, since)),
                  key: AppKeys.offlineSince(device.host),
                  style: AppText.label.copyWith(color: t.textSecondary),
                ),
              if (health != FleetHealth.offline && health != FleetHealth.inSync)
                Text(
                  l10n.health(health),
                  style: AppText.label.copyWith(color: healthLook(health, t).color),
                ),
            ],
          ),
        ),
        if (device.parameters != null && !offline && health != FleetHealth.connecting)
          _StandbyButton(controller: controller, device: device),
        if (onOpenChannel != null)
          IconButton(
            key: AppKeys.openWorkspace(device.host),
            tooltip: l10n.openWorkspace,
            onPressed: () => onOpenChannel!(device.host, const WorkspaceChannel.input(0)),
            icon: const Icon(Icons.tune_rounded, size: 18),
          ),
        if (offline || health == FleetHealth.noAnswer)
          TextButton.icon(
            key: AppKeys.retryHost(device.host),
            onPressed: () => controller.fleet?.retry(device.host),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(l10n.retry),
          ),
        if (onRemove != null)
          IconButton(
            key: AppKeys.removeHost(device.host),
            tooltip: l10n.removeHost(device.host),
            onPressed: onRemove,
            icon: const Icon(Icons.close, size: 18),
          ),
      ],
    );
  }
}

class _StandbyButton extends StatelessWidget {
  const _StandbyButton({required this.controller, required this.device});
  final AppController controller;
  final FleetDevice device;

  Future<void> _toggle(BuildContext context) async {
    final fleet = controller.fleet;
    final on = device.standby ?? false;
    if (fleet == null) return;
    if (!on && device.carriesSignal) {
      // Spec 9: confirm standby when any output carries signal.
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) {
          final l10n = context.l10n;
          return AppDialog(
            title: Text(l10n.standbyConfirmTitle(device.displayName)),
            content: Text(l10n.standbyConfirmBody),
            actions: [
              TextButton(
                key: AppKeys.standbyCancel,
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                key: AppKeys.standbyConfirm,
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.standby),
              ),
            ],
          );
        },
      );
      if (ok != true) return;
    }
    await fleet.setStandby(device.host, !on);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final on = device.standby;
    final state = device.stateOf(DeviceParameter.standby);
    final enabled = device.controllable;
    return Semantics(
      label: l10n.standbySemantics(
        device.displayName,
        on == true ? l10n.valueOn : l10n.valueOff,
        l10n.parameterState(state),
      ),
      button: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ParameterStateGlyph(state),
          const SizedBox(width: 4),
          FilterChip(
            key: AppKeys.standby(device.host),
            selected: on == true,
            showCheckmark: false,
            avatar: Icon(
              Icons.power_settings_new,
              size: 16,
              color: on == true ? t.deviating : null,
            ),
            label: Text(l10n.standby),
            onSelected: enabled ? (_) => _toggle(context) : null,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Column widths of the desktop table.
/// Current and load estimate are in the inspector (addendum 4.2 columns).
abstract final class _Col {
  static const double ch = 24;
  static const double name = 110;

  /// With groups the name column gives 10 px to the group column.
  static const double nameWithGroups = 100;
  static const double group = 68;
  static const double gr = 44;
  static const double vpk = 48;
  static const double temp = 40;
  static const double status = 96;
  static const double volume = 92;
  static const double mute = 44;

  /// Card padding plus the row's inner padding, so the shared header lines
  /// up with the rows.
  static const double inset = AppSpace.m + AppSpace.s;
}

class _ChannelTable extends StatelessWidget {
  const _ChannelTable({
    required this.controller,
    required this.device,
    required this.table,
    this.onOpenChannel,
    this.selected,
    this.onSelect,
    this.selection,
    this.onOpenGroup,
  });

  final AppController controller;
  final FleetDevice device;
  final bool table;
  final OpenChannel? onOpenChannel;
  final int? selected;
  final ValueChanged<int>? onSelect;
  final OverviewSelection? selection;
  final ValueChanged<String>? onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final stale = device.state?.telemetry != TelemetryFreshness.fresh;
    final offline = device.health == FleetHealth.offline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var ch = 0; ch < 4; ch++)
          _ChannelRow(
            controller: controller,
            device: device,
            channel: ch,
            offline: offline,
            stale: stale,
            table: table,
            selected: selected == ch,
            onSelect: onSelect == null ? null : () => onSelect!(ch),
            selection: selection,
            onOpenGroup: onOpenGroup,
            onOpen: onOpenChannel == null
                ? null
                : () => onOpenChannel!(device.host, WorkspaceChannel.output(ch)),
          ),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.groups, this.selectButton});

  /// The show has groups: the group column shows.
  final bool groups;

  /// `Select` in the mute column's header.
  final Widget? selectButton;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final style = AppText.sectionLabel.copyWith(color: t.textTertiary);
    Widget cell(double w, String text, {String? tip, TextAlign align = TextAlign.left}) {
      final label = Text(text, style: style, textAlign: align);
      return SizedBox(
        width: w,
        child: tip == null ? label : Tooltip(message: tip, child: label),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(_Col.inset, 0, _Col.inset, AppSpace.s),
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(
              child: Row(
                children: [
                  cell(_Col.ch, '#', tip: l10n.colChannel),
                  cell(groups ? _Col.nameWithGroups : _Col.name, l10n.colName),
                  if (groups) ...[
                    cell(_Col.group, l10n.colGroup),
                    const SizedBox(width: AppSpace.s),
                  ],
                  Expanded(
                    child: Text(
                      l10n.colSignal,
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                    ),
                  ),
                  const SizedBox(width: AppSpace.m),
                  cell(_Col.gr, l10n.colGr, tip: l10n.grHint, align: TextAlign.right),
                  cell(_Col.vpk, l10n.colVpk, align: TextAlign.right),
                  cell(_Col.temp, l10n.colTemp, tip: l10n.tempUnitHint, align: TextAlign.right),
                  const SizedBox(width: AppSpace.m),
                  cell(_Col.status, l10n.colStatus),
                  cell(_Col.volume, l10n.colVolume, align: TextAlign.right),
                ],
              ),
            ),
          ),
          SizedBox(width: _Col.mute, child: selectButton),
        ],
      ),
    );
  }
}

class _ChannelRow extends StatelessWidget {
  const _ChannelRow({
    required this.controller,
    required this.device,
    required this.channel,
    required this.offline,
    required this.stale,
    required this.table,
    this.selected = false,
    this.onSelect,
    this.onOpen,
    this.selection,
    this.onOpenGroup,
  });

  final OverviewSelection? selection;
  final ValueChanged<String>? onOpenGroup;

  final AppController controller;
  final FleetDevice device;
  final int channel;

  /// Offline: values are not shown as live (spec 4, 7.2).
  final bool offline;
  final bool stale;
  final bool table;

  /// Shown in the inspector.
  final bool selected;

  /// Tap on the row: show it in the inspector.
  final VoidCallback? onSelect;

  /// Opens the channel workspace on this output (spec 4: tap a channel).
  final VoidCallback? onOpen;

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

    // Live values: rebuilt per heartbeat of this amp, each cell on its own,
    // without rebuilding the row, the amp card or the fleet.
    ChannelTelemetry? current() {
      final tel = device.telemetry;
      return offline || tel?.channels.length != 4 ? null : tel!.channels[channel];
    }

    Widget live(Widget Function(ChannelTelemetry? tel) build) => ListenableBuilder(
      listenable: device.telemetryListenable,
      builder: (context, _) => build(current()),
    );

    Widget nameCell(double w) {
      final text = Text(
        name,
        style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
        overflow: TextOverflow.ellipsis,
      );
      final p = DeviceParameter.speakerName(channel);
      return SizedBox(
        width: w,
        child: onOpen == null
            ? text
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
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Align(alignment: Alignment.centerLeft, child: text),
                ),
              ),
      );
    }

    Widget value(double w, String Function(ChannelTelemetry? tel) text, {Key? key}) => SizedBox(
      width: w,
      child: live(
        (tel) => Text(text(tel), key: key, style: valueStyle, textAlign: TextAlign.right),
      ),
    );

    final meter = live(
      (tel) => LevelMeter(
        key: AppKeys.meter(host, channel),
        level: tel?.signalLevel,
        stale: stale,
        clip:
            tel?.status.condition == ChannelCondition.clip ||
            (tel?.inputClip ?? false) ||
            (tel?.overThreshold ?? false) && (tel?.signalLevel ?? 0) > 1.0,
        semanticsLabel: l10n.meterSemantics(name),
      ),
    );
    final status = live(
      (tel) => tel == null
          ? Text('–', style: AppText.label.copyWith(color: t.textSecondary))
          : ChannelStatusChip(tel.status, key: AppKeys.channelStatus(host, channel)),
    );
    final volume = _VolumeField(
      device: device,
      channel: channel,
      name: out,
      fleet: controller.fleet,
    );
    final mute = _MuteButton(device: device, channel: channel, name: out, fleet: controller.fleet);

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
      child: SizedBox(
        width: 28,
        child: Checkbox(
          key: AppKeys.rowSelect(host, channel),
          value: picked,
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onChanged: (_) => sel!.onToggle(ref),
        ),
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

    if (table) {
      final r = BorderRadius.circular(AppRadii.control);
      return Padding(
        key: AppKeys.channelRow(host, channel),
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Material(
          color: selected || picked ? t.selectedFill : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: r,
            side: BorderSide(
              color: selected || picked ? t.accent.withValues(alpha: 0.6) : Colors.transparent,
            ),
          ),
          child: InkWell(
            onTap: tap,
            borderRadius: r,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
                child: Row(
                  children: [
                    if (picking)
                      SizedBox(
                        width: _Col.ch,
                        child: OverflowBox(maxWidth: 28, child: pickBox),
                      )
                    else
                      SizedBox(
                        width: _Col.ch,
                        child: Text(
                          '${channel + 1}',
                          style: AppText.label.copyWith(color: t.textTertiary),
                        ),
                      ),
                    nameCell(controller.groups.groups.isEmpty ? _Col.name : _Col.nameWithGroups),
                    if (controller.groups.groups.isNotEmpty) ...[
                      SizedBox(width: _Col.group, child: groupTag),
                      const SizedBox(width: AppSpace.s),
                    ],
                    Expanded(child: meter),
                    const SizedBox(width: AppSpace.m),
                    value(
                      _Col.gr,
                      (tel) => num(tel?.limiterReductionDb),
                      key: AppKeys.gainReduction(host, channel),
                    ),
                    value(
                      _Col.vpk,
                      (tel) => num(tel?.outputVoltage),
                      key: AppKeys.outputVoltage(host, channel),
                    ),
                    value(_Col.temp, (tel) {
                      final temp = tel?.temperature;
                      return temp == null ? '–' : '${num(temp, decimals: 0)}°';
                    }),
                    const SizedBox(width: AppSpace.m),
                    SizedBox(width: _Col.status, child: status),
                    SizedBox(width: _Col.volume, child: volume),
                    SizedBox(width: _Col.mute, child: mute),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Compact card (iPad portrait): two lines per channel.
    String details(ChannelTelemetry? tel) {
      final ohm = tel?.loadEstimateOhm;
      final temp = tel?.temperature;
      return [
        '${l10n.colGr} ${num(tel?.limiterReductionDb)}',
        '${num(tel?.outputVoltage)} V',
        '${num(tel?.outputCurrent)} A',
        if (ohm != null) '≈${num(ohm)} Ω',
        if (temp != null) '${num(temp, decimals: 0)}°',
      ].join(' · ');
    }

    return Material(
      key: AppKeys.channelRow(host, channel),
      color: selected || picked ? t.selectedFill : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.control),
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: AppSpace.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (picking) pickBox,
                  nameCell(96),
                  if (group != null) ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 72),
                      child: groupTag,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(child: meter),
                  const SizedBox(width: 8),
                  Flexible(child: status),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: live(
                      (tel) => Text(
                        details(tel),
                        style: AppText.label.copyWith(color: valueColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  volume,
                  mute,
                ],
              ),
            ],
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

class _ScenarioPicker extends StatelessWidget {
  const _ScenarioPicker({required this.demo, required this.device});

  final DemoFleet demo;
  final FleetDevice device;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final generation = device.generation!;
    final current = demo.scenario(device.host);
    return DropdownButtonFormField<DemoScenario>(
      key: AppKeys.scenario(device.host),
      initialValue: current,
      isExpanded: true,
      style: AppText.body.copyWith(color: AppTokens.of(context).textPrimary),
      decoration: InputDecoration(labelText: l10n.demoScenario),
      items: [
        for (final s in DemoScenario.available(generation))
          DropdownMenuItem(
            key: AppKeys.scenarioItem(device.host, s.id),
            value: s,
            child: Text(l10n.scenario(s, generation), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (s) {
        if (s != null) demo.setScenario(device.host, s);
      },
    );
  }
}
