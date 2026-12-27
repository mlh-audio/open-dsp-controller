import 'package:material_ui/material_ui.dart';

import '../../app/eq_workbench.dart';
import '../../app/fleet.dart';
import '../../app/group_controller.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../screens/channel_workspace_screen.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'block_chain.dart';
import 'dynamics_panels.dart' show LimiterReductionBar;
import 'eq/eq_graph.dart';
import 'group_widgets.dart';
import 'level_fader.dart';
import 'operate_gate.dart';
import 'panel.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';
import 'sync_toggle.dart';

/// Speed of sound for the delay in metres (20 °C).
const double _soundMs = 0.343;

/// Level, mute, delay and polarity of one channel: the one place for them
/// (design addendum 2). In the docked inspector as the `Level` card; on
/// narrow windows inline on the amp page ([inline]). Same keys in both.
class ChannelControls extends StatefulWidget {
  const ChannelControls({
    super.key,
    required this.fleet,
    required this.device,
    required this.channel,
    this.inline = false,
  });

  final Fleet fleet;
  final FleetDevice device;
  final WorkspaceChannel channel;
  final bool inline;

  @override
  State<ChannelControls> createState() => _ChannelControlsState();
}

class _ChannelControlsState extends State<ChannelControls> {
  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final device = widget.device;
    final fleet = widget.fleet;
    final channel = widget.channel;
    final host = device.host;
    final ch = channel.index;
    final io = channel.io;
    final number = l10n.channel(io, ch);
    final limits = device.limits;
    final volP = DeviceParameter.volume(ch, io);
    final muteP = DeviceParameter.mute(ch, io);
    final delayP = DeviceParameter.delay(ch, io);
    final delay = device.delay(ch, io);
    final volume = device.volume(ch, io);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final volumeField = OperateAllowed(
      child: SyncParameterField(
        key: AppKeys.channelVolume(host, channel.id),
        label: l10n.fieldLevel,
        semanticLabel: l10n.channelField(number, l10n.fieldLevel),
        showLabel: widget.inline,
        value: volume,
        state: device.stateOf(volP),
        unit: 'dB',
        min: limits.volumeDb.min,
        max: limits.volumeDb.max,
        dragStep: 0.5,
        enabled: device.canWrite(volP),
        valueStyle: widget.inline ? null : AppText.displayValue,
        onSubmitted: (v) => fleet.setParameter(host, volP, v),
      ),
    );
    final mute = OperateAllowed(
      child: MuteSquare(
        key: AppKeys.channelMute(host, channel.id),
        label: l10n.channelField(number, l10n.fieldMute),
        value: device.muted(ch, io),
        state: device.stateOf(muteP),
        enabled: device.canWrite(muteP),
        onChanged: (v) => fleet.setParameter(host, muteP, v),
      ),
    );
    final delayRange = limits.delayMs(input: channel.isInput);
    final delayField = SyncParameterField(
      key: AppKeys.channelDelay(host, channel.id),
      label: l10n.fieldDelay,
      semanticLabel: l10n.channelField(number, l10n.fieldDelay),
      showLabel: widget.inline,
      value: delay,
      state: device.stateOf(delayP),
      unit: 'ms',
      decimals: 2,
      min: delayRange.min,
      max: delayRange.max,
      dragStep: 0.1,
      enabled: device.canWrite(delayP),
      onSubmitted: (v) => fleet.setParameter(host, delayP, v),
    );
    final metresText = delay == null ? null : formatNumber(delay * _soundMs, locale, decimals: 2);
    final metres = metresText == null
        ? null
        : Text(l10n.delayMetres(metresText), style: AppText.label.copyWith(color: t.textTertiary));
    final polarity = channel.isInput
        ? null
        : widget.inline
        ? SyncToggle(
            key: AppKeys.polarity(host, ch),
            label: l10n.fieldPolarity,
            semanticLabel: l10n.channelField(number, l10n.fieldPolarity),
            value: device.value(DeviceParameter.polarity(ch)) as bool?,
            state: device.stateOf(DeviceParameter.polarity(ch)),
            icon: Icons.swap_vert_rounded,
            activeColor: t.deviating,
            onText: l10n.polarityInverted,
            offText: l10n.polarityNormal,
            enabled: device.canWrite(DeviceParameter.polarity(ch)),
            onChanged: (v) => fleet.setParameter(host, DeviceParameter.polarity(ch), v),
          )
        : PolaritySegments(
            key: AppKeys.polarity(host, ch),
            label: l10n.channelField(number, l10n.fieldPolarity),
            value: device.value(DeviceParameter.polarity(ch)) as bool?,
            state: device.stateOf(DeviceParameter.polarity(ch)),
            enabled: device.canWrite(DeviceParameter.polarity(ch)),
            onChanged: (v) => fleet.setParameter(host, DeviceParameter.polarity(ch), v),
          );
    final name = ChannelNameField(
      key: AppKeys.channelName(host, channel.id),
      fleet: fleet,
      device: device,
      parameter: channel.isInput ? DeviceParameter.sourceName(ch) : DeviceParameter.speakerName(ch),
      channelLabel: number,
      large: !widget.inline,
    );

    if (widget.inline) {
      return Panel(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
        child: Wrap(
          spacing: AppSpace.l,
          runSpacing: AppSpace.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            name,
            volumeField,
            mute,
            Row(mainAxisSize: MainAxisSize.min, children: [delayField, ?metres]),
            ?polarity,
          ],
        ),
      );
    }

    // Delay also as distance (343 m/s): editable like the ms field.
    final metresField = SyncParameterField(
      key: AppKeys.channelDelayMetres(host, channel.id),
      label: l10n.delayInMetres,
      semanticLabel: l10n.channelField(number, l10n.delayInMetres),
      showLabel: false,
      value: delay == null ? null : delay * _soundMs,
      state: device.stateOf(delayP),
      unit: 'm',
      decimals: 2,
      min: delayRange.min * _soundMs,
      max: delayRange.max * _soundMs,
      dragStep: 0.05,
      enabled: device.canWrite(delayP),
      onSubmitted: (v) => fleet.setParameter(host, delayP, v / _soundMs),
    );
    final state = device.stateOf(volP);
    Widget row(String label, Widget control) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.body.copyWith(color: t.textSecondary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Flexible(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: control,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        name,
        const InspectorDivider(),
        SectionLabel(l10n.fieldLevel, trailing: _StateWord(state: state)),
        const SizedBox(height: AppSpace.xs),
        Row(
          children: [
            Expanded(child: volumeField),
            mute,
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        OperateAllowed(
          child: LevelFader(
            key: AppKeys.channelFader(host, channel.id),
            value: volume,
            min: limits.volumeDb.min,
            max: limits.volumeDb.max,
            semanticsLabel: l10n.faderSemantics(number),
            enabled: device.canWrite(volP),
            onChanged: (v) => fleet.setParameter(host, volP, v),
          ),
        ),
        row(
          l10n.fieldDelay,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              delayField,
              const SizedBox(width: AppSpace.s),
              metresField,
            ],
          ),
        ),
        ?(polarity == null ? null : row(l10n.fieldPolarity, polarity)),
      ],
    );
  }
}

/// Hairline between the inspector's sections (mockup mac_01: flat
/// sections, no cards).
class InspectorDivider extends StatelessWidget {
  const InspectorDivider({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.m),
    child: Divider(height: 1, thickness: 1, color: AppTokens.of(context).borderHairline),
  );
}

/// `✓ confirmed` / `◌ sending` next to a card title.
class _StateWord extends StatelessWidget {
  const _StateWord({required this.state});
  final ParameterSyncState state;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final look = parameterLook(state, t);
    final color = state == ParameterSyncState.confirmed ? t.ok : look.color;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(look.icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(context.l10n.parameterState(state), style: AppText.label.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// `Normal | Inverted` (addendum mockups). A two-state control: a tap
/// anywhere switches to the other state; the read-back value is marked.
class PolaritySegments extends StatelessWidget {
  const PolaritySegments({
    super.key,
    required this.label,
    required this.value,
    required this.state,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final bool? value;
  final ParameterSyncState state;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final inverted = value == true;
    final usable = enabled && value != null;
    Widget seg(String text, bool on) => Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? t.bgElevated : null,
        borderRadius: BorderRadius.circular(AppRadii.control - 2),
        border: on ? Border.all(color: t.borderHairline) : null,
      ),
      child: Text(
        text,
        style: AppText.label.copyWith(
          color: on ? (inverted ? t.deviating : t.textPrimary) : t.textTertiary,
          fontWeight: on ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
    return Semantics(
      label: l10n.toggleSemantics(
        label,
        inverted ? l10n.polarityInverted : l10n.polarityNormal,
        l10n.parameterState(state),
      ),
      button: true,
      toggled: value,
      enabled: usable,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: usable ? () => onChanged(!inverted) : null,
            borderRadius: BorderRadius.circular(AppRadii.control),
            child: SizedBox(
              height: TouchLayout.of(context) ? 44 : 36,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: t.bgCanvas,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(color: t.borderHairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      seg(l10n.polarityNormal, value == false),
                      seg(l10n.polarityInverted, inverted),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          ParameterStateGlyph(state),
        ],
      ),
    );
  }
}

/// Square `M` mute button: filled red while muted. Semantics as every
/// toggle: name + value + state.
class MuteSquare extends StatelessWidget {
  const MuteSquare({
    super.key,
    required this.label,
    required this.value,
    required this.state,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final bool? value;
  final ParameterSyncState state;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final muted = value == true;
    final usable = enabled && value != null;
    final look = parameterLook(state, t);
    final outline = switch (state) {
      ParameterSyncState.sending ||
      ParameterSyncState.deviating ||
      ParameterSyncState.unverified ||
      ParameterSyncState.changedOnDevice => look.color,
      _ => muted ? t.mute : t.borderHairline,
    };
    final semantics = l10n.toggleSemantics(
      label,
      muted ? l10n.valueOn : l10n.valueOff,
      l10n.parameterState(state),
    );
    return Semantics(
      label: semantics,
      button: true,
      toggled: value,
      enabled: usable,
      excludeSemantics: true,
      child: Tooltip(
        message: semantics,
        child: InkWell(
          onTap: usable ? () => onChanged(!muted) : null,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: SizedBox(
            width: 44,
            height: TouchLayout.of(context) ? 44 : 36,
            child: Center(
              child: Container(
                width: 36,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: muted ? t.mute : t.bgControl,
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
                    color: muted
                        ? Colors.white
                        : (usable ? t.textSecondary : t.textSecondary.withValues(alpha: 0.5)),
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

/// Inspector (addendum 3): details of the selected channel. Header, the
/// level card, live values of an output and its signal flow; a block opens
/// on the amp page.
class ChannelInspector extends StatelessWidget {
  const ChannelInspector({
    super.key,
    required this.fleet,
    required this.device,
    required this.channel,
    required this.onOpenBlock,
    this.dynamicEq = false,
    this.openBlock,
    this.eq,
    this.groups,
    this.onOpenGroup,
    this.onDone,
  });

  /// iPad: closes the inspector that slid in from the right ("Fertig").
  final VoidCallback? onDone;

  /// The show's groups: the channel's group and its relative level (U6).
  final GroupController? groups;
  final ValueChanged<String>? onOpenGroup;

  final Fleet fleet;
  final FleetDevice device;
  final WorkspaceChannel channel;

  /// Computed responses (small curve); without it the curve is left out.
  final EqWorkbench? eq;

  /// The block open on the amp page, if it shows this channel.
  final ChainBlock? openBlock;

  /// Show the dynamic EQ block in the signal flow.
  final bool dynamicEq;
  final ValueChanged<ChainBlock> onOpenBlock;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final sum = ChainSummary(context, device, channel);
    final fresh =
        device.state?.telemetry == TelemetryFreshness.fresh && device.health != FleetHealth.offline;
    // Not lazy: every row stays built (keys reachable for tests and the
    // keyboard focus order), like the amp page.
    return SingleChildScrollView(
      key: AppKeys.inspector,
      padding: const EdgeInsets.all(AppSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${device.displayName} · ${l10n.channel(channel.io, channel.index)}',
                  style: AppText.label.copyWith(color: t.textTertiary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onDone != null)
                Semantics(
                  label: l10n.inspectorClose,
                  button: true,
                  excludeSemantics: true,
                  child: TouchButtons(
                    child: OutlinedButton(
                      key: AppKeys.inspectorDone,
                      onPressed: onDone,
                      child: Text(l10n.inspectorDone),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          ChannelControls(fleet: fleet, device: device, channel: channel),
          if (groups?.groupOf((host: device.host, io: channel.io, channel: channel.index))
              case final g?) ...[
            const InspectorDivider(),
            Column(
              key: AppKeys.inspectorGroup,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.colGroup,
                        style: AppText.body.copyWith(color: t.textSecondary),
                      ),
                    ),
                    Flexible(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: GroupTag(
                          g.name,
                          onTap: onOpenGroup == null ? null : () => onOpenGroup!(g.id),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xs),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    l10n.groupOffsetRelative(formatOffset(context, g.volumeOffsetDb)),
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
                ),
              ],
            ),
          ],
          // Rebuilt per heartbeat of this amp only, not with the whole fleet.
          ListenableBuilder(
            listenable: device.telemetryListenable,
            builder: (context, _) {
              final tel = channel.isInput || device.telemetry?.channels.length != 4
                  ? null
                  : device.telemetry!.channels[channel.index];
              if (tel == null) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const InspectorDivider(),
                  _TelemetryCard(device: device, channel: channel.index, tel: tel, fresh: fresh),
                ],
              );
            },
          ),
          if (eq != null &&
              EqWorkbench.bandsOf(device, channel.io, channel.index).every((b) => b != null)) ...[
            const InspectorDivider(),
            Semantics(
              label: '${l10n.eqResponse}, ${l10n.eqComputedShort}',
              button: true,
              excludeSemantics: true,
              child: InkWell(
                key: AppKeys.inspectorResponse,
                onTap: () => onOpenBlock(ChainBlock.peq),
                borderRadius: BorderRadius.circular(AppRadii.control),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionLabel(
                      l10n.eqResponse,
                      trailing: Text(
                        l10n.eqComputedShort,
                        style: AppText.label.copyWith(color: t.textTertiary),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s),
                    EqMiniCurve(
                      response: eq!.response(device, channel.io, channel.index),
                      height: 120,
                      axes: true,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      channel.isInput ? l10n.responseFootnoteInput : l10n.responseFootnoteOutput,
                      style: AppText.label.copyWith(color: t.textTertiary),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const InspectorDivider(),
          SectionLabel(l10n.signalFlow),
          const SizedBox(height: AppSpace.s),
          for (final b in ChainBlock.chainOf(channel, dynamicEq: dynamicEq))
            _FlowRow(
              key: AppKeys.inspectorBlock(b.id),
              title: sum.title(b),
              summary: sum.summary(b),
              state: sum.state(b),
              selected: b == openBlock,
              onTap: () => onOpenBlock(b),
            ),
        ],
      ),
    );
  }
}

class _TelemetryCard extends StatelessWidget {
  const _TelemetryCard({
    required this.device,
    required this.channel,
    required this.tel,
    required this.fresh,
  });

  final FleetDevice device;
  final int channel;
  final ChannelTelemetry tel;
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(double? v, String unit, {int d = 1}) =>
        v == null ? '–' : '${formatNumber(v, locale, decimals: d)}${unit.isEmpty ? '' : ' $unit'}';
    // Third field: a hint for values not confirmed on a real amp.
    final rows = <(String, String, String, String?)>[
      (l10n.liveVoltage, n(tel.outputVoltage, ''), 'Vp', null),
      (l10n.liveCurrent, n(tel.outputCurrent, ''), 'A', null),
      (
        l10n.liveLoad,
        tel.loadEstimateOhm == null ? '–' : '≈ ${n(tel.loadEstimateOhm, '')}',
        'Ω',
        l10n.loadEstimateHint,
      ),
      (
        l10n.liveTemp,
        tel.temperature == null ? '–' : n(tel.temperature, '', d: 0),
        '°C',
        l10n.tempUnitHint,
      ),
      (l10n.liveGr, n(tel.limiterReductionDb, ''), 'dB', null),
    ];
    final color = fresh ? t.textPrimary : t.offline;
    final valueStyle = AppText.value.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      key: AppKeys.inspectorTelemetry(device.host, channel),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          l10n.liveValues,
          trailing: ChannelStatusChip(tel.status, hadLoad: device.hadLoad(channel)),
        ),
        const SizedBox(height: AppSpace.s),
        if ((tel.limiterReductionDb ?? 0) < LimiterReductionBar.activeBelowDb) ...[
          Semantics(
            label: l10n.limiterReducing(n(tel.limiterReductionDb, 'dB')),
            excludeSemantics: true,
            child: Container(
              key: AppKeys.inspectorLimiting(device.host, channel),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: 4),
              decoration: BoxDecoration(
                color: t.deviating.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadii.control),
                border: Border.all(color: t.deviating.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  Icon(Icons.compress_rounded, size: 15, color: t.deviating),
                  const SizedBox(width: AppSpace.s),
                  Expanded(
                    child: Text(
                      l10n.limiterReducing(n(tel.limiterReductionDb, 'dB')),
                      style: AppText.label.copyWith(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s),
        ],
        for (final (label, value, unit, hint) in rows)
          _MaybeTooltip(
            message: hint,
            child: Semantics(
              label: hint == null ? '$label, $value $unit' : '$label, $value $unit, $hint',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: AppText.body.copyWith(color: t.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(value, style: valueStyle),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 26,
                      child: Text(unit, style: AppText.label.copyWith(color: t.textTertiary)),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// [Tooltip] only when there is a [message].
class _MaybeTooltip extends StatelessWidget {
  const _MaybeTooltip({required this.message, required this.child});
  final String? message;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      message == null ? child : Tooltip(message: message, child: child);
}

class _FlowRow extends StatelessWidget {
  const _FlowRow({
    super.key,
    required this.title,
    required this.summary,
    required this.state,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String summary;
  final ParameterSyncState state;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Semantics(
      label: l10n.blockSemantics(title, summary, l10n.parameterState(state)),
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Material(
          color: selected ? t.selectedFill : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
            side: BorderSide(
              color: selected ? t.accent.withValues(alpha: 0.6) : Colors.transparent,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.control),
            child: SizedBox(
              height: 36,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
                child: Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: Text(
                        title,
                        style: AppText.body.copyWith(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        summary,
                        style: AppText.label.copyWith(color: selected ? t.accent : t.textTertiary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (state != ParameterSyncState.confirmed) ParameterStateGlyph(state),
                    Icon(Icons.chevron_right_rounded, size: 16, color: t.textTertiary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inspector without a selection: says what is missing (addendum 9,
/// empty states). On the overview it names the table (mockup mac_01b).
class InspectorEmpty extends StatelessWidget {
  const InspectorEmpty({super.key, this.overview = false});

  /// Shown next to the overview table: "Kein Kanal gewählt" with the hint.
  final bool overview;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Center(
      key: AppKeys.inspectorEmpty,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              overview ? Icons.touch_app_outlined : Icons.tune_rounded,
              size: 28,
              color: t.textTertiary,
            ),
            const SizedBox(height: AppSpace.m),
            if (overview) ...[
              Text(
                l10n.inspectorNoChannel,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpace.xs),
            ],
            Text(
              overview ? l10n.inspectorNoChannelHint : l10n.inspectorEmpty,
              textAlign: TextAlign.center,
              style: AppText.label.copyWith(color: t.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
