import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../problem_texts.dart';
import '../screens/channel_workspace_screen.dart' show WorkspaceChannel, channelDisplayName;
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'choice_segments.dart';
import 'danger_dialog.dart';
import 'eq/crossover_phase_dialog.dart';
import 'eq/eq_as_fir_dialog.dart';
import 'eq/eq_editor.dart' show formatHz;
import 'eq/eq_graph.dart';
import 'hold_button.dart';
import 'page_parts.dart';
import 'problems.dart';
import 'state_badges.dart';

/// FIR of one output (UI spec 5.4): name and state from the device, the
/// computed curve, bypass, `Load file…`, `Remove`, `Read back`, and the
/// result of the last transfer (read-back compared with what was sent).
///
/// The FIR is not part of the state image: the panel reads it when it
/// opens. Loading and removing are confirmed actions (spec 9); the output
/// is muted during the transfer unless the user opts out.
class FirPanel extends StatefulWidget {
  const FirPanel({
    super.key,
    required this.controller,
    required this.fleet,
    required this.device,
    required this.channel,
    required this.channelName,
  });

  final AppController controller;
  final Fleet fleet;
  final FleetDevice device;

  /// Output index 0..3.
  final int channel;

  /// The output as the user knows it (`Out 1 · Sub L`).
  final String channelName;

  @override
  State<FirPanel> createState() => _FirPanelState();
}

enum _FirView { response, phase, delay }

class _FirPanelState extends State<FirPanel> {
  FirFileException? _fileError;
  _FirView _view = _FirView.response;

  /// The filter last sent from this panel, for `Send again`.
  FirFilter? _lastSent;

  FleetDevice get _d => widget.device;
  int get _ch => widget.channel;

  @override
  void initState() {
    super.initState();
    _readIfUnknown();
  }

  @override
  void didUpdateWidget(FirPanel old) {
    super.didUpdateWidget(old);
    if (old.device.host != _d.host || old.channel != _ch) {
      _fileError = null;
      _lastSent = null;
      _readIfUnknown();
    }
  }

  void _readIfUnknown() {
    if (_d.firs[_ch] != null || _d.firActivity.containsKey(_ch)) return;
    // Not during build: reading notifies the fleet.
    scheduleMicrotask(() {
      if (mounted) widget.fleet.readFir(_d.host, _ch);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = _d;
    final read = d.firs[_ch];
    final filter = read?.filter;
    final activity = d.firActivity[_ch];
    final busy = activity != null;
    // A locked speaker preset owns this FIR (addendum 4.4).
    final presetLock = widget.controller.speakerPresets.lockOf(d.host, _ch);
    final presetLocked = presetLock?.fir ?? false;
    final usable = d.controllable && !busy && !presetLocked;
    final bypassP = DeviceParameter.firBypass(_ch);
    final bypassed = d.value(bypassP) as bool?;
    final loaded = filter != null && !filter.isUnitImpulse;
    final result = d.firResults[_ch];
    final before = d.firBefore[_ch];
    final locale = Localizations.localeOf(context).toString();
    final touch = TouchLayout.of(context);
    final name = filter == null ? l10n.firUnknown : (loaded ? filter.name : l10n.firNone);
    final onText = bypassed == null ? null : (bypassed ? l10n.valueOff : l10n.valueOn);
    final ms = formatNumber(FirFilter.tapCount / assumedSampleRate * 1000, locale);

    final status = busy
        ? _Progress(activity: activity, mutes: widget.controller.settings.muteDuringFirLoad)
        : _status(context, result, filter, bypassed);
    final actions = Wrap(
      spacing: AppSpace.s,
      runSpacing: AppSpace.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          key: AppKeys.firLoad,
          onPressed: usable ? _pickAndLoad : null,
          icon: const Icon(Icons.file_open_outlined, size: 18),
          label: Text(l10n.firLoadFile),
        ),
        OutlinedButton(
          key: AppKeys.firRemove,
          onPressed: usable && loaded ? () => _remove(filter, bypassed) : null,
          child: Text(l10n.firRemove),
        ),
        PopupMenuButton<String>(
          key: AppKeys.firMore,
          tooltip: l10n.eqMore,
          onSelected: (v) {
            switch (v) {
              case 'read':
                widget.fleet.readFir(d.host, _ch);
              case 'eq':
                EqAsFirDialog.open(context, widget.controller, widget.fleet, d, _ch);
              case 'phase':
                CrossoverPhaseDialog.open(context, widget.controller, widget.fleet, d, _ch);
              case 'save':
                if (filter != null) {
                  saveFirFile(widget.controller, filter, l10n, ScaffoldMessenger.maybeOf(context));
                }
              case 'restore':
                if (before != null) _restore(before);
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              key: AppKeys.eqAsFir,
              value: 'eq',
              enabled: EqAsFirDialog.available(widget.controller, d, _ch),
              child: Text(l10n.eqAsFir),
            ),
            PopupMenuItem(
              key: AppKeys.xoPhase,
              value: 'phase',
              enabled: EqAsFirDialog.available(widget.controller, d, _ch),
              child: Text(l10n.xoPhase),
            ),
            PopupMenuItem(
              key: AppKeys.firSaveFile,
              value: 'save',
              enabled: loaded,
              child: Text(l10n.firSaveFile),
            ),
            const PopupMenuDivider(),
            PopupMenuItem(
              key: AppKeys.firReadBack,
              value: 'read',
              enabled: d.controllable && !busy,
              child: Text(l10n.firReadBack),
            ),
            if (before != null)
              PopupMenuItem(
                key: AppKeys.firRestore,
                value: 'restore',
                enabled: usable,
                child: Text(l10n.firRestore(before.isUnitImpulse ? l10n.firNone : before.name)),
              ),
          ],
          child: Container(
            height: touch ? 44 : 36,
            width: touch ? 44 : 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.bgControl,
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Icon(Icons.more_horiz, size: 18, color: t.textSecondary),
          ),
        ),
      ],
    );
    final head = Container(
      key: AppKeys.firPanel,
      padding: const EdgeInsets.all(AppSpace.l),
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.borderHairline),
      ),
      child: Wrap(
        spacing: AppSpace.l,
        runSpacing: AppSpace.m,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PageSwitch(
                key: AppKeys.firBypass,
                name: '${widget.channelName} FIR',
                // Design v4 (4d): the switch reads "on / off" (FIR on = not bypassed).
                value: bypassed == null ? null : !bypassed,
                state: d.stateOf(bypassP),
                enabled: d.canWrite(bypassP) && !busy && !presetLocked,
                onChanged: (on) => _setOn(on, filter, loaded),
              ),
              const SizedBox(width: AppSpace.m),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        name,
                        key: AppKeys.firName,
                        style: AppText.cardHeader.copyWith(
                          color: filter == null ? t.textTertiary : t.textPrimary,
                          fontSize: 16,
                        ),
                      ),
                      if (onText != null && loaded) ...[
                        const SizedBox(width: AppSpace.s),
                        Text(onText, style: AppText.body.copyWith(color: t.textSecondary)),
                      ],
                      const SizedBox(width: AppSpace.xs),
                      UnconfirmedMarker(text: l10n.firTapsUnverified),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.firInfoLine(FirFilter.tapCount, ms),
                    key: AppKeys.firInfo,
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
                ],
              ),
            ],
          ),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: status),
          actions,
        ],
      ),
    );

    final fir = loaded ? widget.controller.eq.firCurve(filter) : null;
    final whole = widget.controller.eq.response(d, ChannelIo.output, _ch).total;
    final graph = fir == null
        ? null
        : _view == _FirView.response
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _legend(context, l10n.legendFir, l10n.legendWholeChannelFir)),
              const SizedBox(height: AppSpace.xs),
              EqGraph(
                key: AppKeys.firCurve,
                response: _flat,
                bands: List<FilterBand?>.filled(filterSlotCount, null),
                selected: peqSlots.first,
                states: List.filled(filterSlotCount, ParameterSyncState.confirmed),
                slots: const {},
                main: fir.total,
                backdrop: whole,
                dbRange: 12,
                height: touch ? 300 : 360,
                enabled: false,
                semanticLabel: l10n.firGraphSemantics(widget.channelName, name),
                formatCursor: (hz, db) =>
                    '${formatHz(hz, locale)} · ${formatNumber(db, locale, decimals: 1)} dB',
                callbacks: _noCallbacks,
              ),
            ],
          )
        : EqPhaseGraph(
            key: AppKeys.firCurve,
            main: fir.total,
            groupDelay: _view == _FirView.delay,
            height: touch ? 300 : 360,
            semanticLabel: l10n.firViewSemantics(
              _view == _FirView.delay ? l10n.eqViewGroupDelay : l10n.eqViewPhase,
              widget.channelName,
            ),
          );
    final show = widget.controller.show;
    final manages = show?.ampOf(d.host)?.firs != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockPageHeader(
          title: l10n.blockFir,
          summary: onText == null || !loaded ? name : '$name · $onText',
          actions: [
            ChoiceSegments<_FirView>(
              key: AppKeys.firView,
              label: l10n.outViewLabel,
              value: _view,
              enabled: loaded,
              onChanged: (v) => setState(() => _view = v),
              segments: [
                ChoiceSegment(_FirView.response, l10n.eqResponse, key: AppKeys.firViewResponse),
                ChoiceSegment(_FirView.phase, l10n.eqViewPhase, key: AppKeys.firViewPhase),
                ChoiceSegment(_FirView.delay, l10n.eqViewGroupDelay, key: AppKeys.firViewDelay),
              ],
            ),
          ],
        ),
        head,
        if (loaded && bypassed == true) ...[
          const SizedBox(height: AppSpace.s),
          Text(
            l10n.firBypassedHint,
            key: AppKeys.firBypassHint,
            style: AppText.body.copyWith(color: t.hint),
          ),
        ],
        ListenableBuilder(
          listenable: widget.controller.problems,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in _problems()) ...[
                const SizedBox(height: AppSpace.s),
                ProblemNotice(
                  controller: widget.controller,
                  problem: p,
                  actionKey: p.code == ProblemCode.firReadbackDiffers && _lastSent != null
                      ? AppKeys.firResend
                      : null,
                  actionLabel: p.code == ProblemCode.firReadbackDiffers && _lastSent != null
                      ? l10n.firResend
                      : l10n.firReadBack,
                  onAction: !usable
                      ? null
                      : p.code == ProblemCode.firReadbackDiffers && _lastSent != null
                      ? () => _send(_lastSent!, mute: widget.controller.settings.muteDuringFirLoad)
                      : () => widget.fleet.readFir(d.host, _ch),
                ),
              ],
            ],
          ),
        ),
        if (presetLocked) ...[
          const SizedBox(height: AppSpace.s),
          Text(
            l10n.presetFirLocked(presetLock!.preset.name),
            key: AppKeys.firPresetLocked,
            style: AppText.label.copyWith(color: t.textSecondary),
          ),
        ],
        if (_fileError != null) ...[
          const SizedBox(height: AppSpace.s),
          _FileError(error: _fileError!),
        ],
        if (graph != null) ...[
          const SizedBox(height: AppSpace.m),
          graph,
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.xs),
            child: Text(l10n.firComputed, style: AppText.label.copyWith(color: t.textTertiary)),
          ),
        ],
        // Only the case that surprises: the show file leaves this FIR out.
        if (show != null && !manages) ...[
          const SizedBox(height: AppSpace.m),
          PageNote(l10n.firSceneNoteUnmanaged),
        ],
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

  Widget _legend(BuildContext context, String main, String back) {
    final t = AppTokens.of(context);
    Widget item(Color c, double h, String s) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 18, height: h, color: c),
        const SizedBox(width: AppSpace.xs),
        Text(s, style: AppText.label.copyWith(color: t.textSecondary)),
      ],
    );
    return Wrap(
      spacing: AppSpace.l,
      children: [item(t.accent, 2, main), item(t.textSecondary.withValues(alpha: 0.55), 1.2, back)],
    );
  }

  /// `● Zurückgelesen: stimmt mit der Datei überein` (or what is known).
  Widget _status(BuildContext context, FirWriteResult? r, FirFilter? filter, bool? bypassed) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final String text;
    var ok = true;
    if (r != null && r.ok) {
      text = [
        r.operation == 'remove' ? l10n.firResultRemoved : l10n.firStatusMatches,
        if (r.operation == 'load' && bypassed == true) l10n.firStillBypassed,
      ].join(' ');
    } else if (filter != null) {
      text = l10n.firStatusRead;
    } else {
      ok = false;
      text = l10n.firUnknown;
    }
    return Row(
      key: r != null ? AppKeys.firResult : null,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: ok ? t.ok : t.textTertiary),
        const SizedBox(width: AppSpace.s),
        Flexible(
          child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
        ),
      ],
    );
  }

  /// Switching on is instant; switching an active, loaded FIR off is a
  /// level 3 question (DECISIONS 4d, mac_44c).
  Future<void> _setOn(bool on, FirFilter? filter, bool loaded) async {
    final l10n = context.l10n;
    if (!on && loaded) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => DangerDialog(
          key: AppKeys.firOffDialog,
          title: l10n.firOffTitle(_shortName),
          warning: l10n.firOffWarn(filter!.name),
          holdText: l10n.firOffHold,
        ),
      );
      if (ok != true || !mounted) return;
    }
    await widget.fleet.setFirBypass(_d.host, _ch, !on);
  }

  String get _shortName => channelDisplayName(context, _d, WorkspaceChannel.output(_ch));

  /// FIR problems of this output from the problem center (the same ones
  /// the top bar counts).
  List<ActiveProblem> _problems() => [
    for (final p in widget.controller.problems.current)
      if (p.key.startsWith('fir:${_d.host}:$_ch:')) p,
  ];

  Future<void> _pickAndLoad() async {
    final c = widget.controller;
    final picked = await c.firFiles.pick();
    if (picked == null || !mounted) return;
    final FirFileImport file;
    try {
      file = FirFileImport.read(picked);
    } on FirFileException catch (e) {
      setState(() => _fileError = e);
      c.eventLog.addProblem(e.problem, device: _d.displayName);
      return;
    }
    setState(() => _fileError = null);
    final choice = await showDialog<_LoadChoice>(
      context: context,
      builder: (_) => _LoadDialog(
        controller: c,
        device: _d.displayName,
        channel: widget.channelName,
        file: file,
        mute: c.settings.muteDuringFirLoad,
        bypassed: _d.value(DeviceParameter.firBypass(_ch)) == true,
      ),
    );
    if (choice == null || !mounted) return;
    await _send(choice.filter, mute: choice.mute);
  }

  Future<void> _send(FirFilter filter, {required bool mute}) async {
    _lastSent = filter;
    await widget.fleet.loadFir(_d.host, _ch, filter, mute: mute);
  }

  Future<void> _remove(FirFilter? filter, bool? bypassed) async {
    final l10n = context.l10n;
    bool? mute;
    if (bypassed == false && filter != null) {
      // Active FIR: level 3 (DECISIONS 4d), with the mute choice.
      var m = widget.controller.settings.muteDuringFirLoad;
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => DangerDialog(
          key: AppKeys.firOffDialog,
          title: l10n.firRemoveTitle(_shortName),
          body: l10n.firRemoveBody(_d.displayName, widget.channelName),
          warning: l10n.firOffWarn(filter.name),
          holdText: l10n.firRemoveHold,
          extra: StatefulBuilder(
            builder: (context, setLocal) => CheckboxListTile(
              key: AppKeys.firDialogMute,
              contentPadding: EdgeInsets.zero,
              value: m,
              onChanged: (v) => setLocal(() => m = v ?? true),
              title: Text(l10n.firMuteDuring),
            ),
          ),
        ),
      );
      if (ok == true) mute = m;
    } else {
      mute = await showDialog<bool>(
        context: context,
        builder: (_) => _ConfirmDialog(
          title: l10n.firRemoveTitle(_shortName),
          body: l10n.firRemoveBody(_d.displayName, widget.channelName),
          confirm: l10n.firRemove,
          mute: widget.controller.settings.muteDuringFirLoad,
        ),
      );
    }
    if (mute == null || !mounted) return;
    _lastSent = null;
    await widget.fleet.removeFir(_d.host, _ch, mute: mute);
  }

  Future<void> _restore(FirFilter before) async {
    final l10n = context.l10n;
    final mute = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(
        title: l10n.firRestoreTitle(widget.channelName),
        body:
            '${before.isUnitImpulse ? l10n.firNone : before.name}\n'
            '${l10n.firConfirmBody(_d.displayName, widget.channelName)}',
        confirm: l10n.firConfirmLoad,
        mute: widget.controller.settings.muteDuringFirLoad,
      ),
    );
    if (mute == null || !mounted) return;
    if (before.isUnitImpulse) {
      _lastSent = null;
      await widget.fleet.removeFir(_d.host, _ch, mute: mute);
    } else {
      await _send(before, mute: mute);
    }
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.activity, required this.mutes});
  final FirActivity activity;
  final bool mutes;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final text = switch (activity) {
      FirActivity.reading => l10n.firReading,
      FirActivity.loading => l10n.firLoading,
      FirActivity.removing => l10n.firRemoving,
    };
    final muted = activity != FirActivity.reading && mutes;
    return Column(
      key: AppKeys.firProgress,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            minHeight: 3,
            color: t.accent,
            backgroundColor: t.borderHairline,
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          muted ? '$text · ${l10n.firMutedDuring}' : text,
          style: AppText.label.copyWith(color: t.textSecondary),
        ),
      ],
    );
  }
}

class _FileError extends StatelessWidget {
  const _FileError({required this.error});
  final FirFileException error;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Container(
      key: AppKeys.firFileError,
      padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.s, AppSpace.m, AppSpace.s),
      decoration: BoxDecoration(
        color: t.deviating.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.tile),
        border: Border.all(color: t.deviating.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: t.deviating),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.firFileError(error.fileName),
                  style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  error.spreadsheet
                      ? l10n.firExcelHint
                      : '${l10n.problemCause(ProblemCode.firFileInvalid)} ${l10n.firFileHelp}',
                  style: AppText.label.copyWith(color: t.textSecondary),
                ),
                if (!error.spreadsheet)
                  Text(
                    l10n.firFileDetail(error.reason),
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadChoice {
  const _LoadChoice(this.filter, this.mute);
  final FirFilter filter;
  final bool mute;
}

/// Confirms a FIR load (spec 9): target, file contents, editable name,
/// mute during the transfer.
class _LoadDialog extends StatefulWidget {
  const _LoadDialog({
    required this.controller,
    required this.device,
    required this.channel,
    required this.file,
    required this.mute,
    required this.bypassed,
  });

  final AppController controller;
  final String device;
  final String channel;
  final FirFileImport file;
  final bool mute;
  final bool bypassed;

  @override
  State<_LoadDialog> createState() => _LoadDialogState();
}

class _LoadDialogState extends State<_LoadDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.file.proposedName);
  late bool _mute = widget.mute;
  late final FirFilter _preview = FirFilter(name: '', taps: widget.file.import.taps);

  static final RegExp _printable = RegExp(r'^[\x20-\x7e]{1,32}$');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _nameOk => _printable.hasMatch(_name.text) && _name.text.trim().isNotEmpty;

  /// Largest boost of the file's curve (20 Hz … 20 kHz).
  late final ({double db, double hz}) _boost = () {
    final r = widget.controller.eq.firCurve(_preview).total;
    var best = (db: double.negativeInfinity, hz: 1000.0);
    for (var i = 0; i < r.freqs.length; i++) {
      final f = r.freqs[i];
      if (f < 20 || f > 20000) continue;
      if (r.magnitudeDb[i] > best.db) best = (db: r.magnitudeDb[i], hz: f);
    }
    return best;
  }();

  /// Above +6 dB: orange + 2 s hold (DECISIONS 4d, proposal).
  bool get _tooLoud => _boost.db > 6.0;

  void _confirm() =>
      Navigator.of(context).pop(_LoadChoice(widget.file.import.toFilter(_name.text.trim()), _mute));

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final imp = widget.file.import;
    final locale = Localizations.localeOf(context).toString();
    return AppDialog(
      key: AppKeys.firDialog,
      title: Text(l10n.firConfirmTitle(widget.channel)),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.firConfirmBody(widget.device, widget.channel)),
            const SizedBox(height: AppSpace.m),
            Text(
              '${widget.file.fileName} · '
              '${imp.padded ? l10n.firPadded(imp.valuesInFile) : l10n.firValues(imp.valuesInFile)}',
              key: AppKeys.firDialogValues,
              style: AppText.label.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: AppSpace.s),
            EqMiniCurve(response: widget.controller.eq.firCurve(_preview), height: 120, axes: true),
            const SizedBox(height: AppSpace.xs),
            Text(l10n.firComputed, style: AppText.label.copyWith(color: t.textTertiary)),
            const SizedBox(height: AppSpace.m),
            Row(
              key: AppKeys.firDialogBoost,
              children: [
                Text(l10n.firMaxBoostLabel, style: AppText.body.copyWith(color: t.textSecondary)),
                const SizedBox(width: AppSpace.m),
                Text(
                  l10n.firMaxBoost(
                    '${_boost.db >= 0 ? '+' : ''}${formatNumber(_boost.db, locale, decimals: 1)}',
                    formatHz(_boost.hz, locale),
                  ),
                  style: AppText.body.copyWith(
                    color: _tooLoud ? t.deviating : t.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: AppSpace.s),
                Icon(
                  _tooLoud ? Icons.warning_amber_rounded : Icons.circle,
                  size: _tooLoud ? 16 : 8,
                  color: _tooLoud ? t.deviating : t.ok,
                ),
              ],
            ),
            if (_tooLoud)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.xs),
                child: Text(l10n.firBoostWarn, style: AppText.label.copyWith(color: t.deviating)),
              ),
            const SizedBox(height: AppSpace.m),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    l10n.firNameLabel,
                    style: AppText.body.copyWith(color: t.textSecondary),
                  ),
                ),
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: TextField(
                    key: AppKeys.firDialogName,
                    controller: _name,
                    maxLength: FirFilter.nameLength,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\x20-\x7e]'))],
                    decoration: InputDecoration(
                      helperText: l10n.firNameHint,
                      counterText: '',
                      errorText: _nameOk ? null : l10n.firNameInvalid,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            CheckboxListTile(
              key: AppKeys.firDialogMute,
              contentPadding: EdgeInsets.zero,
              value: _mute,
              onChanged: (v) => setState(() => _mute = v ?? true),
              title: Text(l10n.firMuteDuring),
            ),
            if (widget.bypassed)
              Text(l10n.firBypassedHint, style: AppText.label.copyWith(color: t.hint)),
          ],
        ),
      ),
      actions: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              key: AppKeys.firCancel,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            if (_tooLoud)
              HoldButton(
                key: AppKeys.firBoostHold,
                icon: Icons.touch_app_outlined,
                label: l10n.firBoostHold,
                text: l10n.firBoostHold,
                level: HoldLevel.danger,
                hold: const Duration(seconds: 2),
                enabled: _nameOk,
                onConfirmed: _confirm,
              )
            else
              FilledButton(
                key: AppKeys.firConfirm,
                onPressed: _nameOk ? _confirm : null,
                child: Text(l10n.firConfirmLoad),
              ),
          ],
        ),
      ],
    );
  }
}

/// Confirms remove / restore; returns the mute choice or null.
class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({
    required this.title,
    required this.body,
    required this.confirm,
    required this.mute,
  });

  final String title;
  final String body;
  final String confirm;
  final bool mute;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  late bool _mute = widget.mute;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppDialog(
      key: AppKeys.firDialog,
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.body),
            const SizedBox(height: AppSpace.s),
            CheckboxListTile(
              key: AppKeys.firDialogMute,
              contentPadding: EdgeInsets.zero,
              value: _mute,
              onChanged: (v) => setState(() => _mute = v ?? true),
              title: Text(l10n.firMuteDuring),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.firCancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: AppKeys.firConfirm,
          onPressed: () => Navigator.of(context).pop(_mute),
          child: Text(widget.confirm),
        ),
      ],
    );
  }
}
