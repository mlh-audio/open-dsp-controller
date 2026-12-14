import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../screens/channel_workspace_screen.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'state_badges.dart';

/// Speaker preset bar on an output page (addendum 4.4, mockup G3): the
/// preset of this output, its lock, whether the Amp still matches it, and
/// load / save / unlock / detach.
class SpeakerPresetBar extends StatelessWidget {
  const SpeakerPresetBar({
    super.key,
    required this.controller,
    required this.device,
    required this.channel,
  });

  final AppController controller;
  final FleetDevice device;
  final WorkspaceChannel channel;

  int get _ch => channel.index;

  @override
  Widget build(BuildContext context) {
    final presets = controller.speakerPresets;
    return ListenableBuilder(
      listenable: presets,
      builder: (context, _) {
        final t = AppTokens.of(context);
        final l10n = context.l10n;
        final lock = presets.lockOf(device.host, _ch);
        final p = lock?.preset;
        final diffs = p == null ? const <PresetDifference>[] : presets.differences(device, _ch, p);
        final can = device.controllable && !controller.uiLocked && controller.show != null;
        final locked = lock != null && lock.locked;
        final label = AppText.body.copyWith(color: t.textSecondary);
        // Design v4 (DECISIONS 4b, mockups mac_41 / mac_42d): one slim row
        // under the chain. Locked: name, lock and whether the amp still
        // matches, only "Entsperren" on the right.
        final left = Wrap(
          spacing: AppSpace.s,
          runSpacing: AppSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(Icons.speaker_outlined, size: 16, color: t.textSecondary),
            Text(l10n.presetBarTitle, style: label),
            Text(
              p?.name ?? l10n.presetNone,
              key: AppKeys.presetName,
              style: p == null
                  ? label
                  : AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
            ),
            if (lock != null)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                    size: 14,
                    color: locked ? t.textSecondary : t.deviating,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    locked ? l10n.presetStateLocked : l10n.presetStateUnlocked,
                    key: AppKeys.presetState,
                    style: AppText.body.copyWith(color: locked ? t.textSecondary : t.deviating),
                  ),
                  Text(' · ', style: label),
                  if (diffs.isNotEmpty) ...[
                    StatusIcon(statusLook(StatusLevel.warning, t), size: 14),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    diffs.isEmpty ? l10n.presetMatches : l10n.presetDiffers(diffs.length),
                    key: AppKeys.presetDiff,
                    style: AppText.body.copyWith(
                      color: diffs.isEmpty ? t.textSecondary : t.deviating,
                    ),
                  ),
                ],
              ),
          ],
        );
        final actions = Wrap(
          spacing: AppSpace.s,
          runSpacing: AppSpace.xs,
          children: [
            if (p != null && diffs.isNotEmpty)
              TextButton(
                key: AppKeys.presetReapply,
                onPressed: can ? () => _apply(context, p) : null,
                child: Text(l10n.presetReapply),
              ),
            if (!locked) ...[
              OutlinedButton(
                key: AppKeys.presetLoad,
                onPressed: can ? () => _load(context) : null,
                child: Text(l10n.presetLoad),
              ),
              OutlinedButton(
                key: AppKeys.presetSave,
                onPressed: can ? () => _save(context) : null,
                child: Text(l10n.presetSave),
              ),
            ],
            if (lock != null) ...[
              OutlinedButton.icon(
                key: AppKeys.presetLockToggle,
                onPressed: can ? () => presets.setLocked(device.host, _ch, !lock.locked) : null,
                icon: Icon(locked ? Icons.lock_open_rounded : Icons.lock_rounded, size: 15),
                label: Text(locked ? l10n.presetUnlock : l10n.presetLock),
              ),
              if (!locked)
                Tooltip(
                  message: l10n.presetDetachTip,
                  child: OutlinedButton(
                    key: AppKeys.presetDetach,
                    onPressed: can ? () => presets.detach(device.host, _ch) : null,
                    child: Text(l10n.presetDetach),
                  ),
                ),
            ],
          ],
        );
        return Container(
          key: AppKeys.presetBar,
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: t.borderHairline)),
          ),
          child: LayoutBuilder(
            builder: (context, box) => box.maxWidth < 640
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      left,
                      const SizedBox(height: AppSpace.s),
                      actions,
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: left),
                      const SizedBox(width: AppSpace.m),
                      actions,
                    ],
                  ),
          ),
        );
      },
    );
  }

  String get _host => device.host;

  Future<void> _load(BuildContext context) async {
    final choice = await showDialog<({SpeakerPreset preset, bool muteFir})>(
      context: context,
      builder: (_) => SpeakerPresetLibraryDialog(
        controller: controller,
        channelName: '${device.displayName} · ${channelDisplayName(context, device, channel)}',
      ),
    );
    if (choice == null || !context.mounted) return;
    await _apply(context, choice.preset, muteFir: choice.muteFir);
  }

  Future<void> _apply(BuildContext context, SpeakerPreset p, {bool? muteFir}) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final r = await controller.speakerPresets.apply(
      _host,
      _ch,
      p,
      muteFir: muteFir ?? controller.settings.muteDuringFirLoad,
    );
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          r == null
              ? l10n.presetNeedsShow
              : r.ok
              ? l10n.presetApplied(p.name)
              : l10n.presetApplyFailed(p.name),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final name = channelDisplayName(context, device, channel);
    final choice = await showDialog<({String name, bool withPeq, bool withFir})>(
      context: context,
      builder: (_) => SpeakerPresetSaveDialog(
        channelName: '${device.displayName} · $name',
        initialName: name,
        firLoaded: device.firs[_ch]?.filter?.isUnitImpulse == false,
      ),
    );
    if (choice == null) return;
    final presets = controller.speakerPresets;
    final p = presets.capture(
      device,
      _ch,
      choice.name,
      withPeq: choice.withPeq,
      withFir: choice.withFir,
    );
    if (p == null) {
      messenger?.showSnackBar(SnackBar(content: Text(l10n.presetSaveUnknown)));
      return;
    }
    await presets.saveToLibrary(p);
    presets.attach(_host, _ch, p);
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.presetSaved(p.name)), duration: const Duration(seconds: 2)),
    );
  }
}

/// One-line summary of a preset (crossover, PEQ, FIR, limiters).
List<String> speakerPresetSummary(BuildContext context, SpeakerPreset p) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toString();
  String hz(FilterBand b) {
    if (!b.enabled) return l10n.valueOff;
    final f = b.freqHz;
    return f >= 1000
        ? '${formatNumber(f / 1000, locale, decimals: f % 1000 == 0 ? 0 : 1)} kHz'
        : '${formatNumber(f, locale, decimals: 0)} Hz';
  }

  final peq = p.peq;
  final fir = p.fir;
  return [
    l10n.presetSumCrossover(hz(p.highPass), hz(p.lowPass)),
    peq == null ? l10n.presetSumNoPeq : l10n.presetSumPeq(peq.where((b) => b.enabled).length),
    fir == null ? l10n.presetSumNoFir : l10n.presetSumFir(fir.name),
    l10n.presetSumLimiter(
      formatNumber(p.limiter.rmsThresholdVrms, locale),
      formatNumber(p.limiter.peakThresholdVp, locale),
    ),
  ];
}

/// Picks a preset of the library (or of the open show) for one output.
/// Returns the preset and whether to mute while the FIR loads.
class SpeakerPresetLibraryDialog extends StatefulWidget {
  const SpeakerPresetLibraryDialog({super.key, required this.controller, this.channelName});

  final AppController controller;

  /// The output the preset is for; null: the library alone (settings),
  /// to look through and delete, without applying.
  final String? channelName;

  @override
  State<SpeakerPresetLibraryDialog> createState() => _SpeakerPresetLibraryDialogState();
}

class _SpeakerPresetLibraryDialogState extends State<SpeakerPresetLibraryDialog> {
  String? _selected;
  late bool _muteFir = widget.controller.settings.muteDuringFirLoad;

  Future<void> _delete(SpeakerPreset p) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        content: Text(l10n.presetDeleteConfirm(p.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.presetDeleteConfirm,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.presetDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.controller.speakerPresets.deleteFromLibrary(p.id);
    if (mounted && _selected == p.id) setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final presets = widget.controller.speakerPresets;
    return ListenableBuilder(
      listenable: presets,
      builder: (context, _) {
        final channel = widget.channelName;
        final manage = channel == null;
        final list = manage ? presets.library : presets.choices;
        final sel = list.where((p) => p.id == _selected).firstOrNull;
        return AppDialog(
          key: AppKeys.presetLibraryDialog,
          title: Text(manage ? l10n.presetLibraryManageTitle : l10n.presetLibraryTitle(channel)),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (list.isEmpty)
                    Text(
                      l10n.presetLibraryEmpty,
                      style: AppText.body.copyWith(color: t.textSecondary),
                    ),
                  for (final p in list)
                    _PresetTile(
                      key: AppKeys.presetItem(p.id),
                      preset: p,
                      selected: !manage && p.id == _selected,
                      onTap: manage ? null : () => setState(() => _selected = p.id),
                      onDelete: presets.inLibrary(p.id) ? () => _delete(p) : null,
                    ),
                  if (!manage && (sel?.hasFir ?? false))
                    CheckboxListTile(
                      key: AppKeys.presetMuteFir,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _muteFir,
                      onChanged: (v) => setState(() => _muteFir = v ?? true),
                      title: Text(l10n.firMuteDuring),
                    ),
                  if (!manage && list.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s),
                    Text(l10n.presetApplyNote, style: AppText.label.copyWith(color: t.hint)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            if (manage)
              FilledButton(onPressed: () => Navigator.pop(context), child: Text(l10n.close))
            else ...[
              TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
              FilledButton(
                key: AppKeys.presetApply,
                onPressed: sel == null
                    ? null
                    : () => Navigator.pop(context, (preset: sel, muteFir: _muteFir)),
                child: Text(l10n.presetApply),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    super.key,
    required this.preset,
    required this.selected,
    required this.onTap,
    this.onDelete,
  });

  final SpeakerPreset preset;
  final bool selected;

  /// Null: the tile only shows the preset (library in the settings).
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.m),
            decoration: BoxDecoration(
              color: selected ? t.accent.withValues(alpha: 0.12) : t.bgElevated,
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(color: selected ? t.accent : t.borderHairline),
            ),
            child: Row(
              children: [
                if (onTap != null) ...[
                  Icon(
                    selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    size: 18,
                    color: selected ? t.accent : t.textTertiary,
                  ),
                  const SizedBox(width: AppSpace.m),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        preset.name,
                        style: AppText.body.copyWith(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        speakerPresetSummary(context, preset).join(' · '),
                        style: AppText.label.copyWith(color: t.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    key: AppKeys.presetDelete(preset.id),
                    tooltip: l10n.presetDelete,
                    onPressed: onDelete,
                    icon: Icon(Icons.delete_outline, size: 18, color: t.textTertiary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Name and contents for saving an output as a speaker preset.
class SpeakerPresetSaveDialog extends StatefulWidget {
  const SpeakerPresetSaveDialog({
    super.key,
    required this.channelName,
    required this.initialName,
    required this.firLoaded,
  });

  final String channelName;
  final String initialName;
  final bool firLoaded;

  @override
  State<SpeakerPresetSaveDialog> createState() => _SpeakerPresetSaveDialogState();
}

class _SpeakerPresetSaveDialogState extends State<SpeakerPresetSaveDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.initialName);
  bool _withPeq = false;
  late bool _withFir = widget.firLoaded;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _ok() {
    final n = _name.text.trim();
    if (n.isEmpty) return;
    Navigator.pop(context, (name: n, withPeq: _withPeq, withFir: _withFir));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return AppDialog(
      key: AppKeys.presetSaveDialog,
      title: Text(l10n.presetSaveTitle(widget.channelName)),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: AppKeys.presetSaveName,
              controller: _name,
              autofocus: true,
              maxLength: 40,
              decoration: InputDecoration(labelText: l10n.presetName),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _ok(),
            ),
            CheckboxListTile(
              key: AppKeys.presetSaveWithPeq,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _withPeq,
              onChanged: (v) => setState(() => _withPeq = v ?? false),
              title: Text(l10n.presetWithPeq),
              subtitle: Text(
                l10n.presetWithPeqHint,
                style: AppText.label.copyWith(color: t.textTertiary),
              ),
            ),
            CheckboxListTile(
              key: AppKeys.presetSaveWithFir,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _withFir,
              onChanged: widget.firLoaded ? (v) => setState(() => _withFir = v ?? false) : null,
              title: Text(l10n.presetWithFir),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: AppKeys.presetSaveConfirm,
          onPressed: _name.text.trim().isEmpty ? null : _ok,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
