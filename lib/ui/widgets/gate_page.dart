import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'level_fader.dart';
import 'page_parts.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';

/// Below this low-pass frequency an output counts as a sub (DECISIONS 4a:
/// "active LP below ~200 Hz").
const double subLowPassHz = 200;

/// The output Gate page (design v4, DECISIONS 4a, mockups mac_41, mac_41b,
/// ipad_31). On/off on both firmwares (fn 69, proven on the emulators);
/// the threshold only on 1.19 (fn 87, stored, effect not yet checked on an
/// amp: violet ?); on 1.18 it is fixed in the DSP program (about −84 dBFS,
/// derived). The amp does not report whether the gate is open, so there is
/// no gate lamp. A sub (active low-pass below 200 Hz) with the gate on
/// gets a warning with "Gate ausschalten" (safer direction: instant, undo).
class GatePage extends StatelessWidget {
  const GatePage({
    super.key,
    required this.fleet,
    required this.device,
    required this.output,
    this.isPrepared,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;

  /// Offline work: whether a value was changed since offline work began
  /// ("vorbereitet, noch nicht gesendet", design v4 11). Null when online.
  final bool Function(DeviceParameter p)? isPrepared;

  Widget? _prepared(DeviceParameter p) => isPrepared?.call(p) ?? false
      ? PreparedMark(key: AppKeys.fieldPrepared(device.host, output, p.kind.name))
      : null;

  /// The low-pass of [output] when it makes the output a sub, else null.
  static FilterBand? subLowPass(FleetDevice d, int output) {
    final lp = d.value(DeviceParameter.filterBand(output, ChannelIo.output, lowPassSlot));
    return lp is FilterBand && lp.enabled && lp.freqHz < subLowPassHz ? lp : null;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final host = device.host;
    final number = l10n.channel(ChannelIo.output, output);
    final gate = DeviceParameter.noiseGate(output);
    final thr = DeviceParameter.noiseGateThreshold(output);
    final hasThreshold = device.writeBlock(thr) != WriteBlock.notOnPlatform;
    final range = device.limits.noiseGateThresholdDb;
    final on = device.value(gate) as bool?;
    final thrValue = hasThreshold ? (device.value(thr) as int?)?.toDouble() : null;
    final canGate = device.canWrite(gate);
    final canThr = hasThreshold && device.canWrite(thr) && on == true;
    final lp = subLowPass(device, output);
    final word = on == null ? '–' : (on ? l10n.valueOn : l10n.valueOff);
    final summary = [
      word,
      if (on == true && thrValue != null)
        l10n.gateSummary(formatNumber(thrValue, locale, decimals: 0)),
    ].join(' · ');

    final card = PageCard(
      title: l10n.blockNoiseGate,
      children: [
        Row(
          children: [
            Semantics(
              label: l10n.toggleSemantics(
                l10n.channelField(number, l10n.blockNoiseGate),
                word,
                l10n.parameterState(device.stateOf(gate)),
              ),
              toggled: on,
              excludeSemantics: true,
              child: Switch(
                key: AppKeys.noiseGate(host, output),
                value: on ?? false,
                onChanged: canGate && on != null ? (v) => fleet.setParameter(host, gate, v) : null,
              ),
            ),
            const SizedBox(width: AppSpace.s),
            Text(
              word,
              style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: AppSpace.xs),
            ParameterStateGlyph(device.stateOf(gate)),
            if (_prepared(gate) case final mark?) ...[const SizedBox(width: AppSpace.s), mark],
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        Text(l10n.gateExplain, style: AppText.body.copyWith(color: t.textSecondary)),
        const SizedBox(height: AppSpace.l),
        Row(
          children: [
            Text(l10n.noiseGateThreshold, style: AppText.body.copyWith(color: t.textSecondary)),
            const SizedBox(width: 6),
            const UnconfirmedMarker(),
          ],
        ),
        const SizedBox(height: AppSpace.s),
        if (hasThreshold)
          Wrap(
            spacing: AppSpace.l,
            runSpacing: AppSpace.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SyncParameterField(
                key: AppKeys.noiseGateThreshold(host, output),
                label: l10n.noiseGateThreshold,
                semanticLabel: l10n.channelField(number, l10n.noiseGateThreshold),
                showLabel: false,
                value: thrValue,
                state: device.stateOf(thr),
                unit: 'dB',
                decimals: 0,
                min: range.min,
                max: range.max,
                dragStep: 1,
                enabled: canThr,
                onSubmitted: (v) => fleet.setParameter(host, thr, v.round()),
              ),
              ?_prepared(thr),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ScaleSlider(
                  key: AppKeys.noiseGateSlider(host, output),
                  width: TouchLayout.of(context) ? 420 : 480,
                  value: thrValue,
                  min: range.min,
                  max: range.max,
                  marks: [for (var m = range.min; m <= range.max; m += 20) m],
                  unit: 'dB',
                  semanticsLabel: l10n.channelField(number, l10n.noiseGateThreshold),
                  enabled: canThr,
                  onChanged: (v) => fleet.setParameter(host, thr, v.round()),
                ),
              ),
            ],
          )
        else
          Wrap(
            key: AppKeys.noiseGateFixed(host, output),
            spacing: AppSpace.m,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(
                l10n.gateFixedValue,
                style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
              ),
              Text(l10n.gateFixedNote, style: AppText.label.copyWith(color: t.textTertiary)),
            ],
          ),
        const SizedBox(height: AppSpace.m),
        Divider(height: 1, thickness: 1, color: t.borderHairline),
        const SizedBox(height: AppSpace.s),
        PageNote(l10n.gateTimesFixed),
        PageNote(
          hasThreshold ? l10n.gateThresholdUnverified : l10n.gateFixedUnverified,
          level: StatusLevel.unverified,
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockPageHeader(title: l10n.blockNoiseGate, summary: summary),
        PageColumns(
          main: card,
          side: [
            if (lp != null && on == true) ...[
              WarnMessage(
                key: AppKeys.gateSubHint(host, output),
                text: l10n.gateSubHint(_hz(lp.freqHz, locale)),
                action: OutlinedButton(
                  key: AppKeys.gateTurnOff(host, output),
                  onPressed: canGate ? () => fleet.setParameter(host, gate, false) : null,
                  child: Text(l10n.gateTurnOff),
                ),
              ),
              const SizedBox(height: AppSpace.s),
            ],
            PageNote(l10n.gateFactoryNote),
            PageNote(l10n.gateCopyNote),
          ],
        ),
      ],
    );
  }
}

String _hz(double hz, String locale) => hz >= 1000
    ? '${formatNumber(hz / 1000, locale, decimals: 1)} kHz'
    : '${formatNumber(hz, locale, decimals: hz < 100 && hz % 1 != 0 ? 1 : 0)} Hz';
