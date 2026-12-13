import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../screens/channel_workspace_screen.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'level_fader.dart';
import 'panel.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';

/// Worse of two parameter states, for a cell that shows two parameters.
ParameterSyncState worseState(ParameterSyncState a, ParameterSyncState b) {
  int rank(ParameterSyncState s) => switch (s) {
    ParameterSyncState.deviating => 0,
    ParameterSyncState.unverified => 1,
    ParameterSyncState.sending => 2,
    ParameterSyncState.changedOnDevice => 3,
    ParameterSyncState.unknown => 4,
    ParameterSyncState.confirmed => 5,
  };
  return rank(a) <= rank(b) ? a : b;
}

/// The central matrix page of one amp (DECISIONS 3d, mockups mac_34 /
/// ipad_22): one editable 4×4 grid, inputs as columns and outputs as rows.
/// A click selects a cell and opens it in the detail panel below (route
/// on/off, level with fader and scale, total level to the output, links to
/// both channels); a double click switches the route. Off cells say `aus`
/// (text, not colour alone) and keep their stored level.
///
/// The values live in the output channel blocks of the amp (gain + mute
/// per input). Routing between amps does not exist. Danger level 1: every
/// change is reversible with undo.
class MatrixPage extends StatefulWidget {
  const MatrixPage({
    super.key = AppKeys.matrixPanel,
    required this.fleet,
    required this.device,
    required this.onOpenChannel,
    this.highlight,
  });

  final Fleet fleet;
  final FleetDevice device;

  /// Opens a channel's amp page (links in the detail panel).
  final ValueChanged<WorkspaceChannel> onOpenChannel;

  /// The channel the page was opened from: its column (input) or row
  /// (output) is marked.
  final WorkspaceChannel? highlight;

  @override
  State<MatrixPage> createState() => _MatrixPageState();
}

class _MatrixPageState extends State<MatrixPage> {
  late (int input, int output) _cell = _initialCell();

  /// The first open route of the highlighted channel, else its first cell.
  (int, int) _initialCell() {
    final h = widget.highlight;
    final d = widget.device;
    bool open(int i, int o) => d.value(DeviceParameter.matrixMute(o, i)) == false;
    if (h == null) return (0, 0);
    if (h.isInput) {
      for (var o = 0; o < 4; o++) {
        if (open(h.index, o)) return (h.index, o);
      }
      return (h.index, 0);
    }
    for (var i = 0; i < 4; i++) {
      if (open(i, h.index)) return (i, h.index);
    }
    return (0, h.index);
  }

  @override
  void didUpdateWidget(MatrixPage old) {
    super.didUpdateWidget(old);
    if (old.highlight != widget.highlight || old.device.host != widget.device.host) {
      _cell = _initialCell();
    }
  }

  void _toggle(int input, int output) {
    final d = widget.device;
    final muteP = DeviceParameter.matrixMute(output, input);
    final muted = d.value(muteP) as bool?;
    if (muted == null || !d.canWrite(muteP)) return;
    widget.fleet.setParameter(d.host, muteP, !muted);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final h = widget.highlight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.m,
          runSpacing: AppSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.end,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  l10n.blockMatrix,
                  style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 16),
                ),
                const SizedBox(width: AppSpace.m),
                Text(
                  l10n.matrixSubtitle(d.displayName),
                  style: AppText.body.copyWith(color: t.textSecondary),
                ),
              ],
            ),
            if (h != null)
              Text(
                l10n.matrixMarked(channelDisplayName(context, d, h)),
                key: AppKeys.matrixMarked,
                style: AppText.body.copyWith(color: t.textSecondary),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.m),
        Panel(
          padding: const EdgeInsets.all(AppSpace.l),
          child: _Grid(
            device: d,
            highlight: h,
            selected: _cell,
            onSelect: (c) => setState(() => _cell = c),
            onToggle: _toggle,
          ),
        ),
        const SizedBox(height: AppSpace.m),
        _Detail(
          key: AppKeys.matrixDetail,
          fleet: widget.fleet,
          device: d,
          input: _cell.$1,
          output: _cell.$2,
          onOpenChannel: widget.onOpenChannel,
        ),
        const SizedBox(height: AppSpace.m),
        _Hint(icon: Icons.info_outline, color: t.textSecondary, text: l10n.matrixHint),
        const SizedBox(height: AppSpace.xs),
        _Hint(icon: Icons.help_outline, color: t.unverified, text: l10n.matrixOffUnverified),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: AppSpace.s),
        Expanded(
          child: Text(text, style: AppText.body.copyWith(color: t.textSecondary)),
        ),
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.device,
    required this.highlight,
    required this.selected,
    required this.onSelect,
    required this.onToggle,
  });

  final FleetDevice device;
  final WorkspaceChannel? highlight;
  final (int, int) selected;
  final ValueChanged<(int, int)> onSelect;
  final void Function(int input, int output) onToggle;

  static const double labelWidth = 140;
  static const double cellHeight = 48;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    Widget head(WorkspaceChannel ref, {required bool row}) {
      final marked = ref == highlight;
      return Container(
        height: row ? cellHeight : 44,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: 4),
        alignment: row ? Alignment.centerLeft : Alignment.bottomLeft,
        decoration: BoxDecoration(
          color: marked ? t.bgSelected : null,
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ref.isInput ? l10n.channelInLong(ref.index + 1) : l10n.channelOutLong(ref.index + 1),
              style: AppText.label.copyWith(color: t.textTertiary),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              channelDisplayName(context, device, ref),
              style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: labelWidth,
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpace.xs, bottom: 4),
                  child: Text(
                    l10n.matrixAxes,
                    style: AppText.label.copyWith(color: t.textTertiary, height: 1.4),
                  ),
                ),
              ),
              for (var i = 0; i < 4; i++)
                Expanded(child: head(WorkspaceChannel.input(i), row: false)),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        for (var o = 0; o < 4; o++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: labelWidth,
                  child: ExcludeSemantics(child: head(WorkspaceChannel.output(o), row: true)),
                ),
                for (var i = 0; i < 4; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _Cell(
                        device: device,
                        input: i,
                        output: o,
                        selected: selected == (i, o),
                        onSelect: () => onSelect((i, o)),
                        onToggle: () => onToggle(i, o),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.device,
    required this.input,
    required this.output,
    required this.selected,
    required this.onSelect,
    required this.onToggle,
  });

  final FleetDevice device;
  final int input;
  final int output;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final gainP = DeviceParameter.matrixGain(output, input);
    final muteP = DeviceParameter.matrixMute(output, input);
    final gain = device.value(gainP) as double?;
    final muted = device.value(muteP) as bool?;
    final off = muted != false;
    final state = worseState(device.stateOf(gainP), device.stateOf(muteP));
    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = gain == null ? '–' : formatNumber(gain, locale, decimals: 1);
    final gainText = gain == null ? '–' : '$number dB';
    final look = parameterLook(state, t);
    final attention = state != ParameterSyncState.confirmed && state != ParameterSyncState.unknown;
    final inName = channelDisplayName(context, device, WorkspaceChannel.input(input));
    final outName = channelDisplayName(context, device, WorkspaceChannel.output(output));
    final r = BorderRadius.circular(AppRadii.tile);
    return Semantics(
      label: l10n.matrixCellSemantics(
        inName,
        outName,
        gainText,
        off ? l10n.matrixOffWord : l10n.matrixOnWord,
        l10n.parameterState(state),
      ),
      button: true,
      selected: selected,
      onLongPressHint: l10n.matrixToggleHint,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: AppKeys.matrixCell(device.host, input, output),
          onTap: onSelect,
          onDoubleTap: onToggle,
          onLongPress: onToggle,
          borderRadius: r,
          child: Container(
            height: _Grid.cellHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
            decoration: BoxDecoration(
              color: off ? t.bgWell : t.bgControl,
              borderRadius: r,
              border: Border.all(
                color: selected ? t.accent : (off ? t.bgWell : t.borderHairline),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: off
                      ? Text(
                          l10n.valueOff,
                          style: AppText.value.copyWith(color: t.textTertiary),
                          overflow: TextOverflow.ellipsis,
                        )
                      : Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: number,
                                style: AppText.value.copyWith(
                                  color: t.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (gain != null)
                                TextSpan(
                                  text: ' dB',
                                  style: AppText.label.copyWith(color: t.textTertiary),
                                ),
                            ],
                          ),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                ),
                if (attention) Icon(look.icon, size: 14, color: look.color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Detail of the selected cell: route on/off, level, total level to the
/// output and links to both channels.
class _Detail extends StatelessWidget {
  const _Detail({
    super.key,
    required this.fleet,
    required this.device,
    required this.input,
    required this.output,
    required this.onOpenChannel,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int input;
  final int output;
  final ValueChanged<WorkspaceChannel> onOpenChannel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = device;
    final host = d.host;
    final gainP = DeviceParameter.matrixGain(output, input);
    final muteP = DeviceParameter.matrixMute(output, input);
    final range = d.limits.matrixGainDb;
    final gain = d.value(gainP) as double?;
    final muted = d.value(muteP) as bool?;
    final state = worseState(d.stateOf(gainP), d.stateOf(muteP));
    final inRef = WorkspaceChannel.input(input);
    final outRef = WorkspaceChannel.output(output);
    final inName = channelDisplayName(context, d, inRef);
    final outName = channelDisplayName(context, d, outRef);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final canGain = d.canWrite(gainP);
    final canMute = d.canWrite(muteP) && muted != null;
    final title = l10n.matrixCellTitle(inName, outName);
    final labelStyle = AppText.body.copyWith(color: t.textSecondary);

    // Total from the input to the output (app-computed, DECISIONS 3d):
    // input level + matrix level + output level.
    final inLevel = d.volume(input, ChannelIo.input);
    final outLevel = d.volume(output, ChannelIo.output);
    String num(double v) => formatNumber(v, locale, decimals: v == v.roundToDouble() ? 0 : 1);
    final total = gain == null || inLevel == null || outLevel == null
        ? null
        : inLevel + gain + outLevel;

    final header = Wrap(
      spacing: AppSpace.l,
      runSpacing: AppSpace.xs,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              key: AppKeys.matrixDetailTitle,
              style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 15),
            ),
            const SizedBox(width: AppSpace.m),
            _StateLine(state: state),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              key: AppKeys.matrixOpenInput,
              onPressed: () => onOpenChannel(inRef),
              child: Text(l10n.matrixOpenInput(inName)),
            ),
            TextButton(
              key: AppKeys.matrixOpenOutput,
              onPressed: () => onOpenChannel(outRef),
              child: Text(l10n.matrixOpenOutput(outName)),
            ),
          ],
        ),
      ],
    );

    final route = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.matrixRoute, style: labelStyle),
        const SizedBox(width: 4),
        Tooltip(
          message: l10n.matrixOffUnverified,
          child: Icon(Icons.help_outline, size: 15, color: t.unverified),
        ),
        const SizedBox(width: AppSpace.s),
        Semantics(
          label: l10n.toggleSemantics(
            '$title ${l10n.matrixRoute}',
            muted == false ? l10n.valueOn : l10n.valueOff,
            l10n.parameterState(d.stateOf(muteP)),
          ),
          toggled: muted == false,
          excludeSemantics: true,
          child: Switch(
            key: AppKeys.matrixRouteSwitch,
            value: muted == false,
            onChanged: canMute ? (on) => fleet.setParameter(host, muteP, !on) : null,
          ),
        ),
        const SizedBox(width: AppSpace.xs),
        SizedBox(
          width: 28,
          child: Text(
            muted == false ? l10n.valueOn : l10n.valueOff,
            style: AppText.body.copyWith(color: t.textSecondary),
          ),
        ),
      ],
    );

    final level = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.fieldLevel, style: labelStyle),
        const SizedBox(width: AppSpace.s),
        SyncParameterField(
          key: AppKeys.matrixGain,
          label: l10n.fieldLevel,
          semanticLabel: title,
          showLabel: false,
          value: gain,
          state: d.stateOf(gainP),
          unit: 'dB',
          min: range.min,
          max: range.max,
          dragStep: 0.5,
          enabled: canGain,
          onSubmitted: (v) => fleet.setParameter(host, gainP, v.clamp(range.min, range.max)),
        ),
      ],
    );

    final totalBox = Semantics(
      label: total == null ? l10n.matrixTotal : '${l10n.matrixTotal}, ${num(total)} dB',
      excludeSemantics: true,
      child: Column(
        key: AppKeys.matrixTotal,
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.matrixTotal, style: AppText.label.copyWith(color: t.textSecondary)),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: total == null ? '–' : formatNumber(total, locale, decimals: 1),
                  style: AppText.value.copyWith(
                    color: t.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                TextSpan(
                  text: ' dB',
                  style: AppText.label.copyWith(color: t.textTertiary),
                ),
              ],
            ),
          ),
          if (total != null)
            Text(
              l10n.matrixTotalParts(num(inLevel!), num(gain!), num(outLevel!)),
              style: AppText.label.copyWith(color: t.textTertiary),
            ),
        ],
      ),
    );

    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.s, AppSpace.s, AppSpace.s),
            child: header,
          ),
          Divider(height: 1, color: t.borderHairline),
          Padding(
            padding: const EdgeInsets.all(AppSpace.l),
            child: LayoutBuilder(
              builder: (context, box) {
                LevelFader fader({double? width}) => LevelFader(
                  key: AppKeys.matrixFader,
                  value: gain,
                  min: range.min,
                  max: range.max,
                  width: width,
                  semanticsLabel: '$title ${l10n.fieldLevel}',
                  enabled: canGain,
                  onChanged: (v) => fleet.setParameter(host, gainP, v),
                );
                if (box.maxWidth >= 860) {
                  return Row(
                    children: [
                      route,
                      const SizedBox(width: AppSpace.xl),
                      level,
                      const SizedBox(width: AppSpace.l),
                      Expanded(child: fader()),
                      const SizedBox(width: AppSpace.xl),
                      totalBox,
                    ],
                  );
                }
                return Wrap(
                  spacing: AppSpace.xl,
                  runSpacing: AppSpace.m,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [route, level, fader(width: 300), totalBox],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// `● bestätigt` / `… wird gesendet` next to the cell title.
class _StateLine extends StatelessWidget {
  const _StateLine({required this.state});
  final ParameterSyncState state;

  @override
  Widget build(BuildContext context) {
    final word = context.l10n.parameterState(state);
    final level = switch (state) {
      ParameterSyncState.confirmed => StatusLevel.ok,
      ParameterSyncState.sending || ParameterSyncState.unknown => StatusLevel.sending,
      ParameterSyncState.deviating => StatusLevel.warning,
      ParameterSyncState.unverified => StatusLevel.unverified,
      ParameterSyncState.changedOnDevice => StatusLevel.info,
    };
    return StatusText(level, word);
  }
}
