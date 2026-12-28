import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'inset_slider_track.dart';
import 'panel.dart';
import 'state_badges.dart';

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

/// Group mute as `M` (design v4, mac_50/51): red when every member is
/// muted, half red when only some are (state "teilweise stumm", never
/// colour alone: the semantics and tooltip say it).
class GroupMuteM extends StatelessWidget {
  const GroupMuteM({
    super.key,
    required this.label,
    required this.muted,
    required this.enabled,
    required this.onTap,
    this.width = 44,
    this.height = 30,
  });

  final String label;

  /// true all muted, false none, null mixed.
  final bool? muted;
  final bool enabled;
  final VoidCallback onTap;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final on = muted == true;
    final mixed = muted == null;
    final state = on ? l10n.valueOn : (mixed ? l10n.groupMuteMixed : l10n.valueOff);
    final radius = BorderRadius.circular(AppRadii.control);
    final rest = mixed
        ? t.textPrimary
        : (enabled ? t.textSecondary : t.textSecondary.withValues(alpha: 0.5));
    Widget letter(Color c) => Text(
      l10n.colMute,
      style: AppText.cardHeader.copyWith(fontSize: height >= 40 ? 15 : 13, color: c),
    );
    return Semantics(
      label: '$label, $state',
      button: true,
      toggled: muted,
      enabled: enabled,
      excludeSemantics: true,
      child: Tooltip(
        message: '$label, $state',
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: radius,
          child: Container(
            width: width,
            height: height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: on ? t.mute : t.bgControl,
              borderRadius: radius,
              border: Border.all(color: on || mixed ? t.mute : t.borderHairline),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Mixed: the left half red (mockup mac_51 "Delay").
                if (mixed)
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.5,
                    child: ColoredBox(color: t.mute),
                  ),
                Center(child: letter(on ? Colors.white : rest)),
                // The half of the letter over the red is white.
                if (mixed)
                  ClipRect(
                    clipper: const _LeftHalf(),
                    child: Center(child: letter(Colors.white)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LeftHalf extends CustomClipper<Rect> {
  const _LeftHalf();

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width / 2, size.height);

  @override
  bool shouldReclip(_LeftHalf old) => false;
}

/// Linear group level slider −60 … +12 dB (design v4: group offset
/// linear, scale with unit under it). Writes while dragging (the members
/// follow live) and once more at the end (one undo step).
class GroupLevelSlider extends StatefulWidget {
  const GroupLevelSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.semanticsLabel,
    required this.onStart,
    required this.onChanged,
    required this.onEnd,
    this.enabled = true,
    this.touch = false,
  });

  final double value;
  final double min;
  final double max;
  final String semanticsLabel;
  final VoidCallback onStart;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onEnd;
  final bool enabled;
  final bool touch;

  static const List<double> marks = [-60, -36, -12, 0, 12];

  @override
  State<GroupLevelSlider> createState() => _GroupLevelSliderState();
}

class _GroupLevelSliderState extends State<GroupLevelSlider> {
  static const double _inset = 12;
  double? _drag;

  double _pos(double v) => ((v - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);
  double _val(double p) => (((widget.min + p * (widget.max - widget.min)) * 2).round() / 2).clamp(
    widget.min,
    widget.max,
  );

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final w = widget;
    final shown = _drag ?? w.value;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final trackTop = w.touch ? 6.0 : 2.0;
    final sliderH = w.touch ? 32.0 : 24.0;
    return Semantics(
      label: w.semanticsLabel,
      value: '${formatNumber(shown, locale, decimals: 1)} dB',
      slider: true,
      excludeSemantics: true,
      child: SizedBox(
        height: sliderH + trackTop + 16,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth;
            String mark(double v, int i) {
              final n = v.round();
              final s = n > 0 ? '+$n' : (n < 0 ? '−${-n}' : '0');
              return i == 0 ? '$s dB' : s;
            }

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: trackTop,
                  height: sliderH,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      activeTrackColor: t.textTertiary,
                      inactiveTrackColor: t.bgControl,
                      thumbColor: t.textPrimary,
                      overlayShape: RoundSliderOverlayShape(overlayRadius: w.touch ? 22 : 14),
                      thumbShape: RoundSliderThumbShape(enabledThumbRadius: w.touch ? 13 : 9),
                      padding: EdgeInsets.zero,
                      trackShape: const InsetSliderTrack(_inset),
                    ),
                    child: Slider(
                      value: _pos(shown),
                      onChangeStart: w.enabled
                          ? (p) {
                              w.onStart();
                              setState(() => _drag = _val(p));
                            }
                          : null,
                      onChanged: w.enabled
                          ? (p) {
                              final v = _val(p);
                              if (v == _drag) return;
                              setState(() => _drag = v);
                              w.onChanged(v);
                            }
                          : null,
                      onChangeEnd: w.enabled
                          ? (p) {
                              final v = _val(p);
                              setState(() => _drag = null);
                              w.onEnd(v);
                            }
                          : null,
                    ),
                  ),
                ),
                for (final (i, m) in GroupLevelSlider.marks.indexed)
                  Positioned(
                    top: trackTop + sliderH,
                    left: i == 0
                        ? _inset - 2
                        : _inset + _pos(m) * (width - 2 * _inset) - (i == 4 ? 40 : 24),
                    width: i == 0 ? 60 : 48,
                    child: Text(
                      mark(m, i),
                      textAlign: i == 0
                          ? TextAlign.left
                          : (i == 4 ? TextAlign.right : TextAlign.center),
                      style: AppText.label.copyWith(
                        fontSize: w.touch ? 11 : 10,
                        color: t.textTertiary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Where the values of several amps stand, for a page subtitle (design v4
/// save model): `am Amp bestätigt 16:40` (latest confirmation), `wird
/// gesendet …`, `Werte weichen vom Amp ab`; offline mode `nur in der Show`.
/// Null without a reachable amp.
String? pageConfirmation(BuildContext context, AppController c, Iterable<FleetDevice> devices) {
  final l10n = context.l10n;
  if (c.mode == AppMode.offline) return l10n.pageShowOnly;
  final list = devices.where((d) => d.controllable).toList();
  if (list.isEmpty) return null;
  if (list.any((d) => d.health == FleetHealth.sending)) return l10n.pageSending;
  final deviating = list.where((d) => d.health == FleetHealth.deviating);
  if (deviating.any((d) => !d.onlyPeakUnverified)) return l10n.pageDeviating;
  if (deviating.isNotEmpty) return l10n.peakLimiterUnchecked;
  DateTime? at;
  for (final d in list) {
    final x = d.confirmedAt;
    if (x != null && (at == null || x.isAfter(at))) at = x;
  }
  if (at == null) return l10n.pageConfirmed;
  return l10n.pageConfirmedAt(
    DateFormat.Hm(Localizations.localeOf(context).toLanguageTag()).format(at.toLocal()),
  );
}

/// `Gruppe · 2 Kanäle in 1 Amp · am Amp bestätigt 16:40` (mac_50 header).
String groupSubtitle(BuildContext context, AppController c, ShowGroup g) {
  final groups = c.groups;
  final devices = {for (final m in g.members) ?groups.deviceOf(m)};
  return [
    context.l10n.groupSubtitle(g.members.length, groups.ampCount(g)),
    ?pageConfirmation(context, c, devices),
  ].join(' · ');
}

/// One channel's mute (`M`) in member rows (group page, live inspector):
/// red when muted, the border shows sending or a deviating value.
class MemberMuteButton extends StatelessWidget {
  const MemberMuteButton({
    super.key,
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
