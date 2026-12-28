import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'choice_segments.dart';
import 'danger_dialog.dart';
import 'page_parts.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';

/// The output "Ausgang" page (design v4, DECISIONS 4g; mockups mac_47,
/// mac_47b, ipad_37).
///
/// - Ausgangsmodus Low-Z | 70 V | 100 V: Low-Z proven, the 70/100 V codes
///   derived (violet ?). Changing it in either direction is danger level 3
///   (replaces typing the mode); the question lists what else changes.
/// - Nennimpedanz (fn 72): stored in the amp, effect unknown (?); the
///   limiter calculator suggests it.
/// - Last gemessen: V / A estimate from the live values, only with signal;
///   green when it fits the nominal impedance, orange when far off.
/// - Zustand: the amp's channel status.
/// - Bridge pair card (read-only, meaning derived) with the bridge cable
///   warning, moved here from the limiter.
class OutputPage extends StatefulWidget {
  const OutputPage({
    super.key,
    required this.fleet,
    required this.device,
    required this.output,
    required this.channelName,
    required this.channelNameOf,
    this.offline = false,
    this.isPrepared,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int output;
  final String channelName;

  /// Display name of another output (bridge partner).
  final String Function(int output) channelNameOf;

  /// Offline work (design v4 11): the mode question comes when sending in
  /// the comparison, live values are not shown, changed values are marked.
  final bool offline;

  /// Offline: whether a value was changed since offline work began.
  final bool Function(DeviceParameter p)? isPrepared;

  /// The estimate fits between these factors of the nominal impedance. A
  /// speaker's impedance rises well above its nominal value at resonance
  /// and in the treble, and music makes the estimate move, so only clear
  /// misfits turn orange (half the nominal value: a lower-impedance load
  /// or a short; four times: a wrong speaker or a broken cable).
  static const double fitLow = 0.5;
  static const double fitHigh = 4.0;

  @override
  State<OutputPage> createState() => _OutputPageState();
}

class _OutputPageState extends State<OutputPage> {
  DeviceApplyReport? _last;
  OutputMode? _requested;
  bool _busy = false;

  FleetDevice get _d => widget.device;
  int get _ch => widget.output;

  Widget? _prepared(DeviceParameter p) => widget.offline && (widget.isPrepared?.call(p) ?? false)
      ? PreparedMark(key: AppKeys.fieldPrepared(_d.host, _ch, p.kind.name))
      : null;

  String _modeName(OutputMode m) => switch (m) {
    OutputMode.lowZ => context.l10n.outputModeLowZ,
    OutputMode.line70V => '70 V',
    OutputMode.line100V => '100 V',
  };

  double? get _load => switch (_d.value(DeviceParameter.load(_ch))) {
    final num v => v.toDouble(),
    _ => null,
  };

  Future<void> _change(OutputMode mode) async {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final name = _modeName(mode);
    final load = _load;
    final newer = _d.generation == PlatformGeneration.v119;
    final warning = mode == OutputMode.lowZ
        ? l10n.outputModeWarnLowZ
        : load == null
        ? l10n.outputModeWarnLineNoLoad(name)
        : l10n.outputModeWarnLine(name, formatNumber(load, locale, decimals: 0));
    Widget line(StatusLevel level, String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusIcon(statusLook(level, t), size: 15),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
          ),
        ],
      ),
    );
    final ok = widget.offline
        ? true
        : await showDialog<bool>(
            context: context,
            builder: (_) => DangerDialog(
              key: AppKeys.outputModeDialog,
              title: l10n.outputModeAskTitle(widget.channelName, name),
              warning: warning,
              holdText: l10n.outputModeHold(name),
              extra: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.outputModeAlsoChanges,
                    style: AppText.label.copyWith(
                      color: t.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  // Seen on the 1.19 emulator for 70 V; not yet on an amp.
                  if (newer && mode == OutputMode.line70V)
                    Row(
                      children: [
                        Expanded(child: line(StatusLevel.warning, l10n.outputModeHpChange)),
                        const UnconfirmedMarker(),
                      ],
                    ),
                  line(StatusLevel.warning, l10n.outputModeLimiterChange),
                  if (!newer) line(StatusLevel.info, l10n.outputModeDropChange),
                ],
              ),
            ),
          );
    if (ok != true || !mounted) return;
    setState(() {
      _busy = true;
      _last = null;
      _requested = mode;
    });
    final r = await widget.fleet.setOutputMode(_d.host, _ch, mode);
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
    final locale = Localizations.localeOf(context).toLanguageTag();
    final host = _d.host;
    final ch = _ch;
    final modeP = DeviceParameter.outputMode(ch);
    final loadP = DeviceParameter.load(ch);
    final code = _d.value(modeP) as int?;
    final mode = OutputMode.values.where((m) => m.code == code).firstOrNull;
    final state = _d.stateOf(modeP);
    final usable = _d.controllable && !_busy && code != null;
    final load = _load;
    final last = _last;

    return ListenableBuilder(
      listenable: _d.telemetryListenable,
      builder: (context, _) {
        final channels = _d.telemetry?.channels;
        final tel = channels == null || channels.length <= ch ? null : channels[ch];
        final status = tel?.status;
        final summary = [
          mode == null ? '–' : _modeName(mode),
          if (load != null) '${formatNumber(load, locale, decimals: 0)} Ω',
          if (status != null)
            status.condition == ChannelCondition.openLoad && _d.hadLoad(ch)
                ? l10n.problemChLoadLostTitle
                : l10n.channelStatus(status),
        ].join(' · ');

        Widget label(String text, {String? unverified, String? info}) => SizedBox(
          width: 170,
          child: Row(
            children: [
              Flexible(
                child: Text(text, style: AppText.body.copyWith(color: t.textSecondary)),
              ),
              if (unverified != null) ...[
                const SizedBox(width: 4),
                UnconfirmedMarker(text: unverified),
              ],
              if (info != null) ...[const SizedBox(width: 4), InfoTip(info)],
            ],
          ),
        );
        Widget row(Widget l, List<Widget> children) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.only(top: 4), child: l),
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
        Widget hint(String text) =>
            Text(text, style: AppText.label.copyWith(color: t.textSecondary));

        final estimate = tel?.loadEstimateOhm;
        final fits = estimate != null && load != null && load > 0
            ? estimate >= load * OutputPage.fitLow && estimate <= load * OutputPage.fitHigh
            : null;

        final card = PageCard(
          children: [
            row(label(l10n.outputMode, info: l10n.outputModeExplain), [
              ChoiceSegments<OutputMode>(
                key: AppKeys.outputMode(host, ch),
                label: l10n.channelField(widget.channelName, l10n.outputMode),
                stateText: l10n.parameterState(state),
                enabled: usable,
                value: mode,
                segments: [
                  for (final m in OutputMode.values)
                    ChoiceSegment(
                      m,
                      _modeName(m),
                      enabled: _d.offersOutputMode(ch, m),
                      tooltip: _d.offersOutputMode(ch, m)
                          ? null
                          : l10n.outputModeTooHigh(
                              formatNumber(_d.classMaximum(ch)!.rmsVolts, locale, decimals: 0),
                            ),
                      key: AppKeys.outputModeItem(host, ch, m.code),
                    ),
                ],
                onChanged: (m) {
                  if (m != mode) _change(m);
                },
              ),
              UnconfirmedMarker(text: l10n.outputModeUnverified),
              if (_busy)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                ParameterStateGlyph(state),
              ?_prepared(modeP),
              if (widget.offline)
                SizedBox(
                  width: double.infinity,
                  child: PageNote(l10n.outputOfflineHint, key: AppKeys.outputOfflineHint(host, ch)),
                ),
            ]),
            row(label(l10n.outputLoad, unverified: l10n.outputLoadHint), [
              SizedBox(
                width: 84,
                child: SyncParameterField(
                  key: AppKeys.outputLoad(host, ch),
                  label: l10n.outputLoad,
                  semanticLabel: l10n.channelField(widget.channelName, l10n.outputLoad),
                  showLabel: false,
                  value: load,
                  state: _d.stateOf(loadP),
                  unit: 'Ω',
                  decimals: 1,
                  min: _d.limits.loadOhms.min,
                  max: _d.limits.loadOhms.max,
                  enabled: _d.canWrite(loadP),
                  onSubmitted: (v) => widget.fleet.setParameter(host, loadP, v),
                ),
              ),
              ?_prepared(loadP),
            ]),
            if (widget.offline) ...[
              row(label(l10n.outputMeasured), [hint(l10n.channelBarNotConnected)]),
              row(label(l10n.outputCondition), [hint(l10n.channelBarNotConnected)]),
            ] else ...[
              row(label(l10n.outputMeasured, info: l10n.outputMeasuredInfo), [
                Row(
                  key: AppKeys.outputMeasured(host, ch),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      estimate == null
                          ? '–'
                          : l10n.outputMeasuredValue(formatNumber(estimate, locale, decimals: 1)),
                      style: AppText.value.copyWith(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (fits != null) ...[
                      const SizedBox(width: AppSpace.s),
                      StatusIcon(
                        statusLook(fits ? StatusLevel.ok : StatusLevel.warning, t),
                        size: 12,
                      ),
                    ],
                  ],
                ),
                hint(
                  estimate == null
                      ? l10n.outputMeasuredNone
                      : fits == false
                      ? l10n.outputMeasuredOff
                      : l10n.outputMeasuredFits,
                ),
              ]),
              row(label(l10n.outputCondition), [
                if (status == null)
                  Text('–', style: AppText.body.copyWith(color: t.textPrimary))
                else
                  ChannelStatusChip(
                    status,
                    key: AppKeys.outputCondition(host, ch),
                    hadLoad: _d.hadLoad(ch),
                  ),
              ]),
            ],
            if (last != null)
              Builder(
                builder: (context) {
                  final success = last.error == null && code == _requested?.code;
                  return PageNote(
                    success
                        ? [l10n.outputModeDone, ...last.notes].join(' · ')
                        : l10n.outputModeFailed(last.error ?? l10n.parameterState(state)),
                    key: AppKeys.outputModeResult(host, ch),
                    level: success ? StatusLevel.ok : StatusLevel.error,
                  );
                },
              ),
          ],
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BlockPageHeader(title: l10n.blockOutput, summary: summary),
            PageColumns(main: card, side: [_bridgeCard(context)]),
          ],
        );
      },
    );
  }

  Widget _bridgeCard(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final host = _d.host;
    final pair = _ch ~/ 2;
    final a = pair * 2, b = pair * 2 + 1;
    final bridge = _d.bridged(pair);
    final bridged = bridge == true;
    final rms = _d.value(DeviceParameter.limiter(ParameterKind.rmsThreshold, _ch));
    return PageCard(
      title: l10n.bridgeCardTitle(a + 1, b + 1),
      trailing: UnconfirmedMarker(text: l10n.bridgeCardNote),
      children: [
        Wrap(
          key: AppKeys.bridgeState(host, pair),
          spacing: AppSpace.s,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(
              bridge == null ? '–' : (bridged ? l10n.valueOn : l10n.valueOff),
              style: AppText.body.copyWith(
                color: bridged ? t.deviating : t.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            if (bridge != null)
              Text(
                (switch (_d.pairMode(pair)!) {
                  PairMode.bridged => l10n.bridgeCardOn,
                  PairMode.parallel => l10n.bridgeCardParallel,
                  PairMode.stereo => l10n.bridgeCardOff,
                })(widget.channelNameOf(a), widget.channelNameOf(b)),
                style: AppText.body.copyWith(color: t.textSecondary),
              ),
          ],
        ),
        if (bridged && rms is num) ...[
          const SizedBox(height: AppSpace.s),
          PageNote(
            l10n.limiterBridged(
              a + 1,
              b + 1,
              formatNumber(rms.toDouble() * 2, locale, decimals: 1),
            ),
            key: AppKeys.limiterBridged(host, _ch),
            level: StatusLevel.warning,
          ),
        ],
        // Bridged in the amp: the line above says what that means instead.
        if (!bridged) ...[
          const SizedBox(height: AppSpace.m),
          WarnMessage(text: l10n.ampBridgeWiring),
        ],
      ],
    );
  }
}
