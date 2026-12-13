import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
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

/// RMS and peak limiter of one output (spec 5.5). Written by the limiter
/// engine of the core; every field shows the read-back. RMS auto exists on
/// the newer platform only. Active peak limiters after a load are
/// `unverified` with `Write again`.
class LimiterPanel extends StatelessWidget {
  const LimiterPanel({
    super.key,
    required this.fleet,
    required this.device,
    required this.output,
    this.ratedVrms,
    this.lockedBy,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;

  /// Name of the locked speaker preset that owns these limiters, if any.
  final String? lockedBy;

  /// Rated output voltage the user entered for this Amp (class check).
  final double? ratedVrms;

  DeviceParameter _p(ParameterKind k) => DeviceParameter.limiter(k, output);

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = device.host;
    final limits = device.limits;
    final number = l10n.channel(ChannelIo.output, output);
    final can = device.controllable && lockedBy == null;

    double? d(ParameterKind k) => switch (device.value(_p(k))) {
      final num v => v.toDouble(),
      _ => null,
    };
    bool? b(ParameterKind k) => device.value(_p(k)) as bool?;
    void write(LimiterTarget target) => fleet.setLimiter(host, output, target);

    final auto = device.supportsRmsAuto ? b(ParameterKind.rmsAuto) : null;
    final autoOn = auto == true;
    // Class check: the Amp's own maxima cap the threshold fields.
    final cls = device.classMaximum(output);
    final rmsRange = cls == null
        ? limits.thresholdVolts
        : ValueRange(
            limits.thresholdVolts.name,
            limits.thresholdVolts.min,
            cls.rmsVolts < limits.thresholdVolts.max ? cls.rmsVolts : limits.thresholdVolts.max,
            unit: limits.thresholdVolts.unit,
          );
    final peakRange = cls == null
        ? limits.thresholdVolts
        : ValueRange(
            limits.thresholdVolts.name,
            limits.thresholdVolts.min,
            cls.peakVolts < limits.thresholdVolts.max ? cls.peakVolts : limits.thresholdVolts.max,
            unit: limits.thresholdVolts.unit,
          );
    final peakState = device.stateOf(_p(ParameterKind.peakThreshold));

    SyncParameterField field(
      Key key,
      String label,
      ParameterKind kind,
      ValueRange range,
      String unit,
      void Function(double v) onSubmit, {
      int decimals = 0,
      bool enabled = true,
      double? dragStep,
    }) => SyncParameterField(
      key: key,
      label: label,
      semanticLabel: l10n.channelField(number, label),
      showLabel: false,
      value: d(kind),
      state: device.stateOf(_p(kind)),
      unit: unit,
      decimals: decimals,
      min: range.min,
      max: range.max,
      dragStep: dragStep,
      enabled: can && enabled,
      onSubmitted: onSubmit,
    );

    Widget active(Key key, String label, ParameterKind bypass) {
      final byp = b(bypass);
      return SyncToggle(
        valueOnly: true,
        key: key,
        label: label,
        semanticLabel: l10n.channelField(number, label),
        value: byp == null ? null : !byp,
        state: device.stateOf(_p(bypass)),
        onText: l10n.limiterActive,
        offText: l10n.limiterBypassed,
        enabled: can,
        onChanged: (on) => write(
          bypass == ParameterKind.rmsBypass
              ? LimiterTarget(rmsBypass: !on)
              : LimiterTarget(peakBypass: !on),
        ),
      );
    }

    final rms = BlockSection(
      title: l10n.limiterRms,
      trailing: active(
        AppKeys.limiterRmsActive(host, output),
        l10n.limiterRms,
        ParameterKind.rmsBypass,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BlockRow(
            label: l10n.limiterThresholdVrms,
            child: field(
              AppKeys.limiterRmsThreshold(host, output),
              l10n.limiterThresholdVrms,
              ParameterKind.rmsThreshold,
              rmsRange,
              'Vrms',
              (v) => write(LimiterTarget(rmsThresholdVrms: v)),
              decimals: 1,
              dragStep: 0.5,
            ),
          ),
          if (auto != null)
            BlockRow(
              label: l10n.limiterAuto,
              child: SyncToggle(
                valueOnly: true,
                key: AppKeys.limiterRmsAuto(host, output),
                label: l10n.limiterAuto,
                semanticLabel: l10n.channelField(number, l10n.limiterAuto),
                value: auto,
                state: device.stateOf(_p(ParameterKind.rmsAuto)),
                enabled: can,
                onChanged: (on) => write(LimiterTarget(rmsAuto: on)),
              ),
            ),
          BlockRow(
            label: l10n.limiterAttack,
            child: field(
              AppKeys.limiterRmsAttack(host, output),
              l10n.limiterAttack,
              ParameterKind.rmsAttack,
              limits.rmsAttackMs,
              'ms',
              (v) => write(LimiterTarget(rmsAttackMs: v.round())),
              enabled: !autoOn,
            ),
          ),
          BlockRow(
            label: l10n.limiterRelease,
            child: field(
              AppKeys.limiterRmsRelease(host, output),
              l10n.limiterRelease,
              ParameterKind.rmsRelease,
              limits.rmsRelease,
              '× Atk',
              (v) => write(LimiterTarget(rmsRelease: v.round())),
              enabled: !autoOn,
            ),
          ),
          if (autoOn)
            BlockNote(
              l10n.limiterAutoNote(LimiterTarget.autoAttackMs, LimiterTarget.autoRelease),
              key: AppKeys.limiterAutoNote(host, output),
            ),
          BlockNote(l10n.limiterReleaseNote),
        ],
      ),
    );

    final peak = BlockSection(
      title: l10n.limiterPeak,
      trailing: active(
        AppKeys.limiterPeakActive(host, output),
        l10n.limiterPeak,
        ParameterKind.peakBypass,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BlockRow(
            label: l10n.limiterThresholdVp,
            child: field(
              AppKeys.limiterPeakThreshold(host, output),
              l10n.limiterThresholdVp,
              ParameterKind.peakThreshold,
              peakRange,
              'Vp',
              (v) => write(LimiterTarget(peakThresholdVp: v)),
              decimals: 1,
              dragStep: 0.5,
            ),
          ),
          BlockRow(
            label: l10n.limiterHold,
            child: field(
              AppKeys.limiterPeakHold(host, output),
              l10n.limiterHold,
              ParameterKind.peakHold,
              limits.peakHoldMs,
              'ms',
              (v) => write(LimiterTarget(peakHoldMs: v.round())),
            ),
          ),
          BlockRow(
            label: l10n.limiterDecay,
            child: field(
              AppKeys.limiterPeakDecay(host, output),
              l10n.limiterDecay,
              ParameterKind.peakDecay,
              limits.peakDecayMs,
              'ms',
              (v) => write(LimiterTarget(peakDecayMs: v.round())),
            ),
          ),
          if (peakState == ParameterSyncState.unverified)
            _PeakUnverified(fleet: fleet, device: device, output: output),
          BlockNote(
            l10n.limiterPeakOvershoot,
            icon: Icons.warning_amber_rounded,
            color: t.deviating,
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LimiterReductionBar(device: device, output: output),
        if (lockedBy != null)
          BlockNote(
            l10n.presetLimiterLocked(lockedBy!),
            key: AppKeys.limiterPresetLocked(host, output),
            icon: Icons.lock_rounded,
          ),
        const SizedBox(height: AppSpace.m),
        Wrap(spacing: AppSpace.m, runSpacing: AppSpace.m, children: [rms, peak]),
        ?placeholderNote(context, [
          limits.thresholdVolts,
          limits.rmsAttackMs,
          limits.rmsRelease,
          limits.peakHoldMs,
          limits.peakDecayMs,
        ], key: AppKeys.limiterRanges),
        ..._classNotes(context, cls),
      ],
    );
  }

  /// Class maximum, real-voltage estimate, bridged pair and the bridge
  /// cable reminder (tools package, user videos).
  List<Widget> _classNotes(BuildContext context, ClassMaximum? cls) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    String v(double x) => formatNumber(x, locale);
    final host = device.host;
    final rms =
        device.value(DeviceParameter.limiter(ParameterKind.rmsThreshold, output)) as double?;
    final peak =
        device.value(DeviceParameter.limiter(ParameterKind.peakThreshold, output)) as double?;
    final rated = ratedVrms;
    final pair = output ~/ 2;
    final bridge = device.bridge(pair);
    return [
      if (cls == null)
        BlockNote(l10n.limiterClassMaxUnknown, key: AppKeys.limiterClassMax(host, output))
      else
        BlockNote(
          l10n.limiterClassMax(
            v(cls.rmsVolts),
            v(cls.peakVolts),
            device.identity?.gainClass?.toString() ?? '?',
          ),
          key: AppKeys.limiterClassMax(host, output),
        ),
      if (cls != null && rated != null && cls.mismatches(rated) && rms != null && peak != null)
        BlockNote(
          l10n.limiterRealEstimate(
            v(cls.estimateReal(rms, rated)),
            v(cls.estimateReal(peak, rated)),
          ),
          key: AppKeys.limiterRealEstimate(host, output),
          icon: Icons.warning_amber_rounded,
          color: t.error,
        ),
      if (bridge != null && bridge != 0 && rms != null)
        BlockNote(
          l10n.limiterBridged(pair * 2 + 1, pair * 2 + 2, v(rms * 2)),
          key: AppKeys.limiterBridged(host, output),
          icon: Icons.link_rounded,
          color: t.deviating,
        ),
      BlockNote(l10n.limiterBridgeCheck, icon: Icons.cable_rounded),
    ];
  }
}

/// Violet box: the device cannot prove the live peak threshold (spec 7.1).
class _PeakUnverified extends StatelessWidget {
  const _PeakUnverified({required this.fleet, required this.device, required this.output});

  final Fleet fleet;
  final FleetDevice device;
  final int output;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Container(
      key: AppKeys.peakUnverified(device.host, output),
      margin: const EdgeInsets.only(top: AppSpace.s),
      padding: const EdgeInsets.all(AppSpace.s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.unverified),
        color: t.unverified.withValues(alpha: 0.08),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.peakUnverifiedText, style: AppText.label.copyWith(color: t.textPrimary)),
          const SizedBox(height: AppSpace.xs),
          Wrap(
            spacing: AppSpace.s,
            children: [
              OutlinedButton(
                key: AppKeys.peakWriteAgain(device.host, output),
                onPressed: device.controllable
                    ? () => fleet.refreshPeakThreshold(device.host, output)
                    : null,
                child: Text(l10n.peakWriteAgain),
              ),
              TextButton(
                key: AppKeys.peakMeasured(device.host, output),
                onPressed: () => fleet.dismissPeakUnverified(device.host, output),
                child: Text(l10n.peakMeasured),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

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
// Noise gate

/// Noise gate of one output (spec 5.5): on/off on both platforms, the
/// threshold in dB on the newer platform only. The older platform's
/// threshold and times are fixed in the DSP program.
class NoiseGatePanel extends StatelessWidget {
  const NoiseGatePanel({
    super.key,
    required this.fleet,
    required this.device,
    required this.output,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final host = device.host;
    final number = l10n.channel(ChannelIo.output, output);
    final gate = DeviceParameter.noiseGate(output);
    final thr = DeviceParameter.noiseGateThreshold(output);
    final hasThreshold = device.writeBlock(thr) != WriteBlock.notOnPlatform;
    final range = device.limits.noiseGateThresholdDb;
    final thrValue = hasThreshold ? device.value(thr) as int? : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockSection(
          title: l10n.blockNoiseGate,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BlockRow(
                label: l10n.noiseGateSwitch,
                child: SyncToggle(
                  valueOnly: true,
                  key: AppKeys.noiseGate(host, output),
                  label: l10n.noiseGateSwitch,
                  semanticLabel: l10n.channelField(number, l10n.blockNoiseGate),
                  value: device.value(gate) as bool?,
                  state: device.stateOf(gate),
                  enabled: device.canWrite(gate),
                  onChanged: (v) => fleet.setParameter(host, gate, v),
                ),
              ),
              if (hasThreshold)
                BlockRow(
                  label: l10n.noiseGateThreshold,
                  child: SyncParameterField(
                    key: AppKeys.noiseGateThreshold(host, output),
                    label: l10n.noiseGateThreshold,
                    semanticLabel: l10n.channelField(number, l10n.noiseGateThreshold),
                    showLabel: false,
                    value: thrValue?.toDouble(),
                    state: hasThreshold ? device.stateOf(thr) : ParameterSyncState.unknown,
                    unit: 'dB',
                    decimals: 0,
                    min: range.min,
                    max: range.max,
                    dragStep: 1,
                    enabled: device.canWrite(thr),
                    onSubmitted: (v) => fleet.setParameter(host, thr, v.round()),
                  ),
                )
              else
                BlockNote(l10n.noiseGateFixed),
              BlockNote(l10n.noiseGateFactory),
            ],
          ),
        ),
        if (hasThreshold) ?placeholderNote(context, [range]),
      ],
    );
  }
}

// =============================================================================
// Output

/// Output mode (Low-Z / 70 V / 100 V) and load of one output (spec 9).
/// Polarity stays in the level card, the one place for it (addendum 2).
class OutputPanel extends StatefulWidget {
  const OutputPanel({super.key, required this.fleet, required this.device, required this.output});

  final Fleet fleet;
  final FleetDevice device;
  final int output;

  @override
  State<OutputPanel> createState() => _OutputPanelState();
}

class _OutputPanelState extends State<OutputPanel> {
  DeviceApplyReport? _last;
  OutputMode? _requested;
  bool _busy = false;

  FleetDevice get _d => widget.device;

  String _modeName(OutputMode m) => switch (m) {
    OutputMode.lowZ => context.l10n.outputModeLowZ,
    OutputMode.line70V => '70 V',
    OutputMode.line100V => '100 V',
  };

  Future<void> _change(OutputMode mode) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => _OutputModeDialog(
        amp: _d.displayName,
        channel: context.l10n.channel(ChannelIo.output, widget.output),
        mode: mode,
        modeName: _modeName(mode),
        newerPlatform: _d.generation == PlatformGeneration.v119,
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _busy = true;
      _last = null;
      _requested = mode;
    });
    final r = await widget.fleet.setOutputMode(_d.host, widget.output, mode);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _last = r;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = _d.host;
    final ch = widget.output;
    final number = l10n.channel(ChannelIo.output, ch);
    final modeP = DeviceParameter.outputMode(ch);
    final loadP = DeviceParameter.load(ch);
    final code = _d.value(modeP) as int?;
    final state = _d.stateOf(modeP);
    final usable = _d.controllable && !_busy && code != null;
    final polarity = _d.value(DeviceParameter.polarity(ch)) as bool?;
    final last = _last;

    Widget modeButton(OutputMode m) {
      final on = code == m.code;
      return Semantics(
        label: l10n.toggleSemantics(
          l10n.channelField(number, l10n.outputMode),
          _modeName(m),
          on ? l10n.parameterState(state) : l10n.valueOff,
        ),
        button: true,
        selected: on,
        enabled: usable,
        excludeSemantics: true,
        child: InkWell(
          key: AppKeys.outputModeItem(host, ch, m.code),
          onTap: usable && !on ? () => _change(m) : null,
          borderRadius: BorderRadius.circular(AppRadii.control - 2),
          child: Container(
            height: 30,
            constraints: const BoxConstraints(minWidth: 64),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? t.bgElevated : null,
              borderRadius: BorderRadius.circular(AppRadii.control - 2),
              border: on ? Border.all(color: t.borderHairline) : null,
            ),
            child: Text(
              _modeName(m),
              style: AppText.label.copyWith(
                color: on ? (m == OutputMode.lowZ ? t.textPrimary : t.deviating) : t.textTertiary,
                fontWeight: on ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockSection(
          title: l10n.blockOutput,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BlockRow(
                label: l10n.outputMode,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      key: AppKeys.outputMode(host, ch),
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: t.bgCanvas,
                        borderRadius: BorderRadius.circular(AppRadii.control),
                        border: Border.all(color: t.borderHairline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [for (final m in OutputMode.values) modeButton(m)],
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (_busy)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      ParameterStateGlyph(state),
                  ],
                ),
              ),
              BlockRow(
                label: l10n.outputLoad,
                child: SyncParameterField(
                  key: AppKeys.outputLoad(host, ch),
                  label: l10n.outputLoad,
                  semanticLabel: l10n.channelField(number, l10n.outputLoad),
                  showLabel: false,
                  value: _d.value(loadP) as double?,
                  state: _d.stateOf(loadP),
                  unit: 'Ω',
                  decimals: 1,
                  min: _d.limits.loadOhms.min,
                  max: _d.limits.loadOhms.max,
                  enabled: _d.canWrite(loadP),
                  onSubmitted: (v) => widget.fleet.setParameter(host, loadP, v),
                ),
              ),
              BlockRow(
                label: l10n.fieldPolarity,
                child: Text(
                  key: AppKeys.outputPolarityInfo(host, ch),
                  polarity == null
                      ? '–'
                      : l10n.outputPolarityInfo(
                          polarity ? l10n.polarityInverted : l10n.polarityNormal,
                        ),
                  style: AppText.body.copyWith(color: t.textSecondary),
                ),
              ),
              if (_d.generation != PlatformGeneration.v119) BlockNote(l10n.outputModeImportNote),
              BlockNote(l10n.outputLoadNote),
            ],
          ),
        ),
        if (last != null) ...[
          Builder(
            builder: (context) {
              final success = last.error == null && code == _requested?.code;
              return Padding(
                padding: const EdgeInsets.only(top: AppSpace.s),
                child: BlockNote(
                  key: AppKeys.outputModeResult(host, ch),
                  success
                      ? [l10n.outputModeDone, ...last.notes].join(' · ')
                      : l10n.outputModeFailed(last.error ?? l10n.parameterState(state)),
                  icon: success ? Icons.check_circle_outline : Icons.error_outline,
                  color: success ? t.ok : t.error,
                ),
              );
            },
          ),
        ],
        ?placeholderNote(context, [_d.limits.loadOhms]),
      ],
    );
  }
}

/// Confirmation of an output mode change (spec 9): names amp, channel, the
/// new mode and its effects; 70 V / 100 V need the mode typed.
class _OutputModeDialog extends StatefulWidget {
  const _OutputModeDialog({
    required this.amp,
    required this.channel,
    required this.mode,
    required this.modeName,
    required this.newerPlatform,
  });

  final String amp;
  final String channel;
  final OutputMode mode;
  final String modeName;
  final bool newerPlatform;

  @override
  State<_OutputModeDialog> createState() => _OutputModeDialogState();
}

class _OutputModeDialogState extends State<_OutputModeDialog> {
  final _text = TextEditingController();

  bool get _typeToConfirm => widget.mode != OutputMode.lowZ;

  /// `70V` / `100V`, spaces and case ignored.
  String get _word => widget.mode == OutputMode.line70V ? '70V' : '100V';

  bool get _confirmed => !_typeToConfirm || _text.text.replaceAll(' ', '').toUpperCase() == _word;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final effects = [
      l10n.outputModeEffectLimiter,
      if (widget.newerPlatform && widget.mode == OutputMode.line70V) l10n.outputModeEffectHp,
      if (!widget.newerPlatform) l10n.outputModeEffectImport,
    ];
    return AppDialog(
      key: AppKeys.outputModeDialog,
      title: Text(l10n.outputModeConfirmTitle(widget.amp, widget.channel, widget.modeName)),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in effects)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: AppText.body.copyWith(color: t.textSecondary)),
                    Expanded(child: Text(e, style: AppText.body)),
                  ],
                ),
              ),
            if (_typeToConfirm) ...[
              const SizedBox(height: AppSpace.s),
              TextField(
                key: AppKeys.outputModeConfirmField,
                controller: _text,
                autofocus: true,
                inputFormatters: [LengthLimitingTextInputFormatter(8)],
                decoration: InputDecoration(labelText: l10n.outputModeTypeToConfirm(_word)),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.outputModeCancel,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: AppKeys.outputModeConfirm,
          onPressed: _confirmed ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.outputModeApply(widget.modeName)),
        ),
      ],
    );
  }
}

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
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;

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
