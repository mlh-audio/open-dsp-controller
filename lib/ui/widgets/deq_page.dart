import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'block_chain.dart';
import 'dynamics_panels.dart';
import 'page_parts.dart';
import 'state_badges.dart';

/// Dyn. EQ page of an output (DECISIONS 4e, mockups mac_45, ipad_35). The
/// block only shows when the amp reports it on (or with unchecked functions
/// shown): switch, warning with `Ausschalten` (safer direction: instant,
/// one undo step) and what was read from the amp. The raw editor stays
/// behind the setting "Ungeprüfte Funktionen anzeigen".
class DeqPage extends StatelessWidget {
  const DeqPage({
    super.key,
    required this.fleet,
    required this.device,
    required this.output,
    required this.unconfirmed,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;

  /// Settings: unchecked functions shown (raw editor, switching on).
  final bool unconfirmed;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final host = device.host;
    final bypass = DeviceParameter.deq(ParameterKind.deqBypass, output);
    final byp = device.value(bypass) as bool?;
    final on = ChainBlock.dynamicEqOn(device, output);
    final canWrite = device.canWrite(bypass);
    final number = l10n.channel(ChannelIo.output, output);

    String hz(double? v) {
      if (v == null || !v.isFinite) return '–';
      return v >= 1000
          ? '${formatNumber(v / 1000, locale, decimals: v >= 10000 ? 0 : 1)} kHz'
          : '${formatNumber(v, locale, decimals: 0)} Hz';
    }

    final crossovers = [
      for (var i = 0; i < DeviceParameter.deqCrossoverCount; i++)
        hz(device.value(DeviceParameter.deq(ParameterKind.deqCrossover, output, i)) as double?),
    ].join(' · ');

    Widget fact(String label, String value, {bool unverified = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 200,
            child: Text(label, style: AppText.body.copyWith(color: t.textSecondary)),
          ),
          Flexible(
            child: Text(
              value,
              style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
            ),
          ),
          if (unverified) ...[const SizedBox(width: AppSpace.s), const UnconfirmedMarker()],
        ],
      ),
    );

    final card = PageCard(
      title: l10n.blockDynamicEq,
      trailing: const UnconfirmedMarker(),
      children: [
        Row(
          children: [
            PageSwitch(
              key: AppKeys.deqActive(host, output),
              name: l10n.channelField(number, l10n.blockDynamicEq),
              value: byp == null ? null : !byp,
              state: device.stateOf(bypass),
              // Switching on (unchecked direction) only with unchecked
              // functions shown; switching off is always possible.
              enabled: canWrite && (on || unconfirmed),
              onChanged: (v) => fleet.setParameter(host, bypass, !v),
            ),
            const SizedBox(width: AppSpace.m),
            Text(
              on ? l10n.deqOnInAmp : l10n.deqOffInAmp,
              style: AppText.body.copyWith(color: t.textSecondary),
            ),
          ],
        ),
        if (on) ...[
          const SizedBox(height: AppSpace.m),
          WarnMessage(
            key: AppKeys.deqWarn(host, output),
            text: l10n.deqWarn,
            action: OutlinedButton(
              key: AppKeys.deqTurnOff(host, output),
              onPressed: canWrite ? () => fleet.setParameter(host, bypass, true) : null,
              child: Text(l10n.deqTurnOff),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.m),
        Text(
          l10n.deqReadTitle,
          style: AppText.label.copyWith(color: t.textSecondary, fontWeight: FontWeight.w600),
        ),
        fact(l10n.deqBandsLabel, '${DeviceParameter.deqBandCount}'),
        fact(l10n.deqCrossoversLabel, crossovers, unverified: true),
        fact(l10n.deqCurveLabel, l10n.deqCurveUnknown, unverified: true),
        Divider(height: AppSpace.l, color: t.borderHairline),
        PageNote(l10n.deqUnverifiedNote, level: StatusLevel.unverified),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockPageHeader(
          title: l10n.blockDynamicEq,
          summary: byp == null ? '–' : (on ? l10n.deqSummaryOn : l10n.valueOff),
          summaryColor: on ? t.deviating : null,
        ),
        PageColumns(
          main: card,
          side: [
            PageNote(l10n.deqNoteFactory),
            PageNote(l10n.deqNoteOff),
            if (on) PageNote(l10n.deqNoteProblems),
            if (!unconfirmed) PageNote(l10n.deqNoteRaw),
          ],
        ),
        if (unconfirmed) ...[
          const SizedBox(height: AppSpace.l),
          DynamicEqPanel(fleet: fleet, device: device, output: output, withToggle: false),
        ],
      ],
    );
  }
}
