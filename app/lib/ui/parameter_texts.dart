import 'package:material_ui/material_ui.dart';

import '../app/fleet.dart';
import '../core/core.dart';
import 'l10n_ext.dart';
import 'widgets/eq/eq_editor.dart' show EqTexts;
import 'widgets/group_widgets.dart' show formatOffset;

/// Words for a single changed value (scene recall "Einzelwerte",
/// DECISIONS 8): `Top L · PEQ 2` and `−3,5 dB`. Parameters the user does
/// not set on a page of their own (internal fields, names) have no text:
/// [parameterLabel] returns null and callers count them as "weitere".
String? parameterLabel(BuildContext context, FleetDevice? device, DeviceParameter p) {
  final l10n = context.l10n;
  final what = switch (p.kind) {
    ParameterKind.volume => l10n.pvLevel,
    ParameterKind.mute => l10n.pvMute,
    ParameterKind.delay => l10n.pvDelay,
    ParameterKind.filterBand => switch (p.index) {
      highPassSlot => l10n.pvHighPass,
      lowPassSlot => l10n.pvLowPass,
      final i? => l10n.pvPeq(i),
      null => null,
    },
    ParameterKind.matrixGain || ParameterKind.matrixMute => l10n.pvMatrix((p.index ?? 0) + 1),
    ParameterKind.rmsThreshold || ParameterKind.rmsBypass => l10n.pvRmsLimiter,
    ParameterKind.peakThreshold || ParameterKind.peakBypass => l10n.pvPeakLimiter,
    ParameterKind.polarity => l10n.pvPolarity,
    ParameterKind.noiseGate => l10n.pvGate,
    _ => null,
  };
  if (what == null) return null;
  return [?channelLabel(context, device, p), what].join(' · ');
}

/// `Top L` (the output's speaker name) or `Aus 2` / `In 1`.
String? channelLabel(BuildContext context, FleetDevice? device, DeviceParameter p) {
  final ch = p.channel;
  if (ch == null) return null;
  final io = p.io ?? ChannelIo.output;
  if (io == ChannelIo.output) {
    final name = device?.speakerName(ch)?.trim();
    if (name != null && name.isNotEmpty) return name;
  }
  return context.l10n.channel(io, ch);
}

/// The value of [p] in words: `−3,5 dB`, `42,0 ms`, `80,0 Vrms`, `stumm`,
/// `an` / `aus`. A filter band names what differs from [other] (switched,
/// gain, frequency, Q or type).
String parameterValueText(BuildContext context, DeviceParameter p, Object value, {Object? other}) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  String n(num v, [int d = 1]) => formatNumber(v.toDouble(), locale, decimals: d);
  return switch ((p.kind, value)) {
    (ParameterKind.volume || ParameterKind.matrixGain, final num v) =>
      '${formatOffset(context, v.toDouble())} dB',
    (ParameterKind.mute, final bool v) => v ? l10n.sceneGroupMuted : l10n.sceneGroupUnmuted,
    (ParameterKind.matrixMute, final bool v) => v ? l10n.valueOff : l10n.valueOn,
    (ParameterKind.delay, final num v) => '${n(v, 2)} ms',
    (ParameterKind.rmsThreshold, final num v) => '${n(v)} Vrms',
    (ParameterKind.peakThreshold, final num v) => '${n(v)} Vp',
    // Bypass on = limiter off.
    (ParameterKind.rmsBypass || ParameterKind.peakBypass, final bool v) =>
      v ? l10n.valueOff : l10n.valueOn,
    (ParameterKind.polarity, final bool v) => v ? l10n.pvInverted : l10n.pvNormal,
    (ParameterKind.noiseGate, final bool v) => v ? l10n.valueOn : l10n.valueOff,
    (ParameterKind.filterBand, final FilterBand b) => _bandText(context, p, b, other),
    (_, final bool v) => v ? l10n.valueOn : l10n.valueOff,
    (_, final num v) => n(v),
    _ => '$value',
  };
}

String _bandText(BuildContext context, DeviceParameter p, FilterBand b, Object? other) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  if (!b.enabled) return l10n.valueOff;
  final o = other is FilterBand ? other : null;
  final hz = b.freqHz >= 1000
      ? '${formatNumber(b.freqHz / 1000, locale, decimals: 2)} kHz'
      : '${formatNumber(b.freqHz, locale, decimals: 0)} Hz';
  final gain = '${formatOffset(context, b.gainDb)} dB';
  final type = l10n.bandType(p.index ?? 1, b.type);
  if (o == null || !o.enabled) return [type, hz, if (p.index != highPassSlot) gain].join(' · ');
  if (o.type != b.type) return type;
  if ((o.gainDb - b.gainDb).abs() >= 0.05) return gain;
  if ((o.freqHz - b.freqHz).abs() >= 0.5) return hz;
  return 'Q ${formatNumber(b.q, locale, decimals: 2)}';
}
