import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'device_panel.dart';
import 'hold_button.dart';
import 'state_badges.dart';

/// "Speicherplätze und Dateien im Amp" on the amp page (design v4,
/// DECISIONS 5 and 16; was "Werkzeuge"): the amp's own memory slots and
/// preset (.sd) files. Show scenes live under Scenes. Offline nothing here
/// is offered (nothing is sent).
class DeviceToolsSection extends StatelessWidget {
  const DeviceToolsSection({super.key, required this.controller, required this.device});

  final AppController controller;
  final FleetDevice device;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = device.host;
    final offline = controller.mode == AppMode.offline;
    final can = !offline && device.controllable && device.sceneJob == null && !controller.uiLocked;
    final dir = device.sceneDirectory;
    return AmpSection(
      key: AppKeys.toolsSection(host),
      title: l10n.ampFilesTitle,
      children: [
        AmpRow(
          label: l10n.ampSlots,
          help: l10n.ampSlotsHelp,
          child: Wrap(
            spacing: AppSpace.m,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton(
                key: AppKeys.toolsSlots(host),
                onPressed: can ? () => showDeviceSlotsDialog(context, controller, host) : null,
                child: Text(l10n.ampSlotsOpen),
              ),
              if (dir != null && !offline)
                Text(
                  l10n.ampSlotsSummary(dir.slotCount, dir.used.length),
                  key: AppKeys.toolsSlotSummary(host),
                  style: AppText.label.copyWith(color: t.textTertiary),
                ),
            ],
          ),
        ),
        AmpRow(
          label: l10n.ampPresetFile,
          child: Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.s,
            children: [
              OutlinedButton(
                key: AppKeys.toolsImport(host),
                onPressed: can ? () => importPresetWithDialog(context, controller, device) : null,
                child: Text(l10n.ampImport),
              ),
              OutlinedButton(
                key: AppKeys.toolsExport(host),
                onPressed: can ? () => exportPresetWithDialog(context, controller, device) : null,
                child: Text(l10n.ampExport),
              ),
            ],
          ),
        ),
        if (device.sceneJob != null) ...[
          const SizedBox(height: AppSpace.s),
          _Busy(_jobText(context, device.sceneJob!), key: AppKeys.toolsBusy(host)),
        ],
        AmpNote(
          offline ? l10n.toolsOffline : l10n.ampFilesNote,
          level: offline ? StatusLevel.offline : StatusLevel.info,
        ),
      ],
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

/// The hold button of a dialog: blue (level 2) or red with the consequence
/// named next to it (level 3, DECISIONS 14).
Widget _hold({
  required Key key,
  required String text,
  required bool danger,
  required VoidCallback onConfirmed,
  bool enabled = true,
}) => HoldButton(
  key: key,
  icon: Icons.touch_app_outlined,
  label: text,
  text: text,
  hold: const Duration(seconds: 2),
  level: danger ? HoldLevel.danger : HoldLevel.confirm,
  enabled: enabled,
  onConfirmed: onConfirmed,
);

/// The consequence sentences of [changes] (limiter rises, high-pass gone)
/// with the channel names of [device].
List<String> dangerLines(BuildContext context, FleetDevice device, StateChanges changes) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toString();
  String v(double x) => formatNumber(x, locale);
  return [
    if (changes.limiterRises.isNotEmpty)
      l10n.ampLimiterRises(
        [
          for (final r in changes.limiterRises)
            r.turnedOff
                ? l10n.ampLimiterOff(
                    channelName(context, device, r.channel),
                    r.peak ? l10n.limiterPeak : l10n.limiterRms,
                  )
                : l10n.ampLimiterRise(
                    channelName(context, device, r.channel),
                    v(r.from!),
                    v(r.to!),
                    r.peak ? 'Vp' : 'Vrms',
                  ),
        ].join(', '),
      ),
    if (changes.highPassRemoved.isNotEmpty)
      l10n.ampHighPassGone(
        [for (final ch in changes.highPassRemoved) channelName(context, device, ch)].join(', '),
      ),
  ];
}

// -- Memory slots ---------------------------------------------------------------

/// The amp's memory slot list (mac_60): recall, save here, delete all
/// names.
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
  List<String> _extra = const [];

  /// After a recall that raised a limiter or removed a high-pass: the
  /// state from before, offered as "Zurück zum vorherigen Stand".
  Uint8List? _before;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.fleet?.readSceneDirectory(widget.host);
    });
  }

  FleetDevice? get _device => widget.controller.fleet?.device(widget.host);

  /// Show scene stored in [slot] of this amp, if any.
  ShowScene? _showScene(int slot) =>
      widget.controller.showScenesIn(widget.host).where((s) => s.slot == slot).firstOrNull;

  void _done(String text, {bool failed = false, List<String> extra = const []}) {
    if (!mounted) return;
    setState(() {
      _result = text;
      _failed = failed;
      _extra = extra;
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
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.ampSlotRecallBody),
              AmpNote(l10n.ampSlotRecallOnlyName),
              AmpNote(l10n.ampSlotRecallCheck),
              if (d.carriesSignal) AmpNote(l10n.ampSignalDropout, level: StatusLevel.unverified),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          _hold(
            key: AppKeys.slotRecallConfirm,
            text: l10n.ampSlotRecallHold,
            danger: false,
            onConfirmed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final before = d.parameters?.store.image;
    setState(() => _before = null);
    final r = await widget.controller.recallDeviceSlot(widget.host, slot.index, slot.name ?? '');
    if (r == null || !mounted) return;
    if (r.erasedSlotLoaded) {
      _done(l10n.slotResultErased(slot.index + 1), failed: true);
      return;
    }
    if (!r.ok) {
      _done(l10n.slotResultFailed(r.error ?? l10n.importDiffers(_mismatches(r))), failed: true);
      return;
    }
    final after = _device?.parameters?.store.image;
    final changes = before != null && after != null && before.length == after.length
        ? StateChanges.compare(before, after)
        : null;
    if (changes != null && changes.dangerous) {
      _before = before;
      _done(
        l10n.slotResultRecalled(slot.index + 1),
        failed: true,
        extra: dangerLines(context, _device!, changes),
      );
    } else {
      _done(l10n.slotResultRecalled(slot.index + 1));
    }
  }

  Future<void> _restore() async {
    final before = _before;
    if (before == null) return;
    final l10n = context.l10n;
    setState(() => _restoring = true);
    final r = await widget.controller.restoreDeviceState(widget.host, before);
    if (!mounted) return;
    setState(() {
      _restoring = false;
      _before = null;
    });
    if (r == null) return;
    r.ok
        ? _done(l10n.ampRestoreDone)
        : _done(l10n.slotResultFailed(r.error ?? l10n.importDiffers(_mismatches(r))), failed: true);
  }

  Future<void> _save(SceneSlot slot) async {
    final l10n = context.l10n;
    final d = _device;
    if (d == null) return;
    final scene = _showScene(slot.index);
    final String? name;
    if (scene != null) {
      // The slot holds a show scene (mac_60h): confirm, keep the name so
      // the scene keeps finding its slot.
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AppDialog(
          key: AppKeys.slotOverwriteDialog,
          title: Text(l10n.ampSlotOverwriteTitle(slot.index + 1, slot.name ?? scene.name)),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.ampSlotOverwriteBody(d.displayName, slot.index + 1)),
                AmpNote(
                  l10n.ampSlotOverwriteScene(slot.index + 1, scene.name),
                  level: StatusLevel.warning,
                ),
                AmpNote(l10n.ampSlotOverwriteUpdate),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
            TextButton(
              key: AppKeys.slotOverwriteConfirm,
              style: TextButton.styleFrom(foregroundColor: AppTokens.of(context).error),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.ampSlotOverwrite),
            ),
          ],
        ),
      );
      if (ok != true) return;
      name = slot.name ?? ShowEditor.deviceSlotName(scene.name, slot.index);
    } else {
      if (!mounted) return;
      name = await showDialog<String>(
        context: context,
        builder: (context) => _SlotSaveDialog(
          slot: slot,
          initial: slot.name ?? ShowEditor.deviceSlotName(d.sceneName ?? '', slot.index),
        ),
      );
    }
    if (name == null) return;
    final r = await widget.controller.saveDeviceSlot(widget.host, slot.index, name);
    if (r == null) return;
    r.ok
        ? _done(l10n.ampResultSaved(slot.index + 1))
        : _done(l10n.slotResultFailed(r.error ?? '–'), failed: true);
  }

  Future<void> _clearAll(SceneDirectory dir) async {
    final l10n = context.l10n;
    final d = _device;
    if (d == null) return;
    final scenes = widget.controller.showScenesIn(widget.host);
    final resave = await showDialog<bool>(
      context: context,
      builder: (context) => _ClearNamesDialog(
        amp: d.displayName,
        names: [for (final s in dir.used) s.name!],
        scenes: [for (final s in scenes) s.name],
      ),
    );
    if (resave == null) return;
    final o = await widget.controller.clearDeviceSlotNames(widget.host, resaveShowScenes: resave);
    if (o == null) return;
    if (!o.result.ok) {
      _done(l10n.slotResultFailed(o.result.error ?? '–'), failed: true);
      return;
    }
    _done(
      l10n.ampResultCleared,
      failed: o.notResaved.isNotEmpty,
      extra: [
        if (o.resaved.isNotEmpty) l10n.ampResultResaved(o.resaved.join(', ')),
        if (o.notResaved.isNotEmpty) l10n.ampResultNotResaved(o.notResaved.join(', ')),
      ],
    );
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
        final busy = d?.sceneJob != null || (d?.sceneDirectoryReading ?? false) || _restoring;
        final can = d != null && d.controllable && !busy && !widget.controller.uiLocked;
        return AppDialog(
          key: AppKeys.slotsDialog,
          title: Text(l10n.ampSlotsDialogTitle(d?.displayName ?? widget.host)),
          content: SizedBox(
            width: 640,
            height: 480,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.ampSlotsDialogIntro,
                  style: AppText.body.copyWith(color: t.textSecondary),
                ),
                const SizedBox(height: AppSpace.m),
                if (_restoring)
                  _Busy(l10n.ampRestoreBusy)
                else if (d?.sceneJob != null)
                  _Busy(_jobText(context, d!.sceneJob!))
                else if (d?.sceneDirectoryReading ?? false)
                  _Busy(l10n.slotsReading),
                if (_result != null) ...[
                  AmpNote(
                    _result!,
                    key: AppKeys.slotResult,
                    level: _failed ? StatusLevel.warning : StatusLevel.ok,
                  ),
                  for (final line in _extra)
                    AmpNote(line, level: _before != null ? StatusLevel.error : StatusLevel.info),
                  if (_before != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton(
                          key: AppKeys.slotRestore,
                          onPressed: _restoring ? null : _restore,
                          child: Text(l10n.ampRestoreBefore),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpace.s),
                ],
                if (dir == null && d?.sceneDirectoryProblem != null)
                  AmpNote(l10n.slotsReadFailed, level: StatusLevel.error),
                if (dir != null)
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: t.bgWell,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(color: t.borderHairline),
                      ),
                      child: ListView.separated(
                        itemCount: dir.slots.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, thickness: 1, color: t.borderHairline),
                        itemBuilder: (context, i) {
                          final s = dir.slots[i];
                          return _SlotRow(
                            slot: s,
                            showScene: _showScene(s.index)?.name,
                            enabled: can,
                            onRecall: () => _recall(s),
                            onSave: () => _save(s),
                          );
                        },
                      ),
                    ),
                  ),
                if (dir != null)
                  AmpNote(l10n.ampSlotsCount(dir.slotCount), level: StatusLevel.unverified),
              ],
            ),
          ),
          actions: [
            if (dir != null)
              OutlinedButton(
                key: AppKeys.slotClearAll,
                onPressed: can && dir.used.isNotEmpty ? () => _clearAll(dir) : null,
                child: Text(l10n.ampSlotsClearAll),
              ),
            FilledButton(
              key: AppKeys.slotsClose,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.close),
            ),
          ],
          actionsOverflowAlignment: OverflowBarAlignment.end,
        );
      },
    );
  }
}

/// Name for "Hier speichern" in an empty slot or one without a show
/// scene; pops the ASCII slot name, or null.
class _SlotSaveDialog extends StatefulWidget {
  const _SlotSaveDialog({required this.slot, required this.initial});
  final SceneSlot slot;
  final String initial;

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
      title: Text(l10n.ampSlotSaveTitle(slot.index + 1)),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.ampSlotSaveBody),
            const SizedBox(height: AppSpace.m),
            TextField(
              key: AppKeys.slotNameField,
              controller: _name,
              autofocus: true,
              maxLength: SceneDirectory.nameLength,
              decoration: InputDecoration(labelText: l10n.ampSlotNameLabel),
            ),
            if (!slot.isEmpty)
              AmpNote(
                l10n.ampSlotSaveOverwrite(slot.index + 1, slot.name!),
                level: StatusLevel.warning,
              ),
            AmpNote(l10n.scenePowerWarning),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppKeys.slotSaveConfirm,
          onPressed: () =>
              Navigator.of(context).pop(ShowEditor.deviceSlotName(_name.text, slot.index)),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// "Alle Namen löschen" (mac_60g): irreversible, so the button is red;
/// pops whether the show scenes are saved again afterwards, or null.
class _ClearNamesDialog extends StatefulWidget {
  const _ClearNamesDialog({required this.amp, required this.names, required this.scenes});
  final String amp;
  final List<String> names;
  final List<String> scenes;

  @override
  State<_ClearNamesDialog> createState() => _ClearNamesDialogState();
}

class _ClearNamesDialogState extends State<_ClearNamesDialog> {
  bool _resave = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final scenes = widget.scenes;
    return AppDialog(
      key: AppKeys.slotClearDialog,
      title: Text(l10n.ampClearTitle(widget.amp)),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.ampClearBody),
            AmpNote(l10n.ampClearLost(widget.names.join(', ')), level: StatusLevel.warning),
            if (scenes.isNotEmpty) ...[
              AmpNote(
                l10n.ampClearScenes(scenes.length, scenes.join(', ')),
                level: StatusLevel.warning,
              ),
              const SizedBox(height: AppSpace.s),
              CheckboxListTile(
                key: AppKeys.slotClearResave,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _resave,
                onChanged: (v) => setState(() => _resave = v ?? false),
                title: Text(l10n.ampClearResave, style: AppText.body.copyWith(letterSpacing: 0)),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        TextButton(
          key: AppKeys.slotClearConfirm,
          style: TextButton.styleFrom(foregroundColor: t.error),
          onPressed: () => Navigator.of(context).pop(scenes.isNotEmpty && _resave),
          child: Text(l10n.ampClearConfirm),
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
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(
                  '${slot.index + 1}',
                  style: AppText.value.copyWith(color: t.textTertiary),
                ),
              ),
              Expanded(
                child: Text(
                  empty ? l10n.slotEmpty : slot.name!,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(color: empty ? t.textTertiary : t.textPrimary),
                ),
              ),
              if (showScene != null) ...[
                Tooltip(
                  message: l10n.ampSlotShowSceneOf(showScene!),
                  child: Container(
                    key: AppKeys.slotShowTag(slot.index),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: t.accent.withValues(alpha: 0.8)),
                    ),
                    child: Text(
                      l10n.ampSlotShowScene,
                      style: AppText.label.copyWith(color: t.accent),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.m),
              ],
              OutlinedButton(
                key: AppKeys.slotRecall(slot.index),
                onPressed: enabled && !empty ? onRecall : null,
                child: Text(l10n.ampSlotRecall),
              ),
              const SizedBox(width: AppSpace.s),
              OutlinedButton(
                key: AppKeys.slotSave(slot.index),
                onPressed: enabled ? onSave : null,
                child: Text(l10n.ampSlotSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -- Preset files --------------------------------------------------------------

/// Export (mac_60c): the FIR filters always go into the file (DECISIONS
/// 16). Reads only.
Future<void> exportPresetWithDialog(
  BuildContext context,
  AppController controller,
  FleetDevice device,
) async {
  final l10n = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AppDialog(
      key: AppKeys.exportDialog,
      title: Text(l10n.ampExportTitle(device.displayName)),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.ampExportBody),
            AmpNote(l10n.ampExportFir(DeviceParameter.channelCount)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          key: AppKeys.exportConfirm,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.ampExport),
        ),
      ],
    ),
  );
  if (ok != true) return;
  final where = await controller.exportPresetFile(device.host);
  if (!context.mounted) return;
  // Cancelled saves say nothing; a failed read is in the problem list.
  if (where != null) _snack(context, l10n.exportDone(where));
}

/// Picks a .sd file, shows what it changes and imports it after a hold
/// (mac_48b, mac_54b/54c).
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
  V118Conversion _conversion = V118Conversion.deviceConverts;
  bool _running = false;
  DeviceApplyReport? _report;

  PresetImportPreview? _preview() {
    final adapter = widget.device.parameters?.adapter;
    if (adapter is! StateImageAdapter) return null;
    return PresetImportPreview.build(
      adapter,
      widget.device.parameters?.store.image,
      widget.info,
      conversion: _conversion,
      ampClass: widget.device.identity?.gainClass,
    );
  }

  Future<void> _import(PresetImportPreview? p) async {
    setState(() => _running = true);
    final r = await widget.controller.importPresetFile(
      widget.device.host,
      widget.info,
      applyFir: (p?.firCount ?? 0) > 0,
      conversion: _conversion,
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
    final d = widget.device;
    final p = _preview();
    final r = _report;
    final literal = info.converts && _conversion == V118Conversion.literal;
    final dangers = p == null ? const <String>[] : dangerLines(context, d, p.changes);
    final danger = literal || dangers.isNotEmpty || info.classDiffers;
    final idle = !_running && r == null;
    return AppDialog(
      key: AppKeys.importDialog,
      title: Text(l10n.ampImportTitle(info.fileName, d.displayName)),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (info.newerFileOnOlderAmp)
                AmpNote(
                  l10n.ampImportNewerOnOlder,
                  key: AppKeys.importRefused,
                  level: StatusLevel.error,
                )
              else ...[
                AmpNote(l10n.ampImportReplaces, level: StatusLevel.warning),
                if (info.converts) AmpNote(l10n.ampImportOlder),
                if (info.converts) ...[
                  const SizedBox(height: AppSpace.m),
                  _SubHeader(l10n.ampImportHow),
                  _Choice(
                    key: AppKeys.importAdapt,
                    selected: !literal,
                    title: l10n.ampImportAdapt,
                    hint: l10n.ampImportAdaptHint,
                    onTap: idle
                        ? () => setState(() => _conversion = V118Conversion.deviceConverts)
                        : null,
                  ),
                  const SizedBox(height: AppSpace.s),
                  _Choice(
                    key: AppKeys.importLiteral,
                    selected: literal,
                    title: l10n.ampImportLiteral,
                    hint: l10n.ampImportLiteralHint,
                    hintLevel: literal ? StatusLevel.error : StatusLevel.unverified,
                    onTap: idle ? () => setState(() => _conversion = V118Conversion.literal) : null,
                  ),
                  AmpNote(l10n.ampImportPerFile, plain: true),
                ],
                const SizedBox(height: AppSpace.m),
                _SubHeader(l10n.ampImportChanges),
                if (p == null)
                  AmpNote(l10n.ampImportUnknown, level: StatusLevel.warning)
                else ...[
                  AmpNote(l10n.ampImportCount(p.changes.count), key: AppKeys.importCount),
                  for (final (i, line) in dangers.indexed)
                    AmpNote(line, key: AppKeys.importDanger(i), level: StatusLevel.error),
                ],
                AmpNote(
                  info.hasFir
                      ? l10n.ampImportFirSome(p?.firCount ?? DeviceParameter.channelCount)
                      : l10n.ampImportFirNone,
                ),
                if (info.classDiffers)
                  AmpNote(
                    l10n.ampImportClassDiffers,
                    key: AppKeys.importClassDiffers,
                    level: StatusLevel.error,
                  )
                else if (p?.classMatches ?? false)
                  AmpNote(l10n.ampImportClassFits, level: StatusLevel.ok),
                if (d.hasDeviceFunctions) AmpNote(l10n.ampImportNotTaken),
              ],
              if (_running) ...[const SizedBox(height: AppSpace.m), _Busy(l10n.importBusy)],
              if (r != null) ...[const SizedBox(height: AppSpace.m), _ImportResult(report: r)],
              if (idle && info.importable) ...[
                const SizedBox(height: AppSpace.s),
                Text(l10n.ampImportAfter, style: AppText.label.copyWith(color: t.textTertiary)),
              ],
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
          _hold(
            key: AppKeys.importConfirm,
            text: literal ? l10n.ampImportHoldLiteral : l10n.ampImportHold,
            danger: danger,
            enabled: idle,
            onConfirmed: () => unawaited(_import(p)),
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

class _SubHeader extends StatelessWidget {
  const _SubHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: Text(text, style: AppText.sectionLabel.copyWith(color: t.textSecondary)),
    );
  }
}

/// A radio card of the import dialog (mac_54b/54c).
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.selected,
    required this.title,
    required this.hint,
    required this.onTap,
    this.hintLevel,
  });

  final bool selected;
  final String title;
  final String hint;
  final VoidCallback? onTap;

  /// Glyph before the hint (violet ? = seen in the emulator only, red when
  /// chosen); none when null.
  final StatusLevel? hintLevel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '$title. $hint',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.m),
          decoration: BoxDecoration(
            color: selected ? Color.alphaBlend(t.selectedFill, t.bgSurface) : null,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(
              color: selected ? t.accent.withValues(alpha: 0.7) : t.borderHairline,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                size: 20,
                color: selected ? t.accent : t.textTertiary,
              ),
              const SizedBox(width: AppSpace.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body.copyWith(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (hintLevel == null)
                      Text(hint, style: AppText.label.copyWith(color: t.textSecondary))
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(
                              statusLook(hintLevel!, t).icon,
                              size: 14,
                              color: statusLook(hintLevel!, t).color,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              hint,
                              style: AppText.label.copyWith(color: t.textSecondary),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImportResult extends StatelessWidget {
  const _ImportResult({required this.report});
  final DeviceApplyReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
      text = l10n.ampImportDone;
      ok = true;
    } else {
      text = l10n.importFailed(r.error ?? '–');
      ok = false;
    }
    return AmpNote(text, key: AppKeys.importResult, level: ok ? StatusLevel.ok : StatusLevel.error);
  }
}
