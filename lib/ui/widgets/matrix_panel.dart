import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../screens/channel_workspace_screen.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';
import 'sync_toggle.dart';

/// Worse of two parameter states, for a cell that shows two parameters.
ParameterSyncState _worse(ParameterSyncState a, ParameterSyncState b) {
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

/// Matrix 4×4 (UI spec 5.2): inputs as columns, outputs as rows; each cell
/// shows its level and mute with its own sync state. A tap opens a
/// fine-adjust dialog (level by typing, dragging or ±1 dB steps, mute),
/// the same on desktop and touch (no tiny corner targets). Muted cells
/// differ by text (`M`) and fill, not by colour alone.
class MatrixPanel extends StatelessWidget {
  const MatrixPanel({
    super.key = AppKeys.matrixPanel,
    required this.fleet,
    required this.controller,
    required this.device,
    this.highlight,
  });

  final Fleet fleet;
  final AppController controller;
  final FleetDevice device;

  /// Channel whose column (input) or row (output) is marked.
  final WorkspaceChannel? highlight;

  static const double _labelWidth = 112;
  static const double _cellWidth = 92;
  static const double _cellHeight = 52;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    Widget head(WorkspaceChannel ref, {required bool row}) {
      final marked = ref == highlight;
      final style = AppText.label.copyWith(
        color: marked ? t.accent : t.textSecondary,
        fontWeight: marked ? FontWeight.w600 : null,
      );
      return SizedBox(
        width: row ? _labelWidth : _cellWidth,
        height: row ? _cellHeight : 40,
        child: Align(
          alignment: row ? Alignment.centerLeft : Alignment.bottomCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: row ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Text(l10n.channel(ref.io, ref.index), style: style),
              Text(
                channelDisplayName(context, device, ref),
                style: AppText.body.copyWith(color: t.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.matrixTitle.toUpperCase(),
          style: AppText.sectionLabel.copyWith(color: t.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(l10n.matrixHint, style: AppText.label.copyWith(color: t.textSecondary)),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    const SizedBox(width: _labelWidth),
                    for (var i = 0; i < 4; i++) head(WorkspaceChannel.input(i), row: false),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              for (var o = 0; o < 4; o++)
                Row(
                  children: [
                    ExcludeSemantics(child: head(WorkspaceChannel.output(o), row: true)),
                    for (var i = 0; i < 4; i++)
                      Padding(
                        padding: const EdgeInsets.all(2),
                        child: _Cell(
                          fleet: fleet,
                          controller: controller,
                          device: device,
                          input: i,
                          output: o,
                          marked:
                              highlight == WorkspaceChannel.input(i) ||
                              highlight == WorkspaceChannel.output(o),
                        ),
                      ),
                  ],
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
    required this.fleet,
    required this.controller,
    required this.device,
    required this.input,
    required this.output,
    required this.marked,
  });

  final Fleet fleet;
  final AppController controller;
  final FleetDevice device;
  final int input;
  final int output;
  final bool marked;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final gainP = DeviceParameter.matrixGain(output, input);
    final muteP = DeviceParameter.matrixMute(output, input);
    final gain = device.value(gainP) as double?;
    final muted = device.value(muteP) as bool?;
    final state = _worse(device.stateOf(gainP), device.stateOf(muteP));
    final locale = Localizations.localeOf(context).toLanguageTag();
    final gainText = gain == null ? '–' : '${formatNumber(gain, locale, decimals: 1)} dB';
    final enabled = device.canWrite(gainP);
    final look = parameterLook(state, t);
    final outlined = state != ParameterSyncState.confirmed && state != ParameterSyncState.unknown;
    final inName = l10n.channel(ChannelIo.input, input);
    final outName = l10n.channel(ChannelIo.output, output);
    return Semantics(
      label: l10n.matrixCellSemantics(
        inName,
        outName,
        gainText,
        muted == true ? l10n.matrixMutedWord : l10n.matrixOpenWord,
        l10n.parameterState(state),
      ),
      button: enabled,
      excludeSemantics: true,
      child: InkWell(
        key: AppKeys.matrixCell(device.host, input, output),
        onTap: enabled
            ? () => showDialog<void>(
                context: context,
                builder: (context) => _CellDialog(
                  fleet: fleet,
                  controller: controller,
                  host: device.host,
                  input: input,
                  output: output,
                ),
              )
            : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: MatrixPanel._cellWidth - 4,
          height: MatrixPanel._cellHeight - 4,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: muted == true
                ? t.bgElevated
                : (marked ? t.accent.withValues(alpha: 0.08) : t.bgSurface),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: outlined ? look.color : (marked ? t.accent : t.borderHairline),
              width: outlined ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      muted == true ? l10n.colMute : gainText,
                      style: AppText.value.copyWith(
                        color: muted == true ? t.textSecondary : t.textPrimary,
                        fontWeight: muted == true ? FontWeight.w600 : null,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (muted == true)
                      Text(
                        gainText,
                        style: AppText.label.copyWith(color: t.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (outlined) Icon(look.icon, size: 14, color: look.color),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fine adjustment of one cell. Rebuilds from the fleet, so it shows the
/// read-back while it is open.
class _CellDialog extends StatelessWidget {
  const _CellDialog({
    required this.fleet,
    required this.controller,
    required this.host,
    required this.input,
    required this.output,
  });

  final Fleet fleet;
  final AppController controller;
  final String host;
  final int input;
  final int output;

  static const double step = 1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final d = controller.fleet?.device(host);
        final gainP = DeviceParameter.matrixGain(output, input);
        final muteP = DeviceParameter.matrixMute(output, input);
        final range = d?.limits.matrixGainDb ?? const ChannelLimits().matrixGainDb;
        final gain = d?.value(gainP) as double?;
        final canGain = d != null && d.canWrite(gainP);
        final canMute = d != null && d.canWrite(muteP);
        final locale = Localizations.localeOf(context).toLanguageTag();
        final stepText = formatNumber(step, locale, decimals: 0);
        void setGain(double v) => fleet.setParameter(host, gainP, v.clamp(range.min, range.max));
        final inName = l10n.channel(ChannelIo.input, input);
        final outName = l10n.channel(ChannelIo.output, output);
        return AlertDialog(
          title: Text(l10n.matrixCellTitle(inName, outName)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SyncParameterField(
                key: AppKeys.matrixGain,
                label: l10n.fieldLevel,
                semanticLabel: l10n.matrixCellTitle(inName, outName),
                value: gain,
                state: d?.stateOf(gainP) ?? ParameterSyncState.unknown,
                unit: 'dB',
                min: range.min,
                max: range.max,
                dragStep: 0.5,
                enabled: canGain,
                onSubmitted: setGain,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    key: AppKeys.matrixStepDown,
                    onPressed: canGain && gain != null && gain > range.min
                        ? () => setGain(gain - step)
                        : null,
                    child: Text(l10n.stepDown(stepText)),
                  ),
                  OutlinedButton(
                    key: AppKeys.matrixStepUp,
                    onPressed: canGain && gain != null && gain < range.max
                        ? () => setGain(gain + step)
                        : null,
                    child: Text(l10n.stepUp(stepText)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SyncToggle(
                key: AppKeys.matrixMute,
                label: l10n.fieldMute,
                semanticLabel: '${l10n.matrixCellTitle(inName, outName)} ${l10n.fieldMute}',
                value: d?.value(muteP) as bool?,
                state: d?.stateOf(muteP) ?? ParameterSyncState.unknown,
                icon: Icons.volume_off_outlined,
                activeColor: AppTokens.of(context).error,
                enabled: canMute,
                onChanged: (v) => fleet.setParameter(host, muteP, v),
              ),
            ],
          ),
          actions: [
            TextButton(
              key: AppKeys.matrixClose,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.close),
            ),
          ],
        );
      },
    );
  }
}
