import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/event_log.dart' show LogBlock;
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/block_chain.dart';
import '../widgets/channel_bar.dart';
import '../widgets/channel_copy.dart';
import '../widgets/deq_page.dart';
import '../widgets/device_panel.dart';
import '../widgets/eq/eq_editor.dart';
import '../widgets/fir_panel.dart';
import '../widgets/gate_page.dart';
import '../widgets/limiter_page.dart';
import '../widgets/matrix_panel.dart';
import '../widgets/output_page.dart';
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

/// Amp page (design v4, DECISIONS 3a/3d, mockups mac_30 / mac_34):
/// channel selector `Eingänge | Ausgänge | Ganzer Amp (Matrix, Amp)`, the
/// channel bar (level, mute, delay, polarity, live values or input meter),
/// the block chain as navigation and the open block below it. The matrix
/// and the amp's own page replace channel bar and chain.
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
    this.devicePage = false,
    this.onDevice,
    this.matrixPage = false,
    this.matrixHighlight,
    this.onMatrix,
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

  /// The `Device` page of the amp is open instead of a channel (U5).
  final bool devicePage;
  final VoidCallback? onDevice;

  /// The central matrix page of the amp is open (DECISIONS 3d), with
  /// [matrixHighlight] marked (the channel it was opened from).
  final bool matrixPage;
  final WorkspaceChannel? matrixHighlight;

  /// Opens the matrix page with a channel marked (null: none).
  final ValueChanged<WorkspaceChannel?>? onMatrix;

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
    // The dynamic EQ follows the amp (DECISIONS 4e): switched off here, the
    // block leaves the chain at once and the channel's first page opens.
    final block = widget.block == ChainBlock.dynamicEq && !_dynamicEqFor(device, ref)
        ? ChainBlock.defaultOf(ref)
        : widget.block;
    // Not lazy: the page is short, and every control stays built (keys
    // reachable for tests and keyboard focus order).
    return SingleChildScrollView(
      key: AppKeys.screenWorkspace,
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.s, AppSpace.xl, AppSpace.s),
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
                prepared: widget.controller.preparedChanges(
                  device.host,
                  where: widget.devicePage || widget.matrixPage
                      ? null
                      : (p) =>
                            p.channel == ref.index &&
                            p.io == ref.io &&
                            block.logBlocks.contains(LogBlock.of(p)),
                ),
              );
              final selector = Wrap(
                spacing: AppSpace.m,
                runSpacing: AppSpace.s,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  _ChannelSelector(
                    device: device,
                    selected: widget.devicePage || widget.matrixPage ? null : ref,
                    onSelect: widget.onSelect,
                  ),
                  _SelectorGroup(
                    label: l10n.selectorWholeAmp,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.onMatrix != null)
                          _WholeAmpButton(
                            key: AppKeys.matrixSelect(device.host),
                            icon: Icons.grid_on_rounded,
                            label: l10n.blockMatrix,
                            selected: widget.matrixPage,
                            onTap: () => widget.onMatrix!(null),
                          ),
                        if (widget.onDevice != null)
                          _WholeAmpButton(
                            key: AppKeys.deviceSelect(device.host),
                            icon: Icons.memory_rounded,
                            label: l10n.deviceSegment,
                            selected: widget.devicePage,
                            onTap: widget.onDevice!,
                          ),
                      ],
                    ),
                  ),
                ],
              );
              // Copy / paste of the channel sits under the confirmation
              // line, so it does not take a row of its own.
              final nameP = ref.isInput
                  ? DeviceParameter.sourceName(ref.index)
                  : DeviceParameter.speakerName(ref.index);
              final number = l10n.channel(ref.io, ref.index);
              final copy = widget.devicePage || widget.matrixPage
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The channel's name (the inspector is not on amp
                        // pages): same dialog as before.
                        Semantics(
                          label: l10n.channelRenameSemantics(
                            number,
                            channelDisplayName(context, device, ref),
                          ),
                          button: true,
                          excludeSemantics: true,
                          child: ToolChip(
                            key: AppKeys.channelName(device.host, ref.id),
                            label: l10n.channelRename,
                            iconOnly: true,
                            icon: Icons.edit_outlined,
                            onTap: device.canWrite(nameP)
                                ? () => ChannelNameField.editName(
                                    context,
                                    fleet,
                                    device,
                                    nameP,
                                    number,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: AppSpace.s),
                        ChannelCopyButtons(
                          controller: widget.controller,
                          device: device,
                          channel: ref,
                        ),
                      ],
                    );
              if (box.maxWidth < 900) {
                // Narrow: state left, tools right, in one line.
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(alignment: Alignment.centerLeft, child: line),
                        ),
                        if (copy != null) ...[const SizedBox(width: AppSpace.m), copy],
                      ],
                    ),
                    const SizedBox(height: AppSpace.xs),
                    selector,
                  ],
                );
              }
              final status = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // A long offline line ("Nur in der Show · n Änderungen …")
                  // ellipsizes instead of squeezing the channel selector.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.4),
                    child: line,
                  ),
                  if (copy != null) ...[const SizedBox(height: AppSpace.xs), copy],
                ],
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: selector),
                  const SizedBox(width: AppSpace.m),
                  status,
                ],
              );
            },
          ),
          if (widget.devicePage) ...[
            const SizedBox(height: AppSpace.l),
            KeyedSubtree(
              key: AppKeys.blockDetail('device'),
              child: DevicePanel(fleet: fleet, device: device, controller: widget.controller),
            ),
          ] else if (widget.matrixPage) ...[
            const SizedBox(height: AppSpace.l),
            MatrixPage(
              fleet: fleet,
              device: device,
              highlight: widget.matrixHighlight,
              onOpenChannel: widget.onSelect,
            ),
          ] else
            ..._channelPage(context, fleet, device, ref, block),
        ],
      ),
    );
  }

  /// The dynamic EQ block shows (DECISIONS 4e). Computed here from the
  /// live read-back, so switching it off removes the block at once.
  bool _dynamicEqFor(FleetDevice device, WorkspaceChannel ref) => ChainBlock.showsDynamicEq(
    device,
    ref,
    unconfirmed: widget.controller.settings.showUnconfirmedFunctions,
  );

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
      // Mac: channel bar, then the chain; iPad (touch): the chain first,
      // the bar under it (mockups mac_30 / ipad_18).
      ...() {
        final bar = ChannelBar(
          fleet: fleet,
          device: device,
          channel: ref,
          offline: widget.controller.mode == AppMode.offline,
          // Outputs: the speaker preset, on every output page.
          trailing: ref.io == ChannelIo.output
              ? SpeakerPresetMenu(controller: widget.controller, device: device, channel: ref)
              : null,
        );
        final chain = BlockChainRow(
          device: device,
          channel: ref,
          open: block,
          onOpen: widget.onBlock,
          onOpenMatrix: () => widget.onMatrix?.call(ref),
          onOpenChannel: widget.onSelect,
          dynamicEq: _dynamicEqFor(device, ref),
          locked: locked,
        );
        return TouchLayout.of(context)
            ? [const SizedBox(height: AppSpace.s), chain, bar]
            : [const SizedBox(height: AppSpace.s), bar, chain];
      }(),
      SizedBox(height: _isEq(block) ? AppSpace.s : AppSpace.l),
      // Pages with their own header and cards (mockups mac_30, mac_41).
      // On the desktop the EQ takes the full width without a frame.
      if (_ownCards(block) || (_isEq(block) && !TouchLayout.of(context)))
        KeyedSubtree(
          key: AppKeys.blockDetail(block.id),
          child: _blockBody(context, fleet, device, ref, block),
        )
      else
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
    switch (block) {
      case ChainBlock.source:
        return RoutingPanel(
          controller: widget.controller,
          fleet: fleet,
          device: device,
          input: ref.index,
        );
      case ChainBlock.matrix:
        // A junction, not a page: the shell opens the matrix page instead.
        return MatrixPage(
          fleet: fleet,
          device: device,
          highlight: ref,
          onOpenChannel: widget.onSelect,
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
            // Weiche and PEQ are pages of their own (DECISIONS 3b/3c, 4b/4c).
            mode: block == ChainBlock.hpLp ? EqEditorMode.crossover : EqEditorMode.peq,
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
        return GatePage(
          fleet: fleet,
          device: device,
          output: ref.index,
          isPrepared: _prepared(device),
        );
      case ChainBlock.dynamicEq:
        return DeqPage(
          fleet: fleet,
          device: device,
          output: ref.index,
          unconfirmed: widget.controller.settings.showUnconfirmedFunctions,
        );
      case ChainBlock.limiter:
        return LimiterPage(
          fleet: fleet,
          device: device,
          output: ref.index,
          presets: widget.controller.speakerPresets,
          channelName: channelDisplayName(context, device, ref),
          ratedVrms: widget.controller.ratedVrmsOf(device.host),
          lockedBy: _lockedBy(device, ref),
          offline: _offline,
          isPrepared: _prepared(device),
        );
      case ChainBlock.output:
        return OutputPage(
          fleet: fleet,
          device: device,
          output: ref.index,
          channelName: channelDisplayName(context, device, ref),
          channelNameOf: (o) =>
              channelDisplayName(context, device, WorkspaceChannel(ChannelIo.output, o)),
          offline: _offline,
          isPrepared: _prepared(device),
        );
    }
  }
}

/// Name of the locked speaker preset of an output (limiter lock).
extension on _ChannelWorkspaceScreenState {
  bool get _offline => widget.controller.mode == AppMode.offline;

  /// Offline: "vorbereitet" check for the pages; null when online.
  bool Function(DeviceParameter p)? _prepared(FleetDevice device) =>
      _offline ? (p) => widget.controller.isPrepared(device.host, p) : null;

  String? _lockedBy(FleetDevice device, WorkspaceChannel ref) {
    if (ref.io != ChannelIo.output) return null;
    final lock = widget.controller.speakerPresets.lockOf(device.host, ref.index);
    return lock != null && lock.limiter ? lock.preset.name : null;
  }
}

/// Blocks whose page draws its own header and cards (no outer panel).
bool _ownCards(ChainBlock b) =>
    b == ChainBlock.source ||
    b == ChainBlock.noiseGate ||
    b == ChainBlock.fir ||
    b == ChainBlock.dynamicEq ||
    b == ChainBlock.limiter ||
    b == ChainBlock.output;

bool _isEq(ChainBlock b) => b == ChainBlock.hpLp || b == ChainBlock.peq;

/// The first switched-on parametric band, else band 1.
int _firstPeq(FleetDevice d, WorkspaceChannel ref) {
  for (final s in peqSlots) {
    final b = d.value(DeviceParameter.filterBand(ref.index, ref.io, s)) as FilterBand?;
    if (b?.enabled == true) return s;
  }
  return peqSlots.first;
}

/// `Eingänge [Mix L | Mix R | Ein 3 | Ein 4]  Ausgänge [Sub L | …]`: two
/// labelled segment groups with the channel names (mockup mac_30); the
/// number is in the tooltip and the semantics.
class _ChannelSelector extends StatelessWidget {
  const _ChannelSelector({required this.device, required this.selected, required this.onSelect});

  final FleetDevice device;

  /// Null while the matrix or the amp's page is open.
  final WorkspaceChannel? selected;
  final ValueChanged<WorkspaceChannel> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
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
              constraints: BoxConstraints(minWidth: 56, minHeight: touch ? 44 : 30),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? t.bgSelected : null,
                borderRadius: BorderRadius.circular(AppRadii.control - 2),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  name,
                  style: AppText.body.copyWith(
                    color: on ? t.textPrimary : t.textSecondary,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget group(bool inputs) => _SelectorGroup(
      label: inputs ? l10n.selectorInputs : l10n.selectorOutputs,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final ref in WorkspaceChannel.all.where((r) => r.isInput == inputs)) segment(ref),
        ],
      ),
    );

    return Wrap(spacing: AppSpace.m, runSpacing: AppSpace.s, children: [group(true), group(false)]);
  }
}

/// A labelled group of the selector: small label above, segments in one
/// control-coloured track.
class _SelectorGroup extends StatelessWidget {
  const _SelectorGroup({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 4),
          child: ExcludeSemantics(
            child: Text(label, style: AppText.label.copyWith(color: t.textSecondary)),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: t.bgControl,
            borderRadius: BorderRadius.circular(AppRadii.control + 1),
          ),
          child: child,
        ),
      ],
    );
  }
}

/// `Matrix` and `Amp` in the `Ganzer Amp` group: symbol + word.
class _WholeAmpButton extends StatelessWidget {
  const _WholeAmpButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final touch = TouchLayout.of(context);
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.control - 2),
        child: Container(
          constraints: BoxConstraints(minHeight: touch ? 44 : 30, minWidth: touch ? 44 : 0),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          decoration: BoxDecoration(
            color: selected ? t.bgSelected : null,
            borderRadius: BorderRadius.circular(AppRadii.control - 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: selected ? t.textPrimary : t.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppText.body.copyWith(
                  color: selected ? t.textPrimary : t.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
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
    this.large = false,
  });

  final Fleet fleet;
  final FleetDevice device;
  final DeviceParameter parameter;
  final String channelLabel;

  /// Title style without the `Name` label (inspector header).
  final bool large;

  Future<void> _edit(BuildContext context, String current) =>
      editName(context, fleet, device, parameter, channelLabel);

  /// The name dialog with its character counter; writes a changed name.
  static Future<void> editName(
    BuildContext context,
    Fleet fleet,
    FleetDevice device,
    DeviceParameter parameter,
    String channelLabel,
  ) async {
    final current = (device.value(parameter) as String?) ?? '';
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
