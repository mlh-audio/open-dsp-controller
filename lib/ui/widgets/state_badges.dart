import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Glyph, word and colour of a state (section 11.2: shape and text before
/// colour).
@immutable
class StateLook {
  const StateLook(this.icon, this.color);
  final IconData icon;
  final Color color;
}

StateLook healthLook(FleetHealth h, AppTokens t) => switch (h) {
  FleetHealth.inSync => StateLook(Icons.check_circle, t.ok),
  FleetHealth.sending => StateLook(Icons.radio_button_unchecked, t.accent),
  FleetHealth.deviating => StateLook(Icons.warning_amber_rounded, t.deviating),
  FleetHealth.error => StateLook(Icons.cancel, t.error),
  FleetHealth.locked => StateLook(Icons.lock, t.textSecondary),
  FleetHealth.telemetryStale => StateLook(
    Icons.signal_cellular_connected_no_internet_0_bar,
    t.offline,
  ),
  FleetHealth.offline => StateLook(Icons.cloud_off, t.offline),
  FleetHealth.connecting => StateLook(Icons.hourglass_empty, t.textSecondary),
  FleetHealth.noAnswer => StateLook(Icons.portable_wifi_off, t.deviating),
  FleetHealth.unsupported => StateLook(Icons.block, t.deviating),
};

StateLook parameterLook(ParameterSyncState s, AppTokens t) => switch (s) {
  ParameterSyncState.unknown => StateLook(Icons.more_horiz, t.textSecondary),
  ParameterSyncState.confirmed => StateLook(Icons.check, t.textSecondary),
  ParameterSyncState.sending => StateLook(Icons.radio_button_unchecked, t.accent),
  ParameterSyncState.deviating => StateLook(Icons.warning_amber_rounded, t.deviating),
  ParameterSyncState.unverified => StateLook(Icons.help_outline, t.unverified),
  ParameterSyncState.changedOnDevice => StateLook(Icons.info_outline, t.hint),
};

StateLook channelLook(ChannelStatus s, AppTokens t) => switch (s.severity) {
  StatusSeverity.error => StateLook(Icons.cancel, t.error),
  StatusSeverity.warning => StateLook(Icons.warning_amber_rounded, t.deviating),
  StatusSeverity.info => StateLook(Icons.info_outline, t.hint),
  StatusSeverity.neutral => StateLook(Icons.pause_circle_outline, t.textSecondary),
  StatusSeverity.none => StateLook(Icons.circle, t.borderStrong),
};

/// Device state badge: icon + word in the state colour.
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
    final icon = Icon(look.icon, size: 16, color: look.color);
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
                    style: AppText.label.copyWith(color: look.color),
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
      child: Tooltip(
        message: word,
        child: Icon(look.icon, size: 16, color: look.color),
      ),
    );
  }
}

/// Marks a function that is not yet checked on a real amp (shown only when
/// the setting "show unconfirmed functions" is on).
class UnconfirmedMarker extends StatelessWidget {
  const UnconfirmedMarker({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final text = context.l10n.unconfirmedFunction;
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Tooltip(
        message: text,
        child: Icon(Icons.science_outlined, size: 16, color: t.unverified),
      ),
    );
  }
}

/// Channel status: icon + localised status word.
class ChannelStatusChip extends StatelessWidget {
  const ChannelStatusChip(this.status, {super.key});

  final ChannelStatus status;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final look = channelLook(status, t);
    final word = context.l10n.channelStatus(status);
    return Semantics(
      label: word,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(look.icon, size: 12, color: look.color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              word,
              style: AppText.label.copyWith(
                color: status.severity == StatusSeverity.none ? t.textSecondary : look.color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
