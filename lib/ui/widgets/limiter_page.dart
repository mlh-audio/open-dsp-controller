import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../app/speaker_presets.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'choice_segments.dart';
import 'danger_dialog.dart';
import 'dynamics_panels.dart' show LimiterReductionBar;
import 'page_parts.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';

/// The output Limiter page (design v4, DECISIONS 4f; mockups mac_46,
/// mac_46b, mac_46c, ipad_36).
///
/// RMS and peak limiter of one output, written by the limiter engine of the
/// core (every field shows the read-back). New against the old panel:
/// - the loudspeaker limit (white mark on the threshold sliders, red zone
///   above), set by the calculator or a speaker preset and kept in the
///   show; raising a threshold above it is danger level 3 (mac_46c);
/// - turning a limiter off is danger level 3 (mac_46b); turning on and
///   lowering are instant;
/// - the calculator "Aus Lautsprecher-Daten berechnen": Vrms = √(P · R),
///   Vp = Vrms × 1.41 (decided 2026-12-14);
/// - a deviating value shows "Amp hält …, gesendet …" + "Erneut senden".
/// The amp maximum comes from the amp's own state (violet ?: not yet
/// measured on an amp). The bridge hints are on the Ausgang page.
class LimiterPage extends StatelessWidget {
  const LimiterPage({
    super.key,
    required this.fleet,
    required this.device,
    required this.output,
    required this.presets,
    required this.channelName,
    this.ratedVrms,
    this.lockedBy,
    this.offline = false,
    this.isPrepared,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;
  final SpeakerPresetController presets;
  final String channelName;

  /// Offline work (design v4 11): no questions here (they come when
  /// sending in the comparison), no live meter, changed values marked.
  final bool offline;

  /// Offline: whether a value was changed since offline work began.
  final bool Function(DeviceParameter p)? isPrepared;

  /// Rated output voltage the user entered for this amp (class check).
  final double? ratedVrms;

  /// Name of the locked speaker preset that owns these limiters, if any.
  final String? lockedBy;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: presets,
    builder: (context, _) => _LimiterBody(
      fleet: fleet,
      device: device,
      output: output,
      presets: presets,
      channelName: channelName,
      ratedVrms: ratedVrms,
      lockedBy: lockedBy,
      limit: presets.speakerLimitOf(device.host, output),
      offline: offline,
      isPrepared: isPrepared,
    ),
  );
}

class _LimiterBody extends StatelessWidget {
  const _LimiterBody({
    required this.fleet,
    required this.device,
    required this.output,
    required this.presets,
    required this.channelName,
    required this.ratedVrms,
    required this.lockedBy,
    required this.limit,
    required this.offline,
    required this.isPrepared,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;
  final SpeakerPresetController presets;
  final String channelName;
  final double? ratedVrms;
  final String? lockedBy;
  final SpeakerLimit? limit;
  final bool offline;
  final bool Function(DeviceParameter p)? isPrepared;

  bool _prepared(ParameterKind k) => offline && (isPrepared?.call(_p(k)) ?? false);

  DeviceParameter _p(ParameterKind k) => DeviceParameter.limiter(k, output);
  double? _d(ParameterKind k) => switch (device.value(_p(k))) {
    final num v => v.toDouble(),
    _ => null,
  };
  bool? _b(ParameterKind k) => device.value(_p(k)) as bool?;

  bool get _can => device.controllable && lockedBy == null;

  /// Impedance for the "≈ W an Ω" estimates: the limit's own, else the
  /// amp's nominal impedance (Nennimpedanz) when it is a usual value.
  int? get _ohms {
    final own = limit?.ohms;
    if (own != null) return own;
    final load = device.value(DeviceParameter.load(output));
    if (load is! num) return null;
    final r = load.round();
    return SpeakerLimit.impedances.contains(r) && (load - r).abs() < 0.05 ? r : null;
  }

  void _write(LimiterTarget t) => fleet.setLimiter(device.host, output, t);

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String v1(double x) => formatNumber(x, locale, decimals: 1);
    final host = device.host;
    final cls = device.classMaximum(output);
    final rms = _d(ParameterKind.rmsThreshold);
    final peak = _d(ParameterKind.peakThreshold);
    final rmsOn = _b(ParameterKind.rmsBypass) == null ? null : !_b(ParameterKind.rmsBypass)!;
    final peakOn = _b(ParameterKind.peakBypass) == null ? null : !_b(ParameterKind.peakBypass)!;
    final summary = [
      if (rmsOn == false) l10n.limiterSummaryOff(l10n.limiterRms),
      if (peakOn == false) l10n.limiterSummaryOff(l10n.limiterPeak),
      if (rmsOn != false || peakOn != false)
        l10n.limiterSummary(rms == null ? '–' : v1(rms), peak == null ? '–' : v1(peak)),
    ].join(' · ');
    final off = rmsOn == false || peakOn == false;

    final rmsCard = _RmsCard(body: this);
    final peakCard = _PeakCard(body: this);
    final cards = LayoutBuilder(
      builder: (context, box) {
        if (TouchLayout.of(context) || box.maxWidth < 860) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              rmsCard,
              const SizedBox(height: AppSpace.m),
              peakCard,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: rmsCard),
              const SizedBox(width: AppSpace.m),
              Expanded(child: peakCard),
            ],
          ),
        );
      },
    );

    final rated = ratedVrms;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockPageHeader(
          title: l10n.blockLimiter,
          summary: summary,
          summaryColor: off ? t.error : null,
        ),
        if (offline)
          PageNote(l10n.limiterOfflineHint, key: AppKeys.limiterOfflineHint(host, output))
        else
          _ReductionScale(device: device, output: output),
        if (lockedBy != null) ...[
          const SizedBox(height: AppSpace.s),
          Row(
            key: AppKeys.limiterPresetLocked(host, output),
            children: [
              Icon(Icons.lock_rounded, size: 15, color: t.textSecondary),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: Text(
                  l10n.presetLimiterLocked(lockedBy!),
                  style: AppText.label.copyWith(color: t.textSecondary),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpace.m),
        cards,
        const SizedBox(height: AppSpace.m),
        _Calculator(body: this, maximum: cls),
        const SizedBox(height: AppSpace.s),
        if (cls == null)
          PageNote(
            l10n.limiterClassMaxUnknown,
            key: AppKeys.limiterClassMax(host, output),
            level: StatusLevel.unverified,
          )
        else
          PageNote(
            l10n.limiterClassMax(v1(cls.rmsVolts), v1(cls.peakVolts)),
            key: AppKeys.limiterClassMax(host, output),
            level: StatusLevel.unverified,
          ),
        if (cls != null && rated != null && cls.mismatches(rated) && rms != null && peak != null)
          PageNote(
            l10n.limiterRealEstimate(
              v1(cls.estimateReal(rms, rated)),
              v1(cls.estimateReal(peak, rated)),
            ),
            key: AppKeys.limiterRealEstimate(host, output),
            level: StatusLevel.error,
          ),
        PageNote(l10n.limiterPeakOvershoot, level: StatusLevel.unverified),
      ],
    );
  }

  /// Threshold change: raising above the speaker limit asks first (level
  /// 3, mac_46c); up to the limit and lowering are instant.
  Future<void> setThreshold(BuildContext context, {required bool peak, required double v}) async {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final kind = peak ? ParameterKind.peakThreshold : ParameterKind.rmsThreshold;
    final unit = peak ? 'Vp' : 'Vrms';
    final current = _d(kind);
    final lim = peak ? limit?.peakVp : limit?.rmsVrms;
    if (!offline && lim != null && v > lim + 0.05 && (current == null || v > current + 0.05)) {
      String vu(double x) => '${formatNumber(x, locale, decimals: 1)} $unit';
      String w(double x) => formatNumber(_roundPower(x), locale, decimals: 0);
      final ratio = (v / lim) * (v / lim);
      final percent = '${_roundPercent((ratio - 1) * 100)}';
      final ohms = limit?.ohms;
      // Peak thresholds are compared as sine peaks (Vp / 1.41 = Vrms).
      final rmsOf = peak ? 1 / SpeakerLimit.peakFactor : 1.0;
      final warning = ohms != null && !peak
          ? l10n.limiterRaiseWarnPower(
              vu(lim),
              w(SpeakerLimit.powerAt(lim * rmsOf, ohms)),
              '$ohms',
              vu(v),
              w(SpeakerLimit.powerAt(v * rmsOf, ohms)),
              percent,
            )
          : l10n.limiterRaiseWarn(vu(lim), vu(v), percent);
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => DangerDialog(
          key: AppKeys.limiterRaiseDialog,
          title: l10n.limiterRaiseTitle,
          body: l10n.limiterRaiseWhat(
            channelName,
            peak ? l10n.limiterPeakThresholdName : l10n.limiterRmsThresholdName,
            current == null ? '–' : formatNumber(current, locale, decimals: 1),
            vu(v),
          ),
          warning: warning,
          holdText: l10n.limiterRaiseHold,
          footer: l10n.limiterRaiseFooter,
        ),
      );
      if (ok != true) return;
    }
    _write(peak ? LimiterTarget(peakThresholdVp: v) : LimiterTarget(rmsThresholdVrms: v));
  }

  /// On/off: turning off a limiter that is on is level 3 (mac_46b).
  Future<void> setOn(BuildContext context, {required bool peak, required bool on}) async {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (!on && !offline) {
      final rms = _d(ParameterKind.rmsThreshold);
      final pk = _d(ParameterKind.peakThreshold);
      String v1(double? x) => x == null ? '–' : formatNumber(x, locale, decimals: 1);
      final ohms = _ohms;
      final warning = peak
          ? l10n.limiterPeakOffWarn(v1(pk))
          : ohms != null && rms != null
          ? l10n.limiterRmsOffWarnPower(
              v1(rms),
              formatNumber(_roundPower(SpeakerLimit.powerAt(rms, ohms)), locale, decimals: 0),
              '$ohms',
            )
          : l10n.limiterRmsOffWarn(v1(rms));
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => DangerDialog(
          key: AppKeys.limiterOffDialog,
          title: l10n.limiterOffTitle(peak ? l10n.limiterPeak : l10n.limiterRms, channelName),
          warning: warning,
          holdText: l10n.limiterOffHold,
          footer: l10n.limiterOffFooter,
        ),
      );
      if (ok != true) return;
    }
    _write(peak ? LimiterTarget(peakBypass: !on) : LimiterTarget(rmsBypass: !on));
  }

  /// "Übernehmen": stores the speaker limit and sets both thresholds
  /// (capped at the amp maximum, which the amp enforces anyway).
  void apply(SpeakerLimit l, ClassMaximum? max) {
    presets.setSpeakerLimit(device.host, output, l);
    final rms = max == null ? l.rmsVrms : math.min(l.rmsVrms, max.rmsVolts);
    final peak = max == null ? l.peakVp : math.min(l.peakVp, max.peakVolts);
    _write(LimiterTarget(rmsThresholdVrms: rms, peakThresholdVp: peak));
  }

  /// Field with the read-back value of a limiter parameter.
  Widget field(
    BuildContext context,
    Key key,
    String label,
    ParameterKind kind,
    ValueRange range,
    String unit,
    void Function(double v) onSubmit, {
    int decimals = 0,
    bool enabled = true,
    double? dragStep,
  }) {
    final l10n = context.l10n;
    return SizedBox(
      width: 140,
      child: SyncParameterField(
        key: key,
        label: label,
        semanticLabel: l10n.channelField(channelName, label),
        showLabel: false,
        value: _d(kind),
        state: device.stateOf(_p(kind)),
        unit: unit,
        decimals: decimals,
        min: range.min,
        max: range.max,
        dragStep: dragStep,
        enabled: _can && enabled,
        onSubmitted: onSubmit,
      ),
    );
  }

  /// `⚠ Amp hält 50, gesendet 40  [Erneut senden]` for a deviating value.
  /// Offline it shows "vorbereitet, noch nicht gesendet" instead.
  Widget? deviation(BuildContext context, ParameterKind kind, {int decimals = 0}) {
    if (offline) {
      return _prepared(kind)
          ? PreparedMark(key: AppKeys.fieldPrepared(device.host, output, kind.name))
          : null;
    }
    if (device.stateOf(_p(kind)) != ParameterSyncState.deviating) return null;
    final sent = device.targetOf(_p(kind));
    final held = device.value(_p(kind));
    if (sent is! num || held is! num) return null;
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String f(num x) => formatNumber(x.toDouble(), locale, decimals: decimals);
    return Wrap(
      spacing: AppSpace.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Icon(Icons.warning_amber_rounded, size: 15, color: t.deviating),
        Text(
          l10n.limiterDeviation(f(held), f(sent)),
          style: AppText.label.copyWith(color: t.textSecondary),
        ),
        TextButton(
          key: AppKeys.limiterResend(device.host, output, kind.name),
          onPressed: device.controllable ? () => _write(_targetFor(kind, sent)) : null,
          child: Text(l10n.limiterResend),
        ),
      ],
    );
  }

  static LimiterTarget _targetFor(ParameterKind kind, num v) => switch (kind) {
    ParameterKind.rmsThreshold => LimiterTarget(rmsThresholdVrms: v.toDouble()),
    ParameterKind.rmsAttack => LimiterTarget(rmsAttackMs: v.round()),
    ParameterKind.rmsRelease => LimiterTarget(rmsRelease: v.round()),
    ParameterKind.peakThreshold => LimiterTarget(peakThresholdVp: v.toDouble()),
    ParameterKind.peakHold => LimiterTarget(peakHoldMs: v.round()),
    ParameterKind.peakDecay => LimiterTarget(peakDecayMs: v.round()),
    _ => const LimiterTarget(),
  };
}

/// Watts rounded like a data sheet: to 10 W from 100 W, else to 1 W.
double _roundPower(double w) => w >= 100 ? (w / 10).roundToDouble() * 10 : w.roundToDouble();

/// "rund 40 %": to 5 % from 20 %, else whole percent.
int _roundPercent(double p) => p >= 20 ? (p / 5).round() * 5 : math.max(1, p.round());

/// Scale steps of the threshold sliders: a round step giving four or five
/// marks below the amp maximum (which is labelled on its own).
List<double> _scaleMarks(double max) {
  final step = [
    5.0,
    10.0,
    20.0,
    25.0,
    50.0,
    100.0,
  ].firstWhere((s) => max / s <= 5, orElse: () => 200);
  return [for (var v = 0.0; v < max * 0.86; v += step) v];
}

/// A label column + content row inside a limiter card.
class _Row extends StatelessWidget {
  const _Row({super.key, required this.label, required this.children, this.marker = false});

  final String label;
  final List<Widget> children;

  /// Violet ? after the label (value not yet checked on an amp).
  final bool marker;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Row(
              children: [
                Flexible(
                  child: Text(label, style: AppText.body.copyWith(color: t.textSecondary)),
                ),
                if (marker) ...[const SizedBox(width: 4), const UnconfirmedMarker()],
              ],
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: AppSpace.m,
              runSpacing: AppSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// `an [switch]` in a card's title row.
class _OnSwitch extends StatelessWidget {
  const _OnSwitch({
    required this.switchKey,
    required this.name,
    required this.on,
    required this.state,
    required this.enabled,
    required this.onChanged,
  });

  final Key switchKey;
  final String name;
  final bool? on;
  final ParameterSyncState state;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final word = on == null ? '–' : (on! ? l10n.valueOn : l10n.valueOff);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ParameterStateGlyph(state),
        const SizedBox(width: AppSpace.xs),
        Text(word, style: AppText.body.copyWith(color: on == false ? t.error : t.textSecondary)),
        const SizedBox(width: AppSpace.s),
        PageSwitch(
          key: switchKey,
          name: name,
          value: on,
          state: state,
          enabled: enabled,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _RmsCard extends StatelessWidget {
  const _RmsCard({required this.body});

  final _LimiterBody body;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final b = body;
    final d = b.device;
    final host = d.host;
    final out = b.output;
    final limits = d.limits;
    final bypass = b._b(ParameterKind.rmsBypass);
    final on = bypass == null ? null : !bypass;
    final auto = d.supportsRmsAuto ? b._b(ParameterKind.rmsAuto) : null;
    final autoOn = auto == true;
    final rms = b._d(ParameterKind.rmsThreshold);
    final attack = b._d(ParameterKind.rmsAttack);
    final release = b._d(ParameterKind.rmsRelease);
    final max = d.classMaximum(out)?.rmsVolts ?? limits.thresholdVolts.max;
    final range = ValueRange(
      limits.thresholdVolts.name,
      limits.thresholdVolts.min,
      math.min(max, limits.thresholdVolts.max),
      unit: limits.thresholdVolts.unit,
    );
    final ohms = b._ohms;
    return PageCard(
      title: l10n.limiterRms,
      trailing: _OnSwitch(
        switchKey: AppKeys.limiterRmsActive(host, out),
        name: l10n.channelField(b.channelName, l10n.limiterRms),
        on: on,
        state: d.stateOf(b._p(ParameterKind.rmsBypass)),
        enabled: b._can,
        onChanged: (v) => b.setOn(context, peak: false, on: v),
      ),
      children: [
        // Offline: the changed on/off state is marked under the title.
        ?b.deviation(context, ParameterKind.rmsBypass),
        _Row(
          label: l10n.limiterThresholdVrms,
          children: [
            b.field(
              context,
              AppKeys.limiterRmsThreshold(host, out),
              l10n.limiterRmsThresholdName,
              ParameterKind.rmsThreshold,
              range,
              'Vrms',
              (v) => b.setThreshold(context, peak: false, v: v),
              decimals: 1,
              dragStep: 0.5,
            ),
            if (rms != null && ohms != null)
              Text(
                l10n.limiterPowerAt(
                  formatNumber(_roundPower(SpeakerLimit.powerAt(rms, ohms)), locale, decimals: 0),
                  '$ohms',
                ),
                key: AppKeys.limiterRmsPower(host, out),
                style: AppText.body.copyWith(color: t.textSecondary),
              ),
            ?b.deviation(context, ParameterKind.rmsThreshold, decimals: 1),
          ],
        ),
        _LimitSlider(
          key: AppKeys.limiterRmsSlider(host, out),
          value: rms,
          max: range.max,
          limit: b.limit?.rmsVrms,
          unit: 'Vrms',
          semanticsLabel: l10n.channelField(b.channelName, l10n.limiterRmsThresholdName),
          enabled: b._can,
          onChanged: (v) => b.setThreshold(context, peak: false, v: v),
        ),
        _Row(
          label: l10n.limiterAttack,
          children: [
            b.field(
              context,
              AppKeys.limiterRmsAttack(host, out),
              l10n.limiterAttack,
              ParameterKind.rmsAttack,
              limits.rmsAttackMs,
              'ms',
              (v) => b._write(LimiterTarget(rmsAttackMs: v.round())),
              enabled: !autoOn,
            ),
            ?b.deviation(context, ParameterKind.rmsAttack),
          ],
        ),
        _Row(
          label: l10n.limiterRelease,
          children: [
            b.field(
              context,
              AppKeys.limiterRmsRelease(host, out),
              l10n.limiterRelease,
              ParameterKind.rmsRelease,
              limits.rmsRelease,
              l10n.limiterReleaseUnit,
              (v) => b._write(LimiterTarget(rmsRelease: v.round())),
              enabled: !autoOn,
            ),
            if (attack != null && release != null)
              Text(
                l10n.limiterReleaseMs(formatNumber(attack * release, locale, decimals: 0)),
                style: AppText.body.copyWith(color: t.textSecondary),
              ),
            ?b.deviation(context, ParameterKind.rmsRelease),
          ],
        ),
        if (auto != null)
          _Row(
            label: l10n.limiterAuto,
            children: [
              PageSwitch(
                key: AppKeys.limiterRmsAuto(host, out),
                name: l10n.channelField(b.channelName, l10n.limiterAuto),
                value: auto,
                state: d.stateOf(b._p(ParameterKind.rmsAuto)),
                enabled: b._can,
                onChanged: (v) => b._write(LimiterTarget(rmsAuto: v)),
              ),
              Text(
                l10n.limiterAutoSets(LimiterTarget.autoAttackMs, LimiterTarget.autoRelease),
                key: autoOn ? AppKeys.limiterAutoNote(host, out) : null,
                style: AppText.body.copyWith(color: t.textSecondary),
              ),
            ],
          ),
      ],
    );
  }
}

class _PeakCard extends StatelessWidget {
  const _PeakCard({required this.body});

  final _LimiterBody body;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final b = body;
    final d = b.device;
    final host = d.host;
    final out = b.output;
    final limits = d.limits;
    final bypass = b._b(ParameterKind.peakBypass);
    final on = bypass == null ? null : !bypass;
    final rms = b._d(ParameterKind.rmsThreshold);
    final peak = b._d(ParameterKind.peakThreshold);
    final max = d.classMaximum(out)?.peakVolts ?? limits.thresholdVolts.max;
    final range = ValueRange(
      limits.thresholdVolts.name,
      limits.thresholdVolts.min,
      math.min(max, limits.thresholdVolts.max),
      unit: limits.thresholdVolts.unit,
    );
    final unverified =
        d.stateOf(b._p(ParameterKind.peakThreshold)) == ParameterSyncState.unverified;
    // "= 80 Vrms × 1,41" when the peak threshold follows the RMS threshold.
    final follows =
        rms != null &&
        peak != null &&
        (peak - rms * SpeakerLimit.peakFactor).abs() <= 0.15 + rms * 0.002;
    return PageCard(
      title: l10n.limiterPeak,
      trailing: _OnSwitch(
        switchKey: AppKeys.limiterPeakActive(host, out),
        name: l10n.channelField(b.channelName, l10n.limiterPeak),
        on: on,
        state: d.stateOf(b._p(ParameterKind.peakBypass)),
        enabled: b._can,
        onChanged: (v) => b.setOn(context, peak: true, on: v),
      ),
      children: [
        // Offline: the changed on/off state is marked under the title.
        ?b.deviation(context, ParameterKind.peakBypass),
        _Row(
          label: l10n.limiterThresholdVp,
          children: [
            b.field(
              context,
              AppKeys.limiterPeakThreshold(host, out),
              l10n.limiterPeakThresholdName,
              ParameterKind.peakThreshold,
              range,
              'Vp',
              (v) => b.setThreshold(context, peak: true, v: v),
              decimals: 1,
              dragStep: 0.5,
            ),
            if (follows)
              Text(
                l10n.limiterPeakFromRms(formatNumber(rms, locale, decimals: 1)),
                style: AppText.body.copyWith(color: t.textSecondary),
              ),
            ?b.deviation(context, ParameterKind.peakThreshold, decimals: 1),
          ],
        ),
        _LimitSlider(
          key: AppKeys.limiterPeakSlider(host, out),
          value: peak,
          max: range.max,
          limit: b.limit?.peakVp,
          unit: 'Vp',
          semanticsLabel: l10n.channelField(b.channelName, l10n.limiterPeakThresholdName),
          enabled: b._can,
          onChanged: (v) => b.setThreshold(context, peak: true, v: v),
        ),
        _Row(
          label: l10n.limiterHold,
          marker: true,
          children: [
            b.field(
              context,
              AppKeys.limiterPeakHold(host, out),
              l10n.limiterHold,
              ParameterKind.peakHold,
              limits.peakHoldMs,
              'ms',
              (v) => b._write(LimiterTarget(peakHoldMs: v.round())),
            ),
            ?b.deviation(context, ParameterKind.peakHold),
          ],
        ),
        _Row(
          label: l10n.limiterDecay,
          marker: true,
          children: [
            b.field(
              context,
              AppKeys.limiterPeakDecay(host, out),
              l10n.limiterDecay,
              ParameterKind.peakDecay,
              limits.peakDecayMs,
              'ms',
              (v) => b._write(LimiterTarget(peakDecayMs: v.round())),
            ),
            ?b.deviation(context, ParameterKind.peakDecay),
          ],
        ),
        if (unverified && !b.offline)
          _Row(
            key: AppKeys.peakUnverified(host, out),
            label: l10n.limiterInDsp,
            children: [
              Tooltip(
                message: l10n.peakUnverifiedText,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.help_outline, size: 16, color: t.unverified),
                    const SizedBox(width: AppSpace.xs),
                    Text(
                      l10n.limiterNotAssigned,
                      style: AppText.body.copyWith(color: t.textPrimary),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                key: AppKeys.peakWriteAgain(host, out),
                onPressed: d.controllable ? () => b.fleet.refreshPeakThreshold(host, out) : null,
                child: Text(l10n.peakWriteAgain),
              ),
              OutlinedButton(
                key: AppKeys.peakMeasured(host, out),
                onPressed: () => b.fleet.dismissPeakUnverified(host, out),
                child: Text(l10n.peakMeasured),
              ),
            ],
          ),
      ],
    );
  }
}

/// Threshold slider 0 … amp maximum with the speaker limit: a white mark
/// labelled "Lautsprecher", a red zone above it, and a short stop at the
/// mark while dragging up. Reports the value on release; the page decides
/// whether to ask.
class _LimitSlider extends StatefulWidget {
  const _LimitSlider({
    super.key,
    required this.value,
    required this.max,
    required this.limit,
    required this.unit,
    required this.semanticsLabel,
    required this.enabled,
    required this.onChanged,
  });

  final double? value;
  final double max;
  final double? limit;
  final String unit;
  final String semanticsLabel;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  State<_LimitSlider> createState() => _LimitSliderState();
}

class _LimitSliderState extends State<_LimitSlider> {
  static const double _inset = 10;
  static const double _top = 16;
  static const double _step = 0.5;
  double? _drag;
  double? _start;

  double _snap(double v) => ((v / _step).round() * _step).clamp(0, widget.max);
  double _pos(double v) => (v / widget.max).clamp(0.0, 1.0);

  /// The thumb stops at the limit until the drag goes 4 % of the range past
  /// it (DECISIONS 4f: "Slider stops briefly at marker").
  double _sticky(double v) {
    final lim = widget.limit;
    final from = _start ?? widget.value ?? 0;
    if (lim == null || from > lim) return v;
    return v > lim && v < lim + widget.max * 0.04 ? lim : v;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final w = widget;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final usable = w.enabled && w.value != null;
    final shown = _drag ?? w.value;
    final lim = w.limit != null && w.limit! < w.max ? w.limit : null;
    final marks = _scaleMarks(w.max);
    String mark(double v) => formatNumber(v, locale, decimals: 0);
    return Semantics(
      label: w.semanticsLabel,
      value: [
        shown == null ? '–' : '${formatNumber(shown, locale, decimals: 1)} ${w.unit}',
        if (lim != null)
          l10n.limiterLimitSemantics('${formatNumber(lim, locale, decimals: 1)} ${w.unit}'),
      ].join(', '),
      excludeSemantics: true,
      slider: true,
      child: SizedBox(
        height: _top + 40,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth;
            final track = width - 2 * _inset;
            double x(double v) => _inset + _pos(v) * track;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Own background track: grey, red above the limit.
                Positioned(
                  left: _inset,
                  right: _inset,
                  top: _top + 13 - 1.5,
                  height: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.borderHairline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (lim != null) ...[
                  Positioned(
                    left: x(lim),
                    right: _inset,
                    top: _top + 13 - 1.5,
                    height: 3,
                    child: Container(color: t.error.withValues(alpha: 0.75)),
                  ),
                  Positioned(
                    left: x(lim) - 50,
                    width: 100,
                    top: 0,
                    child: Text(
                      l10n.limiterLimitMark,
                      textAlign: TextAlign.center,
                      style: AppText.label.copyWith(fontSize: 10, color: t.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.visible,
                      softWrap: false,
                    ),
                  ),
                  Positioned(
                    left: x(lim) - 1,
                    width: 2,
                    top: _top + 3,
                    height: 20,
                    child: Container(color: t.textPrimary),
                  ),
                ],
                Positioned(
                  left: 0,
                  right: 0,
                  top: _top,
                  height: 26,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      activeTrackColor: t.accent,
                      inactiveTrackColor: Colors.transparent,
                      disabledInactiveTrackColor: Colors.transparent,
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                      padding: const EdgeInsets.symmetric(horizontal: _inset),
                    ),
                    child: Slider(
                      value: _pos(shown ?? 0),
                      onChangeStart: usable ? (_) => _start = w.value : null,
                      onChanged: usable
                          ? (p) => setState(() => _drag = _sticky(_snap(p * w.max)))
                          : null,
                      onChangeEnd: usable
                          ? (p) {
                              final v = _sticky(_snap(p * w.max));
                              setState(() {
                                _drag = null;
                                _start = null;
                              });
                              if (v != w.value) w.onChanged(v);
                            }
                          : null,
                    ),
                  ),
                ),
                for (final m in marks)
                  Positioned(
                    top: _top + 26,
                    left: x(m) - 24,
                    width: 48,
                    child: Text(
                      mark(m),
                      textAlign: TextAlign.center,
                      style: AppText.label.copyWith(
                        fontSize: 10,
                        color: t.textTertiary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                    ),
                  ),
                Positioned(
                  top: _top + 26,
                  right: 0,
                  child: Text(
                    l10n.limiterScaleMax(mark(w.max), w.unit),
                    style: AppText.label.copyWith(
                      fontSize: 10,
                      color: t.textTertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// `Pegelreduktion  [bar with 0 … −24 dB scale]  ⚠ −1,7 dB · greift ein`
/// from the live values.
class _ReductionScale extends StatelessWidget {
  const _ReductionScale({required this.device, required this.output});

  final FleetDevice device;
  final int output;

  static const double _full = -24;
  static const List<double> _marks = [0, -3, -6, -9, -12, -18, -24];

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final touch = TouchLayout.of(context);
    return ListenableBuilder(
      listenable: device.telemetryListenable,
      builder: (context, _) {
        final channels = device.telemetry?.channels;
        final gr = channels == null || channels.length <= output
            ? null
            : channels[output].limiterReductionDb;
        final active = gr != null && gr < LimiterReductionBar.activeBelowDb;
        final value = gr == null ? '–' : formatNumber(gr, locale, decimals: 1);
        final status = active ? l10n.limiterGrActive(value) : l10n.limiterGrIdle(value);
        final fraction = gr == null ? 0.0 : (gr / _full).clamp(0.0, 1.0);
        String m(double v) => v == 0 ? '0' : '−${formatNumber(-v, locale, decimals: 0)}';
        final bar = LayoutBuilder(
          builder: (context, box) => SizedBox(
            height: 30,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 2,
                  height: 8,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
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
                for (final v in _marks)
                  Positioned(
                    top: 14,
                    left: v == 0 ? 0 : (v / _full) * box.maxWidth - (v == _full ? 48 : 24),
                    width: 48,
                    child: Text(
                      v == _full ? '${m(v)} dB' : m(v),
                      textAlign: v == 0
                          ? TextAlign.left
                          : (v == _full ? TextAlign.right : TextAlign.center),
                      style: AppText.label.copyWith(
                        fontSize: 10,
                        color: t.textTertiary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                    ),
                  ),
              ],
            ),
          ),
        );
        final statusRow = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (active) ...[
              Icon(Icons.warning_amber_rounded, size: 16, color: t.deviating),
              const SizedBox(width: AppSpace.xs),
            ],
            Flexible(
              child: Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  color: active ? t.textPrimary : t.textTertiary,
                  fontWeight: active ? FontWeight.w600 : null,
                ),
              ),
            ),
          ],
        );
        return Semantics(
          label: l10n.limiterReductionSemantics(
            '$value dB',
            active ? l10n.limiting : l10n.notLimiting,
          ),
          excludeSemantics: true,
          child: Row(
            key: AppKeys.limiterGr(device.host, output),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: touch ? 130 : 150,
                child: Text(
                  l10n.limiterReduction,
                  style: AppText.body.copyWith(color: t.textSecondary),
                ),
              ),
              Expanded(child: bar),
              const SizedBox(width: AppSpace.l),
              SizedBox(width: touch ? 190 : 230, child: statusRow),
            ],
          ),
        );
      },
    );
  }
}

/// "Aus Lautsprecher-Daten berechnen": power handling, rating, impedance
/// -> Vrms, Vp; "Übernehmen" sets both thresholds and the speaker limit.
class _Calculator extends StatefulWidget {
  const _Calculator({required this.body, required this.maximum});

  final _LimiterBody body;
  final ClassMaximum? maximum;

  @override
  State<_Calculator> createState() => _CalculatorState();
}

class _CalculatorState extends State<_Calculator> {
  late final TextEditingController _watts;
  PowerRating _rating = PowerRating.continuous;
  int _ohms = 8;

  @override
  void initState() {
    super.initState();
    final l = widget.body.limit;
    _watts = TextEditingController(text: l?.watts == null ? '' : l!.watts!.round().toString());
    _rating = l?.rating ?? PowerRating.continuous;
    _ohms = l?.ohms ?? widget.body._ohms ?? 8;
  }

  @override
  void dispose() {
    _watts.dispose();
    super.dispose();
  }

  double? get _w {
    final v = double.tryParse(_watts.text.trim().replaceAll(',', '.'));
    return v == null || !v.isFinite || v <= 0 || v > 100000 ? null : v;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final b = widget.body;
    final host = b.device.host;
    final out = b.output;
    final w = _w;
    final result = w == null ? null : SpeakerLimit.fromPower(w, _ohms, _rating);
    final max = widget.maximum;
    final above = result != null && max != null && result.rmsVrms > max.rmsVolts;
    String v1(double x) => formatNumber(x, locale, decimals: 1);
    final rmsText = result == null ? '–' : v1(result.rmsVrms);
    final peakText = result == null ? '–' : v1(result.peakVp);
    final valueStyle = AppText.value.copyWith(
      color: above ? t.deviating : t.textPrimary,
      fontWeight: FontWeight.w600,
      fontSize: 16,
    );
    final unitStyle = AppText.body.copyWith(color: t.textSecondary);

    final inputs = Wrap(
      spacing: AppSpace.l,
      runSpacing: AppSpace.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.limiterCalcPower, style: AppText.body.copyWith(color: t.textSecondary)),
            const SizedBox(width: AppSpace.m),
            SizedBox(
              width: 110,
              child: TextField(
                key: AppKeys.limiterCalcPower(host, out),
                controller: _watts,
                enabled: b._can,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.right,
                style: AppText.value.copyWith(color: t.textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  suffixText: 'W',
                  hintText: '–',
                  labelText: null,
                  semanticCounterText: l10n.limiterCalcPower,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        ChoiceSegments<PowerRating>(
          label: l10n.limiterCalcPower,
          enabled: b._can,
          value: _rating,
          segments: [
            ChoiceSegment(
              PowerRating.continuous,
              l10n.limiterRatingContinuous,
              key: AppKeys.limiterCalcRating('continuous'),
            ),
            ChoiceSegment(
              PowerRating.program,
              l10n.limiterRatingProgram,
              key: AppKeys.limiterCalcRating('program'),
            ),
            ChoiceSegment(
              PowerRating.peak,
              l10n.limiterRatingPeak,
              key: AppKeys.limiterCalcRating('peak'),
            ),
          ],
          onChanged: (r) => setState(() => _rating = r),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.limiterCalcImpedance, style: AppText.body.copyWith(color: t.textSecondary)),
            const SizedBox(width: AppSpace.m),
            ChoiceSegments<int>(
              label: l10n.limiterCalcImpedance,
              enabled: b._can,
              value: _ohms,
              segments: [
                for (final o in SpeakerLimit.impedances)
                  ChoiceSegment(o, '$o Ω', key: AppKeys.limiterCalcOhms(o)),
              ],
              onChanged: (o) => setState(() => _ohms = o),
            ),
          ],
        ),
      ],
    );

    final outcome = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: l10n.limiterCalcSemantics(rmsText, peakText),
          excludeSemantics: true,
          child: Row(
            key: AppKeys.limiterCalcResult(host, out),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(rmsText, style: valueStyle),
              const SizedBox(width: 4),
              Text('Vrms', style: unitStyle),
              const SizedBox(width: AppSpace.m),
              Text(peakText, style: valueStyle),
              const SizedBox(width: 4),
              Text('Vp', style: unitStyle),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.m),
        FilledButton(
          key: AppKeys.limiterCalcApply(host, out),
          onPressed: result != null && b._can && b.device.controllable
              ? () => b.apply(result, max)
              : null,
          child: Text(l10n.limiterCalcApply),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.borderHairline),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpace.m,
            runSpacing: AppSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.limiterCalcTitle,
                  style: AppText.cardHeader.copyWith(color: t.textPrimary),
                ),
              ),
              Text(l10n.limiterCalcFormula, style: AppText.label.copyWith(color: t.textTertiary)),
            ],
          ),
          const SizedBox(height: AppSpace.m),
          LayoutBuilder(
            builder: (context, box) => box.maxWidth < 1100
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      inputs,
                      const SizedBox(height: AppSpace.m),
                      outcome,
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: inputs),
                      outcome,
                    ],
                  ),
          ),
          const SizedBox(height: AppSpace.s),
          Text(l10n.limiterCalcNote, style: AppText.label.copyWith(color: t.textSecondary)),
          if (_rating != PowerRating.continuous)
            Text(l10n.limiterCalcRatingNote, style: AppText.label.copyWith(color: t.textSecondary)),
          if (above)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.xs),
              child: Text(
                l10n.limiterCalcAboveMax(
                  formatNumber(max.rmsVolts, locale, decimals: 1),
                  formatNumber(max.peakVolts, locale, decimals: 1),
                ),
                key: AppKeys.limiterCalcAboveMax(host, out),
                style: AppText.label.copyWith(color: t.deviating),
              ),
            ),
        ],
      ),
    );
  }
}
