import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'panel.dart';

/// Small tag with a group's name in the group colour (overview rows,
/// inspector, member lists).
class GroupTag extends StatelessWidget {
  const GroupTag(this.name, {super.key, this.onTap});

  final String name;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final tag = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: t.group.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.label.copyWith(color: t.group, fontWeight: FontWeight.w600),
      ),
    );
    return Semantics(
      label: context.l10n.groupTagSemantics(name),
      button: onTap != null,
      excludeSemantics: true,
      child: onTap == null
          ? tag
          : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(5), child: tag),
    );
  }
}

/// `+2,0 dB` / `−4,5 dB` / `0,0 dB` with a real minus sign.
String formatOffset(BuildContext context, double db) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final text = formatNumber(db.abs(), locale, decimals: 1);
  final sign = db > 0.04 ? '+' : (db < -0.04 ? '−' : '');
  return '$sign$text';
}

/// Channel name of a member, or `Out n` when unnamed.
String memberName(BuildContext context, GroupController groups, GroupMember m) =>
    groups.channelName(m) ?? context.l10n.channel(m.io, m.channel);

/// `Amp 1 · Out 2` of a member.
String memberPlace(BuildContext context, GroupController groups, GroupMember m) {
  final d = groups.deviceOf(m);
  return [?d?.displayName, context.l10n.channel(m.io, m.channel)].join(' · ');
}

/// A member's state in words, with its colour.
(String, Color) memberStateText(BuildContext context, MemberStatus s) {
  final t = AppTokens.of(context);
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  String db(double? v) => v == null ? '–' : formatNumber(v, locale, decimals: 1);
  return switch (s.state) {
    MemberState.confirmed => (l10n.memberConfirmed, t.ok),
    MemberState.sending => (l10n.memberSending, t.textSecondary),
    MemberState.deviating =>
      s.setDb != null
          ? (l10n.memberDeviatingValues(db(s.setDb), db(s.deviceDb)), t.deviating)
          : (l10n.memberDeviating, t.deviating),
    MemberState.failed => (l10n.memberFailed, t.error),
    MemberState.offline => (l10n.memberOffline, t.textTertiary),
  };
}

/// Asks for a group name; [suggested] is preselected. Null when cancelled.
Future<String?> askGroupName(BuildContext context, {String? suggested, String? title}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _NameDialog(suggested: suggested ?? '', title: title),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.suggested, this.title});
  final String suggested;
  final String? title;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.suggested)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.suggested.length);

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
      title: Text(widget.title ?? l10n.groupNewTitle),
      content: SizedBox(
        width: 320,
        child: TextField(
          key: AppKeys.groupNameField,
          controller: _text,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(labelText: l10n.groupNameLabel),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.groupNameCancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        ListenableBuilder(
          listenable: _text,
          builder: (context, _) => FilledButton(
            key: AppKeys.groupNameConfirm,
            onPressed: _text.text.trim().isEmpty ? null : _submit,
            child: Text(l10n.groupCreate),
          ),
        ),
      ],
    );
  }
}

/// At most one group per channel (addendum decision 5): asks before
/// channels move from their group. True when nothing has to move.
Future<bool> confirmMoveToGroup(
  BuildContext context,
  GroupController groups,
  List<GroupChannel> channels, {
  String? except,
}) async {
  final moving = groups.inOtherGroups(channels, except: except);
  if (moving.isEmpty) return true;
  final l10n = context.l10n;
  final list = moving
      .map((e) {
        final m = groups.memberOf(e.$1)!;
        return '${memberName(context, groups, m)} (${e.$2.name})';
      })
      .join(', ');
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AppDialog(
      title: Text(l10n.groupMoveTitle),
      content: Text(l10n.groupMoveBody(list)),
      actions: [
        TextButton(
          key: AppKeys.groupMoveCancel,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: AppKeys.groupMoveConfirm,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.groupMove),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Creates a group from [channels] after asking for its name (suggested
/// from the channel names) and, if needed, whether channels may move.
/// Returns the new group's id.
Future<String?> createGroupFlow(
  BuildContext context,
  AppController controller,
  List<GroupChannel> channels,
) async {
  final groups = controller.groups;
  final names = [
    for (final c in channels)
      c.io == ChannelIo.output
          ? controller.fleet?.device(c.host)?.speakerName(c.channel)
          : controller.fleet?.device(c.host)?.sourceName(c.channel),
  ];
  final suggested =
      GroupController.suggestName(names) ?? context.l10n.groupDefaultName(groups.groups.length + 1);
  final name = await askGroupName(context, suggested: suggested);
  if (name == null || !context.mounted) return null;
  if (!await confirmMoveToGroup(context, groups, channels)) return null;
  return groups.create(name, channels)?.id;
}

/// One suggested group (channels with the same name stem): names the
/// channels and offers `Create` or, for an empty group of the same name
/// (show template), `Add`.
class GroupSuggestionTile extends StatelessWidget {
  const GroupSuggestionTile({
    super.key,
    required this.controller,
    required this.suggestion,
    required this.onAccepted,
  });

  final AppController controller;
  final GroupSuggestion suggestion;
  final ValueChanged<ShowGroup> onAccepted;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final s = suggestion;
    final fills = s.groupId != null;
    return Panel(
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
                  style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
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
              final g = controller.groups.accept(s);
              if (g != null) onAccepted(g);
            },
            child: Text(fills ? l10n.groupSuggestionFill : l10n.groupCreate),
          ),
        ],
      ),
    );
  }
}
