import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../parameter_texts.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/group_widgets.dart' show formatOffset;
import '../widgets/hold_button.dart';
import '../widgets/operate_gate.dart';
import '../widgets/state_badges.dart';

/// Scenes of the show (design v4 DECISIONS 8, mac_52 / ipad_42): what a
/// scene holds (intro, FIR excluded), `Aktuellen Stand als neue Szene
/// speichern`, and one table: Szene, Platz, In den Amps, Unterschied zu
/// jetzt, Gespeichert. The active scene shows its changes since and
/// `Aktualisieren`; the others `Abrufen …` (recall dialog with a 2 s hold,
/// red with the consequence when a limiter rises or a high-pass goes).
/// `…`: Umbenennen, Löschen. Footer: free slots.
class ScenesScreen extends StatefulWidget {
  const ScenesScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ScenesScreen> createState() => _ScenesScreenState();
}

class _ScenesScreenState extends State<ScenesScreen> {
  @override
  void initState() {
    super.initState();
    // Read only: the slot directories tell which slots are free and
    // whether the slots still hold the scenes. After the first frame: the
    // read notifies listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.controller.scenes.readDirectories());
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final scenes = c.scenes;
    final list = scenes.scenes;
    final locked = c.uiLocked;
    return ListView(
      key: AppKeys.screenScenes,
      padding: const EdgeInsets.only(bottom: AppSpace.xl),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.l, AppSpace.xl, AppSpace.l),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        l10n.sceneFreeSlots(scenes.freeSlotCount),
                        key: AppKeys.scenesFreeSlots,
                        style: AppText.body.copyWith(
                          color: t.textSecondary,
                          fontSize: touch ? 14 : 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    InfoTip(l10n.scenesIntro),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.l),
              FilledButton.icon(
                key: AppKeys.scenesStore,
                style: FilledButton.styleFrom(minimumSize: Size(0, touch ? 44 : 36)),
                onPressed: locked || scenes.busy != null ? null : () => storeScene(context, c),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.scenesStore),
              ),
            ],
          ),
        ),
        if (scenes.busy != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.m),
            child: _BusyLine(operation: scenes.busy!),
          ),
        if (scenes.lastOutcome case final o?)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.m),
            child: SceneOutcomePanel(controller: c, outcome: o),
          ),
        if (list.isEmpty)
          Padding(
            key: AppKeys.scenesEmpty,
            padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.m, AppSpace.xl, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.scenesEmptyTitle,
                  style: AppText.cardHeader.copyWith(color: t.textPrimary),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(l10n.scenesEmptyBody, style: AppText.body.copyWith(color: t.textSecondary)),
              ],
            ),
          )
        else ...[
          Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: t.borderHairline),
                bottom: BorderSide(color: t.borderHairline),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final cols = _Cols(touch, narrow: box.maxWidth < 900);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeaderRow(cols: cols),
                    for (final (i, s) in list.indexed) ...[
                      if (i > 0) Divider(height: 1, thickness: 1, color: t.borderHairline),
                      _SceneRow(controller: c, scene: s, cols: cols),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// Column widths of the scene table (mac_52; iPad wider).
class _Cols {
  const _Cols(this.touch, {this.narrow = false});
  final bool touch;

  /// Narrow windows leave out the saved time.
  final bool narrow;

  double get dot => 36;
  double get slot => touch ? 70 : 60;
  double get saved => narrow ? 0 : (touch ? 120 : 104);
  double get actions => touch ? 212 : 176;
  double get row => touch ? 64 : 48;
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.cols});
  final _Cols cols;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final h = AppText.label.copyWith(color: t.textTertiary, fontWeight: FontWeight.w600);
    return Container(
      height: 36,
      color: t.bgSurface,
      padding: const EdgeInsets.only(left: AppSpace.m, right: AppSpace.xl),
      child: Row(
        children: [
          SizedBox(width: cols.dot),
          Expanded(flex: 4, child: Text(l10n.sceneColScene, style: h)),
          SizedBox(
            width: cols.slot,
            child: Text(l10n.sceneColSlot, style: h),
          ),
          Expanded(
            flex: cols.narrow ? 3 : 2,
            child: Text(l10n.sceneColAmps, style: h),
          ),
          Expanded(flex: 4, child: Text(l10n.sceneColDiff, style: h)),
          if (cols.saved > 0)
            SizedBox(
              width: cols.saved,
              child: Text(l10n.sceneColSaved, style: h),
            ),
          SizedBox(width: cols.actions),
        ],
      ),
    );
  }
}

class _BusyLine extends StatelessWidget {
  const _BusyLine({required this.operation});
  final SceneOperation operation;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final saving = operation == SceneOperation.store || operation == SceneOperation.update;
    final text = switch (operation) {
      SceneOperation.store || SceneOperation.update => l10n.sceneBusySaving,
      SceneOperation.recall => l10n.sceneBusyRecalling,
      SceneOperation.restore => l10n.sceneBusyRestoring,
    };
    final color = saving ? t.deviating : t.accent;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: AppKeys.scenesBusy,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            ),
            const SizedBox(width: AppSpace.s),
            Expanded(
              child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Saved time of a scene in the user's locale (`10.12. 14:00`).
String sceneTime(BuildContext context, DateTime? when) {
  if (when == null) return '–';
  final locale = Localizations.localeOf(context).toLanguageTag();
  final w = when.toLocal();
  return '${DateFormat.Md(locale).format(w)} ${DateFormat.Hm(locale).format(w)}';
}

/// `2 Gruppenpegel`, `6 Werte in 3 Amps`, both joined, or `keine`.
String sceneDifferenceText(BuildContext context, SceneDifference d) {
  final l10n = context.l10n;
  if (d.none) return l10n.sceneDiffNoneShort;
  return [
    if (d.groups > 0)
      d.groupLevelsOnly
          ? l10n.sceneDiffGroupLevelsShort(d.groups)
          : l10n.sceneDiffGroupsShort(d.groups),
    if (d.values > 0) l10n.sceneDiffValuesShort(d.values, d.amps),
  ].join(' · ');
}

String _names(BuildContext context, List<String> names) {
  if (names.length < 2) return names.join();
  return context.l10n.listAnd(names.sublist(0, names.length - 1).join(', '), names.last);
}

class _SceneRow extends StatelessWidget {
  const _SceneRow({required this.controller, required this.scene, required this.cols});

  final AppController controller;
  final ShowScene scene;
  final _Cols cols;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = cols.touch;
    final scenes = controller.scenes;
    final total = scenes.ampCount(scene);
    final stored = scenes.storedCount(scene);
    final active = scenes.active?.id == scene.id;
    final diff = scenes.differenceOf(scene);
    final slot = scene.slot;
    final enabled = !controller.uiLocked && scenes.busy == null;
    // Betrieb may recall (DECISIONS 10).
    final canRecall = !controller.operateLocked && scenes.busy == null;
    final busyHere = scenes.busySceneId == scene.id;
    final fs = touch ? 15.0 : 14.0;
    final missing = [
      for (final a in controller.show?.show.amps ?? const <ShowAmp>[])
        if (scene.amps[a.id]?.platform == a.platform &&
            scenes.slotState(scene, a) != SceneSlotState.stored)
          a.label,
    ];
    final buttonStyle = FilledButton.styleFrom(
      minimumSize: Size(0, touch ? 44 : 32),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
      backgroundColor: t.bgControl,
      foregroundColor: t.textPrimary,
    );
    return Container(
      key: AppKeys.sceneItem(scene.id),
      height: cols.row,
      color: active ? t.accent.withValues(alpha: 0.12) : null,
      padding: const EdgeInsets.only(left: AppSpace.m, right: AppSpace.xl),
      child: Semantics(
        selected: active,
        child: Row(
          children: [
            SizedBox(
              width: cols.dot,
              child: busyHere
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
                      ),
                    )
                  : active
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 3),
                        decoration: BoxDecoration(color: t.ok, shape: BoxShape.circle),
                      ),
                    )
                  : null,
            ),
            Expanded(
              flex: 4,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      scene.name,
                      style: AppText.body.copyWith(
                        color: t.textPrimary,
                        fontSize: fs + 1,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (active) ...[
                    const SizedBox(width: AppSpace.s),
                    Text(
                      l10n.sceneActive,
                      style: AppText.body.copyWith(color: t.textSecondary, fontSize: fs - 1),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              width: cols.slot,
              child: Text(
                slot == null ? '–' : '${slot + 1}',
                style: AppText.body.copyWith(color: t.textSecondary, fontSize: fs),
              ),
            ),
            Expanded(
              flex: cols.narrow ? 3 : 2,
              child: Row(
                key: AppKeys.sceneStatus(scene.id),
                children: [
                  if (total > 0) ...[
                    Icon(
                      stored == total ? Icons.check_rounded : Icons.warning_amber_rounded,
                      size: 15,
                      color: stored == total ? t.textSecondary : t.deviating,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      l10n.sceneInAmps(stored, total),
                      style: AppText.body.copyWith(color: t.textSecondary, fontSize: fs),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (missing.isNotEmpty && stored < total) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.sceneAmpsMissing(missing.length, _names(context, missing)),
                        style: AppText.body.copyWith(color: t.textTertiary, fontSize: fs - 1),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Text(
                active
                    ? (diff.none
                          ? l10n.sceneDiffNoneShort
                          : l10n.sceneChangesSinceRecall(diff.count))
                    : sceneDifferenceText(context, diff),
                key: AppKeys.sceneDiff(scene.id),
                style: AppText.body.copyWith(
                  fontSize: fs,
                  color: active
                      ? (diff.none ? t.textTertiary : t.deviating)
                      : (diff.none ? t.textTertiary : t.textPrimary),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (cols.saved > 0)
              SizedBox(
                width: cols.saved,
                child: Text(
                  sceneTime(context, scene.created),
                  style: AppText.body.copyWith(color: t.textTertiary, fontSize: fs),
                ),
              ),
            SizedBox(
              width: cols.actions,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (active)
                    Flexible(
                      child: FilledButton.tonal(
                        key: AppKeys.sceneUpdate(scene.id),
                        style: buttonStyle,
                        onPressed: enabled
                            ? () => updateSceneWithDialog(context, controller, scene)
                            : null,
                        child: Text(l10n.sceneUpdate, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    )
                  else
                    OperateAllowed(
                      child: FilledButton.tonal(
                        key: AppKeys.sceneRecall(scene.id),
                        style: buttonStyle,
                        onPressed: canRecall
                            ? () => showSceneRecallSheet(context, controller, scene.id)
                            : null,
                        child: Text(l10n.sceneRecall),
                      ),
                    ),
                  const SizedBox(width: AppSpace.s),
                  MenuAnchor(
                    builder: (context, menu, _) => SizedBox(
                      width: touch ? 44 : 32,
                      height: touch ? 44 : 32,
                      child: IconButton.filledTonal(
                        key: AppKeys.sceneMenu(scene.id),
                        tooltip: l10n.sceneMore,
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          backgroundColor: t.bgControl,
                          foregroundColor: t.textSecondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.control),
                          ),
                        ),
                        onPressed: enabled ? () => menu.isOpen ? menu.close() : menu.open() : null,
                        icon: const Icon(Icons.more_horiz_rounded, size: 18),
                      ),
                    ),
                    menuChildren: [
                      MenuItemButton(
                        key: AppKeys.sceneRename(scene.id),
                        onPressed: () => _rename(context),
                        child: Text(l10n.sceneRename),
                      ),
                      MenuItemButton(
                        key: AppKeys.sceneDelete(scene.id),
                        onPressed: () => _delete(context),
                        child: Text(l10n.sceneDelete),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context) async {
    final l10n = context.l10n;
    final name = await _askSceneName(
      context,
      title: l10n.sceneRenameTitle,
      initial: scene.name,
      confirm: l10n.sceneRename,
    );
    if (name != null) controller.scenes.rename(scene.id, name);
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.sceneDeleteTitle(scene.name)),
        content: SizedBox(width: 400, child: Text(l10n.sceneDeleteBody)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.sceneDeleteConfirm,
            style: FilledButton.styleFrom(backgroundColor: AppTokens.of(context).mute),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.sceneDelete),
          ),
        ],
      ),
    );
    if (ok ?? false) controller.scenes.remove(scene.id);
  }
}

class _Overwrites extends StatelessWidget {
  const _Overwrites(this.items);
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Column(
      key: AppKeys.sceneOverwrites,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.sceneOverwrites, style: AppText.body.copyWith(color: t.deviating)),
        for (final (amp, name) in items)
          Text(
            '· ${l10n.sceneOverwriteItem(amp, name)}',
            style: AppText.body.copyWith(color: t.textSecondary),
          ),
      ],
    );
  }
}

class _PowerWarning extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.power_settings_new_rounded, size: 16, color: t.deviating),
        const SizedBox(width: AppSpace.s),
        Expanded(
          child: Text(
            context.l10n.scenePowerWarning,
            style: AppText.body.copyWith(color: t.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Asks, then writes the amps' current state into [scene].
Future<void> updateSceneWithDialog(
  BuildContext context,
  AppController controller,
  ShowScene scene,
) async {
  final l10n = context.l10n;
  final scenes = controller.scenes;
  final overwrites = scenes.overwrites(sceneId: scene.id);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AppDialog(
      title: Text(l10n.sceneUpdateTitle(scene.name)),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.sceneUpdateBody),
            if (overwrites.isNotEmpty) ...[
              const SizedBox(height: AppSpace.m),
              _Overwrites(overwrites),
            ],
            const SizedBox(height: AppSpace.m),
            _PowerWarning(),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          key: AppKeys.sceneUpdateConfirm,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.sceneUpdate),
        ),
      ],
    ),
  );
  if (ok ?? false) await scenes.update(scene.id);
}

/// Asks for a scene name and stores the current state as a new scene.
Future<void> storeScene(BuildContext context, AppController c) async {
  final l10n = context.l10n;
  final scenes = c.scenes;
  await scenes.readDirectories();
  if (!context.mounted) return;
  final reachable = c.fleet?.devices.where((d) => d.controllable).length ?? 0;
  final slot = scenes.nextSlot;
  final overwrites = scenes.overwrites();
  final name = await _askSceneName(
    context,
    title: l10n.sceneStoreTitle,
    initial: l10n.sceneDefaultName(scenes.scenes.length + 1),
    confirm: l10n.sceneSave,
    details: [
      Text(
        scenes.isOffline
            ? l10n.sceneStoreOffline
            : reachable == 0 || slot == null
            ? l10n.sceneStoreShowOnly
            : l10n.sceneStoreWhere(slot + 1, reachable),
      ),
      if (overwrites.isNotEmpty) ...[const SizedBox(height: AppSpace.m), _Overwrites(overwrites)],
      if (reachable > 0 && !scenes.isOffline) ...[
        const SizedBox(height: AppSpace.m),
        _PowerWarning(),
      ],
    ],
  );
  if (name != null) await scenes.store(name);
}

Future<String?> _askSceneName(
  BuildContext context, {
  required String title,
  required String initial,
  required String confirm,
  List<Widget> details = const [],
}) => showDialog<String>(
  context: context,
  builder: (context) =>
      _SceneNameDialog(title: title, initial: initial, confirm: confirm, details: details),
);

class _SceneNameDialog extends StatefulWidget {
  const _SceneNameDialog({
    required this.title,
    required this.initial,
    required this.confirm,
    required this.details,
  });

  final String title;
  final String initial;
  final String confirm;
  final List<Widget> details;

  @override
  State<_SceneNameDialog> createState() => _SceneNameDialogState();
}

class _SceneNameDialogState extends State<_SceneNameDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final v = _text.text.trim();
    if (v.isNotEmpty) Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppDialog(
      key: AppKeys.sceneStoreDialog,
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: AppKeys.sceneNameField,
              controller: _text,
              autofocus: true,
              maxLength: 40,
              decoration: InputDecoration(labelText: l10n.sceneNameLabel),
              onSubmitted: (_) => _submit(),
            ),
            ...widget.details,
          ],
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.sceneStoreCancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        ListenableBuilder(
          listenable: _text,
          builder: (context, _) => FilledButton(
            key: AppKeys.sceneStoreConfirm,
            onPressed: _text.text.trim().isEmpty ? null : _submit,
            child: Text(widget.confirm),
          ),
        ),
      ],
    );
  }
}

// -- Recall dialog ----------------------------------------------------------------

/// The recall dialog (mac_52b): what changes (groups from → to, single
/// values from → to, at most [_SceneRecallSheet.maxValues] then
/// `+ n weitere`), offline amps that are skipped, the signal note, cancel
/// left and a 2 s hold right. Red with the consequence when the scene
/// raises a limiter or switches a high-pass off (level 3). Used by the
/// scenes page.
Future<void> showSceneRecallSheet(BuildContext context, AppController c, String sceneId) async {
  final scenes = c.scenes;
  await scenes.readDirectories();
  if (!context.mounted) return;
  final preview = scenes.preview(sceneId);
  if (preview == null) return;
  await showDialog<void>(
    context: context,
    builder: (context) => _SceneRecallSheet(controller: c, preview: preview),
  );
}

class _SceneRecallSheet extends StatelessWidget {
  const _SceneRecallSheet({required this.controller, required this.preview});

  final AppController controller;
  final SceneRecallPreview preview;

  static const int maxValues = 6;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final scenes = controller.scenes;
    final scene = preview.scene;
    final fleet = controller.fleet;
    final reached = preview.reached.length;
    final diff = scenes.differenceOf(scene);
    final groups = [
      for (final g in preview.groups)
        if (!g.unchanged) g,
    ];
    final values = <(String, String, String)>[];
    var unnamed = 0;
    for (final v in scenes.valueChanges(scene)) {
      final d = v.host == null ? null : fleet?.device(v.host!);
      final label = parameterLabel(context, d, v.parameter);
      if (label == null) {
        unnamed++;
        continue;
      }
      values.add((
        label,
        parameterValueText(context, v.parameter, v.now, other: v.scene),
        parameterValueText(context, v.parameter, v.scene, other: v.now),
      ));
    }
    final more = values.length > maxValues ? values.length - maxValues + unnamed : unnamed;
    final skipped = [
      for (final a in preview.amps)
        if (a.method == SceneRecallMethod.skip) a.label,
    ];
    final imported = [
      for (final a in preview.amps)
        if (a.method == SceneRecallMethod.import && !scenes.isOffline) a.label,
    ];
    final dangers = scenes.dangers(scene);
    final danger = dangers.isNotEmpty;
    String what() {
      final parts = [
        if (diff.groups > 0)
          diff.groupLevelsOnly
              ? l10n.sceneDiffGroupLevelsShort(diff.groups)
              : l10n.sceneDiffGroupsShort(diff.groups),
        if (diff.values > 0) l10n.sceneDiffValuesShort(diff.values, diff.amps),
      ];
      return parts.length == 2 ? l10n.listAnd(parts[0], parts[1]) : parts.join();
    }

    Widget section(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.m, bottom: AppSpace.xs),
      child: Text(
        text,
        style: AppText.label.copyWith(color: t.textTertiary, fontWeight: FontWeight.w600),
      ),
    );
    Widget change(String name, String from, String to) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              name,
              style: AppText.body.copyWith(
                color: t.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              from,
              style: AppText.body.copyWith(color: t.textTertiary, fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
            child: Icon(Icons.arrow_forward_rounded, size: 14, color: t.textTertiary),
          ),
          Expanded(
            flex: 4,
            child: Text(
              to,
              style: AppText.body.copyWith(
                color: t.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    Widget note(IconData icon, Color color, String text, {Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
          ),
        ],
      ),
    );
    String place(SceneDanger d) => '${d.ampLabel} · ${l10n.channel(ChannelIo.output, d.channel)}';
    final locale = Localizations.localeOf(context).toLanguageTag();
    String volts(double v, bool peak) =>
        '${formatNumber(v, locale, decimals: 1)} ${peak ? 'Vp' : 'Vrms'}';

    return AppDialog(
      key: AppKeys.sceneRecallSheet,
      title: Text(l10n.sceneRecallTitle(scene.name)),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                diff.none ? l10n.sceneRecallNothing : l10n.sceneRecallChanges(what()),
                style: AppText.body.copyWith(color: t.textSecondary, fontSize: 14),
              ),
              if (groups.isNotEmpty) ...[
                section(l10n.sceneRecallGroups),
                for (final g in groups)
                  if (g.toDb != null)
                    change(
                      g.name,
                      '${formatOffset(context, g.fromDb!)} dB',
                      '${formatOffset(context, g.toDb!)} dB',
                    )
                  else if (g.toMuted != null)
                    change(
                      g.name,
                      g.fromMuted! ? l10n.sceneGroupMuted : l10n.sceneGroupUnmuted,
                      g.toMuted! ? l10n.sceneGroupMuted : l10n.sceneGroupUnmuted,
                    )
                  else
                    change(g.name, '', l10n.sceneGroupEq),
              ],
              if (values.isNotEmpty || unnamed > 0) ...[
                section(l10n.sceneRecallValues),
                for (final (n, from, to) in values.take(maxValues)) change(n, from, to),
                if (more > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      l10n.sceneRecallMore(more),
                      style: AppText.body.copyWith(color: t.textTertiary),
                    ),
                  ),
              ],
              const SizedBox(height: AppSpace.xs),
              if (danger)
                Container(
                  key: AppKeys.sceneRecallDanger,
                  margin: const EdgeInsets.only(top: AppSpace.s),
                  padding: const EdgeInsets.fromLTRB(AppSpace.m, 0, AppSpace.m, AppSpace.s),
                  decoration: BoxDecoration(
                    color: t.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(color: t.error.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final d in dangers)
                        note(
                          Icons.error_outline_rounded,
                          t.error,
                          d.highPassOff
                              ? l10n.sceneDangerHighPass(place(d))
                              : d.limiterOff
                              ? l10n.sceneDangerLimiterOff(
                                  place(d),
                                  d.peak ? l10n.pvPeakLimiter : l10n.pvRmsLimiter,
                                )
                              : l10n.sceneDangerLimiter(
                                  place(d),
                                  d.peak ? l10n.pvPeakLimiter : l10n.pvRmsLimiter,
                                  volts(d.from!, d.peak),
                                  volts(d.to!, d.peak),
                                ),
                        ),
                    ],
                  ),
                ),
              if (imported.isNotEmpty)
                note(
                  Icons.info_outline_rounded,
                  t.textSecondary,
                  l10n.liveSwitchImport(_names(context, imported)),
                ),
              if (scenes.isOffline)
                note(Icons.info_outline_rounded, t.textSecondary, l10n.liveSwitchOffline),
              if (skipped.isNotEmpty)
                note(
                  Icons.warning_amber_rounded,
                  t.deviating,
                  l10n.sceneRecallSkipped(skipped.length, _names(context, skipped)),
                  key: AppKeys.sceneRecallSkippedNote,
                ),
              if (reached == 0)
                note(Icons.warning_amber_rounded, t.deviating, l10n.sceneRecallNoAmp),
              if (preview.signalPresent)
                note(
                  Icons.help_outline_rounded,
                  t.unverified,
                  l10n.sceneSignalNote,
                  key: AppKeys.sceneSignalNote,
                ),
            ],
          ),
        ),
      ),
      actions: [
        // Cancel left, the action right (dialog pattern, DECISIONS 14).
        Row(
          children: [
            OutlinedButton(
              key: AppKeys.sceneRecallCancel,
              autofocus: true,
              style: OutlinedButton.styleFrom(minimumSize: Size(0, touch ? 44 : 36)),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            const Spacer(),
            HoldButton(
              key: AppKeys.sceneRecallHold,
              icon: Icons.touch_app_outlined,
              label: l10n.sceneHoldRecall,
              text: l10n.sceneHoldRecall,
              hold: const Duration(seconds: 2),
              level: danger ? HoldLevel.danger : HoldLevel.confirm,
              enabled: reached > 0 && !controller.operateLocked,
              onConfirmed: () {
                Navigator.of(context).pop();
                unawaited(controller.scenes.recall(scene.id));
              },
            ),
          ],
        ),
      ],
    );
  }
}

// -- Result -----------------------------------------------------------------------

/// Result of the last scene operation (mac_52c): one line
/// `„Konzert“ abgerufen und geprüft in 3 Amps · Demo Amp 4 offline,
/// übersprungen` with `Zurück zum vorherigen Stand`; amps that failed and
/// peak limiters the amps wrote themselves are listed below.
class SceneOutcomePanel extends StatelessWidget {
  const SceneOutcomePanel({super.key, required this.controller, required this.outcome});

  final AppController controller;
  final SceneOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final o = outcome;
    final scenes = controller.scenes;
    final stored = o.amps.where((a) => a.slotStored).length;
    final skipped = [
      for (final a in o.amps)
        if (a.skippedOffline) a.label,
    ];
    final failed = [
      for (final a in o.amps)
        if (!a.ok && !a.skippedOffline) a,
    ];
    final title = switch (o.operation) {
      _ when o.noSlot => l10n.sceneResultNoSlot(o.sceneName),
      SceneOperation.store || SceneOperation.update =>
        o.amps.isEmpty
            ? l10n.sceneResultShowOnly(o.sceneName)
            : l10n.sceneResultStored(o.sceneName, (o.slot ?? 0) + 1, stored),
      SceneOperation.recall => l10n.sceneResultRecalledChecked(
        o.sceneName,
        o.amps.where((a) => a.ok).length,
      ),
      SceneOperation.restore => l10n.sceneResultRestored(o.sceneName),
    };
    final ok = failed.isEmpty && !o.noSlot;
    final peaks = o.peakUnverified.fold(0, (n, a) => n + a.peakUnverified.length);
    // Going back after a recall belongs to the recall (Betrieb may).
    final enabled = !controller.operateLocked && scenes.busy == null;
    String ampText(SceneAmpResult a) =>
        a.remaining > 0 ? l10n.sceneAmpRemaining(a.remaining) : l10n.sceneAmpFailed;
    final buttonStyle = TextButton.styleFrom(minimumSize: Size(0, touch ? 44 : 32));

    return OperateAllowed(
      child: Container(
        key: AppKeys.sceneOutcome,
        padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.s, AppSpace.s, AppSpace.s),
        decoration: BoxDecoration(
          color: (ok ? t.ok : t.deviating).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: (ok ? t.ok : t.deviating).withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (ok)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(left: 4, right: AppSpace.m),
                    decoration: BoxDecoration(color: t.ok, shape: BoxShape.circle),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.s),
                    child: Icon(Icons.warning_amber_rounded, size: 18, color: t.deviating),
                  ),
                Expanded(
                  child: Text(
                    [
                      title,
                      for (final s in skipped) l10n.sceneResultSkippedAmp(s),
                      if (failed.isNotEmpty) l10n.sceneResultFailed(failed.length),
                    ].join(' · '),
                    style: AppText.body.copyWith(color: t.textPrimary, fontSize: 14),
                  ),
                ),
                if (o.previous.isNotEmpty)
                  TextButton.icon(
                    key: AppKeys.sceneRestorePrevious,
                    style: buttonStyle,
                    onPressed: enabled ? scenes.restorePrevious : null,
                    icon: const Icon(Icons.undo_rounded, size: 16),
                    label: Text(l10n.sceneRestorePrevious),
                  ),
                IconButton(
                  key: AppKeys.sceneOutcomeDismiss,
                  tooltip: l10n.close,
                  onPressed: scenes.dismissOutcome,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
            for (final a in failed)
              Padding(
                key: AppKeys.sceneOutcomeAmp(a.ampId),
                padding: const EdgeInsets.only(left: 26, top: 2),
                child: Text(
                  '${a.label}: ${ampText(a)}',
                  style: AppText.body.copyWith(color: t.deviating),
                ),
              ),
            if (peaks > 0)
              Padding(
                padding: const EdgeInsets.only(left: 26, top: 2),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.s,
                  children: [
                    Text(l10n.scenePeaks(peaks), style: AppText.body.copyWith(color: t.unverified)),
                    TextButton.icon(
                      key: AppKeys.sceneRewritePeaks,
                      style: buttonStyle,
                      onPressed: enabled ? scenes.rewritePeaks : null,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(l10n.sceneRewritePeaks),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
