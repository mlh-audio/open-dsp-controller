import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../problem_texts.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/group_widgets.dart';
import '../widgets/operate_gate.dart';
import '../widgets/panel.dart';
import '../widgets/problems.dart';
import '../widgets/sync_parameter_field.dart';
import 'groups_screen.dart' show GroupMuteButton;
import 'scenes_screen.dart' show LiveSceneBar;

/// The fixed live page (addendum 5): built from the show's groups, one
/// column per group in sidebar order with its relative fader, level and
/// gain-reduction meter, value, state and mute. No page editor: channels
/// without a group do not appear; a hint line says how many and offers
/// `Create group`. Without groups an empty state proposes groups from the
/// channel names. More groups than fit are paged.
///
/// Not on this page: crossover, limiters, FIR, delay, output mode. Group EQ
/// and members are in the inspector of the selected group.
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

  /// At most this many columns per page (addendum 5).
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
    return Padding(
      key: AppKeys.screenLivePage,
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.l, AppSpace.xl, AppSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StatusStrip(controller: c),
          const SizedBox(height: AppSpace.s),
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
            if (ungrouped.isNotEmpty) ...[
              _UngroupedHint(controller: c, channels: ungrouped, onCreate: widget.onOverview),
              const SizedBox(height: AppSpace.s),
            ],
            // Channels that fit a template group (still empty) are offered
            // right here, so the page fills without leaving it.
            for (final s in suggestions.where((s) => s.groupId != null))
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s),
                child: GroupSuggestionTile(
                  controller: c,
                  suggestion: s,
                  onAccepted: (g) => widget.onSelectGroup(g.id),
                ),
              ),
            Expanded(child: _columns(context, list)),
          ],
          const SizedBox(height: AppSpace.s),
          LiveSceneBar(controller: c),
        ],
      ),
    );
  }

  Widget _columns(BuildContext context, List<ShowGroup> list) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, box) {
        // iPad-sized windows show 4-5 columns; desktop up to 8.
        final minWidth = box.maxWidth < 900 ? 150.0 : 140.0;
        final perPage = math.max(
          1,
          math.min(LiveScreen.maxPerPage, (box.maxWidth / minWidth).floor()),
        );
        final pages = (list.length / perPage).ceil();
        final page = _page.clamp(0, pages - 1);
        final shown = list.skip(page * perPage).take(perPage).toList();
        // Few groups get wider columns (up to 220), never wider than fits.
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

// -- Status strip and hints ------------------------------------------------------

/// Amp status in words (addendum 5, top): all amps fine, or the problems
/// that count, newest first, with their place.
class _StatusStrip extends StatelessWidget {
  const _StatusStrip({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final amps = controller.fleet?.devices.length ?? 0;
    final problems = controller.problems.current.where((p) => p.counts).toList();
    final Widget content;
    if (problems.isEmpty) {
      content = Row(
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 16, color: t.ok),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(
              amps == 0 ? l10n.liveNoAmps : l10n.liveAllAmpsOk(amps),
              style: AppText.body.copyWith(color: t.textSecondary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else {
      final look = problemLook(problems.first.severity, t);
      final words = [
        for (final p in problems.take(3))
          [l10n.problemTitle(p.code), ?problemPlaceText(context, p)].join(' · '),
      ];
      content = Row(
        children: [
          Icon(look.icon, size: 16, color: look.color),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(
              [
                ...words,
                if (problems.length > 3) l10n.liveMoreProblems(problems.length - 3),
              ].join('   ·   '),
              style: AppText.body.copyWith(color: t.textPrimary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }
    return Semantics(
      container: true,
      liveRegion: false,
      child: Container(
        key: AppKeys.liveStatus,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
        decoration: BoxDecoration(
          color: t.bgSurface,
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: t.borderHairline),
        ),
        child: content,
      ),
    );
  }
}

class _UngroupedHint extends StatelessWidget {
  const _UngroupedHint({required this.controller, required this.channels, required this.onCreate});

  final AppController controller;
  final List<GroupChannel> channels;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final f = controller.fleet;
    final names = [
      for (final c in channels.take(3))
        () {
          final d = f?.device(c.host);
          final n = d?.speakerName(c.channel)?.trim();
          final ch = n == null || n.isEmpty ? l10n.channel(c.io, c.channel) : n;
          return d == null ? ch : '${d.displayName} · $ch';
        }(),
    ];
    final more = channels.length > 3 ? ' …' : '';
    return Container(
      key: AppKeys.liveUngrouped,
      padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.xs, AppSpace.xs, AppSpace.xs),
      decoration: BoxDecoration(
        color: t.hint.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.hint.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: t.hint),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(
              '${l10n.liveUngrouped(channels.length)} (${names.join(', ')}$more)',
              style: AppText.body.copyWith(color: t.textPrimary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            key: AppKeys.liveCreateGroup,
            onPressed: onCreate,
            child: Text(l10n.liveCreateGroup),
          ),
        ],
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

// -- Group column ------------------------------------------------------------------

/// What the members' live values say together: the highest level, the
/// deepest gain reduction and which members limit.
class _GroupLive {
  const _GroupLive({this.level, this.reductionDb, this.limiting = const [], this.stale = true});
  final double? level;
  final double? reductionDb;
  final List<GroupMember> limiting;
  final bool stale;

  /// Reductions smaller than this are not called `Limiter active`.
  static const double limitingFromDb = -0.5;

  static _GroupLive of(GroupController groups, ShowGroup g) {
    double? level;
    double? gr;
    var fresh = false;
    final limiting = <GroupMember>[];
    for (final m in g.members) {
      final d = groups.deviceOf(m);
      if (d == null || d.health == FleetHealth.offline) continue;
      final tel = d.telemetry;
      if (m.io != ChannelIo.output || tel == null || tel.channels.length != 4) continue;
      if (d.state?.telemetry == TelemetryFreshness.fresh) fresh = true;
      final ch = tel.channels[m.channel];
      final l = ch.signalLevel;
      if (l != null) level = math.max(level ?? 0, l);
      final r = ch.limiterReductionDb;
      if (r != null) {
        gr = math.min(gr ?? 0, r);
        if (r <= limitingFromDb) limiting.add(m);
      }
    }
    return _GroupLive(level: level, reductionDb: gr, limiting: limiting, stale: !fresh);
  }
}

/// One group on the live page: name and members, state dot, vertical
/// relative fader with level and GR meter, value with exact entry, state
/// line, `−1 dB` / `+1 dB` and mute. Tapping the header selects the group
/// (inspector: members and group EQ).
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

  static double _step(double v) => (v * 2).round() / 2;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final g = widget.group;
    final groups = _groups;
    final empty = g.members.isEmpty;
    final locked = widget.controller.uiLocked;
    // Betrieb keeps level and mute (DECISIONS 10); Gesperrt does not.
    final enabled = !empty && !widget.controller.operateLocked;
    final value = _drag ?? g.volumeOffsetDb;
    final muted = groups.mutedNow(g);
    final states = [for (final m in g.members) groups.statusOf(g, m).state];
    final busy = groups.isBusy(g.id) || _drag != null;
    final memberNames = [for (final m in g.members) memberName(context, groups, m)];

    final devices = {for (final m in g.members) ?groups.deviceOf(m)};
    final live = Listenable.merge([for (final d in devices) d.telemetryListenable]);

    return Semantics(
      container: true,
      label: l10n.liveColumnSemantics(g.name),
      child: Container(
        decoration: BoxDecoration(
          color: t.bgSurface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(
            color: widget.selected ? t.group : t.borderHairline,
            width: widget.selected ? 1.5 : 1,
          ),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.m, AppSpace.m, AppSpace.m),
        child: _ScrollWhenShort(
          minHeight: _minColumnHeight,
          child: Column(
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              g.name,
                              style: AppText.cardHeader.copyWith(
                                color: t.textPrimary,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _StateDot(states: states),
                        ],
                      ),
                      Text(
                        empty ? l10n.liveNoChannels : memberNames.join(' · '),
                        style: AppText.label.copyWith(color: t.textTertiary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s),
              Expanded(
                child: empty
                    ? Center(
                        child: TextButton(
                          key: AppKeys.liveAddChannels(g.id),
                          onPressed: locked ? null : widget.onAddChannels,
                          child: Text(l10n.groupAddChannels, textAlign: TextAlign.center),
                        ),
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListenableBuilder(
                            listenable: live,
                            builder: (context, _) {
                              final s = _GroupLive.of(groups, g);
                              return _VerticalMeters(
                                key: AppKeys.liveMeter(g.id),
                                level: s.level,
                                reductionDb: s.reductionDb,
                                stale: s.stale,
                                semanticsLabel: l10n.meterSemantics(g.name),
                              );
                            },
                          ),
                          const SizedBox(width: AppSpace.s),
                          Expanded(
                            child: OperateAllowed(
                              child: _VerticalFader(
                                key: AppKeys.liveFader(g.id),
                                value: value,
                                enabled: enabled,
                                semanticsLabel: l10n.groupFaderSemantics(g.name),
                                onStart: _start,
                                onChanged: _move,
                                onEnd: _end,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpace.s),
              OperateAllowed(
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
              ListenableBuilder(
                listenable: live,
                builder: (context, _) => _StateLine(
                  key: AppKeys.liveState(g.id),
                  controller: widget.controller,
                  group: g,
                  states: states,
                  busy: busy,
                  limiting: _GroupLive.of(groups, g).limiting,
                ),
              ),
              const SizedBox(height: AppSpace.s),
              Row(
                children: [
                  Expanded(
                    child: OperateAllowed(
                      child: OutlinedButton(
                        key: AppKeys.liveMinus(g.id),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: enabled ? () => groups.nudge(g.id, -1) : null,
                        child: const Text('−1 dB', maxLines: 1),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Expanded(
                    child: OperateAllowed(
                      child: OutlinedButton(
                        key: AppKeys.livePlus(g.id),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: enabled ? () => groups.nudge(g.id, 1) : null,
                        child: const Text('+1 dB', maxLines: 1),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s),
              OperateAllowed(
                child: GroupMuteButton(
                  key: AppKeys.liveMute(g.id),
                  label: l10n.groupMuteSemantics(g.name),
                  muted: muted,
                  enabled: enabled,
                  height: 44,
                  onTap: () => groups.setMute(g.id, muted: muted != true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Header, value, buttons and mute need about 250 px; the rest is fader.
  static const double _minColumnHeight = 380;
}

/// Lays [child] out at [minHeight] and scrolls it when the window is
/// shorter (a short window must not overflow the live columns).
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

class _StateDot extends StatelessWidget {
  const _StateDot({required this.states});
  final List<MemberState> states;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = states.isEmpty
        ? t.textTertiary
        : states.contains(MemberState.failed)
        ? t.error
        : states.contains(MemberState.deviating)
        ? t.deviating
        : states.contains(MemberState.offline)
        ? t.offline
        : states.contains(MemberState.sending)
        ? t.textSecondary
        : t.ok;
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// `relative · confirmed`, `sending`, `2 channels deviate`, `1 offline`,
/// or `Limiter active · Wedge 1` in words below the value.
class _StateLine extends StatelessWidget {
  const _StateLine({
    super.key,
    required this.controller,
    required this.group,
    required this.states,
    required this.busy,
    required this.limiting,
  });

  final AppController controller;
  final ShowGroup group;
  final List<MemberState> states;
  final bool busy;
  final List<GroupMember> limiting;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final groups = controller.groups;
    int count(MemberState s) => states.where((x) => x == s).length;
    final (String text, Color color) = switch (()) {
      _ when group.members.isEmpty => (l10n.groupRelative, t.textTertiary),
      _ when count(MemberState.failed) > 0 => (l10n.liveFailed(count(MemberState.failed)), t.error),
      _ when count(MemberState.deviating) > 0 => (
        l10n.liveDeviating(count(MemberState.deviating)),
        t.deviating,
      ),
      _ when count(MemberState.offline) > 0 => (
        l10n.liveOffline(count(MemberState.offline)),
        t.textSecondary,
      ),
      _ when limiting.isNotEmpty => (
        l10n.liveLimiting(limiting.map((m) => memberName(context, groups, m)).join(', ')),
        t.deviating,
      ),
      _ when busy || count(MemberState.sending) > 0 => (l10n.liveSending, t.textSecondary),
      _ => (l10n.liveConfirmed, t.textTertiary),
    };
    return Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppText.label.copyWith(color: color),
    );
  }
}

// -- Fader and meters ------------------------------------------------------------

/// Vertical relative fader over [groupOffsetRange] with a tapered dB
/// scale. Drag in 0.5 dB steps; the thumb is at least 48 pt wide (iPad, addendum 5).
class _VerticalFader extends StatelessWidget {
  const _VerticalFader({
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

  static const List<double> marks = [12, 6, 0, -6, -12, -20, -30, -40, -60];

  /// Mixer-style taper: fine near 0 dB, coarse at the bottom. Fader
  /// position 0..1 per dB value, piecewise linear between these points.
  static const List<(double db, double pos)> taper = [
    (-60, 0),
    (-40, 0.12),
    (-30, 0.24),
    (-20, 0.4),
    (-12, 0.55),
    (0, 0.8),
    (12, 1),
  ];

  static double posOf(double db) {
    final d = db.clamp(taper.first.$1, taper.last.$1);
    for (var i = 1; i < taper.length; i++) {
      final (d0, p0) = taper[i - 1];
      final (d1, p1) = taper[i];
      if (d <= d1) return p0 + (d - d0) / (d1 - d0) * (p1 - p0);
    }
    return 1;
  }

  static double dbOf(double pos) {
    final p = pos.clamp(0.0, 1.0);
    for (var i = 1; i < taper.length; i++) {
      final (d0, p0) = taper[i - 1];
      final (d1, p1) = taper[i];
      if (p <= p1) return d0 + (p - p0) / (p1 - p0) * (d1 - d0);
    }
    return taper.last.$1;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        // Slider padding: the thumb centre never reaches the ends.
        const inset = 24.0;
        final h = box.maxHeight;
        double yOf(double db) => inset + (1 - posOf(db)) * (h - 2 * inset);
        return Stack(
          children: [
            for (final m in marks)
              Positioned(
                left: 0,
                top: yOf(m) - 7,
                child: Text(
                  m > 0 ? '+${m.round()}' : (m < 0 ? '−${(-m).round()}' : '0'),
                  style: AppText.label.copyWith(
                    fontSize: 10,
                    color: m == 0 ? t.textSecondary : t.textTertiary,
                    fontWeight: m == 0 ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            Positioned.fill(
              left: 22,
              child: Semantics(
                label: semanticsLabel,
                child: RotatedBox(
                  quarterTurns: 3,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      activeTrackColor: t.group,
                      inactiveTrackColor: t.bgCanvas,
                      thumbColor: t.textPrimary,
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 26),
                      thumbShape: const _FaderThumb(),
                    ),
                    child: Slider(
                      value: posOf(value),
                      semanticFormatterCallback: (p) => '${dbOf(p).toStringAsFixed(1)} dB',
                      onChangeStart: enabled ? (p) => onStart(dbOf(p)) : null,
                      onChanged: enabled ? (p) => onChanged(dbOf(p)) : null,
                      onChangeEnd: enabled ? (p) => onEnd(dbOf(p)) : null,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Fader cap: a wide, short block (drawn in the rotated slider, so its
/// width here is the cap's height on screen).
class _FaderThumb extends SliderComponentShape {
  const _FaderThumb();

  static const Size size = Size(18, 48);

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => size;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: size.width, height: size.height),
      const Radius.circular(4),
    );
    final enabled = enableAnimation.value > 0.5;
    final base = sliderTheme.thumbColor ?? Colors.white;
    canvas.drawRRect(
      r.shift(const Offset(-1, 0)),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );
    canvas.drawRRect(r, Paint()..color = enabled ? base : base.withValues(alpha: 0.4));
    canvas.drawLine(
      center.translate(0, -size.height / 2 + 8),
      center.translate(0, size.height / 2 - 8),
      Paint()
        ..color = (sliderTheme.activeTrackColor ?? Colors.grey)
        ..strokeWidth = 2,
    );
  }
}

/// Vertical level meter (highest member, 1.0 = indicator threshold) and
/// gain-reduction bar (deepest member, from the top) side by side.
class _VerticalMeters extends StatelessWidget {
  const _VerticalMeters({
    super.key,
    required this.level,
    required this.reductionDb,
    required this.stale,
    required this.semanticsLabel,
  });

  final double? level;
  final double? reductionDb;
  final bool stale;
  final String semanticsLabel;

  static const double maxLevel = 1.5;
  static const double maxReductionDb = 20;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: SizedBox(
          width: 18,
          child: CustomPaint(
            painter: _MetersPainter(
              level: stale ? null : level,
              reduction: stale ? null : reductionDb,
              stale: stale,
              track: t.bgCanvas,
              fill: (level ?? 0) > 1.0 ? t.deviating : t.textSecondary,
              grFill: t.deviating,
              mark: t.textTertiary,
              hatch: t.textSecondary.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetersPainter extends CustomPainter {
  _MetersPainter({
    required this.level,
    required this.reduction,
    required this.stale,
    required this.track,
    required this.fill,
    required this.grFill,
    required this.mark,
    required this.hatch,
  });

  final double? level;
  final double? reduction;
  final bool stale;
  final Color track;
  final Color fill;
  final Color grFill;
  final Color mark;
  final Color hatch;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 24.0;
    final h = size.height - 2 * inset;
    if (h <= 0) return;
    const w = 7.0;
    final lv = Rect.fromLTWH(0, inset, w, h);
    final gr = Rect.fromLTWH(w + 4, inset, w, h);
    final bg = Paint()..color = track;
    canvas.drawRRect(RRect.fromRectAndRadius(lv, const Radius.circular(2)), bg);
    canvas.drawRRect(RRect.fromRectAndRadius(gr, const Radius.circular(2)), bg);
    if (stale) {
      final p = Paint()
        ..color = hatch
        ..strokeWidth = 1;
      for (var y = lv.top; y < lv.bottom; y += 6) {
        canvas.drawLine(Offset(lv.left, y + 4), Offset(lv.right, y), p);
      }
    }
    final l = level;
    if (l != null) {
      final v = (l / _VerticalMeters.maxLevel).clamp(0.0, 1.0);
      canvas.drawRect(
        Rect.fromLTRB(lv.left, lv.bottom - v * h, lv.right, lv.bottom),
        Paint()..color = fill,
      );
    }
    final threshold = lv.bottom - h / _VerticalMeters.maxLevel;
    canvas.drawLine(
      Offset(lv.left - 1, threshold),
      Offset(lv.right + 1, threshold),
      Paint()
        ..color = mark
        ..strokeWidth = 1,
    );
    final r = reduction;
    if (r != null && r < 0) {
      final v = (-r / _VerticalMeters.maxReductionDb).clamp(0.0, 1.0);
      canvas.drawRect(
        Rect.fromLTRB(gr.left, gr.top, gr.right, gr.top + v * h),
        Paint()..color = grFill,
      );
    }
  }

  @override
  bool shouldRepaint(_MetersPainter old) =>
      old.level != level ||
      old.reduction != reduction ||
      old.stale != stale ||
      old.fill != fill ||
      old.track != track;
}
