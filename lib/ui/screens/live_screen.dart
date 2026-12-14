import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../problem_texts.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/eq/eq_editor.dart' show EqTexts;
import '../widgets/group_widgets.dart';
import '../widgets/hold_button.dart';
import '../widgets/level_meter.dart';
import '../widgets/operate_gate.dart';
import '../widgets/panel.dart';
import '../widgets/problems.dart';
import '../widgets/sync_parameter_field.dart';
import 'scenes_screen.dart' show SceneOutcomePanel;

/// The fixed live page (design v4 DECISIONS 7, mac_51 / ipad_41): built
/// from the show's groups, one strip per group in sidebar order. On top the
/// scene line (active scene, changes since, amp summary, `Szene wechseln …`
/// with a 2 s hold). Each strip: name with its state, the GR bar while a
/// limiter acts, the linear group fader −60 … +12 dB next to one thin
/// dBFS meter per member, value, −1/+1 and M with a partial state.
/// Channels without a group do not appear; a line at the bottom says how
/// many. Without groups an empty state proposes groups from the channel
/// names. More groups than fit are paged.
///
/// Not on this page: crossover, limiters, FIR, delay, output mode. The
/// selected group's channels and group EQ are in the inspector (Mac).
class LiveScreen extends StatefulWidget {
  const LiveScreen({
    super.key,
    required this.controller,
    required this.selectedGroup,
    required this.onSelectGroup,
    required this.onOpenGroup,
    required this.onOverview,
  });

  final AppController controller;
  final String? selectedGroup;
  final ValueChanged<String> onSelectGroup;
  final ValueChanged<String?> onOpenGroup;

  /// Opens the overview in selection mode (to build a group).
  final VoidCallback onOverview;

  /// At most this many strips per page (addendum 5).
  static const int maxPerPage = 8;

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final groups = c.groups;
    final list = groups.groups;
    final suggestions = groups.suggestions();
    final ungrouped = groups.ungroupedOutputs();
    final outcome = c.scenes.lastOutcome;
    return Column(
      key: AppKeys.screenLivePage,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SceneLine(controller: c),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.l, AppSpace.xl, AppSpace.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A recall from here that did not reach every amp says so
                // here (the scene line already names a recall that worked).
                if (outcome != null && !outcome.ok) ...[
                  SceneOutcomePanel(controller: c, outcome: outcome),
                  const SizedBox(height: AppSpace.m),
                ],
                if (list.isEmpty)
                  Expanded(
                    child: _Empty(
                      controller: c,
                      suggestions: suggestions,
                      onAccepted: (g) => widget.onSelectGroup(g.id),
                      onOverview: widget.onOverview,
                    ),
                  )
                else ...[
                  // Channels that fit a template group (still empty) are
                  // offered right here, so the page fills without leaving it.
                  for (final s in suggestions.where((s) => s.groupId != null))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s),
                      child: GroupSuggestionTile(
                        controller: c,
                        suggestion: s,
                        onAccepted: (g) => widget.onSelectGroup(g.id),
                      ),
                    ),
                  Expanded(child: _strips(context, list)),
                  if (ungrouped.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s),
                    _UngroupedHint(count: ungrouped.length, onShow: widget.onOverview),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _strips(BuildContext context, List<ShowGroup> list) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, box) {
        final minWidth = box.maxWidth < 900 ? 150.0 : 140.0;
        final perPage = math.max(
          1,
          math.min(LiveScreen.maxPerPage, (box.maxWidth / minWidth).floor()),
        );
        final pages = (list.length / perPage).ceil();
        final page = _page.clamp(0, pages - 1);
        final shown = list.skip(page * perPage).take(perPage).toList();
        // Few groups get wider strips (up to 220), never wider than fits.
        final n = math.max(1, math.min(perPage, list.length));
        final width = math.min(220.0, (box.maxWidth - AppSpace.m * (n - 1)) / n);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, g) in shown.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpace.m),
                    SizedBox(
                      width: width,
                      child: LiveGroupColumn(
                        key: AppKeys.liveColumn(g.id),
                        controller: widget.controller,
                        group: g,
                        selected: g.id == widget.selectedGroup,
                        onSelect: () => widget.onSelectGroup(g.id),
                        onAddChannels: widget.onOverview,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (pages > 1)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      key: AppKeys.livePrevPage,
                      tooltip: l10n.livePrevPage,
                      onPressed: page > 0 ? () => setState(() => _page = page - 1) : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      l10n.livePage(page + 1, pages),
                      key: AppKeys.livePageIndicator,
                      style: AppText.label.copyWith(color: AppTokens.of(context).textSecondary),
                    ),
                    IconButton(
                      key: AppKeys.liveNextPage,
                      tooltip: l10n.liveNextPage,
                      onPressed: page < pages - 1 ? () => setState(() => _page = page + 1) : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// `6 Gruppen · 13 Kanäle · am Amp bestätigt 16:52` (live page header).
String liveSubtitle(BuildContext context, AppController c) {
  final groups = c.groups;
  final list = groups.groups;
  final members = {for (final g in list) ...g.members};
  final devices = {for (final m in members) ?groups.deviceOf(m)};
  return [
    context.l10n.liveGroupsSubtitle(list.length, members.length),
    ?pageConfirmation(context, c, devices),
  ].join(' · ');
}

// -- Scene line --------------------------------------------------------------------

/// `Szene ● Konzert aktiv seit 20:14 · keine Änderung seitdem`, the amps in
/// one phrase (`⚠ Demo Amp 4 offline · 3 von 4 Amps ok`) and
/// `Szene wechseln …` (DECISIONS 7). Narrow windows put the amps on a
/// second line.
class _SceneLine extends StatelessWidget {
  const _SceneLine({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final scenes = controller.scenes;
    final touch = TouchLayout.of(context);
    final active = scenes.active;
    final since = scenes.activeSince;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final scene = Text.rich(
      key: AppKeys.liveSceneActive,
      TextSpan(
        children: [
          TextSpan(
            text: '${l10n.liveSceneLabel}  ',
            style: TextStyle(color: t.textSecondary),
          ),
          if (active == null)
            TextSpan(
              text: l10n.liveNoActiveScene,
              style: TextStyle(color: t.textTertiary),
            )
          else ...[
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(color: t.ok, shape: BoxShape.circle),
              ),
            ),
            TextSpan(
              text: active.name,
              style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w600),
            ),
            TextSpan(
              text: [
                '  ',
                if (since != null)
                  '${l10n.liveSceneSince(DateFormat.Hm(locale).format(since.toLocal()))} · ',
              ].join(),
              style: TextStyle(color: t.textTertiary),
            ),
            switch (scenes.differenceOf(active).count) {
              0 => TextSpan(
                text: l10n.liveSceneNoChange,
                style: TextStyle(color: t.textTertiary),
              ),
              final n => TextSpan(
                text: l10n.liveSceneChanges(n),
                style: TextStyle(color: t.deviating),
              ),
            },
          ],
        ],
      ),
      style: AppText.body.copyWith(fontSize: touch ? 15 : 14),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final busy = scenes.busy != null;
    final button = OperateAllowed(
      child: OutlinedButton.icon(
        key: AppKeys.liveSceneSwitch,
        style: OutlinedButton.styleFrom(minimumSize: Size(0, touch ? 44 : 34)),
        onPressed: scenes.scenes.isEmpty || busy || controller.operateLocked
            ? null
            : () => showSceneSwitchDialog(context, controller),
        icon: busy
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
              )
            : const Icon(Icons.history_rounded, size: 18),
        label: Text(l10n.liveSceneSwitch),
      ),
    );
    final amps = _AmpSummary(controller: controller);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.xl,
        vertical: touch ? AppSpace.m : AppSpace.s,
      ),
      decoration: BoxDecoration(
        color: t.bgSurface,
        border: Border(bottom: BorderSide(color: t.borderHairline)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 860) {
            return Row(
              children: [
                Expanded(child: scene),
                const SizedBox(width: AppSpace.l),
                Flexible(child: amps),
                const SizedBox(width: AppSpace.l),
                button,
              ],
            );
          }
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [scene, const SizedBox(height: 2), amps],
                ),
              ),
              const SizedBox(width: AppSpace.m),
              button,
            ],
          );
        },
      ),
    );
  }
}

/// The amps in one phrase: the worst counted problem with its place and
/// `3 von 4 Amps ok`, or `Alle 4 Amps ok`.
class _AmpSummary extends StatelessWidget {
  const _AmpSummary({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final devices = controller.fleet?.devices ?? const <FleetDevice>[];
    final problems = controller.problems.current.where((p) => p.counts).toList();
    final style = AppText.body.copyWith(fontSize: TouchLayout.of(context) ? 15 : 14);
    if (devices.isEmpty) {
      return Text(
        l10n.liveNoAmps,
        key: AppKeys.liveStatus,
        style: style.copyWith(color: t.textTertiary),
        overflow: TextOverflow.ellipsis,
      );
    }
    if (problems.isEmpty) {
      return Text(
        l10n.liveAllAmpsOk(devices.length),
        key: AppKeys.liveStatus,
        style: style.copyWith(color: t.textTertiary),
        overflow: TextOverflow.ellipsis,
      );
    }
    final p = problems.first;
    final look = problemLook(p.severity, t);
    final bad = {for (final x in problems) ?x.host};
    final ok = devices.where((d) => !bad.contains(d.host)).length;
    return Text.rich(
      key: AppKeys.liveStatus,
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Icon(look.icon, size: 16, color: look.color),
            ),
          ),
          TextSpan(
            text: [?problemPlaceText(context, p), l10n.problemTitle(p.code)].join(' · '),
            style: TextStyle(color: t.textPrimary),
          ),
          TextSpan(
            text: '  ·  ${l10n.liveAmpsOk(ok, devices.length)}',
            style: TextStyle(color: t.textTertiary),
          ),
        ],
      ),
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// `3 Kanäle gehören zu keiner Gruppe und erscheinen hier nicht. Anzeigen`
class _UngroupedHint extends StatelessWidget {
  const _UngroupedHint({required this.count, required this.onShow});

  final int count;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Row(
      key: AppKeys.liveUngrouped,
      children: [
        Icon(Icons.info_outline_rounded, size: 16, color: t.textTertiary),
        const SizedBox(width: AppSpace.s),
        Flexible(
          child: Text(
            l10n.liveUngrouped(count),
            style: AppText.body.copyWith(color: t.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(
          key: AppKeys.liveCreateGroup,
          style: TextButton.styleFrom(
            minimumSize: Size(0, TouchLayout.of(context) ? 44 : 30),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
          ),
          onPressed: onShow,
          child: Text(l10n.liveCreateGroup),
        ),
      ],
    );
  }
}

// -- Scene switch dialog -----------------------------------------------------------

/// `Szene wechseln` (mac_51b): every scene with `aktiv` or how it differs
/// from now, which amps get it how, and a 2 s hold naming the scene.
Future<void> showSceneSwitchDialog(BuildContext context, AppController c) async {
  await c.scenes.readDirectories();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => _SceneSwitchDialog(controller: c),
  );
}

class _SceneSwitchDialog extends StatefulWidget {
  const _SceneSwitchDialog({required this.controller});

  final AppController controller;

  @override
  State<_SceneSwitchDialog> createState() => _SceneSwitchDialogState();
}

class _SceneSwitchDialogState extends State<_SceneSwitchDialog> {
  String? _selected;

  SceneController get _scenes => widget.controller.scenes;

  @override
  void initState() {
    super.initState();
    final list = _scenes.scenes;
    final active = _scenes.active?.id;
    _selected = (list.where((s) => s.id != active).firstOrNull ?? list.firstOrNull)?.id;
  }

  String _difference(BuildContext context, SceneDifference d) {
    final l10n = context.l10n;
    if (d.none) return l10n.sceneDiffNone;
    return [
      if (d.groups > 0)
        d.groupLevelsOnly ? l10n.sceneDiffGroupLevels(d.groups) : l10n.sceneDiffGroups(d.groups),
      if (d.values > 0) l10n.sceneDiffValues(d.values, d.amps),
    ].join(' · ');
  }

  String _names(BuildContext context, List<String> names) {
    final l10n = context.l10n;
    if (names.length < 2) return names.join();
    return l10n.listAnd(names.sublist(0, names.length - 1).join(', '), names.last);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final scenes = _scenes;
    final active = scenes.active?.id;
    final preview = _selected == null ? null : scenes.preview(_selected!);
    final reached = preview?.reached.length ?? 0;
    final skipped = [
      for (final a in preview?.amps ?? const <SceneAmpPlan>[])
        if (a.method == SceneRecallMethod.skip) a.label,
    ];
    final imported = [
      for (final a in preview?.amps ?? const <SceneAmpPlan>[])
        if (a.method == SceneRecallMethod.import) a.label,
    ];
    final notes = [
      if (scenes.isOffline)
        l10n.liveSwitchOffline
      else if (imported.isEmpty)
        l10n.liveSwitchViaSlots
      else
        l10n.liveSwitchImport(_names(context, imported)),
      if (skipped.isNotEmpty) l10n.liveSwitchSkipped(skipped.length, _names(context, skipped)),
      if (preview != null && reached == 0) l10n.sceneRecallNoAmp,
    ];
    final enabled = preview != null && reached > 0 && !widget.controller.operateLocked;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).pop(),
      },
      child: AppDialog(
        key: AppKeys.liveSwitchDialog,
        title: Text(l10n.liveSwitchTitle),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in scenes.scenes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s),
                    child: _SceneChoice(
                      key: AppKeys.liveSwitchScene(s.id),
                      name: s.name,
                      trailing: s.id == active
                          ? l10n.sceneActive
                          : _difference(context, scenes.differenceOf(s)),
                      selected: s.id == _selected,
                      height: touch ? 52 : 44,
                      onTap: () => setState(() => _selected = s.id),
                    ),
                  ),
                const SizedBox(height: AppSpace.xs),
                for (final n in notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(Icons.info_outline_rounded, size: 16, color: t.textSecondary),
                        ),
                        const SizedBox(width: AppSpace.s),
                        Expanded(
                          child: Text(n, style: AppText.body.copyWith(color: t.textPrimary)),
                        ),
                      ],
                    ),
                  ),
                if (preview?.signalPresent ?? false)
                  Padding(
                    key: AppKeys.sceneSignalNote,
                    padding: const EdgeInsets.only(bottom: AppSpace.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(Icons.help_outline_rounded, size: 16, color: t.unverified),
                        ),
                        const SizedBox(width: AppSpace.s),
                        Expanded(
                          child: Text(
                            l10n.sceneSignalNote,
                            style: AppText.body.copyWith(color: t.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Cancel left, the action right (dialog pattern, DECISIONS 14).
              Row(
                children: [
                  OutlinedButton(
                    key: AppKeys.liveSwitchCancel,
                    autofocus: true,
                    style: OutlinedButton.styleFrom(minimumSize: Size(0, touch ? 44 : 36)),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                  const Spacer(),
                  Flexible(
                    flex: 4,
                    child: HoldButton(
                      key: AppKeys.liveSwitchHold,
                      icon: Icons.touch_app_outlined,
                      label: l10n.liveSwitchHold(preview?.scene.name ?? ''),
                      text: l10n.liveSwitchHold(preview?.scene.name ?? ''),
                      hold: const Duration(seconds: 2),
                      enabled: enabled,
                      onConfirmed: () {
                        Navigator.of(context).pop();
                        unawaited(scenes.recall(preview!.scene.id));
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.m),
              Text(l10n.liveSwitchFooter, style: AppText.label.copyWith(color: t.textTertiary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SceneChoice extends StatelessWidget {
  const _SceneChoice({
    super.key,
    required this.name,
    required this.trailing,
    required this.selected,
    required this.height,
    required this.onTap,
  });

  final String name;
  final String trailing;
  final bool selected;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final radius = BorderRadius.circular(AppRadii.control);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          decoration: BoxDecoration(
            color: selected ? t.accent.withValues(alpha: 0.14) : t.bgControl,
            borderRadius: radius,
            border: Border.all(color: selected ? t.accent : Colors.transparent),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: AppText.body.copyWith(
                    color: t.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpace.m),
              Text(trailing, style: AppText.body.copyWith(color: t.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.controller,
    required this.suggestions,
    required this.onAccepted,
    required this.onOverview,
  });

  final AppController controller;
  final List<GroupSuggestion> suggestions;
  final ValueChanged<ShowGroup> onAccepted;
  final VoidCallback onOverview;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return ListView(
      key: AppKeys.liveEmpty,
      children: [
        const SizedBox(height: AppSpace.xl),
        Icon(Icons.space_dashboard_outlined, size: 36, color: t.textTertiary),
        const SizedBox(height: AppSpace.m),
        Text(
          l10n.liveEmptyTitle,
          textAlign: TextAlign.center,
          style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 16),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          l10n.liveEmptyBody,
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: t.textSecondary),
        ),
        const SizedBox(height: AppSpace.l),
        Center(
          child: FilledButton.icon(
            key: AppKeys.liveSelectChannels,
            onPressed: onOverview,
            icon: const Icon(Icons.checklist_rounded, size: 18),
            label: Text(l10n.groupsSelectOnOverview),
          ),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xl),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionLabel(l10n.groupsSuggested),
                  const SizedBox(height: AppSpace.s),
                  for (final s in suggestions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s),
                      child: GroupSuggestionTile(
                        controller: controller,
                        suggestion: s,
                        onAccepted: onAccepted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// -- Group strip -------------------------------------------------------------------

/// What the members' live values say: each member's level in dBFS (null
/// = no value, muted members read as no signal), the deepest gain
/// reduction and which members limit.
class _GroupLive {
  const _GroupLive({
    required this.levels,
    this.reductionDb,
    this.limiting = const [],
    this.stale = true,
  });

  final List<double?> levels;
  final double? reductionDb;
  final List<(GroupMember, double)> limiting;
  final bool stale;

  /// Reductions smaller than this are not called `Limiter greift`.
  static const double limitingFromDb = -0.5;

  /// One meter per member, at most this many (DECISIONS 7).
  static const int maxMeters = 4;

  static _GroupLive of(GroupController groups, ShowGroup g) {
    double? gr;
    var fresh = false;
    final levels = <double?>[];
    final limiting = <(GroupMember, double)>[];
    for (final m in g.members) {
      final d = groups.deviceOf(m);
      final tel = d?.telemetry;
      final usable =
          d != null &&
          d.health != FleetHealth.offline &&
          m.io == ChannelIo.output &&
          tel != null &&
          tel.channels.length == 4;
      if (!usable) {
        if (levels.length < maxMeters) levels.add(null);
        continue;
      }
      if (d.state?.telemetry == TelemetryFreshness.fresh) fresh = true;
      final ch = tel.channels[m.channel];
      if (levels.length < maxMeters) {
        levels.add(d.muted(m.channel, m.io) == true ? double.negativeInfinity : ch.signalDbfs);
      }
      final r = ch.limiterReductionDb;
      if (r != null) {
        gr = math.min(gr ?? 0, r);
        if (r <= limitingFromDb) limiting.add((m, r));
      }
    }
    return _GroupLive(levels: levels, reductionDb: gr, limiting: limiting, stale: !fresh);
  }
}

/// One group on the live page (mac_51): header (name, state line, GR bar
/// while a limiter acts), fader with `Pegel dB` scale next to the member
/// meters with `dBFS` scale, value with exact entry, −1/+1 and M. Tapping
/// the header selects the group (inspector on the Mac).
class LiveGroupColumn extends StatefulWidget {
  const LiveGroupColumn({
    super.key,
    required this.controller,
    required this.group,
    required this.selected,
    required this.onSelect,
    required this.onAddChannels,
  });

  final AppController controller;
  final ShowGroup group;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onAddChannels;

  @override
  State<LiveGroupColumn> createState() => _LiveGroupColumnState();
}

class _LiveGroupColumnState extends State<LiveGroupColumn> {
  double? _drag;

  GroupController get _groups => widget.controller.groups;

  void _start(double v) {
    _groups.beginVolume(widget.group.id);
    setState(() => _drag = _step(v));
  }

  void _move(double v) {
    final s = _step(v);
    if (s == _drag) return;
    setState(() => _drag = s);
    _groups.setVolume(widget.group.id, s, done: false);
  }

  void _end(double v) {
    final s = _step(v);
    setState(() => _drag = null);
    _groups.setVolume(widget.group.id, s);
  }

  static double _step(double v) =>
      ((v * 2).round() / 2).clamp(groupOffsetRange.min, groupOffsetRange.max);

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final g = widget.group;
    final groups = _groups;
    final empty = g.members.isEmpty;
    final locked = widget.controller.uiLocked;
    // Betrieb keeps level and mute (DECISIONS 10); Gesperrt does not.
    final enabled = !empty && !widget.controller.operateLocked;
    final value = _drag ?? g.volumeOffsetDb;
    final muted = groups.mutedNow(g);
    final busy = groups.isBusy(g.id) || _drag != null;
    final devices = {for (final m in g.members) ?groups.deviceOf(m)};
    final live = Listenable.merge([for (final d in devices) d.telemetryListenable]);
    final buttonHeight = touch ? 44.0 : 34.0;

    return Semantics(
      container: true,
      label: l10n.liveColumnSemantics(g.name),
      child: Container(
        decoration: BoxDecoration(
          color: t.bgSurface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(
            color: widget.selected ? t.accent : t.borderHairline,
            width: widget.selected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.m),
        child: _ScrollWhenShort(
          minHeight: _minColumnHeight,
          child: ListenableBuilder(
            listenable: live,
            builder: (context, _) {
              final s = _GroupLive.of(groups, g);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    key: AppKeys.liveColumnHeader(g.id),
                    onTap: widget.onSelect,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.name,
                            style: AppText.cardHeader.copyWith(
                              color: t.textPrimary,
                              fontSize: touch ? 17 : 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          _StateLine(
                            key: AppKeys.liveState(g.id),
                            controller: widget.controller,
                            group: g,
                            busy: busy,
                            limiting: [for (final (m, _) in s.limiting) m],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!s.stale && (s.reductionDb ?? 0) <= _GroupLive.limitingFromDb) ...[
                    const SizedBox(height: AppSpace.xs),
                    _GrBar(key: AppKeys.liveGr(g.id), reductionDb: s.reductionDb!),
                  ],
                  const SizedBox(height: AppSpace.m),
                  Expanded(
                    child: empty
                        ? Center(
                            child: TextButton(
                              key: AppKeys.liveAddChannels(g.id),
                              onPressed: locked ? null : widget.onAddChannels,
                              child: Text(l10n.groupAddChannels, textAlign: TextAlign.center),
                            ),
                          )
                        : _FaderAndMeters(
                            group: g,
                            value: value,
                            enabled: enabled,
                            live: s,
                            onStart: _start,
                            onChanged: _move,
                            onEnd: _end,
                          ),
                  ),
                  const SizedBox(height: AppSpace.s),
                  Center(
                    child: OperateAllowed(
                      child: SyncParameterField(
                        key: AppKeys.liveValue(g.id),
                        label: l10n.groupLevel,
                        semanticLabel: l10n.groupLevelSemantics(g.name),
                        showLabel: false,
                        value: value,
                        state: busy ? ParameterSyncState.sending : ParameterSyncState.confirmed,
                        unit: 'dB',
                        min: groupOffsetRange.min,
                        max: groupOffsetRange.max,
                        enabled: enabled,
                        valueStyle: AppText.displayValue,
                        onSubmitted: (v) => groups.setVolume(g.id, v),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s),
                  Row(
                    children: [
                      for (final (i, step) in const [(0, -1), (1, 1)]) ...[
                        if (i > 0) const SizedBox(width: AppSpace.xs),
                        Expanded(
                          child: OperateAllowed(
                            child: FilledButton.tonal(
                              key: step < 0 ? AppKeys.liveMinus(g.id) : AppKeys.livePlus(g.id),
                              style: FilledButton.styleFrom(
                                minimumSize: Size(0, buttonHeight),
                                padding: EdgeInsets.zero,
                                backgroundColor: t.bgControl,
                                foregroundColor: t.textPrimary,
                              ),
                              onPressed: enabled ? () => groups.nudge(g.id, step.toDouble()) : null,
                              child: Text(
                                step < 0 ? '−1' : '+1',
                                maxLines: 1,
                                semanticsLabel: step < 0 ? '−1 dB' : '+1 dB',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpace.s),
                  OperateAllowed(
                    child: GroupMuteM(
                      key: AppKeys.liveMute(g.id),
                      label: l10n.groupMuteSemantics(g.name),
                      muted: muted,
                      enabled: enabled,
                      width: double.infinity,
                      height: touch ? 44 : 36,
                      onTap: () => groups.setMute(g.id, muted: muted != true),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Header, value, buttons and mute need about 250 px; the rest is fader.
  static const double _minColumnHeight = 400;
}

/// Lays [child] out at [minHeight] and scrolls it when the window is
/// shorter (a short window must not overflow the live strips).
class _ScrollWhenShort extends StatelessWidget {
  const _ScrollWhenShort({required this.minHeight, required this.child});

  final double minHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => c.maxHeight >= minHeight
        ? child
        : SingleChildScrollView(
            child: SizedBox(height: minHeight, child: child),
          ),
  );
}

/// Under the name: `4 Kanäle`, `1 von 2 stumm`, `⚠ Limiter greift · Sub L`,
/// or what is wrong with the members.
class _StateLine extends StatelessWidget {
  const _StateLine({
    super.key,
    required this.controller,
    required this.group,
    required this.busy,
    required this.limiting,
  });

  final AppController controller;
  final ShowGroup group;
  final bool busy;
  final List<GroupMember> limiting;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    final g = group;
    final states = [for (final m in g.members) groups.statusOf(g, m).state];
    int count(MemberState s) => states.where((x) => x == s).length;
    final mutedCount = g.members
        .where((m) => groups.deviceOf(m)?.muted(m.channel, m.io) == true)
        .length;
    final (String text, Color color, IconData? icon) = switch (()) {
      _ when g.members.isEmpty => (l10n.liveNoChannels, t.textTertiary, null),
      _ when count(MemberState.failed) > 0 => (
        l10n.liveFailed(count(MemberState.failed)),
        t.error,
        Icons.error_outline_rounded,
      ),
      _ when count(MemberState.deviating) > 0 => (
        l10n.liveDeviating(count(MemberState.deviating)),
        t.deviating,
        Icons.warning_amber_rounded,
      ),
      _ when limiting.isNotEmpty => (
        l10n.liveLimiting(limiting.map((m) => memberName(context, groups, m)).join(', ')),
        t.deviating,
        Icons.warning_amber_rounded,
      ),
      _ when count(MemberState.offline) > 0 => (
        l10n.liveOffline(count(MemberState.offline)),
        t.textSecondary,
        null,
      ),
      _ when mutedCount > 0 && mutedCount < g.members.length => (
        l10n.liveMutedOf(mutedCount, g.members.length),
        t.textSecondary,
        null,
      ),
      _ => (l10n.liveChannelCount(g.members.length), t.textSecondary, null),
    };
    return Row(
      children: [
        if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body.copyWith(color: icon == null ? color : t.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// `GR ▬▬ −1,7 dB` in orange while a member's limiter acts.
class _GrBar extends StatelessWidget {
  const _GrBar({super.key, required this.reductionDb});

  final double reductionDb;

  /// Bar full at this reduction (same scale as the limiter page bar).
  static const double fullScaleDb = -12;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final text = '${formatNumber(reductionDb, locale, decimals: 1)} dB';
    return Semantics(
      label: '${l10n.liveGr} $text',
      excludeSemantics: true,
      child: Row(
        children: [
          Text(l10n.liveGrLabel, style: AppText.label.copyWith(color: t.textTertiary)),
          const SizedBox(width: AppSpace.xs),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(color: t.bgWell, borderRadius: BorderRadius.circular(2)),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (reductionDb / fullScaleDb).clamp(0.04, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: t.deviating,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          Text(text, style: AppText.label.copyWith(color: t.deviating)),
        ],
      ),
    );
  }
}

// -- Fader and meters ------------------------------------------------------------

/// `Pegel dB` scale and fader on the left, the member meters with their
/// `dBFS` scale on the right; both scales share the same height.
class _FaderAndMeters extends StatelessWidget {
  const _FaderAndMeters({
    required this.group,
    required this.value,
    required this.enabled,
    required this.live,
    required this.onStart,
    required this.onChanged,
    required this.onEnd,
  });

  final ShowGroup group;
  final double value;
  final bool enabled;
  final _GroupLive live;
  final ValueChanged<double> onStart;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onEnd;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final head = AppText.label.copyWith(fontSize: 11, color: t.textTertiary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.liveFaderScale, style: head, maxLines: 1)),
            Text('dBFS', style: head, maxLines: 1),
          ],
        ),
        const SizedBox(height: 2),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: OperateAllowed(
                  child: _StripFader(
                    key: AppKeys.liveFader(group.id),
                    value: value,
                    enabled: enabled,
                    semanticsLabel: l10n.groupFaderSemantics(group.name),
                    onStart: onStart,
                    onChanged: onChanged,
                    onEnd: onEnd,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s),
              _MemberMeters(
                key: AppKeys.liveMeter(group.id),
                levels: live.levels,
                stale: live.stale,
                semanticsLabel: l10n.meterSemantics(group.name),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Space above the top and below the bottom mark (half a label).
const double _scaleInset = 8;

/// Small scale label at [y] (centre).
Widget _scaleLabel(BuildContext context, double y, String text, {bool right = false}) {
  final t = AppTokens.of(context);
  return Positioned(
    left: right ? null : 0,
    right: right ? 0 : null,
    top: y - 7,
    child: Text(
      text,
      style: AppText.label.copyWith(fontSize: 11, color: t.textTertiary, height: 1.1),
    ),
  );
}

String _dbText(double db) => db > 0 ? '+${db.round()}' : (db < 0 ? '−${(-db).round()}' : '0');

/// Vertical group fader, linear over [groupOffsetRange] (−60 … +12 dB,
/// mac_51): a thin track with a 0 dB mark, a wide grey cap, and the scale
/// on the left. Dragging moves relative to where it started (a touch
/// never makes the level jump), in 0.5 dB steps.
class _StripFader extends StatefulWidget {
  const _StripFader({
    super.key,
    required this.value,
    required this.enabled,
    required this.semanticsLabel,
    required this.onStart,
    required this.onChanged,
    required this.onEnd,
  });

  final double value;
  final bool enabled;
  final String semanticsLabel;
  final ValueChanged<double> onStart;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onEnd;

  static const List<double> marks = [12, 0, -12, -24, -36, -48, -60];
  static const double labelWidth = 26;
  static const Size cap = Size(52, 30);

  @override
  State<_StripFader> createState() => _StripFaderState();
}

class _StripFaderState extends State<_StripFader> {
  double? _from;
  double _dy = 0;
  double _dbPerPx = 0;

  static double get _min => groupOffsetRange.min;
  static double get _max => groupOffsetRange.max;

  double _at() => (_from! - _dy * _dbPerPx).clamp(_min, _max);

  void _nudge(double db) {
    final v = (widget.value + db).clamp(_min, _max);
    widget.onStart(widget.value);
    widget.onEnd(v);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final enabled = widget.enabled;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String spoken(double v) => '${formatNumber(v, locale, decimals: 1)} dB';
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        final span = math.max(1.0, h - 2 * _scaleInset);
        _dbPerPx = (_max - _min) / span;
        double yOf(double db) => _scaleInset + (_max - db) / (_max - _min) * span;
        final trackX = _StripFader.labelWidth + (box.maxWidth - _StripFader.labelWidth) / 2;
        final capTop = yOf(widget.value) - _StripFader.cap.height / 2;
        return Semantics(
          label: widget.semanticsLabel,
          slider: true,
          enabled: enabled,
          value: spoken(widget.value),
          increasedValue: spoken((widget.value + 0.5).clamp(_min, _max)),
          decreasedValue: spoken((widget.value - 0.5).clamp(_min, _max)),
          onIncrease: enabled ? () => _nudge(0.5) : null,
          onDecrease: enabled ? () => _nudge(-0.5) : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: enabled
                ? (_) {
                    _from = widget.value;
                    _dy = 0;
                    widget.onStart(widget.value);
                  }
                : null,
            onVerticalDragUpdate: enabled
                ? (d) {
                    if (_from == null) return;
                    _dy += d.delta.dy;
                    widget.onChanged(_at());
                  }
                : null,
            onVerticalDragEnd: enabled
                ? (_) {
                    if (_from == null) return;
                    final v = _at();
                    _from = null;
                    widget.onEnd(v);
                  }
                : null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final m in _StripFader.marks) _scaleLabel(context, yOf(m), _dbText(m)),
                // Track.
                Positioned(
                  left: trackX - 1.5,
                  top: _scaleInset,
                  bottom: _scaleInset,
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: t.bgWell,
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
                ),
                // 0 dB mark across the track.
                Positioned(
                  left: trackX - 24,
                  top: yOf(0) - 0.5,
                  child: Container(width: 48, height: 1, color: t.textTertiary),
                ),
                // Cap.
                Positioned(
                  left: trackX - _StripFader.cap.width / 2,
                  top: capTop,
                  child: Opacity(
                    opacity: enabled ? 1 : 0.45,
                    child: Container(
                      width: _StripFader.cap.width,
                      height: _StripFader.cap.height,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: t.bgControl,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: t.borderHairline),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 3,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Container(
                        width: _StripFader.cap.width - 22,
                        height: 2,
                        color: t.textPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One thin meter per member (at most 4), −48 … 0 dBFS linear in dB, with
/// the scale on the right. A muted member's bar stays at zero; stale
/// values are hatched.
class _MemberMeters extends StatelessWidget {
  const _MemberMeters({
    super.key,
    required this.levels,
    required this.stale,
    required this.semanticsLabel,
  });

  final List<double?> levels;
  final bool stale;
  final String semanticsLabel;

  static const List<double> marks = [0, -6, -12, -24, -48];
  static const double barWidth = 4;
  static const double gap = 2;
  static const double labelWidth = 24;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final n = math.max(1, levels.length);
    final bars = n * barWidth + (n - 1) * gap;
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: SizedBox(
        width: bars + 4 + labelWidth,
        child: LayoutBuilder(
          builder: (context, box) {
            final span = math.max(1.0, box.maxHeight - 2 * _scaleInset);
            double yOf(double db) => _scaleInset + (1 - DbfsMeter.position(db)) * span;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  top: _scaleInset,
                  bottom: _scaleInset,
                  width: bars,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _MetersPainter(
                        levels: stale ? [for (final _ in levels) null] : levels,
                        count: n,
                        stale: stale,
                        track: t.bgWell,
                        fill: t.ok,
                        clip: t.error,
                        hatch: t.textSecondary.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
                for (final m in marks) _scaleLabel(context, yOf(m), _dbText(m), right: true),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetersPainter extends CustomPainter {
  _MetersPainter({
    required this.levels,
    required this.count,
    required this.stale,
    required this.track,
    required this.fill,
    required this.clip,
    required this.hatch,
  });

  final List<double?> levels;
  final int count;
  final bool stale;
  final Color track;
  final Color fill;
  final Color clip;
  final Color hatch;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    if (h <= 0) return;
    for (var i = 0; i < count; i++) {
      final x = i * (_MemberMeters.barWidth + _MemberMeters.gap);
      final bar = Rect.fromLTWH(x, 0, _MemberMeters.barWidth, h);
      canvas.drawRect(bar, Paint()..color = track);
      if (stale) {
        final p = Paint()
          ..color = hatch
          ..strokeWidth = 1;
        for (var y = 0.0; y < h; y += 6) {
          canvas.drawLine(Offset(bar.left, y + 4), Offset(bar.right, y), p);
        }
        continue;
      }
      final db = i < levels.length ? levels[i] : null;
      if (db == null || db.isInfinite) continue;
      final v = DbfsMeter.position(db);
      canvas.drawRect(
        Rect.fromLTRB(bar.left, h - v * h, bar.right, h),
        Paint()..color = db >= -0.1 ? clip : fill,
      );
    }
  }

  @override
  bool shouldRepaint(_MetersPainter old) =>
      !listEquals(old.levels, levels) ||
      old.stale != stale ||
      old.count != count ||
      old.fill != fill ||
      old.track != track;
}

// -- Inspector ---------------------------------------------------------------------

/// Inspector of the group selected on the live page (mac_51): group level
/// (`relativ · Abstände der Kanäle bleiben`), each channel with its level,
/// limiter and M, the group EQ's bands, and `Gruppe öffnen`.
class LiveInspector extends StatelessWidget {
  const LiveInspector({super.key, required this.controller, required this.group, this.onOpenGroup});

  final AppController controller;
  final ShowGroup group;
  final VoidCallback? onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    final g = group;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final devices = {for (final m in g.members) ?groups.deviceOf(m)};
    final live = Listenable.merge([for (final d in devices) d.telemetryListenable]);
    final section = AppText.cardHeader.copyWith(color: t.textPrimary);
    final divider = Divider(height: AppSpace.xl * 1.5, color: t.borderHairline);
    final slots = g.peqSlots.toList()..sort();
    String slotList() => slots.length < 2
        ? slots.join()
        : l10n.listAnd(slots.sublist(0, slots.length - 1).join(', '), '${slots.last}');

    return SingleChildScrollView(
      key: AppKeys.groupInspector,
      padding: const EdgeInsets.all(AppSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.groupTagCount(g.members.length),
            style: AppText.body.copyWith(color: t.textTertiary),
          ),
          const SizedBox(height: 2),
          Text(
            g.name,
            style: AppText.displayTitle.copyWith(color: t.textPrimary),
            overflow: TextOverflow.ellipsis,
          ),
          divider,
          Text(l10n.groupLevel, style: section),
          const SizedBox(height: AppSpace.m),
          Row(
            children: [
              Expanded(
                child: Text(l10n.groupLevel, style: AppText.body.copyWith(color: t.textSecondary)),
              ),
              _DbValue(formatOffset(context, g.volumeOffsetDb)),
            ],
          ),
          const SizedBox(height: 2),
          Text(l10n.liveInspectorRelative, style: AppText.body.copyWith(color: t.textTertiary)),
          divider,
          Text(l10n.groupChannels, style: section),
          const SizedBox(height: AppSpace.s),
          if (g.members.isEmpty)
            Text(l10n.groupNoMembersShort, style: AppText.body.copyWith(color: t.textSecondary)),
          ListenableBuilder(
            listenable: live,
            builder: (context, _) {
              final limiting = {for (final (m, r) in _GroupLive.of(groups, g).limiting) m: r};
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final m in g.members)
                    _InspectorMember(controller: controller, member: m, reductionDb: limiting[m]),
                ],
              );
            },
          ),
          divider,
          Row(
            children: [
              Expanded(child: Text(l10n.groupEq, style: section)),
              Text(
                l10n.liveInspectorBands(slots.length, slotList()),
                style: AppText.body.copyWith(color: t.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s),
          for (final slot in slots)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Text(
                    l10n.liveInspectorBand(slot),
                    style: AppText.body.copyWith(color: t.textSecondary),
                  ),
                  const SizedBox(width: AppSpace.m),
                  Expanded(
                    child: Text(
                      switch (g.peqBands[slot]) {
                        final b? when b.enabled => [
                          l10n.bandType(slot, b.type),
                          b.freqHz >= 1000
                              ? '${formatNumber(b.freqHz / 1000, locale, decimals: 2)} kHz'
                              : '${formatNumber(b.freqHz, locale, decimals: 0)} Hz',
                          '${formatOffset(context, b.gainDb)} dB',
                        ].join(' · '),
                        _ => l10n.valueOff,
                      },
                      textAlign: TextAlign.right,
                      style: AppText.body.copyWith(color: t.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          if (onOpenGroup != null) ...[
            const SizedBox(height: AppSpace.m),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonal(
                key: AppKeys.groupInspectorOpen,
                style: FilledButton.styleFrom(
                  backgroundColor: t.bgControl,
                  foregroundColor: t.textPrimary,
                ),
                onPressed: onOpenGroup,
                child: Text(l10n.groupOpen),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DbValue extends StatelessWidget {
  const _DbValue(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: value,
            style: TextStyle(color: t.textPrimary),
          ),
          TextSpan(
            text: ' dB',
            style: TextStyle(color: t.textTertiary, fontSize: 12),
          ),
        ],
      ),
      style: AppText.value.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
    );
  }
}

/// `Sub L ⚠ / Limiter greift · −1,7 dB   −6,0 dB  [M]`
class _InspectorMember extends StatelessWidget {
  const _InspectorMember({required this.controller, required this.member, this.reductionDb});

  final AppController controller;
  final GroupMember member;
  final double? reductionDb;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    final m = member;
    final d = groups.deviceOf(m);
    final name = memberName(context, groups, m);
    final vol = d?.volume(m.channel, m.io);
    final muted = d?.muted(m.channel, m.io);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final r = reductionDb;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: AppText.body.copyWith(
                          color: t.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (r != null) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.warning_amber_rounded, size: 14, color: t.deviating),
                    ],
                  ],
                ),
                Text(
                  r != null
                      ? l10n.liveLimitingMember('${formatNumber(r, locale, decimals: 1)} dB')
                      : memberPlace(context, groups, m),
                  style: AppText.label.copyWith(color: t.textTertiary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s),
          _DbValue(vol == null ? '–' : formatOffset(context, vol)),
          const SizedBox(width: AppSpace.m),
          SizedBox(
            width: TouchLayout.of(context) ? 44 : 32,
            child: OperateAllowed(
              child: MemberMuteButton(
                key: AppKeys.liveMemberMute(m.ampId, m.channel),
                muted: muted,
                enabled: d != null && d.controllable && muted != null && !controller.operateLocked,
                label: name,
                touch: TouchLayout.of(context),
                state:
                    d?.stateOf(DeviceParameter.mute(m.channel, m.io)) ?? ParameterSyncState.unknown,
                onTap: () => controller.fleet?.setParameter(
                  d!.host,
                  DeviceParameter.mute(m.channel, m.io),
                  muted != true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
