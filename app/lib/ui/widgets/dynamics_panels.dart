import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';
import 'sync_toggle.dart';

/// A titled card of a block panel (same look as the routing sections).
class BlockSection extends StatelessWidget {
  const BlockSection({super.key, required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return LayoutBuilder(
      builder: (context, c) => SizedBox(
        width: c.maxWidth.isFinite ? (c.maxWidth < width ? c.maxWidth : width) : width,
        child: _card(t),
      ),
    );
  }

  /// Preferred width; narrower parents get the full width.
  static const double width = 470;

  Widget _card(AppTokens t) {
    return ConstrainedBox(
      constraints: const BoxConstraints(),
      child: Card(
        // Each control keeps its own semantics node.
        semanticContainer: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: t.borderHairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppText.sectionLabel.copyWith(color: t.textSecondary),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: AppSpace.s),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// One labelled row: name on the left (never cut: it wraps), control right.
class BlockRow extends StatelessWidget {
  const BlockRow({super.key, required this.label, required this.child, this.labelWidth = 150});

  final String label;
  final Widget child;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(label, style: AppText.body.copyWith(color: t.textSecondary)),
          ),
          Expanded(
            child: Align(alignment: Alignment.centerLeft, child: child),
          ),
        ],
      ),
    );
  }
}

/// A one-line note with an icon (hint, placeholder, workaround).
class BlockNote extends StatelessWidget {
  const BlockNote(this.text, {super.key, this.icon = Icons.info_outline, this.color});

  final String text;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: color ?? t.hint),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(text, style: AppText.label.copyWith(color: t.textSecondary)),
          ),
        ],
      ),
    );
  }
}

/// `Ranges are placeholders …` when any of [ranges] is not confirmed on a
/// device (spec: value ranges are placeholders until confirmed).
Widget? placeholderNote(BuildContext context, Iterable<ValueRange> ranges, {Key? key}) =>
    ranges.every((r) => r.confirmed)
    ? null
    : BlockNote(context.l10n.rangesPlaceholder, key: key, icon: Icons.straighten_rounded);

// =============================================================================
// Limiter

/// Live gain reduction of one output from the heartbeat (spec 5.5): a bar
/// and the dB value; `limiting` while the limiter reduces.
class LimiterReductionBar extends StatelessWidget {
  const LimiterReductionBar({super.key, required this.device, required this.output});

  final FleetDevice device;
  final int output;

  /// Below this the inspector and the panel say the limiter is reducing.
  static const double activeBelowDb = -0.1;

  /// The bar ends here.
  static const double fullScaleDb = -12;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return ListenableBuilder(
      listenable: device.telemetryListenable,
      builder: (context, _) {
        final channels = device.telemetry?.channels;
        final gr = channels == null || channels.length <= output
            ? null
            : channels[output].limiterReductionDb;
        final active = gr != null && gr < activeBelowDb;
        final text = gr == null ? '–' : '${formatNumber(gr, locale, decimals: 1)} dB';
        final fraction = gr == null ? 0.0 : (gr / fullScaleDb).clamp(0.0, 1.0);
        return Semantics(
          label: l10n.limiterReductionSemantics(text, active ? l10n.limiting : l10n.notLimiting),
          excludeSemantics: true,
          child: Row(
            key: AppKeys.limiterGr(device.host, output),
            children: [
              SizedBox(
                width: 150,
                child: Text(
                  l10n.limiterReduction,
                  style: AppText.body.copyWith(color: t.textSecondary),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 8,
                    child: Stack(
                      children: [
                        Container(color: t.bgCanvas),
                        FractionallySizedBox(
                          widthFactor: fraction,
                          child: Container(color: t.deviating),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.m),
              SizedBox(
                width: 64,
                child: Text(
                  text,
                  textAlign: TextAlign.right,
                  style: AppText.value.copyWith(color: active ? t.deviating : t.textPrimary),
                ),
              ),
              const SizedBox(width: AppSpace.s),
              SizedBox(
                width: 110,
                child: Text(
                  active ? l10n.limiting : l10n.notLimiting,
                  style: AppText.label.copyWith(color: active ? t.deviating : t.textTertiary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// =============================================================================
// Output

// The output page is lib/ui/widgets/output_page.dart (design v4).

// =============================================================================
// Dynamic EQ

/// Dynamic EQ of one output (spec 5.5 Advanced): newer platform, shown only
/// with "show unconfirmed functions". What the values do is not known, so
/// the points are shown raw and the crossovers read only.
class DynamicEqPanel extends StatelessWidget {
  const DynamicEqPanel({
    super.key,
    required this.fleet,
    required this.device,
    required this.output,
    this.withToggle = true,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;

  /// The on/off switch (off when the Dyn. EQ page shows its own).
  final bool withToggle;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = device.host;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = l10n.channel(ChannelIo.output, output);
    final bypass = DeviceParameter.deq(ParameterKind.deqBypass, output);
    final byp = device.value(bypass) as bool?;

    Widget cell(ParameterKind kind, int band, ValueRange range, String unit) {
      final p = DeviceParameter.deq(kind, output, band);
      final v = device.value(p) as int?;
      final label = '${_kindLabel(l10n, kind)} ${l10n.deqBand(band + 1)}';
      return SizedBox(
        width: 96,
        child: SyncParameterField(
          key: AppKeys.deqField(host, output, kind.name, band),
          label: label,
          semanticLabel: l10n.channelField(number, label),
          showLabel: false,
          value: v?.toDouble(),
          state: device.stateOf(p),
          unit: unit,
          decimals: 0,
          min: range.min,
          max: range.max,
          enabled: device.canWrite(p),
          onSubmitted: (x) => fleet.setParameter(host, p, x.round()),
        ),
      );
    }

    String raw(Object? v) => switch (v) {
      final List<double> l => l.map((x) => formatNumber(x, locale, decimals: 2)).join(' / '),
      final double x => formatNumber(x, locale, decimals: 1),
      _ => '–',
    };

    final rows = <(ParameterKind, ValueRange, String)>[
      (ParameterKind.deqAttack, DynamicEqLimits.attackMs, 'ms'),
      (ParameterKind.deqHold, DynamicEqLimits.holdMs, 'ms'),
      (ParameterKind.deqRelease, DynamicEqLimits.releaseMs, 'ms'),
      (ParameterKind.deqKnee, DynamicEqLimits.knee, ''),
    ];

    return Column(
      key: AppKeys.deqPanel,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockNote(l10n.deqUnconfirmed, icon: Icons.science_outlined, color: t.unverified),
        if (withToggle) ...[
          const SizedBox(height: AppSpace.s),
          Row(
            children: [
              SyncToggle(
                valueOnly: true,
                key: AppKeys.deqActive(host, output),
                label: l10n.blockDynamicEq,
                semanticLabel: l10n.channelField(number, l10n.blockDynamicEq),
                value: byp == null ? null : !byp,
                state: device.stateOf(bypass),
                onText: l10n.limiterActive,
                offText: l10n.limiterBypassed,
                enabled: device.canWrite(bypass),
                onChanged: (on) => fleet.setParameter(host, bypass, !on),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpace.s),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SizedBox(width: 110),
                  for (var b = 0; b < DeviceParameter.deqBandCount; b++)
                    SizedBox(
                      width: 96,
                      child: Text(
                        l10n.deqBand(b + 1),
                        style: AppText.label.copyWith(color: t.textTertiary),
                      ),
                    ),
                ],
              ),
              for (final (kind, range, unit) in rows)
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        _kindLabel(l10n, kind),
                        style: AppText.body.copyWith(color: t.textSecondary),
                      ),
                    ),
                    for (var b = 0; b < DeviceParameter.deqBandCount; b++)
                      cell(kind, b, range, unit),
                  ],
                ),
              const SizedBox(height: AppSpace.s),
              for (var b = 0; b < DeviceParameter.deqBandCount; b++)
                _RawRow(
                  label: '${l10n.deqPoints} ${l10n.deqBand(b + 1)}',
                  value: raw(device.value(DeviceParameter.deq(ParameterKind.deqPoints, output, b))),
                ),
              _RawRow(
                label: l10n.deqCrossovers,
                value: [
                  for (var i = 0; i < DeviceParameter.deqCrossoverCount; i++)
                    raw(device.value(DeviceParameter.deq(ParameterKind.deqCrossover, output, i))),
                ].join(' / '),
              ),
            ],
          ),
        ),
        ?placeholderNote(context, [
          DynamicEqLimits.attackMs,
          DynamicEqLimits.holdMs,
          DynamicEqLimits.releaseMs,
          DynamicEqLimits.knee,
        ]),
      ],
    );
  }

  static String _kindLabel(AppLocalizations l10n, ParameterKind k) => switch (k) {
    ParameterKind.deqAttack => l10n.limiterAttack,
    ParameterKind.deqHold => l10n.limiterHold,
    ParameterKind.deqRelease => l10n.deqRelease,
    ParameterKind.deqKnee => l10n.deqKnee,
    _ => k.name,
  };
}

class _RawRow extends StatelessWidget {
  const _RawRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      label: '$label, $value',
      excludeSemantics: true,
      child: SizedBox(
        height: 28,
        child: Row(
          children: [
            SizedBox(
              width: 150,
              child: Text(label, style: AppText.label.copyWith(color: t.textSecondary)),
            ),
            Text(value, style: AppText.value.copyWith(color: t.textPrimary)),
            const SizedBox(width: AppSpace.s),
            const UnconfirmedMarker(),
          ],
        ),
      ),
    );
  }
}
