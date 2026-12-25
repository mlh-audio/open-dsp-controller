import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../app/pending_imports.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'choice_segments.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';

/// Source code meaning "switch automatically" (failover chain decides).
/// Codes 0 analog, 1 network audio, 2 AES, 3 automatic [derived: the order
/// of the gain matching blocks, 3 = backup].
const int sourceAutomatic = 3;

/// Quelle page of an input (DECISIONS 3a, mockups mac_30 / ipad_18):
/// connection and analog jack, switching on signal loss (only with
/// "Automatisch"), source matching, and on the older platform the bar of
/// changes not sent yet.
///
/// The older platform has no single command for any of these: they go to
/// the amp as one full verified import, which can interrupt the sound for
/// about a second. So they are collected ([PendingImports]) and sent with
/// "An Amp senden". The newer platform applies each change at once (single
/// commands 11/62/79/80, proven in its emulator only).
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller.pendingImports,
      builder: (context, _) => _build(context),
    );
  }

  PendingImports get _pending => controller.pendingImports;

  /// Older platform: collect; newer: send at once.
  void _write(DeviceParameter p, Object v) {
    if (_pending.collects(device, p)) {
      _pending.collect(device, p, v);
    } else if (device.value(p) != v) {
      fleet.setParameter(device.host, p, v);
    }
  }

  bool _can(DeviceParameter p) => device.canWrite(p) && !controller.uiLocked;

  Widget _build(BuildContext context) {
    final l10n = context.l10n;
    final host = device.host;
    final source = _Source(this);
    final failover = _Failover(this);
    final matching = _Matching(this);
    final count = _pending.count(host, input);
    return Column(
      key: AppKeys.routingPanel(host, input),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth >= 900) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                const SizedBox(height: AppSpace.m),
                failover,
                const SizedBox(height: AppSpace.m),
                matching,
              ],
            );
          },
        ),
        if (count > 0) ...[
          const SizedBox(height: AppSpace.m),
          _PendingBar(
            key: AppKeys.pendingBar(host, input),
            text: l10n.pendingChanges(count),
            onDiscard: () => _pending.discard(host, input),
            onSend: controller.uiLocked || !device.controllable
                ? null
                : () => _pending.send(fleet, host, input),
          ),
        ],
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
class _PendingDot extends StatelessWidget {
  const _PendingDot();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final text = context.l10n.pendingMarker;
    return Tooltip(
      message: text,
      child: Semantics(
        label: text,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.only(left: 6),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}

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
    final pending = panel._pending;
    final p = DeviceParameter.source(input);
    final current = pending.shown(d, p) as int?;
    final offered = d.offeredSources;
    final waiting = pending.valueOf(d.host, p) != null;
    final state = d.stateOf(p);
    final jackP = DeviceParameter.analogInput(input);
    final jack = pending.shown(d, jackP) as int?;
    final jackWaiting = pending.valueOf(d.host, jackP) != null;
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
                    stateText: waiting ? l10n.pendingMarker : l10n.parameterState(state),
                    value: current,
                    enabled: panel._can(p),
                    onChanged: (v) => panel._write(p, v),
                    segments: [
                      for (final code in const [0, 1, 2, sourceAutomatic])
                        ChoiceSegment(
                          code,
                          l10n.source(code),
                          key: AppKeys.sourceItem(d.host, input, code),
                          enabled: code == sourceAutomatic || offered.contains(code),
                          tooltip: code == sourceAutomatic || offered.contains(code)
                              ? null
                              : l10n.sourceNotAvailable,
                        ),
                    ],
                  ),
                ),
              ),
              if (waiting) const _PendingDot() else ParameterStateGlyph(state),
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
              if (jackWaiting) const _PendingDot() else ParameterStateGlyph(d.stateOf(jackP)),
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
    final pending = panel._pending;
    final auto = pending.shown(d, DeviceParameter.source(input)) == sourceAutomatic;
    final readOnly =
        d.writeBlock(DeviceParameter.priorityFirst(input)) == WriteBlock.notTakenByImport;
    final steps = [
      (DeviceParameter.priorityFirst(input), l10n.priorityFirst),
      (DeviceParameter.prioritySecond(input), l10n.prioritySecond),
      (DeviceParameter.priorityBackup(input), l10n.priorityBackup),
    ];
    final thrP = DeviceParameter.priorityThreshold(input);
    final thr = pending.shown(d, thrP) as int?;
    final range = d.limits.priorityThresholdDb;
    String name(DeviceParameter p) {
      final v = pending.shown(d, p) as int?;
      return v == null ? '–' : l10n.source(v);
    }

    final names = [for (final s in steps) name(s.$1)];
    final flowStyle = AppText.body.copyWith(color: auto ? t.textSecondary : t.textTertiary);
    return _Card(
      title: l10n.failoverTitle,
      intro: auto ? null : l10n.failoverIntroInactive,
      info: auto ? l10n.failoverIntroActive : null,
      children: [
        if (readOnly)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s),
            child: Row(
              key: AppKeys.readOnlyHint,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline, size: 16, color: t.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.readOnlyPriorities,
                    style: AppText.label.copyWith(color: t.textSecondary),
                  ),
                ),
              ],
            ),
          ),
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
                  value: pending.shown(d, p) as int?,
                  codes: d.offeredSources,
                  name: l10n.source,
                  notOffered: l10n.sourceNotOffered,
                  itemKey: (code) => AppKeys.priorityItem(host, input, i, code),
                  enabled: auto && !readOnly && panel._can(p),
                  onChanged: (v) => panel._write(p, v),
                ),
                if (pending.valueOf(host, p) != null)
                  const _PendingDot()
                else
                  ParameterStateGlyph(d.stateOf(p)),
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
                enabled: auto && !readOnly && panel._can(thrP),
                onSubmitted: (v) => panel._write(thrP, v.round()),
              ),
              if (pending.valueOf(host, thrP) != null) const _PendingDot(),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Semantics(
          label: l10n.priorityFlow(names[0], names[1], names[2]),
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
      final waiting = panel._pending.valueOf(host, p) != null;
      return SizedBox(
        width: _fieldWidth,
        child: Row(
          children: [
            SyncParameterField(
              key: key,
              label: l10n.gainMatchSemantics(l10n.source(s), what),
              showLabel: false,
              value: panel._pending.shown(d, p) as double?,
              state: d.stateOf(p),
              unit: unit,
              decimals: decimals,
              min: range.min,
              max: range.max,
              dragStep: step,
              enabled: panel._can(p),
              onSubmitted: (v) => panel._write(p, v),
            ),
            if (waiting) const _PendingDot(),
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

// =============================================================================
// Pending bar (older platform)

class _PendingBar extends StatelessWidget {
  const _PendingBar({super.key, required this.text, required this.onDiscard, required this.onSend});

  final String text;
  final VoidCallback onDiscard;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: AppSpace.s),
      decoration: BoxDecoration(
        color: t.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.accent.withValues(alpha: 0.45)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.m,
        runSpacing: AppSpace.s,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: t.textSecondary),
              const SizedBox(width: AppSpace.s),
              Flexible(
                child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                key: AppKeys.pendingDiscard,
                onPressed: onDiscard,
                child: Text(l10n.pendingDiscard),
              ),
              const SizedBox(width: AppSpace.s),
              FilledButton(
                key: AppKeys.pendingSend,
                onPressed: onSend,
                child: Text(l10n.pendingSend),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
