import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../app/crossover_phase.dart';
import '../../../app/fleet.dart';
import '../../../core/core.dart';
import '../../keys.dart';
import '../../l10n_ext.dart';
import '../../screens/channel_workspace_screen.dart' show WorkspaceChannel, channelDisplayName;
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../app_dialog.dart';
import '../choice_segments.dart';
import '../state_badges.dart';
import 'eq_editor.dart' show EqTexts, formatHz;
import 'eq_graph.dart';

/// Phase correction of the crossover (FIR assistant, stage B): choose the
/// ways, see what is left of the phase and how the ways meet, load all FIRs
/// and delays in one step.
class CrossoverPhaseDialog extends StatefulWidget {
  const CrossoverPhaseDialog({
    super.key,
    required this.controller,
    required this.fleet,
    required this.device,
    required this.output,
  });

  final AppController controller;
  final Fleet fleet;
  final FleetDevice device;
  final int output;

  static Future<void> open(BuildContext context, AppController c, Fleet f, FleetDevice d, int ch) =>
      showDialog<void>(
        context: context,
        builder: (_) => CrossoverPhaseDialog(controller: c, fleet: f, device: d, output: ch),
      );

  @override
  State<CrossoverPhaseDialog> createState() => _CrossoverPhaseDialogState();
}

class _CrossoverPhaseDialogState extends State<CrossoverPhaseDialog> {
  /// Name of the FIRs this dialog makes: `Phase Top L`.
  static const _prefix = 'Phase ';

  late final Map<PhaseWay, Map<int, FilterBand>> _offered = _offer();
  late final Map<PhaseWay, Set<int>> _chosen = _propose();
  late PhaseLatency _latency = _proposeLatency();
  late PhaseWay? _shown = _offered.containsKey((host: widget.device.host, channel: widget.output))
      ? (host: widget.device.host, channel: widget.output)
      : _offered.keys.firstOrNull;
  bool _othersOpen = false;
  bool _keepTiming = true;
  late bool _mute = widget.controller.settings.muteDuringFirLoad;
  bool _busy = false;
  final Map<String, PhaseCorrection> _designs = {};
  final Set<PhaseWay> _reading = {};

  FleetDevice _dev(PhaseWay w) => widget.fleet.device(w.host)!;

  bool _locked(PhaseWay w) =>
      widget.controller.speakerPresets.lockOf(w.host, w.channel)?.fir ?? false;

  /// Outputs with a working crossover filter, this amp first.
  Map<PhaseWay, Map<int, FilterBand>> _offer() => {
    for (final d in [
      widget.device,
      for (final o in widget.fleet.controllableDevices)
        if (o.host != widget.device.host) o,
    ])
      for (var ch = 0; ch < DeviceParameter.channelCount; ch++)
        if (CrossoverPhaseFir.passesOf(d, ch) case final p when p.isNotEmpty)
          (host: d.host, channel: ch): p,
  };

  /// Proposed: on this amp every filter 512 taps can straighten. An output
  /// that carries a FIR of its own is left alone, except the one the dialog
  /// was opened on.
  Map<PhaseWay, Set<int>> _propose() => {
    for (final MapEntry(key: way, value: passes) in _offered.entries)
      if (way.host == widget.device.host && !_locked(way))
        if (way.channel == widget.output || !_ownFir(way))
          way: {
            for (final e in passes.entries)
              if (_design({e.key: e.value}, PhaseLatency.long).accurate) e.key,
          },
  }..removeWhere((_, slots) => slots.isEmpty);

  bool _ownFir(PhaseWay w) {
    final f = CrossoverPhaseFir.activeFir(_dev(w), w.channel);
    return f != null && !f.name.startsWith(_prefix);
  }

  PhaseLatency _proposeLatency() =>
      _chosen.keys.every((w) => _designOf(w, PhaseLatency.short).accurate)
      ? PhaseLatency.short
      : PhaseLatency.long;

  PhaseCorrection _design(Map<int, FilterBand> passes, PhaseLatency latency) {
    final key = [
      latency.name,
      for (final e in passes.entries) '${e.key}/${e.value.type}/${e.value.freqHz}',
    ].join(' ');
    return _designs[key] ??= CrossoverPhase.design(passes, latency);
  }

  PhaseCorrection _designOf(PhaseWay w, PhaseLatency latency) => _design({
    for (final s in CrossoverPhaseFir.passSlots)
      if (_chosen[w]?.contains(s) ?? false) s: _offered[w]![s]!,
  }, latency);

  @override
  void initState() {
    super.initState();
    scheduleMicrotask(_readFirs);
  }

  /// The FIRs that would be replaced, and those whose latency counts.
  Future<void> _readFirs() async {
    for (final w in _offered.keys) {
      if (!mounted) return;
      final d = _dev(w);
      if (d.firs[w.channel] != null || !_reading.add(w)) continue;
      if (await widget.fleet.whenReady(w.host)) await widget.fleet.readFir(w.host, w.channel);
      _reading.remove(w);
    }
    if (!mounted) return;
    // A FIR nobody knew of when the proposal was made.
    setState(
      () => _chosen.removeWhere(
        (w, _) => (w.host != widget.device.host || w.channel != widget.output) && _ownFir(w),
      ),
    );
  }

  String _name(PhaseWay w) =>
      channelDisplayName(context, _dev(w), WorkspaceChannel.output(w.channel));

  Future<void> _apply(CrossoverPhasePlan plan) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);
    final names = {for (final w in plan.designs.keys) w: _name(w)};
    setState(() => _busy = true);
    final r = await CrossoverPhaseFir.apply(
      widget.fleet,
      plan,
      nameOf: (w) => FirFileImport.proposeName('$_prefix${names[w]}.'),
      undoName: widget.device.displayName,
      mute: _mute,
    );
    if (mounted) navigator.pop();
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: AppKeys.xoPhaseResult,
          content: Text(switch (r) {
            CrossoverPhaseResult.done => l10n.xoPhaseDone,
            CrossoverPhaseResult.unavailable => l10n.eqAsFirUnavailable,
            CrossoverPhaseResult.reverted => l10n.xoPhaseReverted,
            CrossoverPhaseResult.inconsistent => l10n.xoPhaseInconsistent,
          }),
          duration: Duration(seconds: r == CrossoverPhaseResult.done ? 4 : 10),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.fleet,
    builder: (context, _) => _offered.isEmpty ? _nothing(context) : _dialog(context),
  );

  Widget _nothing(BuildContext context) => AppDialog(
    key: AppKeys.xoPhaseDialog,
    title: Text(context.l10n.xoPhaseTitle),
    content: Text(context.l10n.xoPhaseNoFilters),
    actions: [
      TextButton(
        key: AppKeys.xoPhaseCancel,
        onPressed: () => Navigator.of(context).pop(),
        child: Text(context.l10n.close),
      ),
    ],
  );

  Widget _dialog(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(double v, [int d = 1]) => formatNumber(v, locale, decimals: d);
    final plan = CrossoverPhaseFir.plan(widget.fleet, widget.controller.eq, {
      for (final w in _chosen.keys) w: _designOf(w, _latency),
    }, keepTiming: _keepTiming);
    final lines = _lines(context, plan, locale);
    final ready =
        !_busy &&
        plan.designs.isNotEmpty &&
        plan.unread.isEmpty &&
        plan.outOfRange.isEmpty &&
        !widget.controller.uiLocked &&
        plan.designs.keys.every((w) => _dev(w).controllable && _dev(w).firActivity.isEmpty);
    final shown = _shown;
    final design = shown == null ? null : plan.designs[shown];
    final own = [
      for (final w in _offered.keys)
        if (w.host == widget.device.host) w,
    ];
    final others = [
      for (final w in _offered.keys)
        if (w.host != widget.device.host) w,
    ];

    Widget check(Key key, bool value, String text, ValueChanged<bool> onChanged, {String? tip}) =>
        Row(
          children: [
            Expanded(
              child: CheckboxListTile(
                key: key,
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding: EdgeInsets.zero,
                value: value,
                onChanged: _busy ? null : (v) => onChanged(v ?? false),
                title: Text(text, style: AppText.body),
              ),
            ),
            if (tip != null) InfoTip(tip),
          ],
        );

    // Curve and messages beside the choices where the window allows it, so
    // both stay in view; below each other in narrow windows.
    final wide = MediaQuery.sizeOf(context).width >= 1040;
    final messages = [for (final (good, text) in lines) _line(t, good, text)];
    final choices = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ChoiceSegments<PhaseLatency>(
              key: AppKeys.xoPhaseLatency,
              label: l10n.xoPhaseLatency,
              value: _latency,
              enabled: !_busy,
              onChanged: (v) => setState(() => _latency = v),
              segments: [
                ChoiceSegment(
                  PhaseLatency.short,
                  l10n.xoPhaseShort(n(PhaseLatency.short.ms, 2)),
                  key: AppKeys.xoPhaseShort,
                ),
                ChoiceSegment(
                  PhaseLatency.long,
                  l10n.xoPhaseLong(n(PhaseLatency.long.ms, 2)),
                  key: AppKeys.xoPhaseLong,
                ),
              ],
            ),
            const SizedBox(width: AppSpace.s),
            InfoTip(l10n.xoPhaseLatencyTip),
          ],
        ),
        const SizedBox(height: AppSpace.m),
        for (final w in own) _row(context, w, plan.designs[w], locale),
        if (others.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: AppKeys.xoPhaseOthers,
              onPressed: () => setState(() => _othersOpen = !_othersOpen),
              icon: Icon(_othersOpen ? Icons.expand_more : Icons.chevron_right, size: 18),
              label: Text(l10n.xoPhaseOthers(others.length)),
            ),
          ),
          if (_othersOpen)
            for (final (i, w) in others.indexed) ...[
              if (i == 0 || others[i - 1].host != w.host)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.xs, bottom: 2),
                  child: Text(
                    _dev(w).displayName,
                    style: AppText.label.copyWith(color: t.textSecondary),
                  ),
                ),
              _row(context, w, plan.designs[w], locale),
            ],
        ],
        const SizedBox(height: AppSpace.s),
        check(
          AppKeys.xoPhaseTiming,
          _keepTiming,
          plan.delays.isEmpty ? l10n.xoPhaseTiming : l10n.xoPhaseTimingCount(plan.delays.length),
          (v) => setState(() => _keepTiming = v),
          tip: l10n.xoPhaseTimingTip(n(plan.shiftMs, 2)),
        ),
        check(AppKeys.xoPhaseMute, _mute, l10n.xoPhaseMute, (v) => setState(() => _mute = v)),
      ],
    );
    List<Widget> graph(double height) => [
      if (design != null && shown != null) ...[
        Text(
          l10n.xoPhaseGraphCaption(_name(shown)),
          style: AppText.label.copyWith(color: t.textSecondary),
        ),
        const SizedBox(height: AppSpace.xs),
        EqPhaseGraph(
          key: AppKeys.xoPhaseGraph,
          main: design.after,
          compare: design.before,
          groupDelay: false,
          height: height,
          semanticLabel: l10n.xoPhaseGraphCaption(_name(shown)),
        ),
      ],
    ];

    return AppDialog(
      key: AppKeys.xoPhaseDialog,
      title: Row(
        children: [
          Flexible(child: Text(l10n.xoPhaseTitle)),
          const SizedBox(width: AppSpace.s),
          InfoTip(l10n.xoPhaseTip),
        ],
      ),
      content: SizedBox(
        width: wide ? 900 : 640,
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 11, child: SingleChildScrollView(child: choices)),
                  const SizedBox(width: AppSpace.xl),
                  Expanded(
                    flex: 10,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [...graph(220), ...messages],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          choices,
                          const SizedBox(height: AppSpace.m),
                          ...graph(150),
                        ],
                      ),
                    ),
                  ),
                  // Outside the scrolled part: seen before "Load" is pressed.
                  if (messages.isNotEmpty)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 160),
                      child: SingleChildScrollView(child: Column(children: messages)),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          key: AppKeys.xoPhaseCancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: AppKeys.xoPhaseConfirm,
          onPressed: ready ? () => _apply(plan) : null,
          child: Text(
            _busy
                ? l10n.eqAsFirSending
                : (plan.unread.isEmpty ? l10n.firConfirmLoad : l10n.firReading),
          ),
        ),
      ],
    );
  }

  Widget _line(AppTokens t, bool good, String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          good ? Icons.check_circle_outline : Icons.warning_amber_rounded,
          size: 16,
          color: good ? t.ok : t.deviating,
        ),
        const SizedBox(width: AppSpace.s),
        Expanded(
          child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
        ),
      ],
    ),
  );

  /// `Top L   [HP 100 Hz] [LP …]              ✓ ±3°`
  Widget _row(BuildContext context, PhaseWay w, PhaseCorrection? design, String locale) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locked = _locked(w);
    final sel = w == _shown;
    return Material(
      color: sel ? t.bgSelected : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.control),
      child: InkWell(
        key: AppKeys.xoPhaseWay(w.host, w.channel),
        borderRadius: BorderRadius.circular(AppRadii.control),
        onTap: () => setState(() => _shown = w),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: 2),
          child: Row(
            children: [
              SizedBox(
                width: 120,
                child: Text(
                  _name(w),
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(color: locked ? t.textTertiary : t.textPrimary),
                ),
              ),
              Expanded(
                child: Wrap(
                  spacing: AppSpace.s,
                  runSpacing: AppSpace.xs,
                  children: [
                    for (final e in _offered[w]!.entries)
                      FilterChip(
                        key: AppKeys.xoPhaseFilter(w.host, w.channel, e.key),
                        selected: _chosen[w]?.contains(e.key) ?? false,
                        checkmarkColor: t.textPrimary,
                        label: Text('${l10n.slotShort(e.key)} ${formatHz(e.value.freqHz, locale)}'),
                        onSelected: locked || _busy
                            ? null
                            : (on) => setState(() {
                                _shown = w;
                                final slots = {...?_chosen[w]};
                                on ? slots.add(e.key) : slots.remove(e.key);
                                slots.isEmpty ? _chosen.remove(w) : _chosen[w] = slots;
                              }),
                      ),
                  ],
                ),
              ),
              if (locked) ...[
                Icon(Icons.lock_outline, size: 14, color: t.textTertiary),
                const SizedBox(width: AppSpace.xs),
                Text(l10n.xoPhaseLocked, style: AppText.label.copyWith(color: t.textTertiary)),
              ] else if (design != null) ...[
                Icon(
                  design.accurate ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                  size: 16,
                  color: design.accurate ? t.ok : t.deviating,
                ),
                const SizedBox(width: AppSpace.xs),
                Text(
                  l10n.xoPhaseLeft(formatNumber(design.worstDeg, locale, decimals: 0)),
                  style: AppText.label.copyWith(color: t.textSecondary),
                ),
              ] else
                Text(l10n.xoPhaseNotChosen, style: AppText.label.copyWith(color: t.textTertiary)),
            ],
          ),
        ),
      ),
    );
  }

  List<(bool, String)> _lines(BuildContext context, CrossoverPhasePlan plan, String locale) {
    final l10n = context.l10n;
    String n(double v, [int d = 1]) => formatNumber(v, locale, decimals: d);
    if (plan.designs.isEmpty) return [(false, l10n.xoPhaseNothingChosen)];
    final bad = plan.designs.values.where((d) => !d.accurate).toList()
      ..sort((a, b) => b.worstDeg.compareTo(a.worstDeg));
    final cancels = plan.pairs.where((p) => p.cancels).toList()
      ..sort((a, b) => a.after.lossDb.compareTo(b.after.lossDb));
    final rises = plan.pairs.where((p) => p.rises).toList()
      ..sort((a, b) => b.riseDb.compareTo(a.riseDb));
    return [
      if (plan.outOfRange.isNotEmpty)
        (false, l10n.xoPhaseDelayRange(plan.outOfRange.map(_name).join(', '))),
      if (bad.firstOrNull case final d?)
        (
          false,
          l10n.xoPhaseTooLow(n(d.worstDeg, 0), formatHz(d.worstHz, locale), n(d.worstDb)) +
              (_latency == PhaseLatency.short ? ' ${l10n.xoPhaseTryLong}' : ''),
        ),
      for (final (i, p) in cancels.take(2).indexed)
        (
          false,
          l10n.xoPhaseCancels(
                _name(p.low),
                _name(p.high),
                formatHz(p.hz, locale),
                n(p.after.lossDb, 0),
              ) +
              (i == 1 && cancels.length > 2 ? ' ${l10n.xoPhaseMorePairs(cancels.length - 2)}' : ''),
        ),
      if (rises.firstOrNull case final p?)
        (
          false,
          l10n.xoPhaseRises(_name(p.low), _name(p.high), n(p.riseDb), formatHz(p.hz, locale)),
        ),
      if (plan.pairs.isNotEmpty && plan.pairs.every((p) => p.after.lossDb > -1))
        (true, l10n.xoPhaseInPhase),
      for (final e in plan.replaced.entries)
        if (!e.value.name.startsWith(_prefix))
          (false, l10n.xoPhaseReplaces(_name(e.key), e.value.name)),
      if (plan.unreachable.isNotEmpty)
        (
          false,
          l10n.xoPhaseUnreachable(
            plan.unreachable.map((d) => d.displayName).join(', '),
            n(plan.shiftMs, 2),
          ),
        ),
    ];
  }
}
