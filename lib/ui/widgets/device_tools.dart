import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../app/settings.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'dynamics_panels.dart';

/// `Device › Tools` (addendum 4.3, spec 8.1/8.2): the amp's own scene slots
/// and preset (.sd) files. Not part of the main flow: show scenes live
/// under Scenes. Offline nothing here is offered (nothing is sent).
class DeviceToolsSection extends StatelessWidget {
  const DeviceToolsSection({super.key, required this.controller, required this.device});

  final AppController controller;
  final FleetDevice device;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final host = device.host;
    final offline = controller.mode == AppMode.offline;
    final can = !offline && device.controllable && device.sceneJob == null && !controller.uiLocked;
    return BlockSection(
      key: AppKeys.toolsSection(host),
      title: l10n.toolsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.s,
            children: [
              OutlinedButton.icon(
                key: AppKeys.toolsSlots(host),
                onPressed: can ? () => showDeviceSlotsDialog(context, controller, host) : null,
                icon: const Icon(Icons.view_list_outlined, size: 18),
                label: Text(l10n.toolsSlots),
              ),
              OutlinedButton.icon(
                key: AppKeys.toolsExport(host),
                onPressed: can ? () => exportPresetWithDialog(context, controller, device) : null,
                icon: const Icon(Icons.file_download_outlined, size: 18),
                label: Text(l10n.toolsExport),
              ),
              OutlinedButton.icon(
                key: AppKeys.toolsImport(host),
                onPressed: can ? () => importPresetWithDialog(context, controller, device) : null,
                icon: const Icon(Icons.file_upload_outlined, size: 18),
                label: Text(l10n.toolsImport),
              ),
            ],
          ),
          if (device.sceneJob != null) ...[
            const SizedBox(height: AppSpace.s),
            _Busy(_jobText(context, device.sceneJob!), key: AppKeys.toolsBusy(host)),
          ],
          BlockNote(offline ? l10n.toolsOffline : l10n.toolsIntro),
        ],
      ),
    );
  }
}

String _jobText(BuildContext context, SceneJob job) {
  final l10n = context.l10n;
  return switch (job) {
    SceneJob.saving => l10n.sceneBusySaving,
    SceneJob.recalling => l10n.slotBusyRecall,
    SceneJob.importing => l10n.importBusy,
    SceneJob.clearing => l10n.slotBusyClear,
    SceneJob.exporting => l10n.exportBusy,
  };
}

class _Busy extends StatelessWidget {
  const _Busy(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      children: [
        const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: AppSpace.s),
        Expanded(
          child: Text(text, style: AppText.label.copyWith(color: t.textSecondary)),
        ),
      ],
    );
  }
}

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(text, key: AppKeys.toolsMessage)));
}

// -- Device slots ------------------------------------------------------------

/// The amp's scene slot list: recall, save here, clear all names.
Future<void> showDeviceSlotsDialog(BuildContext context, AppController controller, String host) =>
    showDialog<void>(
      context: context,
      builder: (context) => _SlotsDialog(controller: controller, host: host),
    );

class _SlotsDialog extends StatefulWidget {
  const _SlotsDialog({required this.controller, required this.host});
  final AppController controller;
  final String host;

  @override
  State<_SlotsDialog> createState() => _SlotsDialogState();
}

class _SlotsDialogState extends State<_SlotsDialog> {
  String? _result;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.fleet?.readSceneDirectory(widget.host);
    });
  }

  FleetDevice? get _device =>
      widget.controller.fleet?.devices.where((d) => d.host == widget.host).firstOrNull;

  /// Show scene stored in [slot] of this amp, if any.
  String? _showScene(int slot) {
    final amp = widget.controller.show?.ampOf(widget.host);
    if (amp == null) return null;
    return widget.controller.scenes.scenes
        .where((s) => s.slot == slot && s.storedIn.contains(amp.id))
        .firstOrNull
        ?.name;
  }

  void _done(String text, {bool failed = false}) {
    if (!mounted) return;
    setState(() {
      _result = text;
      _failed = failed;
    });
  }

  Future<void> _recall(SceneSlot slot) async {
    final l10n = context.l10n;
    final d = _device;
    if (d == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        key: AppKeys.slotRecallDialog,
        title: Text(l10n.slotRecallTitle(slot.index + 1, slot.name ?? '')),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.slotRecallBody),
              if (d.carriesSignal) BlockNote(l10n.sceneSignalNote, icon: Icons.graphic_eq),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.slotRecallConfirm,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.slotRecall),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final r = await widget.controller.recallDeviceSlot(widget.host, slot.index, slot.name ?? '');
    if (r == null) return;
    if (r.erasedSlotLoaded) {
      _done(l10n.slotResultErased(slot.index + 1), failed: true);
    } else if (r.ok) {
      _done(l10n.slotResultRecalled(slot.index + 1));
    } else {
      _done(l10n.slotResultFailed(r.error ?? l10n.importDiffers(_mismatches(r))), failed: true);
    }
  }

  Future<void> _save(SceneSlot slot) async {
    final l10n = context.l10n;
    final d = _device;
    if (d == null) return;
    final show = _showScene(slot.index);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => _SlotSaveDialog(
        slot: slot,
        initial: slot.name ?? ShowEditor.deviceSlotName(d.sceneName ?? '', slot.index),
        showScene: show,
      ),
    );
    if (text == null) return;
    final r = await widget.controller.saveDeviceSlot(widget.host, slot.index, text);
    if (r == null) return;
    r.ok
        ? _done(l10n.slotResultSaved(slot.index + 1))
        : _done(l10n.slotResultFailed(r.error ?? '–'), failed: true);
  }

  Future<void> _clearAll(SceneDirectory dir) async {
    final l10n = context.l10n;
    final amp = widget.controller.show?.ampOf(widget.host);
    final showScenes =
        amp != null && widget.controller.scenes.scenes.any((s) => s.storedIn.contains(amp.id));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        key: AppKeys.slotClearDialog,
        title: Text(l10n.slotClearTitle),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.slotClearBody),
              const SizedBox(height: AppSpace.s),
              for (final s in dir.used) Text('${s.index + 1}  ${s.name}'),
              if (showScenes)
                BlockNote(l10n.slotClearShowScenes, icon: Icons.warning_amber_rounded),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.slotClearConfirm,
            style: FilledButton.styleFrom(backgroundColor: AppTokens.of(context).error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.slotClearConfirm),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final r = await widget.controller.clearDeviceSlotNames(widget.host);
    if (r == null) return;
    r.ok
        ? _done(l10n.slotResultCleared)
        : _done(l10n.slotResultFailed(r.error ?? '–'), failed: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final fleet = widget.controller.fleet;
    return ListenableBuilder(
      listenable: Listenable.merge([?fleet, widget.controller]),
      builder: (context, _) {
        final d = _device;
        final dir = d?.sceneDirectory;
        final busy = d?.sceneJob != null || (d?.sceneDirectoryReading ?? false);
        final can = d != null && d.controllable && !busy && !widget.controller.uiLocked;
        return AppDialog(
          key: AppKeys.slotsDialog,
          title: Text(l10n.slotsTitle(d?.displayName ?? widget.host)),
          content: SizedBox(
            width: 520,
            height: 440,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (d?.sceneJob != null)
                  _Busy(_jobText(context, d!.sceneJob!))
                else if (d?.sceneDirectoryReading ?? false)
                  _Busy(l10n.slotsReading),
                if (_result != null)
                  BlockNote(
                    _result!,
                    key: AppKeys.slotResult,
                    icon: _failed ? Icons.error_outline : Icons.check_circle_outline,
                    color: _failed ? t.error : t.ok,
                  ),
                if (dir == null && d?.sceneDirectoryProblem != null)
                  BlockNote(l10n.slotsReadFailed, icon: Icons.error_outline, color: t.error),
                if (dir != null)
                  Expanded(
                    child: ListView(
                      children: [
                        for (final s in dir.slots)
                          _SlotRow(
                            slot: s,
                            showScene: _showScene(s.index),
                            enabled: can,
                            onRecall: () => _recall(s),
                            onSave: () => _save(s),
                          ),
                      ],
                    ),
                  ),
                if (dir != null) BlockNote(l10n.slotsCountNote(dir.slotCount)),
              ],
            ),
          ),
          actions: [
            if (dir != null)
              TextButton(
                key: AppKeys.slotClearAll,
                style: TextButton.styleFrom(foregroundColor: t.error),
                onPressed: can && dir.used.isNotEmpty ? () => _clearAll(dir) : null,
                child: Text(l10n.slotClearAll),
              ),
            TextButton(
              key: AppKeys.slotsClose,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.close),
            ),
          ],
        );
      },
    );
  }
}

/// Name for "Save here"; pops the ASCII slot name, or null.
class _SlotSaveDialog extends StatefulWidget {
  const _SlotSaveDialog({required this.slot, required this.initial, this.showScene});
  final SceneSlot slot;
  final String initial;
  final String? showScene;

  @override
  State<_SlotSaveDialog> createState() => _SlotSaveDialogState();
}

class _SlotSaveDialogState extends State<_SlotSaveDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final slot = widget.slot;
    return AppDialog(
      key: AppKeys.slotSaveDialog,
      title: Text(l10n.slotSaveTitle(slot.index + 1)),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: AppKeys.slotNameField,
              controller: _name,
              maxLength: SceneDirectory.nameLength,
              decoration: InputDecoration(labelText: l10n.slotNameLabel),
            ),
            if (!slot.isEmpty)
              BlockNote(
                l10n.slotSaveOverwrite(slot.index + 1, slot.name!),
                icon: Icons.warning_amber_rounded,
              ),
            if (widget.showScene != null) BlockNote(l10n.slotSaveShowScene(widget.showScene!)),
            BlockNote(l10n.scenePowerWarning, icon: Icons.power_outlined),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppKeys.slotSaveConfirm,
          onPressed: () =>
              Navigator.of(context).pop(ShowEditor.deviceSlotName(_name.text, slot.index)),
          child: Text(l10n.slotSave),
        ),
      ],
    );
  }
}

int _mismatches(DeviceApplyReport r) => r.importResult?.mismatchedFields.length ?? 0;

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slot,
    required this.showScene,
    required this.enabled,
    required this.onRecall,
    required this.onSave,
  });

  final SceneSlot slot;
  final String? showScene;
  final bool enabled;
  final VoidCallback onRecall;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final empty = slot.isEmpty;
    return Semantics(
      key: AppKeys.slotRow(slot.index),
      container: true,
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '${slot.index + 1}',
                style: AppText.value.copyWith(color: t.textTertiary),
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      empty ? l10n.slotEmpty : slot.name!,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(
                        color: empty ? t.textTertiary : t.textPrimary,
                        fontStyle: empty ? FontStyle.italic : null,
                      ),
                    ),
                  ),
                  if (showScene != null) ...[
                    const SizedBox(width: AppSpace.s),
                    Flexible(
                      child: Text(
                        l10n.slotShowTag(showScene!),
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label.copyWith(color: t.textSecondary),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!empty)
              TextButton(
                key: AppKeys.slotRecall(slot.index),
                onPressed: enabled ? onRecall : null,
                child: Text(l10n.slotRecall),
              ),
            TextButton(
              key: AppKeys.slotSave(slot.index),
              onPressed: enabled ? onSave : null,
              child: Text(l10n.slotSave),
            ),
          ],
        ),
      ),
    );
  }
}

// -- Preset files --------------------------------------------------------------

/// Asks whether to include the FIR filters, then reads the amp and saves
/// the .sd file. Reads only.
Future<void> exportPresetWithDialog(
  BuildContext context,
  AppController controller,
  FleetDevice device,
) async {
  final l10n = context.l10n;
  var withFir = true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AppDialog(
        key: AppKeys.exportDialog,
        title: Text(l10n.exportTitle(device.displayName)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.exportBody),
              CheckboxListTile(
                key: AppKeys.exportWithFir,
                contentPadding: EdgeInsets.zero,
                value: withFir,
                onChanged: (v) => setState(() => withFir = v ?? false),
                title: Text(l10n.exportWithFir),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.exportConfirm,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.exportConfirm),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return;
  final where = await controller.exportPresetFile(device.host, includeFir: withFir);
  if (!context.mounted) return;
  // Cancelled saves say nothing; a failed read is in the problem list.
  if (where != null) _snack(context, l10n.exportDone(where));
}

/// Picks a .sd file, shows what it holds and imports it after the user
/// confirms (spec 8.2).
Future<void> importPresetWithDialog(
  BuildContext context,
  AppController controller,
  FleetDevice device,
) async {
  final l10n = context.l10n;
  final info = await controller.pickPresetFile(device.host);
  if (info == null || !context.mounted) return;
  if (info.invalid) {
    _snack(context, l10n.importInvalid(info.fileName));
    return;
  }
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _ImportDialog(controller: controller, device: device, info: info),
  );
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({required this.controller, required this.device, required this.info});
  final AppController controller;
  final FleetDevice device;
  final PresetFileInfo info;

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  bool _classOk = false;
  bool _applyFir = false;
  bool _running = false;
  DeviceApplyReport? _report;

  Future<void> _import() async {
    setState(() => _running = true);
    final r = await widget.controller.importPresetFile(
      widget.device.host,
      widget.info,
      applyFir: _applyFir,
    );
    if (!mounted) return;
    setState(() {
      _running = false;
      _report = r;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final info = widget.info;
    final newer = widget.device.hasDeviceFunctions;
    final literal =
        widget.controller.settings.legacyFileConversion == LegacyFileConversion.takeLiterally;
    final r = _report;
    final rows = <(String, String)>[
      (l10n.importFileDevice, info.deviceName.isEmpty ? '–' : info.deviceName),
      (l10n.importFileScene, info.sceneName.isEmpty ? '–' : info.sceneName),
      (
        l10n.importFilePlatform,
        info.olderPlatform ? l10n.importPlatformOlder : l10n.importPlatformNewer,
      ),
      (l10n.importFileFir, info.hasFir ? l10n.importFirIncluded : l10n.importFirNone),
    ];
    final canImport = info.importable && (!info.classDiffers || _classOk) && !_running && r == null;
    return AppDialog(
      key: AppKeys.importDialog,
      title: Text(l10n.importTitle(info.fileName)),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (label, value) in rows)
                BlockRow(
                  label: label,
                  labelWidth: 140,
                  child: Text(value, style: AppText.value.copyWith(color: t.textPrimary)),
                ),
              if (info.newerFileOnOlderAmp)
                BlockNote(
                  l10n.importNewerOnOlder,
                  key: AppKeys.importRefused,
                  icon: Icons.block,
                  color: t.error,
                ),
              if (info.classDiffers) ...[
                BlockNote(
                  l10n.importClassDiffers(info.gainClass!, widget.device.identity!.gainClass!),
                  icon: Icons.warning_amber_rounded,
                  color: t.deviating,
                ),
                CheckboxListTile(
                  key: AppKeys.importClassConfirm,
                  contentPadding: EdgeInsets.zero,
                  value: _classOk,
                  onChanged: _running || r != null
                      ? null
                      : (v) => setState(() => _classOk = v ?? false),
                  title: Text(l10n.importClassConfirm),
                ),
              ],
              if (info.converts)
                BlockNote(literal ? l10n.importConvertsLiteral : l10n.importConvertsDevice),
              if (newer && info.importable) BlockNote(l10n.importNotTaken),
              if (info.hasFir && info.importable)
                CheckboxListTile(
                  key: AppKeys.importApplyFir,
                  contentPadding: EdgeInsets.zero,
                  value: _applyFir,
                  onChanged: _running || r != null
                      ? null
                      : (v) => setState(() => _applyFir = v ?? false),
                  title: Text(l10n.importApplyFir),
                ),
              if (info.importable && r == null && !_running)
                BlockNote(l10n.importLocked, icon: Icons.lock_outline),
              if (_running) ...[const SizedBox(height: AppSpace.s), _Busy(l10n.importBusy)],
              if (r != null) ...[const SizedBox(height: AppSpace.s), _ImportResult(report: r)],
            ],
          ),
        ),
      ),
      actions: [
        if (r == null)
          TextButton(
            key: AppKeys.importCancel,
            onPressed: _running ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
        if (r == null && info.importable)
          FilledButton(
            key: AppKeys.importConfirm,
            onPressed: canImport ? () => unawaited(_import()) : null,
            child: Text(l10n.importConfirm),
          ),
        if (r != null)
          FilledButton(
            key: AppKeys.importClose,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.close),
          ),
      ],
    );
  }
}

class _ImportResult extends StatelessWidget {
  const _ImportResult({required this.report});
  final DeviceApplyReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final r = report;
    final fir = r.firResults;
    final firFailed = fir != null && !fir.every((f) => f.ok);
    final mismatches = _mismatches(r);
    final String text;
    final bool ok;
    if (r.error != null && (r.importResult?.attempts ?? 0) == 0) {
      text = l10n.importFailed(r.error!);
      ok = false;
    } else if (firFailed) {
      text = l10n.importFirFailed;
      ok = false;
    } else if (mismatches > 0) {
      text = l10n.importDiffers(mismatches);
      ok = false;
    } else if (r.ok) {
      text = l10n.importDone;
      ok = true;
    } else {
      text = l10n.importFailed(r.error ?? '–');
      ok = false;
    }
    return BlockNote(
      text,
      key: AppKeys.importResult,
      icon: ok ? Icons.check_circle_outline : Icons.error_outline,
      color: ok ? t.ok : t.error,
    );
  }
}
