import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/group_widgets.dart' show formatOffset;
import '../widgets/hold_button.dart';
import '../widgets/operate_gate.dart';
import '../widgets/panel.dart';

/// Scenes of the show (UI design addendum section 7): one list with
/// `Save current state as scene`; each entry with its amps, saved time,
/// `in n amps · slot k`, differences to now, `Recall` and, in its menu,
/// `Update`, `Rename`, `Delete`. Recall opens the recall sheet with a
/// press-and-hold button.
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
    final scenes = c.scenes;
    final list = scenes.scenes;
    final locked = c.uiLocked;
    return ListView(
      key: AppKeys.screenScenes,
      padding: const EdgeInsets.all(AppSpace.xl),
      children: [
        Wrap(
          spacing: AppSpace.l,
          runSpacing: AppSpace.m,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.scenesTitle, style: AppText.screenTitle.copyWith(color: t.textPrimary)),
                  const SizedBox(height: AppSpace.xs),
                  Text(l10n.scenesIntro, style: AppText.body.copyWith(color: t.textSecondary)),
                ],
              ),
            ),
            FilledButton.icon(
              key: AppKeys.scenesStore,
              onPressed: locked || scenes.busy != null ? null : () => storeScene(context, c),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.scenesStore),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.l),
        if (scenes.busy != null) ...[
          _BusyLine(operation: scenes.busy!),
          const SizedBox(height: AppSpace.m),
        ],
        if (scenes.lastOutcome case final o?) ...[
          SceneOutcomePanel(controller: c, outcome: o),
          const SizedBox(height: AppSpace.m),
        ],
        if (list.isEmpty)
          Padding(
            key: AppKeys.scenesEmpty,
            padding: const EdgeInsets.symmetric(vertical: AppSpace.l),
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
        else
          for (final s in list)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s),
              child: _SceneTile(controller: c, scene: s),
            ),
      ],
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

/// Saved time of a scene in the user's locale.
String sceneTime(BuildContext context, DateTime? when) {
  if (when == null) return '–';
  final locale = Localizations.localeOf(context).toLanguageTag();
  final w = when.toLocal();
  return '${DateFormat.Md(locale).format(w)}, ${DateFormat.Hm(locale).format(w)}';
}

class _SceneTile extends StatelessWidget {
  const _SceneTile({required this.controller, required this.scene});

  final AppController controller;
  final ShowScene scene;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final scenes = controller.scenes;
    final total = scenes.ampCount(scene);
    final stored = scenes.storedCount(scene);
    final diffs = scenes.differences(scene);
    final active = total > 0 && diffs == 0;
    final slot = scene.slot;
    final enabled = !controller.uiLocked && scenes.busy == null;
    // Betrieb may recall (DECISIONS 10).
    final canRecall = !controller.operateLocked && scenes.busy == null;
    final busyHere = scenes.busySceneId == scene.id;
    final where = slot == null || stored == 0
        ? l10n.sceneNotStored
        : stored < total
        ? l10n.sceneStoredPartly(stored, total, slot + 1)
        : l10n.sceneStoredIn(stored, slot + 1);
    return Panel(
      key: AppKeys.sceneItem(scene.id),
      selected: active,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: AppSpace.m),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: active ? t.accent.withValues(alpha: 0.15) : t.bgElevated,
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: busyHere
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
                  )
                : Icon(
                    active ? Icons.play_arrow_rounded : Icons.bookmark_border_rounded,
                    size: 18,
                    color: active ? t.accent : t.textSecondary,
                  ),
          ),
          const SizedBox(width: AppSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        scene.name,
                        style: AppText.cardHeader.copyWith(color: t.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (active) ...[
                      const SizedBox(width: AppSpace.s),
                      _Tag(text: l10n.sceneActive, color: t.ok),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.sceneMeta(total, sceneTime(context, scene.created)),
                  style: AppText.label.copyWith(color: t.textTertiary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.m),
          Flexible(
            child: Column(
              key: AppKeys.sceneStatus(scene.id),
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.memory_rounded,
                      size: 13,
                      color: stored > 0 && stored == total ? t.ok : t.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        where,
                        style: AppText.label.copyWith(color: t.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (!active && total > 0)
                  Text(
                    l10n.sceneDifferences(diffs),
                    style: AppText.label.copyWith(color: t.textTertiary),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.m),
          OperateAllowed(
            child: FilledButton.tonal(
              key: AppKeys.sceneRecall(scene.id),
              onPressed: canRecall
                  ? () => showSceneRecallSheet(context, controller, scene.id)
                  : null,
              child: Text(l10n.sceneRecall),
            ),
          ),
          PopupMenuButton<String>(
            key: AppKeys.sceneMenu(scene.id),
            tooltip: l10n.sceneMore,
            enabled: enabled,
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (v) => switch (v) {
              'update' => _update(context),
              'rename' => _rename(context),
              _ => _delete(context),
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                key: AppKeys.sceneUpdate(scene.id),
                value: 'update',
                child: Text(l10n.sceneUpdate),
              ),
              PopupMenuItem(
                key: AppKeys.sceneRename(scene.id),
                value: 'rename',
                child: Text(l10n.sceneRename),
              ),
              PopupMenuItem(
                key: AppKeys.sceneDelete(scene.id),
                value: 'delete',
                child: Text(l10n.sceneDelete),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _update(BuildContext context) async {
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
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.sceneDelete),
          ),
        ],
      ),
    );
    if (ok ?? false) controller.scenes.remove(scene.id);
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(text, style: AppText.label.copyWith(color: color, fontSize: 11)),
  );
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

// -- Recall sheet ---------------------------------------------------------------

/// The recall sheet (addendum 7): scene name, amps and differences, what
/// changes per group, how each amp gets the scene, a note while signal is
/// present, and a 2 s press-and-hold button. Used by the scenes page and
/// the live page.
Future<void> showSceneRecallSheet(BuildContext context, AppController c, String sceneId) async {
  final scenes = c.scenes;
  await scenes.readDirectories();
  if (!context.mounted) return;
  final preview = scenes.preview(sceneId);
  if (preview == null) return;
  await showDialog<void>(
    context: context,
    builder: (context) => _RecallSheet(controller: c, preview: preview),
  );
}

class _RecallSheet extends StatelessWidget {
  const _RecallSheet({required this.controller, required this.preview});

  final AppController controller;
  final SceneRecallPreview preview;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final reached = preview.reached.length;
    final changes = preview.groups;
    Widget row(String left, String right, {Key? key, Color? color}) => Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              left,
              style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.m),
          Expanded(
            child: Text(right, style: AppText.body.copyWith(color: color ?? t.textSecondary)),
          ),
        ],
      ),
    );
    String groupText(SceneGroupChange g) {
      if (g.unchanged) return l10n.sceneGroupUnchanged;
      return [
        if (g.toMuted != null) g.toMuted! ? l10n.sceneGroupMuted : l10n.sceneGroupUnmuted,
        if (g.toDb != null)
          l10n.sceneGroupLevel(formatOffset(context, g.toDb!), formatOffset(context, g.fromDb!)),
        if (g.peqChanged) l10n.sceneGroupEq,
      ].join(', ');
    }

    final slot = preview.scene.slot;
    return AppDialog(
      key: AppKeys.sceneRecallSheet,
      title: Text(l10n.sceneRecallTitle(preview.scene.name)),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.sceneRecallSummary(preview.amps.length, preview.differences),
                style: AppText.body.copyWith(color: t.textSecondary),
              ),
              if (changes.isNotEmpty) ...[
                const SizedBox(height: AppSpace.m),
                for (final g in changes)
                  row(g.name, groupText(g), color: g.unchanged ? t.textTertiary : null),
              ],
              const SizedBox(height: AppSpace.m),
              for (final a in preview.amps)
                row(
                  a.label,
                  switch (a.method) {
                    SceneRecallMethod.slot => l10n.sceneAmpViaSlot((slot ?? 0) + 1),
                    SceneRecallMethod.import when controller.scenes.isOffline =>
                      l10n.sceneAmpOfflineShow,
                    SceneRecallMethod.import => l10n.sceneAmpViaImport,
                    SceneRecallMethod.skip => l10n.sceneAmpSkipped,
                  },
                  key: AppKeys.sceneRecallAmp(a.ampId),
                  color: a.method == SceneRecallMethod.skip ? t.deviating : null,
                ),
              if (reached == 0) ...[
                const SizedBox(height: AppSpace.m),
                Text(l10n.sceneRecallNoAmp, style: AppText.body.copyWith(color: t.deviating)),
              ],
              if (preview.signalPresent) ...[
                const SizedBox(height: AppSpace.m),
                Container(
                  key: AppKeys.sceneSignalNote,
                  padding: const EdgeInsets.all(AppSpace.m),
                  decoration: BoxDecoration(
                    color: t.deviating.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    border: Border.all(color: t.deviating.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 16, color: t.deviating),
                      const SizedBox(width: AppSpace.s),
                      Expanded(
                        child: Text(
                          l10n.sceneSignalNote,
                          style: AppText.body.copyWith(color: t.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        // One row: the hold pill must not wrap under `Cancel`.
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              key: AppKeys.sceneRecallCancel,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            const SizedBox(width: AppSpace.s),
            HoldButton(
              key: AppKeys.sceneRecallHold,
              icon: Icons.play_arrow_rounded,
              label: l10n.sceneHoldToRecall,
              text: l10n.sceneHoldToRecall,
              hold: const Duration(seconds: 2),
              enabled: reached > 0 && !controller.operateLocked,
              onConfirmed: () {
                Navigator.of(context).pop();
                unawaited(controller.scenes.recall(preview.scene.id));
              },
            ),
          ],
        ),
      ],
    );
  }
}

// -- Result -----------------------------------------------------------------------

/// Result of the last scene operation: one line per amp, peak limiters the
/// amps wrote themselves with `Write peak limiters again`, and after a
/// recall `Back to previous state`.
class SceneOutcomePanel extends StatelessWidget {
  const SceneOutcomePanel({super.key, required this.controller, required this.outcome});

  final AppController controller;
  final SceneOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final o = outcome;
    final scenes = controller.scenes;
    final stored = o.amps.where((a) => a.slotStored).length;
    final title = switch (o.operation) {
      _ when o.noSlot => l10n.sceneResultNoSlot(o.sceneName),
      SceneOperation.store || SceneOperation.update =>
        o.amps.isEmpty
            ? l10n.sceneResultShowOnly(o.sceneName)
            : l10n.sceneResultStored(o.sceneName, (o.slot ?? 0) + 1, stored),
      SceneOperation.recall => l10n.sceneResultRecalled(o.sceneName),
      SceneOperation.restore => l10n.sceneResultRestored(o.sceneName),
    };
    final peaks = o.peakUnverified.fold(0, (n, a) => n + a.peakUnverified.length);
    final color = o.ok ? t.ok : t.deviating;
    // Going back after a recall belongs to the recall (Betrieb may).
    final enabled = !controller.operateLocked && scenes.busy == null;
    String ampText(SceneAmpResult a) {
      if (a.skippedOffline) return l10n.sceneAmpOffline;
      if (!a.ok) {
        return a.remaining > 0 ? l10n.sceneAmpRemaining(a.remaining) : l10n.sceneAmpFailed;
      }
      return [
        if (a.corrected)
          l10n.sceneAmpCorrected
        else if (a.method == SceneRecallMethod.import)
          l10n.sceneAmpImported
        else
          l10n.sceneAmpOk,
        if (a.slotStored && o.operation == SceneOperation.recall) l10n.sceneAmpSlotStored,
      ].join(' · ');
    }

    return OperateAllowed(
      child: Panel(
        key: AppKeys.sceneOutcome,
        borderColor: o.ok ? null : t.deviating,
        padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.s, AppSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  o.ok ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
                  size: 18,
                  color: color,
                ),
                const SizedBox(width: AppSpace.s),
                Expanded(
                  child: Text(
                    [title, if (o.failed > 0) l10n.sceneResultFailed(o.failed)].join(' · '),
                    style: AppText.cardHeader.copyWith(color: t.textPrimary),
                  ),
                ),
                IconButton(
                  key: AppKeys.sceneOutcomeDismiss,
                  tooltip: l10n.close,
                  onPressed: scenes.dismissOutcome,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
            if (o.amps.isNotEmpty) ...[
              const SizedBox(height: AppSpace.xs),
              for (final a in o.amps)
                Padding(
                  key: AppKeys.sceneOutcomeAmp(a.ampId),
                  padding: const EdgeInsets.only(left: 26, top: 2),
                  child: Text(
                    '${a.label}: ${ampText(a)}',
                    style: AppText.body.copyWith(color: a.ok ? t.textSecondary : t.deviating),
                  ),
                ),
            ],
            if (peaks > 0) ...[
              const SizedBox(height: AppSpace.s),
              Padding(
                padding: const EdgeInsets.only(left: 26),
                child: Text(
                  l10n.scenePeaks(peaks),
                  style: AppText.body.copyWith(color: t.unverified),
                ),
              ),
            ],
            if (peaks > 0 || o.previous.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s),
              Padding(
                padding: const EdgeInsets.only(left: 18),
                child: Wrap(
                  spacing: AppSpace.s,
                  children: [
                    if (peaks > 0)
                      TextButton.icon(
                        key: AppKeys.sceneRewritePeaks,
                        onPressed: enabled ? scenes.rewritePeaks : null,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(l10n.sceneRewritePeaks),
                      ),
                    if (o.previous.isNotEmpty)
                      TextButton.icon(
                        key: AppKeys.sceneRestorePrevious,
                        onPressed: enabled ? scenes.restorePrevious : null,
                        icon: const Icon(Icons.undo_rounded, size: 16),
                        label: Text(l10n.sceneRestorePrevious),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Scene buttons at the bottom of the live page (addendum 5): one per
/// scene of the show; each opens the recall sheet.
class LiveSceneBar extends StatelessWidget {
  const LiveSceneBar({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final scenes = controller.scenes;
    final list = scenes.scenes;
    final enabled = !controller.operateLocked && scenes.busy == null;
    return Container(
      key: AppKeys.liveScenes,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.xs),
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.borderHairline),
      ),
      child: Row(
        children: [
          Icon(Icons.history_rounded, size: 16, color: t.textTertiary),
          const SizedBox(width: AppSpace.s),
          Text(l10n.liveScenes, style: AppText.label.copyWith(color: t.textSecondary)),
          const SizedBox(width: AppSpace.m),
          if (scenes.busy != null) ...[
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
            ),
            const SizedBox(width: AppSpace.s),
          ],
          Expanded(
            child: list.isEmpty
                ? Text(
                    l10n.liveNoScenes,
                    style: AppText.label.copyWith(color: t.textTertiary),
                    overflow: TextOverflow.ellipsis,
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final s in list) ...[
                          _LiveSceneButton(
                            controller: controller,
                            scene: s,
                            active: scenes.ampCount(s) > 0 && scenes.differences(s) == 0,
                            enabled: enabled,
                          ),
                          const SizedBox(width: AppSpace.s),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LiveSceneButton extends StatelessWidget {
  const _LiveSceneButton({
    required this.controller,
    required this.scene,
    required this.active,
    required this.enabled,
  });

  final AppController controller;
  final ShowScene scene;
  final bool active;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final onPressed = enabled ? () => showSceneRecallSheet(context, controller, scene.id) : null;
    final label = Text(scene.name, overflow: TextOverflow.ellipsis);
    final style = const ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(64, 44)),
      maximumSize: WidgetStatePropertyAll(Size(220, 44)),
    );
    return OperateAllowed(
      child: Semantics(
        selected: active,
        child: active
            ? FilledButton.tonalIcon(
                key: AppKeys.liveScene(scene.id),
                style: style,
                onPressed: onPressed,
                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                label: label,
              )
            : OutlinedButton(
                key: AppKeys.liveScene(scene.id),
                style: style,
                onPressed: onPressed,
                child: label,
              ),
      ),
    );
  }
}
