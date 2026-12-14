import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../problem_texts.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'eq/eq_graph.dart';
import 'problems.dart';
import 'sync_toggle.dart';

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

class _FirPanelState extends State<FirPanel> {
  FirFileException? _fileError;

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

    return Column(
      key: AppKeys.firPanel,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    filter == null ? l10n.firUnknown : (loaded ? filter.name : l10n.firNone),
                    key: AppKeys.firName,
                    style: AppText.cardHeader.copyWith(
                      color: filter == null ? t.textTertiary : t.textPrimary,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.firTaps(
                      FirFilter.tapCount,
                      formatNumber(FirFilter.tapCount / assumedSampleRate * 1000, locale),
                    ),
                    key: AppKeys.firInfo,
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.m),
            SyncToggle(
              key: AppKeys.firBypass,
              label: 'FIR',
              semanticLabel: '${widget.channelName} FIR',
              // Design v4 (4d): the switch reads "on / off" (FIR on = not bypassed).
              value: bypassed == null ? null : !bypassed,
              state: d.stateOf(bypassP),
              onText: l10n.chainFirActive,
              offText: l10n.chainFirBypassed,
              enabled: d.canWrite(bypassP) && !busy && !presetLocked,
              onChanged: (on) => widget.fleet.setFirBypass(d.host, _ch, !on),
            ),
          ],
        ),
        if (loaded && bypassed == true)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s),
            child: Text(
              l10n.firBypassedHint,
              key: AppKeys.firBypassHint,
              style: AppText.body.copyWith(color: t.hint),
            ),
          ),
        if (loaded) ...[
          const SizedBox(height: AppSpace.m),
          EqMiniCurve(
            key: AppKeys.firCurve,
            response: widget.controller.eq.firCurve(filter),
            height: 110,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(l10n.firComputed, style: AppText.label.copyWith(color: t.textTertiary)),
        ],
        if (busy) ...[
          const SizedBox(height: AppSpace.m),
          _Progress(activity: activity, mutes: widget.controller.settings.muteDuringFirLoad),
        ],
        if (!busy && result != null) ...[
          const SizedBox(height: AppSpace.m),
          _resultRow(context, result, bypassed),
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
        const SizedBox(height: AppSpace.l),
        Wrap(
          spacing: AppSpace.s,
          runSpacing: AppSpace.s,
          children: [
            FilledButton.icon(
              key: AppKeys.firLoad,
              onPressed: usable ? _pickAndLoad : null,
              icon: const Icon(Icons.file_open_outlined, size: 18),
              label: Text(l10n.firLoadFile),
            ),
            OutlinedButton(
              key: AppKeys.firRemove,
              onPressed: usable && filter != null && loaded ? _remove : null,
              child: Text(l10n.firRemove),
            ),
            TextButton(
              key: AppKeys.firReadBack,
              onPressed: d.controllable && !busy ? () => widget.fleet.readFir(d.host, _ch) : null,
              child: Text(l10n.firReadBack),
            ),
            if (before != null)
              OutlinedButton(
                key: AppKeys.firRestore,
                onPressed: usable ? () => _restore(before) : null,
                child: Text(l10n.firRestore(before.isUnitImpulse ? l10n.firNone : before.name)),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s),
        Text(
          '${l10n.firFileHelp} ${l10n.firStoredInAmp}',
          style: AppText.label.copyWith(color: t.textTertiary),
        ),
      ],
    );
  }

  /// FIR problems of this output from the problem center (the same ones
  /// the top bar counts).
  List<ActiveProblem> _problems() => [
    for (final p in widget.controller.problems.current)
      if (p.key.startsWith('fir:${_d.host}:$_ch:')) p,
  ];

  Widget _resultRow(BuildContext context, FirWriteResult r, bool? bypassed) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    if (!r.ok) return const SizedBox.shrink(key: AppKeys.firResult);
    final locale = Localizations.localeOf(context).toString();
    final text = r.operation == 'remove'
        ? l10n.firResultRemoved
        : l10n.firResultLoaded(_sci(r.comparison?.maxError ?? 0, locale));
    return Container(
      key: AppKeys.firResult,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
      decoration: BoxDecoration(
        color: t.ok.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.tile),
        border: Border.all(color: t.ok.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, size: 18, color: t.ok),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(
              [
                text,
                if (r.operation == 'load' && bypassed == true) l10n.firStillBypassed,
              ].join(' '),
              style: AppText.body.copyWith(color: t.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  static String _sci(double v, String locale) {
    if (v == 0) return '0';
    final parts = v.toStringAsExponential(1).split('e'); // 3.0e-8
    final mant = locale.startsWith('de') ? parts[0].replaceAll('.', ',') : parts[0];
    const sup = {
      '-': '⁻',
      '0': '⁰',
      '1': '¹',
      '2': '²',
      '3': '³',
      '4': '⁴',
      '5': '⁵',
      '6': '⁶',
      '7': '⁷',
      '8': '⁸',
      '9': '⁹',
    };
    final exp = int.parse(parts[1]).toString().split('').map((c) => sup[c] ?? c).join();
    return '$mant·10$exp';
  }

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

  Future<void> _remove() async {
    final l10n = context.l10n;
    final mute = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(
        title: l10n.firRemoveTitle(widget.channelName),
        body: l10n.firRemoveBody(_d.displayName, widget.channelName),
        confirm: l10n.firRemove,
        mute: widget.controller.settings.muteDuringFirLoad,
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final imp = widget.file.import;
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
            EqMiniCurve(response: widget.controller.eq.firCurve(_preview), height: 90),
            const SizedBox(height: AppSpace.xs),
            Text(l10n.firComputed, style: AppText.label.copyWith(color: t.textTertiary)),
            const SizedBox(height: AppSpace.m),
            TextField(
              key: AppKeys.firDialogName,
              controller: _name,
              maxLength: FirFilter.nameLength,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\x20-\x7e]'))],
              decoration: InputDecoration(
                labelText: l10n.firNameField,
                errorText: _nameOk ? null : l10n.firNameInvalid,
              ),
              onChanged: (_) => setState(() {}),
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
        TextButton(
          key: AppKeys.firCancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: AppKeys.firConfirm,
          onPressed: _nameOk
              ? () =>
                    Navigator.of(context)
                        .pop(_LoadChoice(widget.file.import.toFilter(_name.text.trim()), _mute))
              : null,
          child: Text(l10n.firConfirmLoad),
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
