import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../screens/channel_workspace_screen.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'dynamics_panels.dart' show LimiterReductionBar;
import 'inspector.dart' show MuteSquare, PolaritySegments;
import 'level_fader.dart';
import 'operate_gate.dart';
import 'state_badges.dart' show StatusIcon, StatusLevel, statusLook;
import 'sync_parameter_field.dart';

/// Speed of sound for the delay in metres (20 °C), as in the inspector.
const double _soundMs = 0.343;

/// The channel bar of an amp page (design v4: the inspector is only on the
/// overview; amp pages show the channel's own values in one line under the
/// channel selector). Level field + fader with scale + M, delay in ms and
/// m; outputs add polarity and the live values, inputs the input meter.
class ChannelBar extends StatelessWidget {
  const ChannelBar({
    super.key,
    required this.fleet,
    required this.device,
    required this.channel,
    this.offline = false,
    this.trailing,
  });

  final Fleet fleet;
  final FleetDevice device;
  final WorkspaceChannel channel;

  /// Right of the live values (outputs: the speaker preset).
  final Widget? trailing;

  /// Offline mode: the stand-in has no live values ("nicht verbunden",
  /// design v4 11).
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = device.host;
    final ch = channel.index;
    final io = channel.io;
    final number = l10n.channel(io, ch);
    final limits = device.limits;
    final volP = DeviceParameter.volume(ch, io);
    final muteP = DeviceParameter.mute(ch, io);
    final delayP = DeviceParameter.delay(ch, io);
    final volume = device.volume(ch, io);
    final delay = device.delay(ch, io);
    final levelLabel = channel.isInput ? l10n.inputLevel : l10n.outputLevel;
    final labelStyle = AppText.body.copyWith(color: t.textSecondary);

    final level = OperateAllowed(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(levelLabel, style: labelStyle),
          const SizedBox(width: AppSpace.s),
          SyncParameterField(
            key: AppKeys.channelVolume(host, channel.id),
            label: levelLabel,
            semanticLabel: l10n.channelField(number, l10n.fieldLevel),
            showLabel: false,
            value: volume,
            state: device.stateOf(volP),
            unit: 'dB',
            min: limits.volumeDb.min,
            max: limits.volumeDb.max,
            dragStep: 0.5,
            enabled: device.canWrite(volP),
            onSubmitted: (v) => fleet.setParameter(host, volP, v),
          ),
          const SizedBox(width: AppSpace.s),
          LevelFader(
            key: AppKeys.channelFader(host, channel.id),
            value: volume,
            min: limits.volumeDb.min,
            max: limits.volumeDb.max,
            width: 220,
            semanticsLabel: l10n.faderSemantics(number),
            enabled: device.canWrite(volP),
            onChanged: (v) => fleet.setParameter(host, volP, v),
          ),
          const SizedBox(width: AppSpace.s),
          MuteSquare(
            key: AppKeys.channelMute(host, channel.id),
            label: l10n.channelField(number, l10n.fieldMute),
            value: device.muted(ch, io),
            state: device.stateOf(muteP),
            enabled: device.canWrite(muteP),
            onChanged: (v) => fleet.setParameter(host, muteP, v),
          ),
        ],
      ),
    );

    final delayRange = limits.delayMs(input: channel.isInput);
    final canDelay = device.canWrite(delayP);
    final delayGroup = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.fieldDelay, style: labelStyle),
        const SizedBox(width: AppSpace.s),
        SyncParameterField(
          key: AppKeys.channelDelay(host, channel.id),
          label: l10n.fieldDelay,
          semanticLabel: l10n.channelField(number, l10n.fieldDelay),
          showLabel: false,
          value: delay,
          state: device.stateOf(delayP),
          unit: 'ms',
          decimals: 2,
          min: delayRange.min,
          max: delayRange.max,
          dragStep: 0.1,
          enabled: canDelay,
          onSubmitted: (v) => fleet.setParameter(host, delayP, v),
        ),
        const SizedBox(width: AppSpace.xs),
        // The same delay as a distance (20 °C); typing metres writes ms.
        SyncParameterField(
          key: AppKeys.channelDelayMetres(host, channel.id),
          label: l10n.fieldDelay,
          semanticLabel: l10n.channelDelayMetres(number),
          showLabel: false,
          value: delay == null ? null : delay * _soundMs,
          state: device.stateOf(delayP),
          unit: 'm',
          decimals: 2,
          min: delayRange.min * _soundMs,
          max: delayRange.max * _soundMs,
          dragStep: 0.05,
          enabled: canDelay,
          onSubmitted: (m) => fleet.setParameter(
            host,
            delayP,
            (m / _soundMs).clamp(delayRange.min, delayRange.max),
          ),
        ),
      ],
    );

    final polarity = channel.isInput
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.fieldPolarity, style: labelStyle),
              const SizedBox(width: AppSpace.s),
              PolaritySegments(
                key: AppKeys.polarity(host, ch),
                label: l10n.channelField(number, l10n.fieldPolarity),
                value: device.value(DeviceParameter.polarity(ch)) as bool?,
                state: device.stateOf(DeviceParameter.polarity(ch)),
                enabled: device.canWrite(DeviceParameter.polarity(ch)),
                onChanged: (v) => fleet.setParameter(host, DeviceParameter.polarity(ch), v),
              ),
            ],
          );

    // Rebuilt per heartbeat of this amp only.
    final live = offline
        ? Row(
            key: AppKeys.channelBarLive(device.host, ch),
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusIcon(statusLook(StatusLevel.offline, t), size: 12),
              const SizedBox(width: AppSpace.xs + 2),
              Text(l10n.channelBarNotConnected, style: labelStyle),
            ],
          )
        : ListenableBuilder(
            listenable: device.telemetryListenable,
            builder: (context, _) {
              final channels = device.telemetry?.channels;
              final tel = channels == null || channels.length != 4 ? null : channels[ch];
              final fresh =
                  device.state?.telemetry == TelemetryFreshness.fresh &&
                  device.health != FleetHealth.offline;
              return channel.isInput
                  ? _InputMeter(device: device, channel: ch, tel: tel, fresh: fresh)
                  : _LiveValues(device: device, channel: ch, tel: tel, fresh: fresh);
            },
          );

    final second = trailing == null
        ? live
        : SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.m,
              runSpacing: AppSpace.xs,
              children: [live, trailing!],
            ),
          );

    Widget divider() => Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: AppSpace.m),
      color: t.borderHairline,
    );

    return Container(
      key: AppKeys.channelBar(host, channel.id),
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: t.borderHairline),
          bottom: BorderSide(color: t.borderHairline),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final controls = [
            level,
            divider(),
            delayGroup,
            if (polarity != null) ...[divider(), polarity],
          ];
          // Wide: one line, live values on the right. Narrow: the live
          // values wrap under the controls.
          // Controls left, live values right; when both do not fit on one
          // line (the level fader is wide), the live values wrap under them
          // instead of overflowing.
          if (box.maxWidth >= 1180) {
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.m,
              runSpacing: AppSpace.s,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: controls),
                second,
              ],
            );
          }
          return Wrap(
            spacing: AppSpace.l,
            runSpacing: TouchLayout.of(context) ? AppSpace.s : 0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [level]),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  delayGroup,
                  if (polarity != null) ...[divider(), polarity],
                ],
              ),
              second,
            ],
          );
        },
      ),
    );
  }
}

/// `Eingang ? [meter dBFS] [clip] −18 dB` (DECISIONS 3a): the amp's input
/// level from the heartbeat (20·log10 of the linear value, as the vendor
/// software shows it) and, on firmware 1.19, its input clip flag. Both are
/// not yet checked on an amp: violet `?`.
class _InputMeter extends StatelessWidget {
  const _InputMeter({
    required this.device,
    required this.channel,
    required this.tel,
    required this.fresh,
  });

  final FleetDevice device;
  final int channel;
  final ChannelTelemetry? tel;
  final bool fresh;

  /// Shown range of the meter.
  static const double floorDb = -48;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final lin = fresh ? tel?.signalLevel : null;
    final db = lin == null || lin <= 0 ? null : 20 * math.log(lin) / math.ln10;
    final clip = fresh && (tel?.inputClip ?? false);
    final valueText = db == null
        ? '–'
        : db < floorDb
        ? '< ${formatNumber(floorDb, locale, decimals: 0)} dB'
        : '${formatNumber(db, locale, decimals: 0)} dB';
    return Semantics(
      label: l10n.inputMeterSemantics(valueText, clip ? l10n.inputClipOn : ''),
      excludeSemantics: true,
      child: Row(
        key: AppKeys.inputMeter(device.host, channel),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.inputMeterLabel, style: AppText.body.copyWith(color: t.textSecondary)),
          const SizedBox(width: 4),
          Tooltip(
            message: l10n.inputMeterHint,
            child: Icon(Icons.help_outline, size: 15, color: t.unverified),
          ),
          const SizedBox(width: AppSpace.s),
          SizedBox(
            width: 220,
            height: 30,
            child: CustomPaint(
              painter: _DbMeterPainter(
                db: db,
                floor: floorDb,
                clip: clip,
                stale: !fresh,
                fill: t.ok,
                warn: t.deviating,
                error: t.error,
                track: t.bgWell,
                edge: t.borderHairline,
                text: t.textTertiary,
                textStyle: AppText.label.copyWith(fontSize: 10, color: t.textTertiary),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.m),
          SizedBox(
            width: 64,
            child: Text(
              valueText,
              textAlign: TextAlign.right,
              style: AppText.value.copyWith(
                color: fresh ? t.textPrimary : t.offline,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal dB meter `floor..0` with a labelled scale (`dBFS −24 −12 0`)
/// and a clip box after 0.
class _DbMeterPainter extends CustomPainter {
  _DbMeterPainter({
    required this.db,
    required this.floor,
    required this.clip,
    required this.stale,
    required this.fill,
    required this.warn,
    required this.error,
    required this.track,
    required this.edge,
    required this.text,
    required this.textStyle,
  });

  final double? db;
  final double floor;
  final bool clip;
  final bool stale;
  final Color fill;
  final Color warn;
  final Color error;
  final Color track;
  final Color edge;
  final Color text;
  final TextStyle textStyle;

  static const double barH = 7;
  static const double clipW = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final barW = size.width - clipW - 4;
    final bar = Rect.fromLTWH(0, 2, barW, barH);
    canvas.drawRect(bar, Paint()..color = track);
    canvas.drawRect(
      bar,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke,
    );
    double xOf(double d) => ((d - floor) / -floor).clamp(0.0, 1.0) * barW;
    final v = db;
    if (v != null && !stale) {
      final x = xOf(v);
      final warnX = xOf(-6);
      canvas.drawRect(Rect.fromLTWH(0, 2, math.min(x, warnX), barH), Paint()..color = fill);
      if (x > warnX) {
        canvas.drawRect(Rect.fromLTWH(warnX, 2, x - warnX, barH), Paint()..color = warn);
      }
    }
    // Clip box: filled red while the amp reports input clip.
    final box = Rect.fromLTWH(barW + 4, 2, clipW, barH);
    canvas.drawRect(box, Paint()..color = clip ? error : track);
    canvas.drawRect(
      box,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke,
    );
    // Scale: unit at the left end, marks at −24, −12, 0.
    void label(String s, double x, {bool left = false}) {
      final tp = TextPainter(
        text: TextSpan(text: s, style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = left ? x : (x - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(dx, barH + 6));
    }

    label('dBFS', 0, left: true);
    for (final m in const [-24.0, -12.0, 0.0]) {
      final x = xOf(m);
      canvas.drawLine(Offset(x, 2), Offset(x, 2 + barH), Paint()..color = edge);
      label(levelMarkText(m), x);
    }
  }

  @override
  bool shouldRepaint(_DbMeterPainter old) =>
      old.db != db || old.clip != clip || old.stale != stale || old.fill != fill;
}

/// `Vp 24,0 V · 1,2 A · 37 °C ? · GR 0,0 dB` of one output (the inspector's
/// live values, in one line).
class _LiveValues extends StatelessWidget {
  const _LiveValues({
    required this.device,
    required this.channel,
    required this.tel,
    required this.fresh,
  });

  final FleetDevice device;
  final int channel;
  final ChannelTelemetry? tel;
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(double? v, String unit, {int d = 1}) =>
        v == null || !fresh ? '–' : '${formatNumber(v, locale, decimals: d)} $unit';
    final cells = <(String, String, String?)>[
      (l10n.colVpk, n(tel?.outputVoltage, 'V'), null),
      (l10n.colAmps, n(tel?.outputCurrent, 'A'), null),
      (l10n.colTemp, n(tel?.temperature, '°C', d: 0), l10n.tempUnitHint),
      (l10n.colGr, n(tel?.limiterReductionDb, 'dB'), null),
    ];
    final color = fresh ? t.textPrimary : t.offline;
    final gr = fresh ? tel?.limiterReductionDb : null;
    final limiting = (gr ?? 0) < LimiterReductionBar.activeBelowDb;
    return Row(
      key: AppKeys.channelBarLive(device.host, channel),
      mainAxisSize: MainAxisSize.min,
      children: [
        // The limiter is acting: orange glyph + word before the values.
        if (limiting) ...[
          Semantics(
            label: l10n.limiterReducing(n(gr, 'dB')),
            excludeSemantics: true,
            child: Row(
              key: AppKeys.channelBarLimiting(device.host, channel),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.compress_rounded, size: 15, color: t.deviating),
                const SizedBox(width: 4),
                Text(
                  l10n.limiting,
                  style: AppText.label.copyWith(color: t.deviating, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.l),
        ],
        for (final (i, (label, value, hint)) in cells.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpace.l),
          Semantics(
            label: hint == null ? '$label, $value' : '$label, $value, $hint',
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: AppText.label.copyWith(color: t.textTertiary)),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: AppText.value.copyWith(
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (hint != null) ...[
                  const SizedBox(width: 2),
                  Tooltip(
                    message: hint,
                    child: Icon(Icons.help_outline, size: 13, color: t.unverified),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
