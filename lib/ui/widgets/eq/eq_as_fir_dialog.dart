import 'dart:convert' show utf8;

import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../app/eq_as_fir.dart';
import '../../../app/fleet.dart';
import '../../../app/show_library.dart';
import '../../../core/core.dart';
import '../../keys.dart';
import '../../l10n_ext.dart';
import '../../screens/channel_workspace_screen.dart' show WorkspaceChannel, channelDisplayName;
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../app_dialog.dart';
import '../choice_segments.dart';
import '../hold_button.dart';
import '../state_badges.dart';
import 'eq_editor.dart';
import 'eq_graph.dart';

/// "EQ as FIR" (E3): makes a FIR from the output's EQ bands, shows how well
/// 512 taps follow them, and loads it. Bands the group or a speaker preset
/// owns stay in the EQ.
class EqAsFirDialog extends StatefulWidget {
  const EqAsFirDialog({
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

  /// False when the output cannot take a FIR now or its FIR is locked by a
  /// speaker preset.
  static bool available(AppController c, FleetDevice d, int ch) =>
      d.controllable &&
      !c.uiLocked &&
      !d.firActivity.containsKey(ch) &&
      !(c.speakerPresets.lockOf(d.host, ch)?.fir ?? false);

  static Future<void> open(BuildContext context, AppController c, Fleet f, FleetDevice d, int ch) =>
      showDialog<void>(
        context: context,
        builder: (_) => EqAsFirDialog(controller: c, fleet: f, device: d, output: ch),
      );

  @override
  State<EqAsFirDialog> createState() => _EqAsFirDialogState();
}

class _EqAsFirDialogState extends State<EqAsFirDialog> {
  /// Active bands of the output that may go into the FIR.
  late final Map<int, FilterBand> _bands = _offered();
  late Set<int> _chosen = _fitting();
  FirPhase _phase = FirPhase.linear;
  bool _bandsOff = true;
  bool _delayOthers = false;
  late bool _mute = widget.controller.settings.muteDuringFirLoad;
  bool _busy = false;
  final Map<String, EqFirDesign> _designs = {};

  FleetDevice get _d => widget.device;
  int get _ch => widget.output;

  Map<int, FilterBand> _offered() {
    final c = widget.controller;
    final ref = (host: _d.host, io: ChannelIo.output, channel: _ch);
    final group = c.groups.groupOf(ref);
    final member = c.groups.memberOf(ref);
    final locked = c.speakerPresets.lockOf(_d.host, _ch)?.slots ?? const <int>{};
    return {
      for (var s = 0; s < filterSlotCount; s++)
        if (!locked.contains(s) &&
            !(group != null &&
                member != null &&
                group.peqSlots.contains(s) &&
                group.owns(member, s)))
          if (_d.value(DeviceParameter.filterBand(_ch, ChannelIo.output, s)) case final FilterBand b
              when b.enabled)
            s: b,
    };
  }

  /// Proposed: every PEQ band 512 taps can follow. The crossover stays in
  /// the EQ: it protects the speaker and is steep and low.
  Set<int> _fitting() => {
    for (final e in _bands.entries)
      if (peqSlots.contains(e.key) && EqToFir.design({e.key: e.value}, FirPhase.linear).accurate)
        e.key,
  };

  EqFirDesign get _design {
    final slots = _chosen.toList()..sort();
    return _designs['${_phase.name}:${slots.join(',')}'] ??= EqToFir.design({
      for (final s in slots) s: _bands[s]!,
    }, _phase);
  }

  String get _name => channelDisplayName(context, _d, WorkspaceChannel.output(_ch));

  FirFilter _filter(EqFirDesign d) =>
      FirFilter(name: FirFileImport.proposeName('EQ $_name.'), taps: d.taps);

  Future<void> _apply(EqFirDesign design) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final r = await EqAsFir.apply(
      widget.fleet,
      _d,
      _ch,
      _filter(design),
      bandsOff: _bandsOff ? _chosen : const {},
      delayOthersMs: _delayOthers ? design.latencyMs : 0,
      mute: _mute,
    );
    if (mounted) navigator.pop();
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: AppKeys.eqAsFirResult,
          content: Text(switch (r) {
            EqAsFirResult.done => l10n.eqAsFirDone,
            EqAsFirResult.unavailable => l10n.eqAsFirUnavailable,
            EqAsFirResult.firFailed => l10n.eqAsFirFailed,
            EqAsFirResult.partly => l10n.eqAsFirPartly,
          }),
        ),
      );
  }

  Future<void> _save(EqFirDesign design) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    await saveFirFile(widget.controller, _filter(design), l10n, messenger);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(double v, [int d = 1]) => formatNumber(v, locale, decimals: d);
    if (_bands.isEmpty) {
      return AppDialog(
        key: AppKeys.eqAsFirDialog,
        title: Text(l10n.eqAsFirTitle(_name)),
        content: Text(l10n.eqAsFirNoBands),
        actions: [
          TextButton(
            key: AppKeys.eqAsFirCancel,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.close),
          ),
        ],
      );
    }
    final design = _design;
    final linear = _phase == FirPhase.linear;
    final canDelay = linear && EqAsFir.canDelayOthers(_d, _ch, design.latencyMs);
    final old = _d.firs[_ch]?.filter;
    final replaces = old != null && !old.isUnitImpulse ? old.name : null;
    final hp = _bands[highPassSlot];
    final hpGoes = _bandsOff && _chosen.contains(highPassSlot) && hp != null;
    final boost = design.response.magnitudeDb.reduce((a, b) => a > b ? a : b);
    final doubled = !_bandsOff;
    final danger = hpGoes || (doubled && boost > 6);
    final ready =
        _chosen.isNotEmpty && !_busy && EqAsFirDialog.available(widget.controller, _d, _ch);

    Widget line(bool good, String text, {Key? key}) => Padding(
      key: key,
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
    Widget check(Key key, bool value, String text, ValueChanged<bool>? onChanged, {String? tip}) =>
        Row(
          children: [
            Expanded(
              child: CheckboxListTile(
                key: key,
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding: EdgeInsets.zero,
                value: value,
                onChanged: onChanged == null ? null : (v) => onChanged(v ?? false),
                title: Text(text, style: AppText.body),
              ),
            ),
            if (tip != null) InfoTip(tip),
          ],
        );

    return AppDialog(
      key: AppKeys.eqAsFirDialog,
      title: Text(l10n.eqAsFirTitle(_name)),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ChoiceSegments<FirPhase>(
                    key: AppKeys.eqAsFirPhase,
                    label: l10n.eqViewPhase,
                    value: _phase,
                    onChanged: (v) => setState(() {
                      _phase = v;
                      if (v != FirPhase.linear) _delayOthers = false;
                    }),
                    segments: [
                      ChoiceSegment(
                        FirPhase.linear,
                        l10n.eqAsFirLinear,
                        key: AppKeys.eqAsFirLinear,
                      ),
                      ChoiceSegment(FirPhase.asEq, l10n.eqAsFirLikeEq, key: AppKeys.eqAsFirLikeEq),
                    ],
                  ),
                  const SizedBox(width: AppSpace.s),
                  InfoTip(l10n.eqAsFirPhaseTip),
                ],
              ),
              const SizedBox(height: AppSpace.m),
              Wrap(
                spacing: AppSpace.s,
                runSpacing: AppSpace.s,
                children: [
                  for (final e in _bands.entries)
                    FilterChip(
                      key: AppKeys.eqAsFirBand(e.key),
                      selected: _chosen.contains(e.key),
                      checkmarkColor: t.textPrimary,
                      label: Text(switch (e.key) {
                        highPassSlot => '${l10n.pvHighPass} · ${formatHz(e.value.freqHz, locale)}',
                        lowPassSlot => '${l10n.pvLowPass} · ${formatHz(e.value.freqHz, locale)}',
                        final s =>
                          '$s · ${formatHz(e.value.freqHz, locale)}'
                              '${e.value.gainDb == 0 ? '' : ' · ${e.value.gainDb > 0 ? '+' : ''}${n(e.value.gainDb)} dB'}',
                      }),
                      onSelected: (on) => setState(() {
                        _chosen = {..._chosen};
                        on ? _chosen.add(e.key) : _chosen.remove(e.key);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.m),
              EqGraph(
                key: AppKeys.eqAsFirGraph,
                response: _flat,
                bands: List<FilterBand?>.filled(filterSlotCount, null),
                selected: peqSlots.first,
                states: List.filled(filterSlotCount, ParameterSyncState.confirmed),
                slots: const {},
                main: design.response,
                backdrop: design.target,
                backdropDashed: true,
                dbRange: boost > 11 ? 24 : 12,
                height: 150,
                enabled: false,
                semanticLabel: l10n.eqAsFirGraph(_name),
                formatCursor: (hz, db) => '${formatHz(hz, locale)} · ${n(db)} dB',
                callbacks: _noCallbacks,
              ),
              if (_chosen.isEmpty)
                line(false, l10n.eqAsFirNothingChosen)
              else if (design.accurate)
                line(true, l10n.eqAsFirGood(n(design.worstDb)), key: AppKeys.eqAsFirDeviation)
              else
                line(
                  false,
                  l10n.eqAsFirBad(n(design.worstDb), formatHz(design.worstHz, locale)),
                  key: AppKeys.eqAsFirDeviation,
                ),
              if (hpGoes) line(false, l10n.hpOffWarnOutput(formatHz(hp.freqHz, locale))),
              if (doubled) line(false, l10n.eqAsFirDoubled),
              if (replaces != null) line(false, l10n.eqAsFirReplaces(replaces)),
              const SizedBox(height: AppSpace.s),
              check(
                AppKeys.eqAsFirBandsOff,
                _bandsOff,
                l10n.eqAsFirBandsOff,
                (v) => setState(() => _bandsOff = v),
              ),
              if (linear)
                check(
                  AppKeys.eqAsFirDelayOthers,
                  _delayOthers && canDelay,
                  l10n.eqAsFirDelayOthers(n(design.latencyMs, 2)),
                  canDelay ? (v) => setState(() => _delayOthers = v) : null,
                  tip: l10n.eqAsFirDelayTip(n(design.latencyMs, 2)),
                ),
              check(
                AppKeys.eqAsFirMute,
                _mute,
                l10n.firMuteDuring,
                (v) => setState(() => _mute = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        Row(
          children: [
            TextButton(
              key: AppKeys.eqAsFirSave,
              onPressed: _chosen.isEmpty ? null : () => _save(design),
              child: Text(l10n.firSaveFile),
            ),
            const Spacer(),
            TextButton(
              key: AppKeys.eqAsFirCancel,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            const SizedBox(width: AppSpace.s),
            if (danger)
              HoldButton(
                key: AppKeys.eqAsFirHold,
                icon: Icons.touch_app_outlined,
                label: l10n.firBoostHold,
                text: l10n.firBoostHold,
                level: HoldLevel.danger,
                hold: const Duration(seconds: 2),
                enabled: ready,
                onConfirmed: () => _apply(design),
              )
            else
              FilledButton(
                key: AppKeys.eqAsFirConfirm,
                onPressed: ready ? () => _apply(design) : null,
                child: Text(_busy ? l10n.eqAsFirSending : l10n.firConfirmLoad),
              ),
          ],
        ),
      ],
    );
  }

  static final ChannelEqResponse _flat = ChannelEqResponse.of(const []);

  static final EqGraphCallbacks _noCallbacks = EqGraphCallbacks(
    onSelect: (_) {},
    onDrag: (_, _) {},
    onDragEnd: (_) {},
    onQ: (_, _) {},
    onEditValues: (_) {},
    onZoom: (_, _) {},
  );
}

/// Saves [filter] as a text file (one coefficient per line) and says so.
Future<void> saveFirFile(
  AppController c,
  FirFilter filter,
  AppLocalizations l10n,
  ScaffoldMessengerState? messenger,
) async {
  String text;
  try {
    final where = await c.showFiles.saveFir(
      ShowLibrary.fileNameOf(filter.name, extension: 'txt'),
      utf8.encode(filter.toText()),
    );
    if (where == null) return;
    text = l10n.firSaved;
  } on Object {
    text = l10n.settingsExportFailed;
  }
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(key: AppKeys.firSaveResult, content: Text(text)));
}
