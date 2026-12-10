import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/matrix_panel.dart';
import '../widgets/routing_panel.dart';
import '../widgets/state_badges.dart';
import '../widgets/sync_parameter_field.dart';
import '../widgets/sync_toggle.dart';

/// One channel of one amp: input 0..3 or output 0..3.
@immutable
class WorkspaceChannel {
  const WorkspaceChannel(this.io, this.index);
  const WorkspaceChannel.input(this.index) : io = ChannelIo.input;
  const WorkspaceChannel.output(this.index) : io = ChannelIo.output;

  final ChannelIo io;
  final int index;

  bool get isInput => io == ChannelIo.input;

  /// `in1` .. `out4`, used in widget keys.
  String get id => '${isInput ? 'in' : 'out'}${index + 1}';

  static const List<WorkspaceChannel> all = [
    WorkspaceChannel.input(0),
    WorkspaceChannel.input(1),
    WorkspaceChannel.input(2),
    WorkspaceChannel.input(3),
    WorkspaceChannel.output(0),
    WorkspaceChannel.output(1),
    WorkspaceChannel.output(2),
    WorkspaceChannel.output(3),
  ];

  @override
  bool operator ==(Object other) =>
      other is WorkspaceChannel && other.io == io && other.index == index;

  @override
  int get hashCode => Object.hash(io, index);

  @override
  String toString() => id;
}

/// The user's name of a channel (source name of an input, speaker name of
/// an output), or `In n` / `Out n` when it is empty.
String channelDisplayName(BuildContext context, FleetDevice d, WorkspaceChannel ref) {
  final stored = ref.isInput ? d.sourceName(ref.index) : d.speakerName(ref.index);
  return stored == null || stored.trim().isEmpty ? context.l10n.channel(ref.io, ref.index) : stored;
}

enum WorkspaceTab { routing, matrix, filters, dynamics }

/// Channel workspace (UI spec section 5): one amp, channel selector
/// `In 1-4 | Out 1-4`, quick strip (name, level, mute, delay, polarity) and
/// the tabs input & routing (inputs), matrix, filters (U4) and dynamics
/// (U5, outputs).
///
/// Opening it re-reads the device state (spec 7.4); differences show as
/// `changed on device`. Every value shown is the read-back (principle 1).
class ChannelWorkspaceScreen extends StatefulWidget {
  const ChannelWorkspaceScreen({
    super.key,
    required this.controller,
    required this.host,
    required this.channel,
    required this.onSelect,
    required this.onBack,
  });

  final AppController controller;
  final String host;
  final WorkspaceChannel channel;
  final ValueChanged<WorkspaceChannel> onSelect;
  final VoidCallback onBack;

  static List<WorkspaceTab> tabsFor(WorkspaceChannel ref) => ref.isInput
      ? const [WorkspaceTab.routing, WorkspaceTab.matrix, WorkspaceTab.filters]
      : const [WorkspaceTab.matrix, WorkspaceTab.filters, WorkspaceTab.dynamics];

  @override
  State<ChannelWorkspaceScreen> createState() => _ChannelWorkspaceScreenState();
}

class _ChannelWorkspaceScreenState extends State<ChannelWorkspaceScreen> {
  WorkspaceTab? _tab;

  @override
  void initState() {
    super.initState();
    widget.controller.refreshDevice(widget.host);
  }

  @override
  void didUpdateWidget(ChannelWorkspaceScreen old) {
    super.didUpdateWidget(old);
    if (old.host != widget.host) widget.controller.refreshDevice(widget.host);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final device = widget.controller.fleet?.device(widget.host);
    if (device == null || device.parameters == null) {
      return Center(
        key: AppKeys.screenWorkspace,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.workspaceUnavailable,
              key: AppKeys.workspaceUnavailable,
              style: AppText.body.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: 12),
            _BackButton(onBack: widget.onBack),
          ],
        ),
      );
    }
    final ref = widget.channel;
    final tabs = ChannelWorkspaceScreen.tabsFor(ref);
    final tab = tabs.contains(_tab) ? _tab! : tabs.first;
    // Not lazy: the page is short, and every control stays built (keys
    // reachable for tests and keyboard focus order).
    return SingleChildScrollView(
      key: AppKeys.screenWorkspace,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(controller: widget.controller, device: device, onBack: widget.onBack),
          const SizedBox(height: 12),
          _ChannelSelector(device: device, selected: ref, onSelect: widget.onSelect),
          const SizedBox(height: 12),
          _QuickStrip(fleet: widget.controller.fleet!, device: device, channel: ref),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<WorkspaceTab>(
                showSelectedIcon: false,
                segments: [
                  for (final w in tabs)
                    ButtonSegment(
                      value: w,
                      label: Text(_tabLabel(l10n, w), key: _tabKey(w)),
                    ),
                ],
                selected: {tab},
                onSelectionChanged: (s) => setState(() => _tab = s.first),
              ),
            ),
          ),
          const SizedBox(height: 12),
          switch (tab) {
            WorkspaceTab.routing => RoutingPanel(
              fleet: widget.controller.fleet!,
              device: device,
              input: ref.index,
            ),
            WorkspaceTab.matrix => MatrixPanel(
              fleet: widget.controller.fleet!,
              controller: widget.controller,
              device: device,
              highlight: ref,
            ),
            WorkspaceTab.filters => _Later(area: l10n.tabFilters),
            WorkspaceTab.dynamics => _Later(area: l10n.tabDynamics),
          },
        ],
      ),
    );
  }

  static String _tabLabel(AppLocalizations l10n, WorkspaceTab w) => switch (w) {
    WorkspaceTab.routing => l10n.tabRouting,
    WorkspaceTab.matrix => l10n.tabMatrix,
    WorkspaceTab.filters => l10n.tabFilters,
    WorkspaceTab.dynamics => l10n.tabDynamics,
  };

  static Key _tabKey(WorkspaceTab w) => switch (w) {
    WorkspaceTab.routing => AppKeys.tabRouting,
    WorkspaceTab.matrix => AppKeys.tabMatrix,
    WorkspaceTab.filters => AppKeys.tabFilters,
    WorkspaceTab.dynamics => AppKeys.tabDynamics,
  };
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: AppKeys.workspaceBack,
    onPressed: onBack,
    icon: const Icon(Icons.arrow_back, size: 18),
    label: Text(context.l10n.workspaceBack),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.device, required this.onBack});

  final AppController controller;
  final FleetDevice device;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final health = device.health;
    final id = device.identity;
    final parts = <String>[
      if (id?.maxGainDb != null) l10n.gainClass(id!.gainClass!),
      device.host,
      if (health != FleetHealth.inSync) l10n.health(health),
    ];
    return Row(
      children: [
        _BackButton(onBack: onBack),
        const SizedBox(width: 8),
        HealthBadge(health, key: AppKeys.health(device.host), compact: true),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                device.displayName,
                style: AppText.screenTitle.copyWith(color: t.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                parts.join(' · '),
                style: AppText.label.copyWith(
                  color: health == FleetHealth.inSync
                      ? t.textSecondary
                      : healthLook(health, t).color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// `In 1 2 3 4 | Out 1 2 3 4` with the channel names.
class _ChannelSelector extends StatelessWidget {
  const _ChannelSelector({required this.device, required this.selected, required this.onSelect});

  final FleetDevice device;
  final WorkspaceChannel selected;
  final ValueChanged<WorkspaceChannel> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    Widget chip(WorkspaceChannel ref) {
      final name = channelDisplayName(context, device, ref);
      final number = l10n.channel(ref.io, ref.index);
      final on = ref == selected;
      // On the selected chip's fill the token text colours lack contrast.
      final onFill = Theme.of(context).colorScheme.onSecondaryContainer;
      return ChoiceChip(
        key: AppKeys.channelSelect(device.host, ref.id),
        selected: on,
        showCheckmark: false,
        tooltip: name == number ? number : '$number · $name',
        label: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(number, style: AppText.label.copyWith(color: on ? onFill : t.textSecondary)),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(
                name,
                style: AppText.body.copyWith(color: on ? onFill : t.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        onSelected: (_) => onSelect(ref),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final ref in WorkspaceChannel.all.where((r) => r.isInput)) chip(ref),
        SizedBox(height: 40, child: VerticalDivider(width: 16, color: t.borderHairline)),
        for (final ref in WorkspaceChannel.all.where((r) => !r.isInput)) chip(ref),
      ],
    );
  }
}

/// Name, level, mute, delay (with metres) and, on outputs, polarity.
class _QuickStrip extends StatelessWidget {
  const _QuickStrip({required this.fleet, required this.device, required this.channel});

  final Fleet fleet;
  final FleetDevice device;
  final WorkspaceChannel channel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = device.host;
    final ch = channel.index;
    final io = channel.io;
    final number = l10n.channel(io, ch);
    final limits = device.limits;
    final volP = DeviceParameter.volume(ch, io);
    final muteP = DeviceParameter.mute(ch, io);
    final delayP = DeviceParameter.delay(ch, io);
    final nameP = channel.isInput
        ? DeviceParameter.sourceName(ch)
        : DeviceParameter.speakerName(ch);
    final delay = device.delay(ch, io);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: t.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChannelNameField(
              key: AppKeys.channelName(host, channel.id),
              fleet: fleet,
              device: device,
              parameter: nameP,
              channelLabel: number,
            ),
            SyncParameterField(
              key: AppKeys.channelVolume(host, channel.id),
              label: l10n.fieldLevel,
              semanticLabel: l10n.channelField(number, l10n.fieldLevel),
              value: device.volume(ch, io),
              state: device.stateOf(volP),
              unit: 'dB',
              min: limits.volumeDb.min,
              max: limits.volumeDb.max,
              dragStep: 0.5,
              enabled: device.canWrite(volP),
              onSubmitted: (v) => fleet.setParameter(host, volP, v),
            ),
            SyncToggle(
              key: AppKeys.channelMute(host, channel.id),
              label: l10n.fieldMute,
              semanticLabel: l10n.channelField(number, l10n.fieldMute),
              value: device.muted(ch, io),
              state: device.stateOf(muteP),
              icon: Icons.volume_off_outlined,
              activeColor: t.error,
              enabled: device.canWrite(muteP),
              onChanged: (v) => fleet.setParameter(host, muteP, v),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SyncParameterField(
                  key: AppKeys.channelDelay(host, channel.id),
                  label: l10n.fieldDelay,
                  semanticLabel: l10n.channelField(number, l10n.fieldDelay),
                  value: delay,
                  state: device.stateOf(delayP),
                  unit: 'ms',
                  decimals: 2,
                  min: limits.delayMs.min,
                  max: limits.delayMs.max,
                  dragStep: 0.1,
                  enabled: device.canWrite(delayP),
                  onSubmitted: (v) => fleet.setParameter(host, delayP, v),
                ),
                if (delay != null)
                  Text(
                    l10n.delayMetres(formatNumber(delay * 0.343, locale, decimals: 2)),
                    style: AppText.label.copyWith(color: t.textSecondary),
                  ),
              ],
            ),
            if (!channel.isInput)
              SyncToggle(
                key: AppKeys.polarity(host, ch),
                label: l10n.fieldPolarity,
                semanticLabel: l10n.channelField(number, l10n.fieldPolarity),
                value: device.value(DeviceParameter.polarity(ch)) as bool?,
                state: device.stateOf(DeviceParameter.polarity(ch)),
                icon: Icons.swap_vert,
                activeColor: t.deviating,
                onText: l10n.polarityInverted,
                offText: l10n.polarityNormal,
                enabled: device.canWrite(DeviceParameter.polarity(ch)),
                onChanged: (v) => fleet.setParameter(host, DeviceParameter.polarity(ch), v),
              ),
          ],
        ),
      ),
    );
  }
}

/// Channel name (16 ASCII characters): shown with its sync state, a tap
/// opens a dialog with a character counter. Written through the verified
/// import (no single command known).
class ChannelNameField extends StatelessWidget {
  const ChannelNameField({
    super.key,
    required this.fleet,
    required this.device,
    required this.parameter,
    required this.channelLabel,
  });

  final Fleet fleet;
  final FleetDevice device;
  final DeviceParameter parameter;
  final String channelLabel;

  Future<void> _edit(BuildContext context, String current) async {
    final next = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(
        title: context.l10n.nameDialogTitle(channelLabel),
        initial: current,
        maxLength: parameter.length,
      ),
    );
    if (next != null && next != current) {
      await fleet.setParameter(device.host, parameter, next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final name = (device.value(parameter) as String?) ?? '';
    final state = device.stateOf(parameter);
    final enabled = device.canWrite(parameter);
    return Semantics(
      label:
          '${l10n.channelField(channelLabel, l10n.fieldName)}, $name, ${l10n.parameterState(state)}',
      button: enabled,
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? () => _edit(context, name) : null,
        borderRadius: BorderRadius.circular(4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.fieldName, style: AppText.label.copyWith(color: t.textSecondary)),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    name.isEmpty ? '–' : name,
                    style: AppText.cardHeader.copyWith(
                      color: enabled ? t.textPrimary : t.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                if (enabled) Icon(Icons.edit_outlined, size: 14, color: t.textSecondary),
                const SizedBox(width: 4),
                ParameterStateGlyph(state),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial, required this.maxLength});
  final String title;
  final String initial;
  final int maxLength;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_text.text);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: TextField(
          key: AppKeys.nameField,
          controller: _text,
          autofocus: true,
          maxLength: widget.maxLength,
          // Printable ASCII only: the device stores Latin-1 bytes and the
          // core refuses anything else (ChannelLimits.checkText).
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\x20-\x7E]'))],
          decoration: InputDecoration(helperText: l10n.nameDialogHint(widget.maxLength)),
          onSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.nameCancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(key: AppKeys.nameSave, onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}

class _Later extends StatelessWidget {
  const _Later({required this.area});
  final String area;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        context.l10n.laterMilestone(area),
        textAlign: TextAlign.center,
        style: AppText.body.copyWith(color: t.textSecondary),
      ),
    );
  }
}
