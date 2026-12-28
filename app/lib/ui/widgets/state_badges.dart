import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';

/// Glyph and colour of a state (design v4 status system, sheet ds1: every
/// level has shape + colour + text, never colour alone).
@immutable
class StateLook {
  const StateLook(this.icon, this.color);
  final IconData icon;
  final Color color;

  /// The small ok dot is drawn smaller than the outlined glyphs, so both
  /// look the same weight.
  double sizeFor(double size) => icon == Icons.circle ? size * 0.6 : size;
}

/// The eight status levels of design v4. Normal is grey and calm; colour
/// appears only on a deviation.
enum StatusLevel {
  /// In order: small green dot.
  ok,

  /// Hint: info glyph, no hue; explains, asks for nothing.
  info,

  /// Sending: three dots, no hue; gone after the read-back.
  sending,

  /// Warning: orange triangle; needs attention.
  warning,

  /// Error: red filled circle; something does not work.
  error,

  /// Muted: red filled M (drawn by the M button, glyph here for lists).
  muted,

  /// Offline: grey ring, values greyed.
  offline,

  /// Not yet verified on an amp: small violet question mark.
  unverified,
}

StateLook statusLook(StatusLevel l, AppTokens t) => switch (l) {
  StatusLevel.ok => StateLook(Icons.circle, t.ok),
  StatusLevel.info => StateLook(Icons.info_outline, t.textSecondary),
  StatusLevel.sending => StateLook(Icons.more_horiz, t.textSecondary),
  StatusLevel.warning => StateLook(Icons.warning_amber_rounded, t.deviating),
  StatusLevel.error => StateLook(Icons.error, t.error),
  StatusLevel.muted => StateLook(Icons.volume_off, t.mute),
  StatusLevel.offline => StateLook(Icons.radio_button_unchecked, t.textTertiary),
  StatusLevel.unverified => StateLook(Icons.help_outline, t.unverified),
};

StateLook healthLook(FleetHealth h, AppTokens t) => switch (h) {
  FleetHealth.inSync => statusLook(StatusLevel.ok, t),
  FleetHealth.sending => statusLook(StatusLevel.sending, t),
  FleetHealth.deviating => statusLook(StatusLevel.warning, t),
  FleetHealth.error => statusLook(StatusLevel.error, t),
  FleetHealth.locked => StateLook(Icons.lock_outline, t.textSecondary),
  // Own glyphs in the colour of their level, so the icon-only badge (side
  // bar) still tells them apart.
  FleetHealth.telemetryStale => StateLook(
    Icons.signal_cellular_connected_no_internet_0_bar,
    t.textTertiary,
  ),
  FleetHealth.offline => statusLook(StatusLevel.offline, t),
  FleetHealth.connecting => StateLook(Icons.hourglass_empty, t.textSecondary),
  FleetHealth.noAnswer => StateLook(Icons.portable_wifi_off, t.deviating),
  FleetHealth.unsupported => StateLook(Icons.block, t.deviating),
};

StateLook parameterLook(ParameterSyncState s, AppTokens t) => switch (s) {
  ParameterSyncState.unknown => statusLook(StatusLevel.sending, t),
  ParameterSyncState.confirmed => StateLook(Icons.check, t.textSecondary),
  ParameterSyncState.sending => statusLook(StatusLevel.sending, t),
  ParameterSyncState.deviating => statusLook(StatusLevel.warning, t),
  ParameterSyncState.unverified => statusLook(StatusLevel.unverified, t),
  ParameterSyncState.changedOnDevice => statusLook(StatusLevel.info, t),
};

StateLook channelLook(ChannelStatus s, AppTokens t) => switch (s.severity) {
  StatusSeverity.error => statusLook(StatusLevel.error, t),
  StatusSeverity.warning => statusLook(StatusLevel.warning, t),
  StatusSeverity.info => statusLook(StatusLevel.info, t),
  StatusSeverity.neutral => StateLook(Icons.pause_circle_outline, t.textSecondary),
  StatusSeverity.none => statusLook(StatusLevel.ok, t),
};

/// A status glyph of [look] at [size] (the ok dot drawn smaller).
class StatusIcon extends StatelessWidget {
  const StatusIcon(this.look, {super.key, this.size = 16});

  final StateLook look;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Center(
      child: Icon(look.icon, size: look.sizeFor(size), color: look.color),
    ),
  );
}

/// Glyph + text of a [StatusLevel]: the one way to show a status in a row
/// or message. Text stays text2 except for errors (sheet ds1).
class StatusText extends StatelessWidget {
  const StatusText(this.level, this.text, {super.key, this.size = 14});

  final StatusLevel level;
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final look = statusLook(level, t);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusIcon(look, size: size),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: AppText.label.copyWith(
                color: level == StatusLevel.error ? t.error : t.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Device state badge: glyph + word (word in text2, red only for errors).
class HealthBadge extends StatelessWidget {
  const HealthBadge(this.health, {super.key, this.compact = false});

  final FleetHealth health;

  /// Icon only (the word goes into the semantics label and tooltip).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final look = healthLook(health, t);
    final word = context.l10n.health(health);
    final icon = StatusIcon(look);
    return Semantics(
      label: word,
      excludeSemantics: true,
      child: compact
          ? Tooltip(message: word, child: icon)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    word,
                    style: AppText.label.copyWith(
                      color: health == FleetHealth.error ? t.error : t.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Parameter state glyph; confirmed values carry no decoration unless
/// [showConfirmed] (principle 2).
class ParameterStateGlyph extends StatelessWidget {
  const ParameterStateGlyph(this.state, {super.key, this.showConfirmed = false});

  final ParameterSyncState state;
  final bool showConfirmed;

  @override
  Widget build(BuildContext context) {
    if (state == ParameterSyncState.confirmed && !showConfirmed) {
      return const SizedBox(width: 16, height: 16);
    }
    final look = parameterLook(state, AppTokens.of(context));
    final word = context.l10n.parameterState(state);
    return Semantics(
      label: word,
      excludeSemantics: true,
      child: Tooltip(message: word, child: StatusIcon(look)),
    );
  }
}

/// Marks a value or function that is not yet checked on a real amp. The
/// tooltip (hover, or a tap) says what exactly: [text] replaces the plain
/// "not yet checked on an amp".
class UnconfirmedMarker extends StatelessWidget {
  const UnconfirmedMarker({super.key, this.text});

  final String? text;

  @override
  Widget build(BuildContext context) => _TipIcon(
    text: text ?? context.l10n.unconfirmedFunction,
    icon: Icons.help_outline,
    color: AppTokens.of(context).unverified,
  );
}

/// An explanation behind a small `i` (hover, or a tap), so pages show
/// values and controls instead of paragraphs. Never for warnings or for the
/// consequence of a dangerous step: those stay visible.
class InfoTip extends StatelessWidget {
  const InfoTip(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      _TipIcon(text: text, icon: Icons.info_outline, color: AppTokens.of(context).textTertiary);
}

class _TipIcon extends StatelessWidget {
  const _TipIcon({required this.text, required this.icon, required this.color});

  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final touch = TouchLayout.of(context);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Tooltip(
        message: text,
        triggerMode: TooltipTriggerMode.tap,
        showDuration: const Duration(seconds: 8),
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
        child: Padding(
          padding: touch
              ? const EdgeInsets.symmetric(horizontal: 6, vertical: 10)
              : EdgeInsets.zero,
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

/// Channel status: icon + localised status word.
class ChannelStatusChip extends StatelessWidget {
  const ChannelStatusChip(this.status, {super.key, this.hadLoad = false});

  final ChannelStatus status;

  /// The channel had a load before: "no load" is then a lost load, shown as
  /// a warning like in the problem list (DECISIONS 9).
  final bool hadLoad;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final lost = hadLoad && status.condition == ChannelCondition.openLoad;
    final look = lost ? statusLook(StatusLevel.warning, t) : channelLook(status, t);
    final word = lost ? context.l10n.problemChLoadLostTitle : context.l10n.channelStatus(status);
    return Semantics(
      label: word,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusIcon(look, size: 12),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              word,
              style: AppText.label.copyWith(
                color: status.severity == StatusSeverity.error ? t.error : t.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The confirmation line in a page header (design v4 save model, "live +
/// sichtbare Bestätigung"): every change is sent at once and verified by
/// read-back, so instead of a Save button the page says where its values
/// stand: "Am Amp bestätigt · 14:03", "Wird gesendet …", "Werte weichen vom
/// Amp ab" (orange; the value itself offers "Erneut senden"), or, in
/// offline mode, "Nur in der Show". Other amp states use their own word.
class ConfirmationLine extends StatelessWidget {
  const ConfirmationLine({
    super.key,
    required this.device,
    this.offline = false,
    this.prepared = 0,
  });

  final FleetDevice device;

  /// Offline mode: nothing is sent, values live only in the show.
  final bool offline;

  /// Offline: values of this page changed since offline work began.
  final int prepared;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final health = device.health;
    final StateLook look;
    final String text;
    if (offline) {
      look = StateLook(Icons.description_outlined, t.textSecondary);
      text = prepared > 0 ? l10n.confirmShowOnlyPrepared(prepared) : l10n.confirmShowOnly;
    } else {
      look = healthLook(health, t);
      final at = device.confirmedAt;
      text = switch (health) {
        FleetHealth.inSync when at != null => l10n.confirmedAt(
          DateFormat.Hm(Localizations.localeOf(context).toLanguageTag()).format(at.toLocal()),
        ),
        FleetHealth.inSync => l10n.confirmedPlain,
        FleetHealth.sending => l10n.confirmSending,
        FleetHealth.deviating when device.onlyPeakUnverified => l10n.peakLimiterUnchecked,
        FleetHealth.deviating => l10n.confirmDeviating,
        _ => l10n.health(health),
      };
    }
    return Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusIcon(look, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: AppText.label.copyWith(
                color: !offline && health == FleetHealth.deviating
                    ? t.deviating
                    : !offline && health == FleetHealth.error
                    ? t.error
                    : t.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
