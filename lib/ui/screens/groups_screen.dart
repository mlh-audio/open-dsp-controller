import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/dynamics_panels.dart' show LimiterReductionBar;
import '../widgets/eq/eq_editor.dart' show EqTexts;
import '../widgets/eq/eq_graph.dart';
import '../widgets/group_widgets.dart';
import '../widgets/level_meter.dart';
import '../widgets/operate_gate.dart';
import '../widgets/page_parts.dart';
import '../widgets/panel.dart';
import '../widgets/state_badges.dart';
import '../widgets/sync_parameter_field.dart';
import 'channel_workspace_screen.dart';

/// Groups (design v4 DECISIONS 6, mac_50 / ipad_40): without a selected
/// group the list of groups and the groups proposed from channel names;
/// with one its page: Gruppenpegel (relative), Kanäle (signal, state,
/// level, M, group EQ per channel) and Gruppen-EQ. Name, "…" menu and the
/// confirmation line sit in the top bar.
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({
    super.key,
    required this.controller,
    required this.groupId,
    required this.onOpenGroup,
    required this.onOpenChannel,
    required this.onOverview,
  });

  final AppController controller;
  final String? groupId;
  final ValueChanged<String?> onOpenGroup;
  final void Function(String host, WorkspaceChannel channel) onOpenChannel;

  /// Opens the overview in selection mode (to add channels).
  final VoidCallback onOverview;

  @override
  Widget build(BuildContext context) {
    final groups = controller.groups;
    final g = groupId == null ? null : groups.group(groupId!);
    final gap = SizedBox(height: TouchLayout.of(context) ? AppSpace.l : AppSpace.m);
    return ListView(
      key: AppKeys.screenGroups,
      padding: const EdgeInsets.all(AppSpace.xl),
      children: g == null
          ? [_GroupList(controller: controller, onOpenGroup: onOpenGroup, onOverview: onOverview)]
          : [
              _LevelCard(controller: controller, group: g),
              gap,
              _ChannelsCard(
                controller: controller,
                group: g,
                onOpenChannel: onOpenChannel,
                onOverview: onOverview,
              ),
              gap,
              _GroupEqCard(controller: controller, group: g),
            ],
    );
  }
}

// -- List ---------------------------------------------------------------------

class _GroupList extends StatelessWidget {
  const _GroupList({required this.controller, required this.onOpenGroup, required this.onOverview});

  final AppController controller;
  final ValueChanged<String?> onOpenGroup;
  final VoidCallback onOverview;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    final list = groups.groups;
    final suggestions = groups.suggestions();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.isEmpty)
          Padding(
            key: AppKeys.groupsEmpty,
            padding: const EdgeInsets.only(bottom: AppSpace.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.groupsEmptyTitle,
                  style: AppText.cardHeader.copyWith(color: t.textPrimary),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(l10n.groupsEmptyBody, style: AppText.body.copyWith(color: t.textSecondary)),
              ],
            ),
          )
        else ...[
          for (final g in list)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s),
              child: Panel(
                padding: EdgeInsets.zero,
                child: InkWell(
                  key: AppKeys.groupListItem(g.id),
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  onTap: () => onOpenGroup(g.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.l,
                      vertical: AppSpace.m,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.layers_outlined, size: 18, color: t.group),
                        const SizedBox(width: AppSpace.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.name,
                                style: AppText.cardHeader.copyWith(color: t.textPrimary),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                l10n.groupMembersOnAmps(g.members.length, groups.ampCount(g)),
                                style: AppText.label.copyWith(color: t.textTertiary),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${formatOffset(context, g.volumeOffsetDb)} dB',
                          style: AppText.value.copyWith(color: t.textSecondary),
                        ),
                        const SizedBox(width: AppSpace.s),
                        Icon(Icons.chevron_right_rounded, color: t.textTertiary),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpace.m),
        ],
        Wrap(
          spacing: AppSpace.s,
          runSpacing: AppSpace.s,
          children: [
            FilledButton.icon(
              key: AppKeys.groupsSelectOnOverview,
              onPressed: onOverview,
              icon: const Icon(Icons.checklist_rounded, size: 18),
              label: Text(l10n.groupsSelectOnOverview),
            ),
            OutlinedButton.icon(
              key: AppKeys.groupsNewEmpty,
              onPressed: () async {
                final name = await askGroupName(
                  context,
                  suggested: l10n.groupDefaultName(list.length + 1),
                );
                if (name == null) return;
                final g = groups.create(name, const []);
                if (g != null) onOpenGroup(g.id);
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.groupNewEmpty),
            ),
          ],
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xl),
          SectionLabel(l10n.groupsSuggested),
          const SizedBox(height: AppSpace.s),
          for (final s in suggestions)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s),
              child: GroupSuggestionTile(
                controller: controller,
                suggestion: s,
                onAccepted: (g) => onOpenGroup(g.id),
              ),
            ),
        ],
      ],
    );
  }
}

/// Group mute: on, off or mixed (members differ).
class GroupMuteButton extends StatelessWidget {
  const GroupMuteButton({
    super.key,
    required this.label,
    required this.muted,
    required this.enabled,
    required this.onTap,
    this.height = 40,
  });

  final String label;
  final bool? muted;
  final bool enabled;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final on = muted == true;
    final mixed = muted == null;
    return Semantics(
      label: '$label, ${on ? l10n.valueOn : (mixed ? l10n.groupMuteMixed : l10n.valueOff)}',
      button: true,
      toggled: muted,
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Container(
          height: height,
          constraints: const BoxConstraints(minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? t.error.withValues(alpha: 0.9) : t.bgElevated,
            borderRadius: BorderRadius.circular(AppRadii.control),
            border: Border.all(color: mixed ? t.error.withValues(alpha: 0.6) : t.borderHairline),
          ),
          child: Text(
            mixed ? l10n.groupMuteMixedShort : l10n.groupMuteButton,
            style: AppText.cardHeader.copyWith(
              fontSize: 13,
              color: on ? Colors.white : (enabled ? t.textPrimary : t.textTertiary),
            ),
          ),
        ),
      ),
    );
  }
}

// -- Group page (design v4 DECISIONS 6, mac_50 / ipad_40) ----------------------

/// The "…" next to the group name in the top bar: Umbenennen, Kanäle
/// hinzufügen, Gruppe löschen (DECISIONS 6).
class GroupMenuButton extends StatelessWidget {
  const GroupMenuButton({
    super.key,
    required this.controller,
    required this.group,
    required this.onOverview,
    required this.onDeleted,
  });

  final AppController controller;
  final ShowGroup group;
  final VoidCallback onOverview;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locked = controller.uiLocked;
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          key: AppKeys.groupMenuRename,
          onPressed: locked ? null : () => renameGroup(context, controller, group),
          child: Text(l10n.groupRename),
        ),
        MenuItemButton(
          key: AppKeys.groupMenuAdd,
          onPressed: locked ? null : onOverview,
          child: Text(l10n.groupAddChannels),
        ),
        const Divider(height: 1),
        MenuItemButton(
          key: AppKeys.groupDelete,
          onPressed: locked ? null : () => deleteGroup(context, controller, group, onDeleted),
          child: Text(l10n.groupDeleteMenu, style: TextStyle(color: locked ? null : t.error)),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        key: AppKeys.groupMenu,
        tooltip: l10n.groupMenu,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: Icon(Icons.more_horiz_rounded, size: 20, color: t.textSecondary),
      ),
    );
  }
}

/// "Gruppe umbenennen?" (menu or double click on the name).
Future<void> renameGroup(BuildContext context, AppController c, ShowGroup g) async {
  final l10n = context.l10n;
  final name = await TextEntryDialog.open(
    context,
    TextEntryDialog(
      title: l10n.groupRenameTitle,
      label: l10n.groupNameLabel,
      confirm: l10n.groupRenameConfirm,
      initial: g.name,
      fieldKey: AppKeys.groupNameField,
      confirmKey: AppKeys.groupNameConfirm,
    ),
  );
  if (name != null) c.groups.rename(g.id, name);
}

/// "Gruppe „Subs“ löschen?" (mac_50b): the channels keep their values; a
/// data-only change that can be undone, so a plain blue button.
Future<void> deleteGroup(
  BuildContext context,
  AppController c,
  ShowGroup g,
  VoidCallback onDeleted,
) async {
  final t = AppTokens.of(context);
  final l10n = context.l10n;
  final groups = c.groups;
  final names = [for (final m in g.members) memberName(context, groups, m)];
  final list = names.length < 2
      ? names.join()
      : l10n.listAnd(names.sublist(0, names.length - 1).join(', '), names.last);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => TouchButtons(
      child: AppDialog(
        title: Text(l10n.groupDeleteTitle(g.name)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(names.isEmpty ? l10n.groupDeleteBodyEmpty : l10n.groupDeleteBody(list)),
              const SizedBox(height: AppSpace.m),
              Text(l10n.groupDeleteUndo, style: AppText.label.copyWith(color: t.textTertiary)),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: AppKeys.groupDeleteCancel,
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: AppKeys.groupDeleteConfirm,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.groupDelete),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return;
  groups.delete(g.id);
  onDeleted();
}

/// Gruppenpegel: value (exact entry), −1 / +1, linear slider −60 … +12 dB
/// with scale, M (mac_50 top card).
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.controller, required this.group});
  final AppController controller;
  final ShowGroup group;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final groups = controller.groups;
    final g = group;
    final busy = groups.isBusy(g.id);
    final empty = g.members.isEmpty;
    final muted = groups.mutedNow(g);
    final clamped = g.members.where((m) => groups.statusOf(g, m).clamped).toList();
    final h = touch ? 44.0 : 30.0;
    Widget step(Key key, String text, double delta) => OperateAllowed(
      child: SizedBox(
        height: h,
        child: OutlinedButton(
          key: key,
          style: OutlinedButton.styleFrom(
            minimumSize: Size(touch ? 56 : 40, h),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          ),
          onPressed: empty ? null : () => groups.nudge(g.id, delta),
          child: Text(text),
        ),
      ),
    );
    return PageCard(
      title: l10n.groupLevel,
      trailing: Text(l10n.groupLevelTrailing, style: AppText.label.copyWith(color: t.textTertiary)),
      children: [
        Row(
          children: [
            SizedBox(
              width: touch ? 150 : 128,
              child: OperateAllowed(
                child: SyncParameterField(
                  key: AppKeys.groupOffset(g.id),
                  label: l10n.groupLevel,
                  semanticLabel: l10n.groupLevelSemantics(g.name),
                  showLabel: false,
                  value: g.volumeOffsetDb,
                  state: busy ? ParameterSyncState.sending : ParameterSyncState.confirmed,
                  unit: 'dB',
                  min: groupOffsetRange.min,
                  max: groupOffsetRange.max,
                  enabled: !empty,
                  valueStyle: AppText.displayValue,
                  onSubmitted: (v) => groups.setVolume(g.id, v),
                ),
              ),
            ),
            step(AppKeys.groupMinus(g.id), '−1', -1),
            const SizedBox(width: AppSpace.xs),
            step(AppKeys.groupPlus(g.id), '+1', 1),
            const SizedBox(width: AppSpace.l),
            Expanded(
              child: OperateAllowed(
                child: GroupLevelSlider(
                  key: AppKeys.groupFader(g.id),
                  value: g.volumeOffsetDb,
                  min: groupOffsetRange.min,
                  max: groupOffsetRange.max,
                  semanticsLabel: l10n.groupFaderSemantics(g.name),
                  enabled: !empty,
                  touch: touch,
                  onStart: () => groups.beginVolume(g.id),
                  onChanged: (v) => groups.setVolume(g.id, v, done: false),
                  onEnd: (v) => groups.setVolume(g.id, v),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.l),
            OperateAllowed(
              child: GroupMuteM(
                key: AppKeys.groupMute(g.id),
                label: l10n.groupMuteSemantics(g.name),
                muted: muted,
                enabled: !empty,
                width: touch ? 64 : 48,
                height: h,
                onTap: () => groups.setMute(g.id, muted: muted != true),
              ),
            ),
          ],
        ),
        if (clamped.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s),
          Text(
            l10n.groupClamped(clamped.map((m) => memberName(context, groups, m)).join(', ')),
            key: AppKeys.groupClamped(g.id),
            style: AppText.label.copyWith(color: t.deviating),
          ),
        ],
      ],
    );
  }
}

/// Column widths of the Kanäle table (mockup mac_50 / ipad_40).
class _Cols {
  const _Cols(this.touch, {this.narrow = false});
  final bool touch;

  /// iPad portrait, small windows: no signal column, tighter state and EQ.
  final bool narrow;
  double get name => 96;
  double get signal => touch ? 110 : 90;
  double get state => narrow ? 120 : (touch ? 200 : 176);
  double get level => touch ? 80 : 70;
  double get mute => touch ? 44 : 32;
  double get eq => narrow ? 254 : (touch ? 290 : 280);
  double get more => touch ? 44 : 30;
  double get gap => touch ? 14 : 12;
  double get row => touch ? 56 : 40;
}

/// Kanäle: one row per member with signal, state, level, M, group EQ and a
/// "…" (Kanal öffnen, aus Gruppen-EQ herausnehmen, aus Gruppe entfernen).
class _ChannelsCard extends StatelessWidget {
  const _ChannelsCard({
    required this.controller,
    required this.group,
    required this.onOpenChannel,
    required this.onOverview,
  });

  final AppController controller;
  final ShowGroup group;
  final void Function(String host, WorkspaceChannel channel) onOpenChannel;
  final VoidCallback onOverview;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final groups = controller.groups;
    final g = group;
    final failed = groups.failedCount(g);
    final head = AppText.label.copyWith(color: t.textTertiary, fontWeight: FontWeight.w600);
    Widget h(String s, double w, {TextAlign a = TextAlign.left}) => SizedBox(
      width: w,
      child: Text(s, style: head, textAlign: a, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    return PageCard(
      title: l10n.groupChannels,
      trailing: Wrap(
        spacing: AppSpace.s,
        children: [
          if (failed > 0)
            TextButton(
              key: AppKeys.groupRetryAll(g.id),
              onPressed: () => groups.retryFailed(g.id),
              child: Text(l10n.groupRetryAll(failed)),
            ),
          OutlinedButton.icon(
            key: AppKeys.groupAddChannels(g.id),
            onPressed: onOverview,
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text(l10n.groupAddChannels),
          ),
        ],
      ),
      children: [
        if (g.members.isEmpty)
          Text(l10n.groupNoMembers, style: AppText.body.copyWith(color: t.textSecondary))
        else
          LayoutBuilder(
            builder: (context, box) {
              // Narrow window: the signal meter goes first.
              final showSignal = box.maxWidth >= 820;
              final cols = _Cols(touch, narrow: !showSignal);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (touch)
                        Expanded(child: h(l10n.groupColChannelAmp, 10))
                      else ...[
                        h(l10n.groupColChannel, cols.name),
                        Expanded(child: h(l10n.groupColAmpOutput, 10)),
                      ],
                      if (showSignal) ...[
                        h(l10n.colSignal, cols.signal),
                        SizedBox(width: cols.gap),
                      ],
                      h(l10n.groupColState, cols.state),
                      h(l10n.groupColLevel, cols.level, a: TextAlign.right),
                      SizedBox(width: cols.gap),
                      h(l10n.colMute, cols.mute, a: TextAlign.center),
                      SizedBox(width: cols.gap),
                      h(l10n.groupColEq, cols.eq),
                      SizedBox(width: cols.more),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xs),
                  for (final (i, m) in g.members.indexed) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: t.borderHairline),
                    _MemberRow(
                      controller: controller,
                      group: g,
                      member: m,
                      cols: cols,
                      showSignal: showSignal,
                      onOpenChannel: onOpenChannel,
                    ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.controller,
    required this.group,
    required this.member,
    required this.cols,
    required this.showSignal,
    required this.onOpenChannel,
  });

  final AppController controller;
  final ShowGroup group;
  final GroupMember member;
  final _Cols cols;
  final bool showSignal;
  final void Function(String host, WorkspaceChannel channel) onOpenChannel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final touch = cols.touch;
    final groups = controller.groups;
    final g = group;
    final m = member;
    final status = groups.statusOf(g, m);
    final d = groups.deviceOf(m);
    final host = groups.hostOf(m);
    final key = '${host ?? m.ampId}_${m.io.name}${m.channel}';
    final name = memberName(context, groups, m);
    final vol = d?.volume(m.channel, m.io);
    final readable = host != null && d?.parameters?.store.image != null;
    final offline = controller.mode == AppMode.offline || status.state == MemberState.offline;
    final place = touch
        ? [?d?.displayName.replaceFirst('Demo ', ''), l10n.channel(m.io, m.channel)].join(' · ')
        : [
            ?d?.displayName,
            m.io == ChannelIo.output
                ? l10n.channelOutLong(m.channel + 1)
                : l10n.channel(m.io, m.channel),
          ].join(' · ');

    ChannelTelemetry? tel() {
      final x = d?.telemetry;
      if (offline || m.io != ChannelIo.output || x == null || x.channels.length <= m.channel) {
        return null;
      }
      return x.channels[m.channel];
    }

    Widget live(Widget Function(ChannelTelemetry? tel) build) => d == null
        ? build(null)
        : ListenableBuilder(
            listenable: d.telemetryListenable,
            builder: (context, _) => build(tel()),
          );

    final nameText = Text(
      name,
      style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
    final placeText = Text(
      place,
      style: (touch ? AppText.label : AppText.body).copyWith(color: t.textSecondary),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );

    // Zustand: a write problem first (with Wiederholen), else what the
    // channel does (limiter acting, status of the amp).
    final (word, color) = memberStateText(context, status);
    final problem = status.state != MemberState.confirmed;
    final stateCell = Semantics(
      key: AppKeys.groupMemberState(g.id, key),
      label: problem ? word : null,
      child: problem
          ? Row(
              children: [
                StatusIcon(
                  statusLook(switch (status.state) {
                    MemberState.failed => StatusLevel.error,
                    MemberState.offline => StatusLevel.offline,
                    MemberState.sending => StatusLevel.sending,
                    _ => StatusLevel.warning,
                  }, t),
                  size: 13,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    status.clamped ? '$word · ${l10n.memberClamped}' : word,
                    style: AppText.label.copyWith(color: color),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                if (status.state == MemberState.failed || status.state == MemberState.deviating)
                  TextButton(
                    key: AppKeys.groupMemberRetry(g.id, key),
                    onPressed: () => groups.retry(g.id, m),
                    child: Text(l10n.groupRetry),
                  ),
              ],
            )
          : live((x) {
              if (x == null) {
                return Text(
                  status.clamped ? '$word · ${l10n.memberClamped}' : word,
                  style: AppText.label.copyWith(color: t.textSecondary),
                );
              }
              final gr = x.limiterReductionDb ?? 0;
              if (gr < LimiterReductionBar.activeBelowDb) {
                return Row(
                  children: [
                    StatusIcon(statusLook(StatusLevel.warning, t), size: 13),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.limiterReducing('${formatNumber(gr, locale, decimals: 1)} dB'),
                        style: AppText.label.copyWith(color: t.textPrimary),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                );
              }
              return Align(alignment: Alignment.centerLeft, child: ChannelStatusChip(x.status));
            }),
    );

    final signal = live(
      (x) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DbfsMeter(
            key: AppKeys.groupMemberMeter(g.id, key),
            dbfs: x?.signalDbfs,
            stale: offline,
            clip: x?.status.condition == ChannelCondition.clip,
            height: touch ? 7 : 5,
            semanticsLabel: l10n.meterSemantics(name),
          ),
          Text(
            switch (x?.signalDbfs) {
              final v? when v.isFinite => '${formatNumber(v, locale, decimals: 0)} dBFS',
              _ => '– dBFS',
            },
            style: AppText.label.copyWith(
              fontSize: touch ? 10.5 : 9.5,
              color: t.textTertiary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    // Gruppen-EQ of this member: its bands, "herausgenommen" with the way
    // back, or the bands it cannot give (in use).
    final slots = List.of(g.peqSlots)..sort();
    final owned = [
      for (final s in slots)
        if (g.owns(m, s)) s,
    ];
    final busySlots = [
      for (final s in slots)
        if (g.isConflict(m, s)) s,
    ];
    final excluded = g.peqExcluded.contains(m);
    final eqText = AppText.body.copyWith(color: t.textSecondary);
    final Widget eqCell;
    if (slots.isEmpty) {
      eqCell = Text('–', style: eqText);
    } else if (excluded) {
      eqCell = Row(
        children: [
          Flexible(
            child: Text(
              l10n.groupMemberExcluded,
              style: AppText.label.copyWith(color: t.textTertiary),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(width: AppSpace.s),
          OutlinedButton(
            key: AppKeys.groupTakeBackIn(g.id, key),
            onPressed: () => groups.setExcluded(g.id, m, excluded: false),
            child: Text(l10n.groupTakeBackIn),
          ),
        ],
      );
    } else {
      eqCell = Text.rich(
        TextSpan(
          children: [
            if (owned.isNotEmpty)
              TextSpan(text: l10n.groupMemberBands(owned.length, owned.join(', '))),
            if (owned.isNotEmpty && busySlots.isNotEmpty) const TextSpan(text: ' · '),
            if (busySlots.isNotEmpty)
              TextSpan(
                text: l10n.groupMemberConflict(busySlots.length, busySlots.join(', ')),
                style: TextStyle(color: t.deviating),
              ),
          ],
        ),
        style: eqText,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      );
    }

    final mutedNow = d?.muted(m.channel, m.io);
    final menu = MenuAnchor(
      menuChildren: [
        MenuItemButton(
          key: AppKeys.groupMemberOpen(g.id, key),
          onPressed: readable ? () => onOpenChannel(host, WorkspaceChannel(m.io, m.channel)) : null,
          child: Text(l10n.groupMemberOpen),
        ),
        if (slots.isNotEmpty && !excluded)
          MenuItemButton(
            key: AppKeys.groupMemberLeaveOut(g.id, key),
            onPressed: controller.uiLocked
                ? null
                : () => groups.setExcluded(g.id, m, excluded: true),
            child: Text(l10n.groupMemberLeaveOut),
          ),
        const Divider(height: 1),
        MenuItemButton(
          key: AppKeys.groupMemberRemove(g.id, key),
          onPressed: controller.uiLocked ? null : () => groups.removeMember(g.id, m),
          child: Text(l10n.groupMemberRemoveMenu),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        key: AppKeys.groupMemberMenu(g.id, key),
        tooltip: l10n.groupMemberMenu(name),
        visualDensity: touch ? null : VisualDensity.compact,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: Icon(Icons.more_horiz_rounded, size: 18, color: t.textSecondary),
      ),
    );

    return SizedBox(
      key: AppKeys.groupMember(g.id, key),
      height: cols.row,
      child: Row(
        children: [
          if (touch)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [nameText, placeText],
              ),
            )
          else ...[
            SizedBox(width: cols.name, child: nameText),
            Expanded(child: placeText),
          ],
          if (showSignal) ...[
            SizedBox(width: cols.signal - AppSpace.s, child: signal),
            SizedBox(width: cols.gap + AppSpace.s),
          ],
          SizedBox(width: cols.state, child: stateCell),
          SizedBox(
            width: cols.level,
            child: Text(
              vol == null ? '–' : '${formatOffset(context, vol)} dB',
              textAlign: TextAlign.right,
              style: AppText.value.copyWith(color: t.textPrimary),
            ),
          ),
          SizedBox(width: cols.gap),
          SizedBox(
            width: cols.mute,
            child: OperateAllowed(
              child: _MemberMute(
                muted: mutedNow,
                enabled: d != null && d.controllable && mutedNow != null,
                label: name,
                touch: touch,
                state:
                    d?.stateOf(DeviceParameter.mute(m.channel, m.io)) ?? ParameterSyncState.unknown,
                onTap: () => controller.fleet?.setParameter(
                  d!.host,
                  DeviceParameter.mute(m.channel, m.io),
                  mutedNow != true,
                ),
              ),
            ),
          ),
          SizedBox(width: cols.gap),
          SizedBox(width: cols.eq, child: eqCell),
          SizedBox(width: cols.more, child: menu),
        ],
      ),
    );
  }
}

class _MemberMute extends StatelessWidget {
  const _MemberMute({
    required this.muted,
    required this.enabled,
    required this.label,
    required this.touch,
    required this.state,
    required this.onTap,
  });

  final bool? muted;
  final bool enabled;
  final String label;
  final bool touch;
  final ParameterSyncState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final on = muted == true;
    final text = l10n.muteSemantics(
      label,
      on ? l10n.valueOn : l10n.valueOff,
      l10n.parameterState(state),
    );
    return Semantics(
      label: text,
      button: true,
      toggled: muted,
      excludeSemantics: true,
      child: Tooltip(
        message: text,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: Container(
            height: touch ? 40 : 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? t.mute : t.bgControl,
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(
                color: state == ParameterSyncState.sending || state == ParameterSyncState.deviating
                    ? parameterLook(state, t).color
                    : (on ? t.mute : t.borderHairline),
              ),
            ),
            child: Text(
              l10n.colMute,
              style: AppText.cardHeader.copyWith(
                fontSize: touch ? 14 : 12,
                color: on ? Colors.white : t.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -- Group EQ ------------------------------------------------------------------------

class _GroupEqCard extends StatelessWidget {
  const _GroupEqCard({required this.controller, required this.group});
  final AppController controller;
  final ShowGroup group;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    final g = group;
    final slots = List.of(g.peqSlots)..sort();
    final empty = g.members.isEmpty;
    final conflicts = [
      for (final c in g.peqConflicts.toList()..sort((a, b) => a.slot.compareTo(b.slot)))
        if (!g.peqExcluded.contains(c.member)) c,
    ];
    final uses = slots.isEmpty
        ? l10n.groupEqNoBands
        : l10n.groupEqUses(
            slots.length,
            slots.length < 2
                ? '${slots.single}'
                : l10n.listAnd(slots.sublist(0, slots.length - 1).join(', '), '${slots.last}'),
          );
    return PageCard(
      key: AppKeys.groupEq(g.id),
      title: l10n.groupEq,
      trailing: Wrap(
        spacing: AppSpace.m,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(uses, style: AppText.label.copyWith(color: t.textSecondary)),
          if (slots.isEmpty)
            FilledButton.tonal(
              key: AppKeys.groupEqReserve(g.id),
              onPressed: empty ? null : () => groups.reserve(g.id),
              child: Text(l10n.groupEqReserve),
            )
          else
            OutlinedButton(
              key: AppKeys.groupEqChoose(g.id),
              onPressed: empty ? null : () => _chooseSlots(context, controller, g),
              child: Text(l10n.groupEqChange),
            ),
        ],
      ),
      children: [
        for (final s in slots) _GroupBandRow(controller: controller, group: g, slot: s),
        if (slots.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s),
          EqMiniCurve(response: groups.responseOf(g), height: 160, axes: true),
        ],
        if (conflicts.isNotEmpty) ...[
          const SizedBox(height: AppSpace.m),
          for (final c in conflicts) _ConflictRow(controller: controller, group: g, conflict: c),
        ],
        const SizedBox(height: AppSpace.xs),
        PageNote(l10n.groupEqNote, key: AppKeys.groupEqNote),
      ],
    );
  }
}

/// A band of the group EQ in one row: `Band 7  [an]  Glocke  Frequenz [63 Hz]
/// Gain [+2,0 dB]  Q [1,40]` (mac_50).
class _GroupBandRow extends StatelessWidget {
  const _GroupBandRow({required this.controller, required this.group, required this.slot});
  final AppController controller;
  final ShowGroup group;
  final int slot;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final groups = controller.groups;
    final g = group;
    final b = groups.bandOf(g, slot);
    final state = groups.isBusy(g.id) ? ParameterSyncState.sending : ParameterSyncState.confirmed;
    final name = '${g.name} ${l10n.filterBand(slot)}';
    void set({bool? on, int? type, double? f, double? gain, double? q}) => groups.setBand(
      g.id,
      slot,
      FilterBand(
        type: type ?? b.type,
        enabled: on ?? b.enabled,
        gainDb: gain ?? b.gainDb,
        freqHz: f ?? b.freqHz,
        q: q ?? b.q,
      ),
    );
    final label = AppText.body.copyWith(color: t.textSecondary);
    Widget well(Widget child, double w) => Container(
      width: w,
      height: touch ? 40 : 30,
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: t.bgWell,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.borderHairline),
      ),
      child: child,
    );
    final head = <Widget>[
      SizedBox(
        width: touch ? 80 : 64,
        child: Text(
          l10n.filterBand(slot),
          style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w500),
        ),
      ),
      Semantics(
        label: '$name, ${b.enabled ? l10n.valueOn : l10n.valueOff}',
        toggled: b.enabled,
        excludeSemantics: true,
        child: Switch(
          key: AppKeys.groupBandOn(g.id, slot),
          value: b.enabled,
          onChanged: (v) => set(on: v),
        ),
      ),
      const SizedBox(width: AppSpace.m),
      Semantics(
        label: '$name ${l10n.eqType}, ${l10n.bandType(slot, b.type)}',
        button: true,
        excludeSemantics: true,
        child: Container(
          height: touch ? 40 : 30,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          decoration: BoxDecoration(
            color: t.bgControl,
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              key: AppKeys.groupBandType(g.id, slot),
              value: b.type,
              isDense: true,
              icon: Icon(Icons.unfold_more_rounded, size: 16, color: t.textSecondary),
              onChanged: (v) => v == null ? null : set(type: v),
              items: [
                for (final p in const [PeqType.peaking, PeqType.lowShelf, PeqType.highShelf])
                  DropdownMenuItem(
                    value: p.code,
                    child: Text(l10n.peqType(p), style: AppText.body),
                  ),
              ],
            ),
          ),
        ),
      ),
    ];
    final fields = <Widget>[
      Text(l10n.eqFreq, style: label),
      const SizedBox(width: AppSpace.s),
      well(
        SyncParameterField(
          key: AppKeys.groupBandFreq(g.id, slot),
          label: l10n.eqFreq,
          showLabel: false,
          semanticLabel: '$name ${l10n.eqFreq}',
          value: b.freqHz,
          unit: 'Hz',
          decimals: b.freqHz < 100 ? 1 : 0,
          min: 10,
          max: 24000,
          state: state,
          enabled: b.enabled,
          onSubmitted: (v) => set(f: v),
        ),
        touch ? 128 : 120,
      ),
      const SizedBox(width: AppSpace.l),
      Text(l10n.eqGain, style: label),
      const SizedBox(width: AppSpace.s),
      well(
        SyncParameterField(
          key: AppKeys.groupBandGain(g.id, slot),
          label: l10n.eqGain,
          showLabel: false,
          semanticLabel: '$name ${l10n.eqGain}',
          value: b.gainDb,
          unit: 'dB',
          min: -30,
          max: 15,
          dragStep: 0.5,
          state: state,
          enabled: b.enabled,
          onSubmitted: (v) => set(gain: v),
        ),
        touch ? 116 : 108,
      ),
      const SizedBox(width: AppSpace.l),
      Text(l10n.eqQ, style: label),
      const SizedBox(width: AppSpace.s),
      well(
        SyncParameterField(
          key: AppKeys.groupBandQ(g.id, slot),
          label: l10n.eqQ,
          showLabel: false,
          semanticLabel: '$name ${l10n.eqQ}',
          value: b.q,
          decimals: 2,
          min: 0.1,
          max: 20,
          dragStep: 0.05,
          state: state,
          enabled: b.enabled,
          onSubmitted: (v) => set(q: v),
        ),
        touch ? 92 : 84,
      ),
    ];
    final rowH = touch ? 56.0 : 42.0;
    return LayoutBuilder(
      key: AppKeys.groupBand(g.id, slot),
      builder: (context, box) {
        // Narrow (iPad portrait): the values go on a second line.
        if (box.maxWidth >= 860) {
          return SizedBox(
            height: rowH,
            child: Row(children: [...head, const Spacer(), ...fields]),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: rowH,
              child: Row(children: head),
            ),
            SizedBox(
              height: rowH,
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: fields),
            ),
          ],
        );
      },
    );
  }
}

String _bandSummary(BuildContext context, int slot, FilterBand b) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final hz = b.freqHz >= 1000
      ? '${formatNumber(b.freqHz / 1000, locale, decimals: 2)} kHz'
      : '${formatNumber(b.freqHz, locale, decimals: 0)} Hz';
  return [
    if (!b.enabled) l10n.valueOff,
    l10n.bandType(slot, b.type),
    hz,
    '${formatNumber(b.gainDb, locale, decimals: 1)} dB',
    'Q ${formatNumber(b.q, locale, decimals: 2)}',
  ].join(' · ');
}

class _ConflictRow extends StatelessWidget {
  const _ConflictRow({required this.controller, required this.group, required this.conflict});
  final AppController controller;
  final ShowGroup group;
  final BandConflict conflict;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    final m = conflict.member;
    final name = memberName(context, groups, m);
    final current = groups.memberBand(m, conflict.slot);
    final other = conflict.reason == BandConflictReason.otherGroup
        ? groups.groups.where((x) => x.id != group.id && x.owns(m, conflict.slot)).firstOrNull?.name
        : null;
    final text = other != null
        ? l10n.groupConflictOtherGroup(name, conflict.slot, other)
        : l10n.groupConflictInUse(
            name,
            conflict.slot,
            current == null ? '–' : _bandSummary(context, conflict.slot, current),
          );
    final host = groups.hostOf(m) ?? m.ampId;
    final key = '${host}_${m.io.name}${m.channel}_${conflict.slot}';
    return Padding(
      key: AppKeys.groupConflict(group.id, key),
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.s,
        children: [
          Icon(Icons.warning_amber_rounded, size: 16, color: t.deviating),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
          ),
          TextButton(
            key: AppKeys.groupConflictTakeOver(group.id, key),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (context) => AppDialog(
                  title: Text(l10n.groupTakeOverTitle),
                  content: Text(
                    l10n.groupTakeOverBody(
                      name,
                      conflict.slot,
                      current == null ? '–' : _bandSummary(context, conflict.slot, current),
                      group.name,
                    ),
                  ),
                  actions: [
                    TextButton(
                      key: AppKeys.groupTakeOverCancel,
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(l10n.cancel),
                    ),
                    FilledButton(
                      key: AppKeys.groupTakeOverConfirm,
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(l10n.groupTakeOver),
                    ),
                  ],
                ),
              );
              if (ok == true) await groups.takeOver(group.id, m, conflict.slot);
            },
            child: Text(l10n.groupTakeOver),
          ),
          TextButton(
            key: AppKeys.groupConflictLeaveOut(group.id, key),
            onPressed: () => groups.setExcluded(group.id, m, excluded: true),
            child: Text(l10n.groupLeaveOut),
          ),
        ],
      ),
    );
  }
}

/// Picks the reserved slots: per slot how many members use it.
Future<void> _chooseSlots(BuildContext context, AppController controller, ShowGroup g) async {
  final groups = controller.groups;
  final picked = await showDialog<List<int>>(
    context: context,
    builder: (context) => _SlotDialog(groups: groups, group: g),
  );
  if (picked != null) await groups.chooseSlots(g.id, picked);
}

class _SlotDialog extends StatefulWidget {
  const _SlotDialog({required this.groups, required this.group});
  final GroupController groups;
  final ShowGroup group;

  @override
  State<_SlotDialog> createState() => _SlotDialogState();
}

class _SlotDialogState extends State<_SlotDialog> {
  late final Set<int> _picked = {...widget.group.peqSlots};

  int _used(int slot) {
    final g = widget.group;
    return g.members.where((m) {
      if (g.owns(m, slot)) return false;
      if (widget.groups.groups.any((o) => o.id != g.id && o.owns(m, slot))) return true;
      return widget.groups.memberBand(m, slot)?.enabled ?? false;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    const max = ShowGroup.maxPeqBandCount;
    return AppDialog(
      title: Text(l10n.groupChooseTitle),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.groupChooseBody(max), style: AppText.body.copyWith(color: t.textSecondary)),
            const SizedBox(height: AppSpace.s),
            for (final s in peqSlots)
              CheckboxListTile(
                key: AppKeys.groupSlotOption(s),
                dense: true,
                value: _picked.contains(s),
                onChanged: !_picked.contains(s) && _picked.length >= max
                    ? null
                    : (v) => setState(() => v == true ? _picked.add(s) : _picked.remove(s)),
                title: Text(l10n.filterBand(s)),
                subtitle: _used(s) == 0
                    ? Text(l10n.groupSlotFree, style: TextStyle(color: t.ok))
                    : Text(l10n.groupSlotUsed(_used(s)), style: TextStyle(color: t.deviating)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.groupSlotCancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: AppKeys.groupSlotConfirm,
          onPressed: _picked.isEmpty
              ? null
              : () => Navigator.of(context).pop(_picked.toList()..sort()),
          child: Text(l10n.groupChooseApply),
        ),
      ],
    );
  }
}

/// Inspector of a group (addendum 3 and 5): members with their level and
/// mute, and the group EQ's computed curve.
class GroupInspector extends StatelessWidget {
  const GroupInspector({
    super.key,
    required this.controller,
    required this.group,
    this.onOpenGroup,
  });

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
    return SingleChildScrollView(
      key: AppKeys.groupInspector,
      padding: const EdgeInsets.all(AppSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  g.name,
                  style: AppText.displayTitle.copyWith(color: t.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GroupTag(l10n.groupTagCount(g.members.length)),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(l10n.groupRelativeHint, style: AppText.label.copyWith(color: t.textTertiary)),
          const SizedBox(height: AppSpace.m),
          Panel(
            padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(l10n.groupMembers),
                const SizedBox(height: AppSpace.s),
                if (g.members.isEmpty)
                  Text(
                    l10n.groupNoMembersShort,
                    style: AppText.body.copyWith(color: t.textSecondary),
                  ),
                for (final m in g.members)
                  SizedBox(
                    height: 40,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                memberName(context, groups, m),
                                style: AppText.body.copyWith(
                                  color: t.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                memberPlace(context, groups, m),
                                style: AppText.label.copyWith(color: t.textTertiary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Text(switch (groups.deviceOf(m)?.volume(m.channel, m.io)) {
                          final v? => formatNumber(v, locale, decimals: 1),
                          null => '–',
                        }, style: AppText.value.copyWith(color: t.textPrimary)),
                        const SizedBox(width: AppSpace.s),
                        ParameterStateGlyph(
                          groups.deviceOf(m)?.stateOf(DeviceParameter.volume(m.channel, m.io)) ??
                              ParameterSyncState.unknown,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Container(
                          width: 22,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: groups.deviceOf(m)?.muted(m.channel, m.io) == true
                                ? t.error.withValues(alpha: 0.9)
                                : t.bgElevated,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: t.borderHairline),
                          ),
                          child: Text(
                            l10n.colMute,
                            style: AppText.label.copyWith(
                              fontSize: 10,
                              color: groups.deviceOf(m)?.muted(m.channel, m.io) == true
                                  ? Colors.white
                                  : t.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.m),
          Panel(
            padding: const EdgeInsets.all(AppSpace.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionLabel(
                  l10n.groupEq,
                  trailing: Text(
                    g.peqSlots.isEmpty ? l10n.groupEqNone : l10n.groupEqReserved(g.peqSlots.length),
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
                ),
                const SizedBox(height: AppSpace.s),
                EqMiniCurve(response: groups.responseOf(g)),
              ],
            ),
          ),
          if (onOpenGroup != null) ...[
            const SizedBox(height: AppSpace.m),
            OutlinedButton(
              key: AppKeys.groupInspectorOpen,
              onPressed: onOpenGroup,
              child: Text(l10n.groupOpen),
            ),
          ],
        ],
      ),
    );
  }
}
