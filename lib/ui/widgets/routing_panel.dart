import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'choice_segments.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';

/// Quelle page of an input (DECISIONS 3a, mockups mac_30 / ipad_18):
/// connection and analog jack, switching on signal loss (only with
/// "Automatisch"), and source matching.
///
/// Every change goes to the amp at once as a single command (codes 11, 62,
/// 79, and 80 on the newer platform), verified by reading back. The older
/// platform takes 11, 62 and 79 like an import of the same value (E2
/// analysis, emulator) and never reads its priority bytes: there the card
/// for switching on signal loss and the source "Automatisch" are left out
/// ([FleetDevice.hasFailover]).
class RoutingPanel extends StatelessWidget {
  const RoutingPanel({
    super.key,
    required this.controller,
    required this.fleet,
    required this.device,
    required this.input,
  });

  final AppController controller;
  final Fleet fleet;
  final FleetDevice device;
  final int input;

  void _write(DeviceParameter p, Object v) {
    if (device.value(p) != v) fleet.setParameter(device.host, p, v);
  }

  bool _can(DeviceParameter p) => device.canWrite(p) && !controller.uiLocked;

  @override
  Widget build(BuildContext context) {
    final host = device.host;
    final source = _Source(this);
    final failover = device.hasFailover ? _Failover(this) : null;
    final matching = _Matching(this);
    return Column(
      key: AppKeys.routingPanel(host, input),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth >= 900) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: failover == null
                    ? [
                        Expanded(child: source),
                        const SizedBox(width: AppSpace.m),
                        Expanded(child: matching),
                      ]
                    : [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              source,
                              const SizedBox(height: AppSpace.m),
                              matching,
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpace.m),
                        Expanded(child: failover),
                      ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                source,
                if (failover != null) ...[const SizedBox(height: AppSpace.m), failover],
                const SizedBox(height: AppSpace.m),
                matching,
              ],
            );
          },
        ),
      ],
    );
  }
}

/// A titled card: header line, hairline, body (mockup mac_30).
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children, this.intro, this.info});

  final String title;
  final String? intro;

  /// Explanation behind an `i` after the title.
  final String? info;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.m),
            child: Row(
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
                ),
                if (info != null) ...[const SizedBox(width: 6), InfoTip(info!)],
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: t.borderHairline),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (intro != null) ...[
                  Text(intro!, style: AppText.body.copyWith(color: t.textSecondary)),
                  const SizedBox(height: AppSpace.s),
                ],
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Label left (with an optional violet ?), control right.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child, this.hint, this.enabled = true});

  final String label;
  final String? hint;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: TouchLayout.of(context) ? 52 : 44),
      child: Row(
        children: [
          // Labels are short: they keep their width, the control fits in
          // the rest (segments scroll when the card is narrow).
          Text(
            label,
            style: AppText.body.copyWith(color: enabled ? t.textPrimary : t.textTertiary),
          ),
          if (hint != null) ...[const SizedBox(width: 6), UnconfirmedMarker(text: hint)],
          const SizedBox(width: AppSpace.m),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: child),
          ),
        ],
      ),
    );
  }
}

/// A small blue dot: this value is collected but not sent yet.

// =============================================================================
// Quelle: Anschluss + Analog-Buchse

class _Source extends StatelessWidget {
  const _Source(this.panel);
  final RoutingPanel panel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = panel.device;
    final input = panel.input;
    final p = DeviceParameter.source(input);
    final current = d.value(p) as int?;
    final offered = d.offeredSources;
    final auto = d.hasFailover;
    final state = d.stateOf(p);
    final jackP = DeviceParameter.analogInput(input);
    final jack = d.value(jackP) as int?;
    return _Card(
      title: l10n.sourceLabel,
      children: [
        _Row(
          label: l10n.sourceConnection,
          hint: l10n.sourceConnectionHint,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: ChoiceSegments<int>(
                    key: AppKeys.source(d.host, input),
                    label: '${l10n.channel(ChannelIo.input, input)} ${l10n.sourceConnection}',
                    stateText: l10n.parameterState(state),
                    value: current != null && InputSource.isAutomatic(current)
                        ? InputSource.automatic
                        : current,
                    enabled: panel._can(p),
                    onChanged: (v) => panel._write(p, v),
                    segments: [
                      for (final code in const [0, 1, 2, InputSource.automatic])
                        ChoiceSegment(
                          code,
                          l10n.source(code),
                          key: AppKeys.sourceItem(d.host, input, code),
                          enabled: code == InputSource.automatic ? auto : offered.contains(code),
                          tooltip: (code == InputSource.automatic ? auto : offered.contains(code))
                              ? null
                              : l10n.sourceNotAvailable,
                        ),
                    ],
                  ),
                ),
              ),
              ParameterStateGlyph(state),
            ],
          ),
        ),
        _Row(
          label: l10n.analogJack,
          hint: l10n.analogJackHint,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Picker(
                key: AppKeys.analogJack(d.host, input),
                label: '${l10n.channel(ChannelIo.input, input)} ${l10n.analogJack}',
                value: jack,
                codes: const [0, 1, 2, 3],
                name: (c) => l10n.analogJackItem(c + 1),
                itemKey: (c) => AppKeys.analogJackItem(d.host, input, c),
                enabled: panel._can(jackP),
                onChanged: (v) => panel._write(jackP, v),
              ),
              ParameterStateGlyph(d.stateOf(jackP)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Compact value-driven dropdown (shows the given value, also a code the
/// list does not offer, marked).
class _Picker extends StatelessWidget {
  const _Picker({
    super.key,
    required this.label,
    required this.value,
    required this.codes,
    required this.name,
    required this.itemKey,
    required this.enabled,
    required this.onChanged,
    this.notOffered,
  });

  final String label;
  final int? value;
  final List<int> codes;
  final String Function(int code) name;
  final Key Function(int code) itemKey;
  final bool enabled;
  final ValueChanged<int> onChanged;
  final String Function(String name)? notOffered;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final v = value;
    final all = [...codes, if (v != null && !codes.contains(v)) v];
    return Semantics(
      label: '$label, ${v == null ? '–' : name(v)}',
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      child: Container(
        width: 150,
        height: TouchLayout.of(context) ? 44 : 32,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
        decoration: BoxDecoration(
          color: enabled ? t.bgControl : t.bgWell,
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: v,
            isExpanded: true,
            isDense: true,
            icon: Icon(Icons.unfold_more_rounded, size: 16, color: t.textSecondary),
            style: AppText.body.copyWith(color: enabled ? t.textPrimary : t.textTertiary),
            items: [
              for (final c in all)
                DropdownMenuItem(
                  key: itemKey(c),
                  value: c,
                  child: Text(
                    codes.contains(c) || notOffered == null ? name(c) : notOffered!(name(c)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: enabled
                ? (n) {
                    if (n != null && n != v) onChanged(n);
                  }
                : null,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Umschalten bei Signalausfall

class _Failover extends StatelessWidget {
  const _Failover(this.panel);
  final RoutingPanel panel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = panel.device;
    final host = d.host;
    final input = panel.input;
    final source = d.value(DeviceParameter.source(input));
    final auto = source is int && InputSource.isAutomatic(source);
    final steps = [
      (DeviceParameter.priorityFirst(input), l10n.priorityFirst),
      (DeviceParameter.prioritySecond(input), l10n.prioritySecond),
    ];
    final backupP = DeviceParameter.priorityBackup(input);
    final backup = d.value(backupP) as int?;
    final thrP = DeviceParameter.priorityThreshold(input);
    final thr = d.value(thrP) as int?;
    final range = d.limits.priorityThresholdDb;
    String name(DeviceParameter p) {
      final v = d.value(p) as int?;
      return v == null ? '–' : l10n.source(v);
    }

    final names = [for (final s in steps) name(s.$1)];
    final flowStyle = AppText.body.copyWith(color: auto ? t.textSecondary : t.textTertiary);
    return _Card(
      title: l10n.failoverTitle,
      intro: auto ? null : l10n.failoverIntroInactive,
      info: auto ? l10n.failoverIntroActive : null,
      children: [
        for (final (i, (p, label)) in steps.indexed)
          _Row(
            label: label,
            enabled: auto,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Picker(
                  key: AppKeys.priority(host, input, i),
                  label: '${l10n.failoverTitle}, $label',
                  value: d.value(p) as int?,
                  codes: d.offeredSources,
                  name: l10n.source,
                  notOffered: l10n.sourceNotOffered,
                  itemKey: (code) => AppKeys.priorityItem(host, input, i, code),
                  enabled: auto && panel._can(p),
                  onChanged: (v) => panel._write(p, v),
                ),
                ParameterStateGlyph(d.stateOf(p)),
              ],
            ),
          ),
        _Row(
          label: l10n.priorityBackup,
          hint: l10n.priorityBackupHint,
          enabled: auto,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                label: '${l10n.failoverTitle}, ${l10n.priorityBackup}',
                child: Switch(
                  key: AppKeys.priorityBackup(host, input),
                  value: backup != null && backup != 0,
                  onChanged: auto && backup != null && panel._can(backupP)
                      ? (v) => panel._write(backupP, v ? 1 : 0)
                      : null,
                ),
              ),
              ParameterStateGlyph(d.stateOf(backupP)),
            ],
          ),
        ),
        _Row(
          label: l10n.priorityThreshold,
          hint: l10n.priorityThresholdHint,
          enabled: auto,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SyncParameterField(
                key: AppKeys.priorityThreshold(host, input),
                label: l10n.priorityThreshold,
                showLabel: false,
                value: thr?.toDouble(),
                state: d.stateOf(thrP),
                unit: 'dB',
                decimals: 0,
                min: range.min,
                max: range.max,
                enabled: auto && panel._can(thrP),
                onSubmitted: (v) => panel._write(thrP, v.round()),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Semantics(
          label: l10n.priorityFlow(names[0], names[1]),
          excludeSemantics: true,
          child: Wrap(
            key: AppKeys.priorityFlow(host, input),
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              Text(
                names[0],
                style: flowStyle.copyWith(
                  color: auto ? t.textPrimary : t.textTertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              for (final n in names.skip(1)) ...[
                Icon(Icons.arrow_forward_rounded, size: 14, color: t.textTertiary),
                Text(n, style: flowStyle),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Quellenabgleich

class _Matching extends StatelessWidget {
  const _Matching(this.panel);
  final RoutingPanel panel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = panel.device;
    final header = AppText.label.copyWith(color: t.textSecondary);
    return _Card(
      title: l10n.gainMatchTitle,
      info: l10n.gainMatchIntro,
      children: [
        Row(
          children: [
            Expanded(
              child: ExcludeSemantics(child: Text(l10n.sourceLabel, style: header)),
            ),
            SizedBox(
              width: _fieldWidth,
              child: ExcludeSemantics(child: Text(l10n.fieldLevel, style: header)),
            ),
            const SizedBox(width: AppSpace.s),
            SizedBox(
              width: _fieldWidth,
              child: ExcludeSemantics(child: Text(l10n.fieldDelay, style: header)),
            ),
          ],
        ),
        for (final s in d.offeredSources) _row(context, s),
      ],
    );
  }

  static const double _fieldWidth = 156;

  Widget _row(BuildContext context, int s) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = panel.device;
    final host = d.host;
    final input = panel.input;
    final limits = d.limits;
    Widget field(
      Key key,
      DeviceParameter p,
      String what,
      String unit,
      int decimals,
      ValueRange range,
      double step,
    ) {
      return SizedBox(
        width: _fieldWidth,
        child: Row(
          children: [
            SyncParameterField(
              key: key,
              label: l10n.gainMatchSemantics(l10n.source(s), what),
              showLabel: false,
              value: d.value(p) as double?,
              state: d.stateOf(p),
              unit: unit,
              decimals: decimals,
              min: range.min,
              max: range.max,
              dragStep: step,
              enabled: panel._can(p),
              onSubmitted: (v) => panel._write(p, v),
            ),
          ],
        ),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: TouchLayout.of(context) ? 52 : 44),
      child: Row(
        children: [
          Expanded(
            child: Text(l10n.source(s), style: AppText.body.copyWith(color: t.textPrimary)),
          ),
          field(
            AppKeys.gainMatchLevel(host, input, s),
            DeviceParameter.gainMatchingLevel(input, s),
            l10n.fieldLevel,
            'dB',
            1,
            limits.gainMatchingDb,
            0.5,
          ),
          const SizedBox(width: AppSpace.s),
          field(
            AppKeys.gainMatchDelay(host, input, s),
            DeviceParameter.gainMatchingDelay(input, s),
            l10n.fieldDelay,
            'ms',
            2,
            limits.gainMatchingDelayMs,
            0.1,
          ),
        ],
      ),
    );
  }
}
