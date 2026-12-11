import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/eq/eq_editor.dart' show EqTexts;
import '../widgets/eq/eq_graph.dart';
import '../widgets/group_widgets.dart';
import '../widgets/inline_name.dart';
import '../widgets/panel.dart';
import '../widgets/state_badges.dart';
import '../widgets/sync_parameter_field.dart';
import 'channel_workspace_screen.dart';

/// Groups (UI spec 6, addendum 6): without a selected group the list of
/// groups and the groups proposed from channel names; with one its level
/// (relative), mute, group EQ with reserved bands and conflicts, and the
/// per-member result with `Retry`.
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
    return ListView(
      key: AppKeys.screenGroups,
      padding: const EdgeInsets.all(AppSpace.xl),
      children: g == null
          ? [_GroupList(controller: controller, onOpenGroup: onOpenGroup, onOverview: onOverview)]
          : [
              _GroupHeader(controller: controller, group: g, onDeleted: () => onOpenGroup(null)),
              const SizedBox(height: AppSpace.l),
              LayoutBuilder(
                builder: (context, c) {
                  final level = _LevelCard(controller: controller, group: g);
                  final members = _MembersCard(
                    controller: controller,
                    group: g,
                    onOpenChannel: onOpenChannel,
                    onOverview: onOverview,
                  );
                  final eq = _GroupEqCard(controller: controller, group: g);
                  if (c.maxWidth < 760) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        level,
                        const SizedBox(height: AppSpace.m),
                        members,
                        const SizedBox(height: AppSpace.m),
                        eq,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 300, child: level),
                          const SizedBox(width: AppSpace.m),
                          Expanded(child: members),
                        ],
                      ),
                      const SizedBox(height: AppSpace.m),
                      eq,
                    ],
                  );
                },
              ),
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
              child: Panel(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: AppSpace.s),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome_outlined, size: 16, color: t.textTertiary),
                    const SizedBox(width: AppSpace.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name,
                            style: AppText.body.copyWith(
                              color: t.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            [
                              for (final c in s.members)
                                controller.fleet?.device(c.host)?.speakerName(c.channel) ??
                                    l10n.channel(c.io, c.channel),
                            ].join(' · '),
                            style: AppText.label.copyWith(color: t.textTertiary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      key: AppKeys.groupSuggestion(s.name),
                      onPressed: () {
                        final g = groups.create(s.name, s.members);
                        if (g != null) onOpenGroup(g.id);
                      },
                      child: Text(l10n.groupCreate),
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

// -- Group page --------------------------------------------------------------------

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.controller, required this.group, required this.onDeleted});

  final AppController controller;
  final ShowGroup group;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    return Row(
      children: [
        Icon(Icons.layers_outlined, color: t.group),
        const SizedBox(width: AppSpace.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InlineName(
                key: AppKeys.groupName,
                fieldKey: AppKeys.groupNameInline,
                value: group.name,
                maxLength: 40,
                semanticsLabel: l10n.groupNameSemantics(group.name),
                style: AppText.screenTitle.copyWith(color: t.textPrimary),
                onSubmit: (v) => groups.rename(group.id, v),
              ),
              Text(
                '${l10n.groupMembersOnAmps(group.members.length, groups.ampCount(group))} · ${l10n.groupRelativeHint}',
                style: AppText.label.copyWith(color: t.textTertiary),
              ),
            ],
          ),
        ),
        IconButton(
          key: AppKeys.groupDelete,
          tooltip: l10n.groupDelete,
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(l10n.groupDeleteTitle(group.name)),
                content: Text(l10n.groupDeleteBody),
                actions: [
                  TextButton(
                    key: AppKeys.groupDeleteCancel,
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
            );
            if (ok != true) return;
            groups.delete(group.id);
            onDeleted();
          },
        ),
      ],
    );
  }
}

/// Relative group level: value (exact entry), fader, `−1 / +1 dB`, mute.
class GroupLevelControls extends StatefulWidget {
  const GroupLevelControls({super.key, required this.controller, required this.group});

  final AppController controller;
  final ShowGroup group;

  @override
  State<GroupLevelControls> createState() => _GroupLevelControlsState();
}

class _GroupLevelControlsState extends State<GroupLevelControls> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = widget.controller.groups;
    final g = widget.group;
    final busy = groups.isBusy(g.id);
    final empty = g.members.isEmpty;
    final value = _drag ?? g.volumeOffsetDb;
    final muted = groups.mutedNow(g);
    final clamped = g.members.where((m) => groups.statusOf(g, m).clamped).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SyncParameterField(
                key: AppKeys.groupOffset(g.id),
                label: l10n.groupLevel,
                semanticLabel: l10n.groupLevelSemantics(g.name),
                showLabel: false,
                value: value,
                state: busy || _drag != null
                    ? ParameterSyncState.sending
                    : ParameterSyncState.confirmed,
                unit: 'dB',
                min: groupOffsetRange.min,
                max: groupOffsetRange.max,
                enabled: !empty,
                valueStyle: AppText.displayValue,
                onSubmitted: (v) => groups.setVolume(g.id, v),
              ),
            ),
            _MuteButton(
              key: AppKeys.groupMute(g.id),
              label: l10n.groupMuteSemantics(g.name),
              muted: muted,
              enabled: !empty,
              onTap: () => groups.setMute(g.id, muted: muted != true),
            ),
          ],
        ),
        Semantics(
          label: l10n.groupFaderSemantics(g.name),
          child: Slider(
            key: AppKeys.groupFader(g.id),
            value: value.clamp(groupOffsetRange.min, groupOffsetRange.max),
            min: groupOffsetRange.min,
            max: groupOffsetRange.max,
            onChangeStart: empty
                ? null
                : (v) {
                    groups.beginVolume(g.id);
                    setState(() => _drag = (v * 2).round() / 2);
                  },
            onChanged: empty
                ? null
                : (v) {
                    final step = (v * 2).round() / 2;
                    if (step == _drag) return;
                    setState(() => _drag = step);
                    groups.setVolume(g.id, step, done: false);
                  },
            onChangeEnd: empty
                ? null
                : (v) {
                    final step = (v * 2).round() / 2;
                    setState(() => _drag = null);
                    groups.setVolume(g.id, step);
                  },
          ),
        ),
        Row(
          children: [
            OutlinedButton(
              key: AppKeys.groupMinus(g.id),
              onPressed: empty ? null : () => groups.nudge(g.id, -1),
              child: const Text('−1 dB'),
            ),
            const SizedBox(width: AppSpace.s),
            OutlinedButton(
              key: AppKeys.groupPlus(g.id),
              onPressed: empty ? null : () => groups.nudge(g.id, 1),
              child: const Text('+1 dB'),
            ),
            const Spacer(),
            Text(l10n.groupRelative, style: AppText.label.copyWith(color: t.textTertiary)),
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

class _MuteButton extends StatelessWidget {
  const _MuteButton({
    super.key,
    required this.label,
    required this.muted,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool? muted;
  final bool enabled;
  final VoidCallback onTap;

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
          height: 40,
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

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.controller, required this.group});
  final AppController controller;
  final ShowGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Panel(
      padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(l10n.groupLevel),
          const SizedBox(height: AppSpace.s),
          GroupLevelControls(controller: controller, group: group),
        ],
      ),
    );
  }
}

class _MembersCard extends StatelessWidget {
  const _MembersCard({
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
    final groups = controller.groups;
    final g = group;
    final failed = groups.failedCount(g);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Panel(
      padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(
            l10n.groupMembers,
            trailing: failed == 0
                ? null
                : TextButton(
                    key: AppKeys.groupRetryAll(g.id),
                    onPressed: () => groups.retryFailed(g.id),
                    child: Text(l10n.groupRetryAll(failed)),
                  ),
          ),
          const SizedBox(height: AppSpace.s),
          if (g.members.isEmpty)
            Text(l10n.groupNoMembers, style: AppText.body.copyWith(color: t.textSecondary)),
          for (final m in g.members)
            Builder(
              builder: (context) {
                final status = groups.statusOf(g, m);
                final (word, color) = memberStateText(context, status);
                final d = groups.deviceOf(m);
                final vol = d?.volume(m.channel, m.io);
                final host = groups.hostOf(m);
                final key = '${host ?? m.ampId}_${m.io.name}${m.channel}';
                return SizedBox(
                  key: AppKeys.groupMember(g.id, key),
                  height: 44,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: InkWell(
                          onTap: host == null || d?.parameters?.store.image == null
                              ? null
                              : () => onOpenChannel(host, WorkspaceChannel(m.io, m.channel)),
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
                      ),
                      SizedBox(
                        width: 72,
                        child: Text(
                          vol == null ? '–' : '${formatNumber(vol, locale, decimals: 1)} dB',
                          textAlign: TextAlign.right,
                          style: AppText.value.copyWith(color: t.textPrimary),
                        ),
                      ),
                      const SizedBox(width: AppSpace.m),
                      Expanded(
                        flex: 3,
                        child: Semantics(
                          key: AppKeys.groupMemberState(g.id, key),
                          label: word,
                          excludeSemantics: true,
                          child: Text(
                            status.clamped ? '$word · ${l10n.memberClamped}' : word,
                            style: AppText.label.copyWith(color: color),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (status.state == MemberState.failed ||
                          status.state == MemberState.deviating)
                        TextButton(
                          key: AppKeys.groupMemberRetry(g.id, key),
                          onPressed: () => groups.retry(g.id, m),
                          child: Text(l10n.groupRetry),
                        ),
                      IconButton(
                        key: AppKeys.groupMemberRemove(g.id, key),
                        tooltip: l10n.groupMemberRemove(memberName(context, groups, m)),
                        iconSize: 16,
                        onPressed: () => groups.removeMember(g.id, m),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: AppSpace.s),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: AppKeys.groupAddChannels(g.id),
              onPressed: onOverview,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.groupAddChannels),
            ),
          ),
        ],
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
    final conflicts = g.peqConflicts.toList()..sort((a, b) => a.slot.compareTo(b.slot));
    return Panel(
      key: AppKeys.groupEq(g.id),
      padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(
            l10n.groupEq,
            trailing: Text(
              l10n.groupEqReserved(g.peqBandCount),
              style: AppText.label.copyWith(color: t.textTertiary),
            ),
          ),
          const SizedBox(height: AppSpace.s),
          Wrap(
            spacing: AppSpace.m,
            runSpacing: AppSpace.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l10n.groupEqBandCount, style: AppText.body.copyWith(color: t.textSecondary)),
              SegmentedButton<int>(
                key: AppKeys.groupEqCount(g.id),
                showSelectedIcon: false,
                segments: [
                  for (var i = 1; i <= ShowGroup.maxPeqBandCount; i++)
                    ButtonSegment(value: i, label: Text('$i')),
                ],
                selected: {g.peqBandCount},
                onSelectionChanged: (v) => groups.setBandCount(g.id, v.first),
              ),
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
                  child: Text(l10n.groupEqSlots(slots.map((s) => '$s').join(', '))),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s),
          Text(
            l10n.groupEqInfo,
            key: AppKeys.groupEqInfo,
            style: AppText.label.copyWith(color: t.textTertiary),
          ),
          if (slots.isNotEmpty) ...[
            const SizedBox(height: AppSpace.m),
            for (final s in slots) _GroupBandRow(controller: controller, group: g, slot: s),
            const SizedBox(height: AppSpace.s),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                l10n.eqComputedShort,
                style: AppText.label.copyWith(color: t.textTertiary),
              ),
            ),
            EqMiniCurve(response: groups.responseOf(g), height: 96),
          ],
          if (conflicts.isNotEmpty || g.peqExcluded.isNotEmpty) ...[
            const SizedBox(height: AppSpace.m),
            Divider(color: t.borderHairline),
            SectionLabel(l10n.groupEqConflicts, color: t.deviating),
            const SizedBox(height: AppSpace.xs),
            for (final c in conflicts)
              if (!g.peqExcluded.contains(c.member))
                _ConflictRow(controller: controller, group: g, conflict: c),
            for (final m in g.peqExcluded)
              _ExcludedRow(controller: controller, group: g, member: m),
          ],
        ],
      ),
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

class _GroupBandRow extends StatelessWidget {
  const _GroupBandRow({required this.controller, required this.group, required this.slot});
  final AppController controller;
  final ShowGroup group;
  final int slot;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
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
    return Padding(
      key: AppKeys.groupBand(g.id, slot),
      padding: const EdgeInsets.only(bottom: AppSpace.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 72,
                child: Text(
                  l10n.filterBand(slot),
                  style: AppText.body.copyWith(color: t.group, fontWeight: FontWeight.w600),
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
                child: DropdownButton<int>(
                  key: AppKeys.groupBandType(g.id, slot),
                  value: b.type,
                  isDense: true,
                  underline: const SizedBox.shrink(),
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
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 72),
            child: Wrap(
              spacing: AppSpace.l,
              runSpacing: AppSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SyncParameterField(
                  key: AppKeys.groupBandFreq(g.id, slot),
                  label: l10n.eqFreq,
                  semanticLabel: '$name ${l10n.eqFreq}',
                  value: b.freqHz,
                  unit: 'Hz',
                  decimals: b.freqHz < 100 ? 1 : 0,
                  min: 10,
                  max: 24000,
                  state: state,
                  onSubmitted: (v) => set(f: v),
                ),
                SyncParameterField(
                  key: AppKeys.groupBandGain(g.id, slot),
                  label: l10n.eqGain,
                  semanticLabel: '$name ${l10n.eqGain}',
                  value: b.gainDb,
                  unit: 'dB',
                  min: -30,
                  max: 15,
                  dragStep: 0.5,
                  state: state,
                  onSubmitted: (v) => set(gain: v),
                ),
                SyncParameterField(
                  key: AppKeys.groupBandQ(g.id, slot),
                  label: l10n.eqQ,
                  semanticLabel: '$name ${l10n.eqQ}',
                  value: b.q,
                  decimals: 2,
                  min: 0.1,
                  max: 20,
                  dragStep: 0.05,
                  state: state,
                  onSubmitted: (v) => set(q: v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
                builder: (context) => AlertDialog(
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

class _ExcludedRow extends StatelessWidget {
  const _ExcludedRow({required this.controller, required this.group, required this.member});
  final AppController controller;
  final ShowGroup group;
  final GroupMember member;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    final host = groups.hostOf(member) ?? member.ampId;
    final key = '${host}_${member.io.name}${member.channel}';
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.s,
      children: [
        Icon(Icons.remove_circle_outline, size: 16, color: t.textTertiary),
        Text(
          l10n.groupExcluded(memberName(context, groups, member)),
          style: AppText.body.copyWith(color: t.textSecondary),
        ),
        TextButton(
          key: AppKeys.groupTakeBackIn(group.id, key),
          onPressed: () => groups.setExcluded(group.id, member, excluded: false),
          child: Text(l10n.groupTakeBackIn),
        ),
      ],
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
  if (picked != null) await groups.reserve(g.id, picked);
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
    final max = widget.group.peqBandCount;
    return AlertDialog(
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
