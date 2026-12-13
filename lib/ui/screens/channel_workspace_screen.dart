import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/block_chain.dart';
import '../widgets/channel_copy.dart';
import '../widgets/device_panel.dart';
import '../widgets/dynamics_panels.dart';
import '../widgets/eq/eq_editor.dart';
import '../widgets/fir_panel.dart';
import '../widgets/inspector.dart';
import '../widgets/matrix_panel.dart';
import '../widgets/panel.dart';
import '../widgets/routing_panel.dart';
import '../widgets/speaker_preset_bar.dart';
import '../widgets/state_badges.dart';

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

/// Amp page (design addendum 4.3, replaces the U3 workspace header and
/// tabs): channel selector `In 1–4 | Out 1–4`, the block chain as
/// navigation and the open block below it. Level, mute, delay and polarity
/// are in the inspector; on narrow windows ([inlineControls]) they sit
/// above the chain.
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
    required this.block,
    required this.onBlock,
    this.inlineControls = false,
    this.devicePage = false,
    this.onDevice,
    this.dynamicEq = false,
    this.onOpenGroup,
  });

  final AppController controller;
  final String host;
  final WorkspaceChannel channel;
  final ValueChanged<WorkspaceChannel> onSelect;

  /// The open block; must be part of [channel]'s chain.
  final ChainBlock block;
  final ValueChanged<ChainBlock> onBlock;
  final bool inlineControls;

  /// The `Device` page of the amp is open instead of a channel (U5).
  final bool devicePage;
  final VoidCallback? onDevice;

  /// Show the dynamic EQ block (see [ChainBlock.showsDynamicEq]).
  final bool dynamicEq;

  /// Opens a group's page (EQ bands that belong to a group).
  final ValueChanged<String>? onOpenGroup;

  @override
  State<ChannelWorkspaceScreen> createState() => _ChannelWorkspaceScreenState();
}

class _ChannelWorkspaceScreenState extends State<ChannelWorkspaceScreen> {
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
    final fleet = widget.controller.fleet;
    final device = fleet?.device(widget.host);
    if (fleet == null || device == null || device.parameters == null) {
      return Center(
        key: AppKeys.screenWorkspace,
        child: Text(
          l10n.workspaceUnavailable,
          key: AppKeys.workspaceUnavailable,
          style: AppText.body.copyWith(color: t.textSecondary),
        ),
      );
    }
    final ref = widget.channel;
    final block = widget.block;
    // Not lazy: the page is short, and every control stays built (keys
    // reachable for tests and keyboard focus order).
    return SingleChildScrollView(
      key: AppKeys.screenWorkspace,
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              // Where this page's values stand (design v4 save model): right
              // of the channel selector, or above it when the page is narrow.
              final line = ConfirmationLine(
                key: AppKeys.confirmationLine(device.host),
                device: device,
                offline: widget.controller.mode == AppMode.offline,
              );
              final selector = Wrap(
                spacing: AppSpace.s,
                runSpacing: AppSpace.s,
                children: [
                  _ChannelSelector(
                    device: device,
                    selected: widget.devicePage ? null : ref,
                    onSelect: widget.onSelect,
                  ),
                  if (widget.onDevice != null)
                    DeviceSegment(
                      host: device.host,
                      selected: widget.devicePage,
                      onTap: widget.onDevice!,
                    ),
                  if (!widget.devicePage)
                    ChannelCopyButtons(controller: widget.controller, device: device, channel: ref),
                ],
              );
              if (box.maxWidth < 900) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(alignment: Alignment.centerRight, child: line),
                    const SizedBox(height: AppSpace.s),
                    selector,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: selector),
                  const SizedBox(width: AppSpace.m),
                  line,
                ],
              );
            },
          ),
          if (widget.devicePage) ...[
            const SizedBox(height: AppSpace.l),
            Panel(
              key: AppKeys.blockDetail('device'),
              padding: const EdgeInsets.all(AppSpace.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${l10n.deviceSegment} · ${device.displayName}',
                    style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 16),
                  ),
                  const SizedBox(height: AppSpace.m),
                  DevicePanel(fleet: fleet, device: device, controller: widget.controller),
                ],
              ),
            ),
          ] else
            ..._channelPage(context, fleet, device, ref, block),
        ],
      ),
    );
  }

  List<Widget> _channelPage(
    BuildContext context,
    Fleet fleet,
    FleetDevice device,
    WorkspaceChannel ref,
    ChainBlock block,
  ) {
    final t = AppTokens.of(context);
    final lock = ref.io == ChannelIo.output
        ? widget.controller.speakerPresets.lockOf(device.host, ref.index)
        : null;
    final locked = <ChainBlock>{
      if (lock != null && lock.locked) ...[
        ChainBlock.hpLp,
        if (lock.preset.hasPeq) ChainBlock.peq,
        if (lock.fir) ChainBlock.fir,
        ChainBlock.limiter,
      ],
    };
    return [
      if (ref.io == ChannelIo.output) ...[
        const SizedBox(height: AppSpace.m),
        SpeakerPresetBar(controller: widget.controller, device: device, channel: ref),
      ],
      if (widget.inlineControls) ...[
        const SizedBox(height: AppSpace.m),
        ChannelControls(fleet: fleet, device: device, channel: ref, inline: true),
      ],
      const SizedBox(height: AppSpace.l),
      BlockChainRow(
        device: device,
        channel: ref,
        open: block,
        onOpen: widget.onBlock,
        dynamicEq: widget.dynamicEq,
        locked: locked,
      ),
      const SizedBox(height: AppSpace.l),
      Panel(
        key: AppKeys.blockDetail(block.id),
        padding: const EdgeInsets.all(AppSpace.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The EQ editor has its own header.
            if (!_isEq(block)) ...[
              Text(
                ChainSummary(context, device, ref).title(block),
                style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 16),
              ),
              const SizedBox(height: AppSpace.m),
            ],
            _blockBody(context, fleet, device, ref, block),
          ],
        ),
      ),
    ];
  }

  Widget _blockBody(
    BuildContext context,
    Fleet fleet,
    FleetDevice device,
    WorkspaceChannel ref,
    ChainBlock block,
  ) {
    final t = AppTokens.of(context);
    switch (block) {
      case ChainBlock.source:
        return RoutingPanel(fleet: fleet, device: device, input: ref.index);
      case ChainBlock.input:
        // An output's input block shows the routing of the input feeding it.
        final ins = ChainSummary(context, device, ref).feedingInputs();
        if (ins.isEmpty) {
          return Text(
            context.l10n.chainNoRoute,
            style: AppText.body.copyWith(color: t.textSecondary),
          );
        }
        return RoutingPanel(fleet: fleet, device: device, input: ins.first);
      case ChainBlock.matrix:
        return MatrixPanel(
          fleet: fleet,
          controller: widget.controller,
          device: device,
          highlight: ref,
        );
      case ChainBlock.hpLp:
      case ChainBlock.peq:
        // One editor for HP/LP and the bands (they share the curve); the
        // block decides which band is selected first.
        return KeyedSubtree(
          key: ValueKey('eq_${device.host}_${ref.id}_${block.id}'),
          child: EqEditor(
            controller: widget.controller,
            fleet: fleet,
            device: device,
            channel: ref,
            initialSlot: block == ChainBlock.hpLp ? highPassSlot : _firstPeq(device, ref),
            onOpenGroup: widget.onOpenGroup,
          ),
        );
      case ChainBlock.fir:
        return KeyedSubtree(
          key: ValueKey('fir_${device.host}_${ref.id}'),
          child: FirPanel(
            controller: widget.controller,
            fleet: fleet,
            device: device,
            channel: ref.index,
            channelName: channelDisplayName(context, device, ref),
          ),
        );
      case ChainBlock.noiseGate:
        return NoiseGatePanel(fleet: fleet, device: device, output: ref.index);
      case ChainBlock.dynamicEq:
        return DynamicEqPanel(fleet: fleet, device: device, output: ref.index);
      case ChainBlock.limiter:
        return LimiterPanel(
          fleet: fleet,
          device: device,
          output: ref.index,
          ratedVrms: widget.controller.ratedVrmsOf(device.host),
          lockedBy: _lockedBy(device, ref),
        );
      case ChainBlock.output:
        return OutputPanel(fleet: fleet, device: device, output: ref.index);
    }
  }
}

/// Name of the locked speaker preset of an output (limiter lock).
extension on _ChannelWorkspaceScreenState {
  String? _lockedBy(FleetDevice device, WorkspaceChannel ref) {
    if (ref.io != ChannelIo.output) return null;
    final lock = widget.controller.speakerPresets.lockOf(device.host, ref.index);
    return lock != null && lock.limiter ? lock.preset.name : null;
  }
}

bool _isEq(ChainBlock b) => b == ChainBlock.hpLp || b == ChainBlock.peq;

/// The first switched-on parametric band, else band 1.
int _firstPeq(FleetDevice d, WorkspaceChannel ref) {
  for (final s in peqSlots) {
    final b = d.value(DeviceParameter.filterBand(ref.index, ref.io, s)) as FilterBand?;
    if (b?.enabled == true) return s;
  }
  return peqSlots.first;
}

/// `In 1 2 3 4 | Out 1 2 3 4`: segmented, names in the tooltip.
class _ChannelSelector extends StatelessWidget {
  const _ChannelSelector({required this.device, required this.selected, required this.onSelect});

  final FleetDevice device;

  /// Null while the device page is open.
  final WorkspaceChannel? selected;
  final ValueChanged<WorkspaceChannel> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    Widget segment(WorkspaceChannel ref) {
      final name = channelDisplayName(context, device, ref);
      final number = l10n.channel(ref.io, ref.index);
      final on = ref == selected;
      final label = name == number ? number : '$number · $name';
      return Semantics(
        label: label,
        button: true,
        selected: on,
        excludeSemantics: true,
        child: Tooltip(
          message: label,
          child: InkWell(
            key: AppKeys.channelSelect(device.host, ref.id),
            onTap: () => onSelect(ref),
            borderRadius: BorderRadius.circular(AppRadii.control - 2),
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.short),
              constraints: const BoxConstraints(minWidth: 52, minHeight: 32),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? t.bgElevated : null,
                borderRadius: BorderRadius.circular(AppRadii.control - 2),
                border: on ? Border.all(color: t.borderHairline) : null,
              ),
              child: Text(
                number,
                style: AppText.label.copyWith(
                  color: on ? t.textPrimary : t.textSecondary,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget group(bool inputs) => Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.control + 1),
        border: Border.all(color: t.borderHairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final ref in WorkspaceChannel.all.where((r) => r.isInput == inputs)) segment(ref),
        ],
      ),
    );

    return Wrap(spacing: AppSpace.s, runSpacing: AppSpace.s, children: [group(true), group(false)]);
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
    this.large = false,
  });

  final Fleet fleet;
  final FleetDevice device;
  final DeviceParameter parameter;
  final String channelLabel;

  /// Title style without the `Name` label (inspector header).
  final bool large;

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
                if (!large) ...[
                  Text(l10n.fieldName, style: AppText.label.copyWith(color: t.textSecondary)),
                  const SizedBox(width: 8),
                ],
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: large ? 220 : 180),
                  child: Text(
                    name.isEmpty ? (large ? channelLabel : '–') : name,
                    style: (large ? AppText.displayTitle : AppText.cardHeader).copyWith(
                      color: enabled || large ? t.textPrimary : t.textSecondary,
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
    return AppDialog(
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
