import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/event_log.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../log_texts.dart';
import '../problem_texts.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'hold_button.dart';
import 'state_badges.dart';

/// Icon and colour of a problem severity (shape before colour, 11.2).
StateLookOf problemLook(ProblemSeverity s, AppTokens t) => switch (s) {
  ProblemSeverity.error => (icon: Icons.error, color: t.error),
  ProblemSeverity.warning => (icon: Icons.warning_amber_rounded, color: t.deviating),
  ProblemSeverity.hint => (icon: Icons.info_outline, color: t.textSecondary),
  ProblemSeverity.info => (icon: Icons.info_outline, color: t.textSecondary),
};

typedef StateLookOf = ({IconData icon, Color color});

/// Where a problem of the list leads.
typedef ProblemJump = void Function(ActiveProblem problem);

/// Top bar counter (decision 2026-12-11, design v4 9): the number of
/// current warnings and errors in the colour of the worst, with its glyph
/// ("3 Probleme", "Keine Probleme"). Problems that came and went while
/// nobody looked show as "1 kurz aufgetreten" when nothing counts right
/// now. A tap opens the list; each entry jumps to its spot, "Protokoll
/// öffnen" at the bottom opens the log. Touch layout (iPad): a framed
/// 44 pt button with glyph and number.
class ProblemCounter extends StatelessWidget {
  const ProblemCounter({
    super.key,
    required this.controller,
    required this.onJump,
    required this.onOpenLog,
    this.compact = false,
    this.menu,
  });

  final AppController controller;
  final MenuController? menu;

  /// Narrow top bar: glyph and number only.
  final bool compact;
  final ProblemJump onJump;
  final VoidCallback onOpenLog;

  @override
  Widget build(BuildContext context) {
    final center = controller.problems;
    return ListenableBuilder(
      listenable: center,
      builder: (context, _) {
        final t = AppTokens.of(context);
        final l10n = context.l10n;
        final count = center.count;
        final recent = center.recent;
        final worst = center.worst;
        final look = worst == null ? null : problemLook(worst, t);
        final label = count > 0
            ? l10n.problemsCount(count)
            : recent.isNotEmpty
            ? l10n.problemsRecentCount(recent.length)
            : l10n.problemsNoneShort;
        final touch = TouchLayout.of(context);
        return MenuAnchor(
          controller: menu,
          alignmentOffset: const Offset(0, 6),
          onOpen: () => center.setLooking(true),
          onClose: () => center.setLooking(false),
          style: MenuStyle(
            padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            backgroundColor: WidgetStatePropertyAll(t.bgElevated),
          ),
          menuChildren: [
            ProblemList(
              key: AppKeys.problemList,
              controller: controller,
              onJump: onJump,
              onOpenLog: onOpenLog,
            ),
          ],
          builder: (context, menu, _) => Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            child: Tooltip(
              message: label,
              child: InkWell(
                key: AppKeys.problemCounter,
                borderRadius: BorderRadius.circular(AppRadii.control + 3),
                onTap: () => menu.isOpen ? menu.close() : menu.open(),
                child: _CounterFace(
                  count: count,
                  look: look,
                  recent: count == 0 && recent.isNotEmpty,
                  text: compact || touch
                      ? (count == 0 ? (recent.isEmpty ? null : '${recent.length}') : '$count')
                      : label,
                  touch: touch,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CounterFace extends StatelessWidget {
  const _CounterFace({
    required this.count,
    required this.look,
    required this.text,
    required this.touch,
    this.recent = false,
  });

  final int count;
  final StateLookOf? look;
  final String? text;
  final bool touch;

  /// Nothing counts now, but something came and went unseen.
  final bool recent;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final active = count > 0;
    final color = active ? look!.color : t.textSecondary;
    final icon = active
        ? look!.icon
        : recent
        ? Icons.history_rounded
        : Icons.check_circle_outline;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: touch ? 20 : 16, color: active || recent ? color : t.textTertiary),
        if (text != null) ...[
          const SizedBox(width: 6),
          Text(
            text!,
            key: active ? AppKeys.problemCount : null,
            style: (touch ? AppText.body : AppText.label).copyWith(
              color: color,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
    if (!touch) {
      return SizedBox(
        height: 32,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
          child: Center(child: row),
        ),
      );
    }
    // iPad: a real 44 pt button, framed in the colour of the worst problem.
    return Container(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.14) : t.bgControl,
        borderRadius: BorderRadius.circular(AppRadii.control + 3),
        border: Border.all(color: active ? color.withValues(alpha: 0.6) : Colors.transparent),
      ),
      child: Center(widthFactor: 1, child: row),
    );
  }
}

/// The list of the top bar counter (design v4 9, mac_53/53b): JETZT
/// (counted, worst first) · KURZ AUFGETRETEN (came and went unseen, until
/// "Gesehen") · HINWEISE ("nicht mitgezählt"); empty: "Keine Probleme" and
/// the last solved ones. A row goes to its spot; the info button opens the
/// details. Inline actions only where they are safe: "Erneut verbinden"
/// for an offline amp, "Erneut versuchen" for a mute all that did not
/// reach every amp.
class ProblemList extends StatelessWidget {
  const ProblemList({
    super.key,
    required this.controller,
    required this.onJump,
    required this.onOpenLog,
  });

  final AppController controller;
  final ProblemJump onJump;
  final VoidCallback onOpenLog;

  static const double width = 420;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([controller.problems, controller]),
      builder: (context, _) {
        final center = controller.problems;
        final now = center.counted;
        final recent = center.recent;
        final hints = center.hints;
        final empty = now.isEmpty && recent.isEmpty;
        final texts = _PlaceTexts(context, controller);
        void close() => MenuController.maybeOf(context)?.close();

        Widget head(String text, {String? trail}) => Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, 4),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  text.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: AppText.sectionLabel.copyWith(color: t.textTertiary),
                ),
              ),
              const SizedBox(width: AppSpace.s),
              if (trail != null)
                Expanded(
                  child: Text(
                    trail,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
                ),
            ],
          ),
        );
        Widget divider() => Divider(height: 1, color: t.borderHairline);

        Widget active(ActiveProblem p) => _ProblemTile(
          key: AppKeys.problemItem(p.key),
          look: problemLook(p.severity, t),
          offline: _isOffline(p),
          title: l10n.problemTitle(p.code),
          subtitle: [?texts.place(p), texts.since(p.since)].join(' · '),
          onTap: () {
            close();
            onJump(p);
          },
          action: _inlineAction(context, p, close),
          onInfo: () {
            close();
            ProblemHelp.open(context, controller, p, onJump: onJump);
          },
          infoKey: AppKeys.problemHelp(p.key),
          trailing: p.dismissible && p.code != ProblemCode.muteAllPartial
              ? IconButton(
                  key: AppKeys.problemDismiss(p.key),
                  tooltip: l10n.problemDismiss,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => center.dismiss(p.key),
                )
              : null,
        );

        final children = <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.s),
            child: Row(
              children: [
                Text(
                  l10n.problemsTitle,
                  style: AppText.body.copyWith(
                    color: t.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: touch ? 16 : 14,
                  ),
                ),
                const SizedBox(width: AppSpace.s),
                if (!empty)
                  Expanded(
                    child: Text(
                      touch ? l10n.problemsHintTap : l10n.problemsHintClick,
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(color: t.textTertiary),
                    ),
                  ),
              ],
            ),
          ),
          divider(),
        ];
        if (empty) {
          final amps = controller.fleet?.devices.length ?? 0;
          children.add(
            Padding(
              key: AppKeys.problemListEmpty,
              padding: const EdgeInsets.fromLTRB(AppSpace.l, 18, AppSpace.l, 18),
              child: Row(
                children: [
                  StatusIcon(statusLook(StatusLevel.ok, t), size: 18),
                  const SizedBox(width: AppSpace.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.problemsEmpty,
                          style: AppText.body.copyWith(
                            color: t.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.problemsEmptyBody(amps),
                          style: AppText.label.copyWith(color: t.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
          final solved = center.resolved;
          if (solved.isNotEmpty) {
            children
              ..add(divider())
              ..add(head(l10n.problemsSectionResolved));
            for (final e in solved) {
              children.add(
                _ProblemTile(
                  key: AppKeys.problemResolved(e.key),
                  look: statusLook(StatusLevel.ok, t).asLookOf,
                  dim: true,
                  title: texts.endedTitle(e.problem),
                  subtitle: [
                    ?texts.place(e.problem, withAmp: !_isAmpProblem(e.problem)),
                    l10n.problemToday(texts.hm(e.until)),
                  ].join(' · '),
                ),
              );
            }
          }
        } else {
          if (now.isNotEmpty) {
            children.add(head(l10n.problemsSectionNow, trail: l10n.problemsCount(now.length)));
            children.addAll(now.map(active));
          }
          if (recent.isNotEmpty) {
            if (now.isNotEmpty) children.add(divider());
            children.add(head(l10n.problemsSectionRecent, trail: l10n.problemsRecentTrail));
            for (final e in recent) {
              final p = e.problem;
              children.add(
                _ProblemTile(
                  key: AppKeys.problemRecent(e.key),
                  look: problemLook(p.severity, t),
                  dim: true,
                  title: l10n.problemTitle(p.code),
                  subtitle: [
                    ?texts.place(p),
                    l10n.problemFromTo(texts.hm(p.since), texts.hm(e.until)),
                  ].join(' · '),
                  onTap: () {
                    close();
                    onJump(p);
                  },
                  action: OutlinedButton(
                    key: AppKeys.problemSeen(e.key),
                    onPressed: () => center.acknowledge(e.key),
                    child: Text(l10n.problemSeen),
                  ),
                  onInfo: () {
                    close();
                    ProblemHelp.open(context, controller, p, onJump: onJump, ended: e.until);
                  },
                ),
              );
            }
          }
        }
        if (hints.isNotEmpty) {
          children
            ..add(divider())
            ..add(head(l10n.problemsSectionHints, trail: l10n.problemsHintsTrail))
            ..addAll(hints.map(active));
        }
        children.addAll([
          divider(),
          InkWell(
            key: AppKeys.problemFullLog,
            onTap: () {
              close();
              onOpenLog();
            },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: touch ? 14 : 10),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_outlined, size: 16, color: t.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.problemsFullLog,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(color: t.accent, fontWeight: FontWeight.w500),
                    ),
                  ),
                  if (!touch)
                    Text(
                      _logShortcut(context, Theme.of(context).platform),
                      style: AppText.label.copyWith(color: t.textTertiary),
                    ),
                ],
              ),
            ),
          ),
        ]);
        return SizedBox(
          width: touch ? 460 : width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        );
      },
    );
  }

  static String _logShortcut(BuildContext context, TargetPlatform p) =>
      p == TargetPlatform.macOS || p == TargetPlatform.iOS
      ? '⇧⌘L'
      : '${context.l10n.keyCtrl}+${context.l10n.keyShift}+L';

  static bool _isOffline(ActiveProblem p) =>
      p.code == ProblemCode.devOffline || p.code == ProblemCode.devNoAnswer;

  static bool _isAmpProblem(ActiveProblem p) => _isOffline(p);

  /// The one safe action in a row, or null.
  Widget? _inlineAction(BuildContext context, ActiveProblem p, VoidCallback close) {
    final l10n = context.l10n;
    final host = p.host;
    if (_isOffline(p) && host != null && controller.mode != AppMode.offline) {
      return OutlinedButton(
        key: AppKeys.problemNoticeRetry(host),
        onPressed: () => controller.fleet?.retry(host),
        child: Text(l10n.ovReconnect),
      );
    }
    if (p.code == ProblemCode.muteAllPartial) {
      return OutlinedButton(
        key: AppKeys.problemRetry,
        onPressed: () => retryMuteAll(controller),
        child: Text(l10n.problemRetry),
      );
    }
    return null;
  }
}

/// "Erneut versuchen" of a mute all that did not reach every amp: the
/// same direction again (safer, instant; DECISIONS 9 + 17).
Future<void> retryMuteAll(AppController c) async {
  if (c.fleet?.muteAllActive ?? false) {
    await c.muteAll();
  } else {
    await c.muteAll(muted: false);
  }
}

extension on StateLook {
  StateLookOf get asLookOf => (icon: icon, color: color);
}

class _ProblemTile extends StatelessWidget {
  const _ProblemTile({
    super.key,
    required this.look,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.onInfo,
    this.infoKey,
    this.action,
    this.trailing,
    this.dim = false,
    this.offline = false,
  });

  final StateLookOf look;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final VoidCallback? onInfo;
  final Key? infoKey;
  final Widget? action;
  final Widget? trailing;
  final bool dim;

  /// The grey ring of an offline amp instead of the problem glyph.
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final glyph = offline ? statusLook(StatusLevel.offline, t).asLookOf : look;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: touch ? 60 : 46),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.l, 4, AppSpace.s, 4),
        child: Row(
          children: [
            Opacity(
              opacity: dim ? 0.6 : 1,
              child: Icon(glyph.icon, size: 18, color: glyph.color),
            ),
            const SizedBox(width: AppSpace.s + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(
                      color: dim ? t.textSecondary : t.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(color: t.textSecondary),
                  ),
                ],
              ),
            ),
            if (action != null) ...[const SizedBox(width: AppSpace.s), action!],
            ?trailing,
            if (onInfo != null)
              IconButton(
                key: infoKey,
                tooltip: l10n.problemDetails,
                visualDensity: touch ? VisualDensity.standard : VisualDensity.compact,
                icon: Icon(Icons.info_outline, size: 18, color: t.textTertiary),
                onPressed: onInfo,
              ),
          ],
        ),
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// Place and time texts of problems: `Demo Amp 2 · Delay L · Limiter`.
class _PlaceTexts {
  _PlaceTexts(this.context, this.controller)
    : l10n = context.l10n,
      locale = Localizations.localeOf(context).toLanguageTag();

  final BuildContext context;
  final AppController controller;
  final AppLocalizations l10n;
  final String locale;

  String hm(DateTime t) => DateFormat.Hm(locale).format(t);
  String since(DateTime t) => l10n.problemSince(hm(t));

  String? place(ActiveProblem p, {bool withAmp = true}) =>
      problemPlaceText(context, p, fleet: controller.fleet, withAmp: withAmp);

  /// "Demo Amp 4 wieder online", "Übertemperatur beendet".
  String endedTitle(ActiveProblem p) => ProblemList._isOffline(p)
      ? l10n.problemBackOnline(p.deviceName ?? p.host ?? '')
      : l10n.problemEnded(l10n.problemTitle(p.code));
}

/// `Demo Amp 1 · Top L · Limiter` for a problem (channel names when
/// [fleet] is given), or null for an app-wide one.
String? problemPlaceText(
  BuildContext context,
  ActiveProblem p, {
  Fleet? fleet,
  bool withAmp = true,
}) {
  final ch = p.channel;
  final io = p.io;
  final texts = LogTexts.of(context, fleet: fleet);
  final param = p.parameter;
  return [
    if (withAmp) ?p.deviceName,
    if (ch != null && io != null) ?texts.subject(LogSubject(channel: ch, io: io), p.host),
    if (param != null) texts.blockLabel(LogBlock.of(param)),
  ].join(' · ').nullIfEmpty;
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}

/// A problem at the spot it is about (device card, network, a channel):
/// what happened, why, and what to do, with Help and an optional action.
class ProblemNotice extends StatelessWidget {
  const ProblemNotice({
    super.key,
    required this.controller,
    required this.problem,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.dense = false,
  });

  final AppController controller;
  final ActiveProblem problem;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

  /// One line of cause (device cards); the help sheet has the rest.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final look = problemLook(problem.severity, t);
    return Container(
      decoration: BoxDecoration(
        color: look.color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: look.color.withValues(alpha: 0.30)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.s, AppSpace.s, AppSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(look.icon, size: 18, color: look.color),
          ),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.problemTitle(problem.code),
                  style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  dense
                      ? l10n.problemAction(problem.code)
                      : '${l10n.problemCause(problem.code)} ${l10n.problemAction(problem.code)}',
                  style: AppText.label.copyWith(color: t.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s),
          Wrap(
            spacing: AppSpace.xs,
            children: [
              if (onAction != null && actionLabel != null)
                OutlinedButton(key: actionKey, onPressed: onAction, child: Text(actionLabel!)),
              TextButton(
                key: AppKeys.problemNoticeHelp(problem.key),
                onPressed: () => ProblemHelp.open(context, controller, problem),
                child: Text(l10n.problemHelp),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The details of one problem (design v4 9, mac_53c/53d): where and
/// since when, what happened, what to do, the useful values (the amp's
/// and the sent value of a deviating value, last load and temperature of
/// a channel), and folded "Für den Support" (code, IP, firmware, status
/// code, technical text to copy). Buttons: "Diagnosedatei speichern …"
/// on the side, "Schließen" and the one action on the main side.
abstract final class ProblemHelp {
  static Future<void> open(
    BuildContext context,
    AppController controller,
    ActiveProblem problem, {
    ProblemJump? onJump,
    DateTime? ended,
  }) => showDialog<void>(
    context: context,
    builder: (context) =>
        _ProblemHelpDialog(controller: controller, problem: problem, onJump: onJump, ended: ended),
  );
}

/// What re-sending a deviating value would do, when it can harm a
/// speaker (level 3, DECISIONS 9 + 14): raise a limiter, switch a limiter
/// or the high-pass off, bypass the filters, change the output mode.
/// Null: a normal button.
String? resendDanger(AppLocalizations l10n, ActiveProblem p) {
  final param = p.parameter;
  final f = p.problem.facts;
  final sent = f[ProblemFact.requested];
  if (param == null || sent == null) return null;
  return switch (sendDanger(param, sent, f[ProblemFact.deviceValue])) {
    SendDanger.limiterRaise => l10n.problemResendRaise,
    SendDanger.limiterOff => l10n.problemResendLimiterOff,
    SendDanger.bypass => l10n.problemResendBypass,
    SendDanger.highPassOff => l10n.problemResendHpOff,
    SendDanger.outputMode => l10n.problemResendOutputMode,
    null => null,
  };
}

/// Why sending [sent] over the amp's [amp] value of [param] can harm a
/// speaker (design v4 level 3): a limiter rises or goes off, the filters
/// are bypassed or the high-pass goes off. Null when it is safe.
enum SendDanger { limiterRaise, limiterOff, bypass, highPassOff, outputMode }

SendDanger? sendDanger(DeviceParameter param, Object? sent, Object? amp) {
  switch (param.kind) {
    case ParameterKind.rmsThreshold || ParameterKind.peakThreshold:
      if (sent is num && amp is num && sent > amp) return SendDanger.limiterRaise;
    case ParameterKind.rmsBypass || ParameterKind.peakBypass:
      if (sent == true && amp != true) return SendDanger.limiterOff;
    case ParameterKind.channelBypass:
      if (sent == true && amp != true) return SendDanger.bypass;
    case ParameterKind.filterBand when param.index == highPassSlot:
      final on = amp is FilterBand && amp.enabled;
      if (sent is FilterBand && !sent.enabled && on) return SendDanger.highPassOff;
    // Either direction changes the gain (DECISIONS 4g: level 3 both ways).
    case ParameterKind.outputMode:
      if (sent != null && amp != null && sent != amp) return SendDanger.outputMode;
    default:
      break;
  }
  return null;
}

class _ProblemHelpDialog extends StatefulWidget {
  const _ProblemHelpDialog({
    required this.controller,
    required this.problem,
    this.onJump,
    this.ended,
  });

  final AppController controller;
  final ActiveProblem problem;
  final ProblemJump? onJump;

  /// When a problem that came and went ended.
  final DateTime? ended;

  @override
  State<_ProblemHelpDialog> createState() => _ProblemHelpDialogState();
}

class _ProblemHelpDialogState extends State<_ProblemHelpDialog> {
  bool _support = false;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final controller = widget.controller;
    final problem = widget.problem;
    final onJump = widget.onJump;
    final touch = TouchLayout.of(context);
    final code = problem.code;
    final look = ProblemList._isOffline(problem)
        ? statusLook(StatusLevel.offline, t).asLookOf
        : problemLook(problem.severity, t);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final hm = DateFormat.Hm(locale);
    final fleet = controller.fleet;
    final technical = problem.problem.technical;
    final p = problem.parameter;
    final host = problem.host;
    final values = problemValues(context, problem, fleet: fleet);
    final support = problemSupportFacts(context, problem, fleet: fleet);
    final copyText = [code.id, for (final (k, v) in support) '$k: $v', ?technical].join('\n');

    // Subtitle: Demo Amp 2 · Ausgang 2 „Delay L“ · Limiter · seit 14:03 (vor 4 Min.)
    final ch = problem.channel;
    final io = problem.io;
    String? channelRef;
    if (ch != null && io != null) {
      final long = io == ChannelIo.input ? l10n.channelInLong(ch + 1) : l10n.channelOutLong(ch + 1);
      final d = host == null ? null : fleet?.device(host);
      final name = d == null
          ? null
          : (io == ChannelIo.input ? d.sourceName(ch) : d.speakerName(ch))?.trim();
      channelRef = name == null || name.isEmpty ? long : l10n.problemChannelNamed(long, name);
    }
    final now = controller.eventLog.now();
    final when = widget.ended != null
        ? l10n.problemFromTo(hm.format(problem.since), hm.format(widget.ended!))
        : l10n.problemSinceAgo(
            hm.format(problem.since),
            now.difference(problem.since).inMinutes.clamp(0, 99999),
          );
    final subtitle = [
      ?problem.deviceName,
      ?channelRef,
      if (p != null) LogTexts.of(context).blockLabel(LogBlock.of(p)),
      when,
    ].join(' · ');

    final deviating = p != null && host != null && code == ProblemCode.writeDeviating;
    final canSend =
        deviating && fleet != null && problem.problem.facts[ProblemFact.requested] != null;
    final danger = canSend ? resendDanger(l10n, problem) : null;
    final canRetryDevice =
        host != null &&
        ProblemList._isOffline(problem) &&
        controller.mode != AppMode.offline &&
        widget.ended == null;
    final canRetryNetwork =
        problem.place == ProblemPlace.network && controller.mode == AppMode.live;
    final canRetryMute = code == ProblemCode.muteAllPartial;
    final toChannel = onJump != null && host != null && ch != null && io != null && !deviating;

    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(), style: AppText.sectionLabel.copyWith(color: t.textTertiary)),
          const SizedBox(height: 4),
          Text(body, style: AppText.body.copyWith(color: t.textPrimary, height: 1.35)),
        ],
      ),
    );

    void close() => Navigator.of(context).pop();

    // The main-side buttons in Mac order (cancel left, action right).
    final main = <Widget>[
      TextButton(key: AppKeys.problemHelpClose, onPressed: close, child: Text(l10n.close)),
      if (deviating && fleet != null)
        OutlinedButton(
          key: AppKeys.problemAccept,
          onPressed: () {
            fleet.acceptDeviceValue(host, p);
            close();
          },
          child: Text(l10n.problemAcceptDevice),
        ),
      if (canSend)
        danger == null
            ? FilledButton(
                key: AppKeys.problemSetAgain,
                onPressed: () {
                  fleet.setParameter(host, p, problem.problem.facts[ProblemFact.requested]!);
                  close();
                },
                child: Text(l10n.problemSetAgain),
              )
            : HoldButton(
                key: AppKeys.problemSetAgain,
                icon: Icons.touch_app_outlined,
                label: l10n.problemResendHold,
                text: l10n.problemResendHold,
                level: HoldLevel.danger,
                hold: const Duration(seconds: 2),
                onConfirmed: () {
                  fleet.setParameter(host, p, problem.problem.facts[ProblemFact.requested]!);
                  close();
                },
              )
      else if (canRetryDevice)
        FilledButton(
          key: AppKeys.problemRetry,
          onPressed: () {
            fleet?.retry(host);
            close();
          },
          child: Text(l10n.ovReconnect),
        )
      else if (canRetryNetwork)
        FilledButton(
          key: AppKeys.problemRetry,
          onPressed: () {
            controller.retryNetwork();
            close();
          },
          child: Text(l10n.problemRetry),
        )
      else if (canRetryMute)
        FilledButton(
          key: AppKeys.problemRetry,
          onPressed: () {
            retryMuteAll(controller);
            close();
          },
          child: Text(l10n.problemRetry),
        )
      else if (toChannel)
        FilledButton(
          key: AppKeys.problemShowMe,
          onPressed: () {
            close();
            onJump(problem);
          },
          child: Text(l10n.problemToChannel),
        )
      else if (onJump != null && host != null)
        FilledButton(
          key: AppKeys.problemShowMe,
          onPressed: () {
            close();
            onJump(problem);
          },
          child: Text(l10n.problemShowMe),
        ),
    ];
    final diag = OutlinedButton.icon(
      key: AppKeys.diagSave,
      onPressed: () => saveDiagnostics(context, controller),
      icon: const Icon(Icons.download_outlined, size: 18),
      label: Text(l10n.diagSave),
    );
    final windows = Theme.of(context).platform == TargetPlatform.windows;
    final gap = const SizedBox(width: AppSpace.s);
    final mainRow = [
      for (final (i, w) in (windows ? main.reversed.toList() : main).indexed) ...[
        if (i > 0) gap,
        w,
      ],
    ];

    return AlertDialog(
      key: AppKeys.problemHelpSheet,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(look.icon, color: look.color, size: touch ? 24 : 22),
              const SizedBox(width: AppSpace.s + 2),
              Expanded(child: Text(l10n.problemTitle(code))),
            ],
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: AppText.body.copyWith(color: t.textSecondary)),
        ],
      ),
      content: SizedBox(
        width: deviating ? 580 : 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              section(l10n.problemWhatHappened, l10n.problemCause(code)),
              if (deviating && values.isNotEmpty) ...[
                _ValueBox(values: values),
                const SizedBox(height: AppSpace.m),
              ],
              section(l10n.problemWhatToDo, l10n.problemAction(code)),
              if (!deviating && values.isNotEmpty) ...[
                _ValueBox(values: values),
                const SizedBox(height: AppSpace.m),
              ],
              if (danger != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.m),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 16, color: t.error),
                      const SizedBox(width: AppSpace.s),
                      Expanded(
                        child: Text(
                          danger,
                          key: AppKeys.problemResendWarning,
                          style: AppText.body.copyWith(color: t.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              InkWell(
                key: AppKeys.problemSupport,
                onTap: () => setState(() => _support = !_support),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        _support ? Icons.expand_more : Icons.chevron_right,
                        size: 18,
                        color: t.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.problemTechnical,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(
                          color: t.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: AppSpace.s),
                      Flexible(
                        child: Text(
                          l10n.problemSupportSummary,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(color: t.textTertiary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_support)
                Padding(
                  padding: const EdgeInsets.only(left: 22, top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SelectableText(
                          copyText,
                          key: AppKeys.problemCode,
                          style: AppText.label.copyWith(
                            color: t.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      IconButton(
                        key: AppKeys.problemCopy,
                        tooltip: l10n.problemCopy,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () => Clipboard.setData(ClipboardData(text: copyText)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        Row(
          children: windows
              ? [...mainRow, const Spacer(), diag]
              : [diag, const Spacer(), ...mainRow],
        ),
      ],
    );
  }
}

/// The framed value table of the details (label · value with unit).
class _ValueBox extends StatelessWidget {
  const _ValueBox({required this.values});

  final List<ProblemValue> values;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      key: AppKeys.problemValues,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
      decoration: BoxDecoration(
        color: t.bgBase,
        borderRadius: BorderRadius.circular(AppRadii.control + 1),
      ),
      child: Column(
        children: [
          for (final v in values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(v.label, style: AppText.body.copyWith(color: t.textSecondary)),
                  ),
                  Text(
                    v.value,
                    style: AppText.body.copyWith(
                      color: v.deviating ? t.deviating : t.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (v.unverified) ...[
                    const SizedBox(width: 6),
                    StatusIcon(statusLook(StatusLevel.unverified, t), size: 14),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One useful value in the details of a problem.
typedef ProblemValue = ({String label, String value, bool deviating, bool unverified});

/// The values worth seeing in a problem's details (design v4 9): sent vs
/// amp value and attempts of a deviating value; last load and channel
/// temperature (violet ?: not confirmed on hardware) of a channel problem;
/// range, slot, count and amps of others. Codes, IP, firmware and status
/// codes go to [problemSupportFacts].
List<ProblemValue> problemValues(BuildContext context, ActiveProblem p, {Fleet? fleet}) {
  final l10n = context.l10n;
  final texts = LogTexts.of(context, fleet: fleet);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final f = p.problem.facts;
  final kind = p.parameter?.kind;
  String plain(Object? v) => switch (v) {
    null => '–',
    final double d => formatNumber(d, locale, decimals: d == d.roundToDouble() ? 0 : 2),
    final bool b => b ? l10n.factOn : l10n.factOff,
    final List<Object?> l => l.join(', '),
    _ => v.toString(),
  };
  final unit = f[ProblemFact.unit] as String?;
  String withUnit(Object? v) =>
      texts.value(kind, v) ?? (unit == null ? plain(v) : '${plain(v)} $unit');
  ProblemValue row(String label, String value, {bool deviating = false, bool unverified = false}) =>
      (label: label, value: value, deviating: deviating, unverified: unverified);

  final out = <ProblemValue>[];
  if (p.code == ProblemCode.writeDeviating) {
    out
      ..add(row(l10n.factRequested, withUnit(f[ProblemFact.requested])))
      ..add(row(l10n.factDeviceValue, withUnit(f[ProblemFact.deviceValue]), deviating: true));
    if (f[ProblemFact.attempts] != null) {
      out.add(row(l10n.factAttempts, plain(f[ProblemFact.attempts])));
    }
    return out;
  }
  if (f.containsKey(ProblemFact.requested) && f[ProblemFact.requested] != null) {
    out.add(row(l10n.factRequested, withUnit(f[ProblemFact.requested])));
  }
  if (f.containsKey(ProblemFact.deviceValue)) {
    out.add(row(l10n.factDeviceValue, withUnit(f[ProblemFact.deviceValue])));
  }
  final min = f[ProblemFact.min];
  final max = f[ProblemFact.max];
  if (min != null || max != null) {
    out.add(row(l10n.factRange, '${withUnit(min)} … ${withUnit(max)}'));
  }
  if (f[ProblemFact.attempts] != null) {
    out.add(row(l10n.factAttempts, plain(f[ProblemFact.attempts])));
  }
  if (f[ProblemFact.slot] != null) out.add(row(l10n.factSlot, plain(f[ProblemFact.slot])));
  if (f[ProblemFact.count] != null) out.add(row(l10n.factCount, plain(f[ProblemFact.count])));
  if (p.code == ProblemCode.muteAllPartial && f[ProblemFact.deviceName] != null) {
    out.add(row(l10n.factAmps, plain(f[ProblemFact.deviceName])));
  }
  // A channel problem: what the amp last reported for this output.
  final ch = p.channel;
  final d = p.host == null ? null : fleet?.device(p.host!);
  if (p.place == ProblemPlace.channel && ch != null && p.io == ChannelIo.output && d != null) {
    final tel = d.telemetry;
    final c = tel != null && ch < tel.channels.length ? tel.channels[ch] : null;
    final load = c?.loadEstimateOhm;
    if (load != null) out.add(row(l10n.problemLoadLast, '${formatNumber(load, locale)} Ω'));
    final temp = c?.temperature;
    if (temp != null) {
      out.add(
        row(
          l10n.problemChannelTemp,
          '${formatNumber(temp, locale, decimals: 0)} °C',
          unverified: true,
        ),
      );
    }
  }
  return out;
}

/// Facts for support, folded in the details: IP, firmware, setting,
/// status code, fields.
List<(String, String)> problemSupportFacts(BuildContext context, ActiveProblem p, {Fleet? fleet}) {
  final l10n = context.l10n;
  final f = p.problem.facts;
  final host = p.host ?? f[ProblemFact.host] as String?;
  final d = host == null ? null : fleet?.device(host);
  final id = d?.identity;
  return [
    if (host != null) (l10n.factIp, host),
    if (f[ProblemFact.firmware] != null)
      (l10n.factFirmware, '${f[ProblemFact.firmware]}')
    else if (id != null)
      (l10n.factFirmware, '${id.platformDigits}.${id.firmwareDigits}'),
    if (f[ProblemFact.parameter] != null) (l10n.factParameter, '${f[ProblemFact.parameter]}'),
    if (f[ProblemFact.fields] != null) (l10n.factFields, '${f[ProblemFact.fields]}'),
    if (f[ProblemFact.statusCode] != null) (l10n.factStatusCode, '${f[ProblemFact.statusCode]}'),
  ];
}

/// Saves the diagnostic file and says where; without a folder (or when
/// writing fails) the text goes to the clipboard instead.
Future<void> saveDiagnostics(BuildContext context, AppController controller) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  final file = await controller.saveDiagnostics();
  String text;
  if (file != null) {
    text = l10n.diagSaved(file.path);
  } else {
    await Clipboard.setData(ClipboardData(text: await controller.diagnosticsText()));
    text = l10n.diagCopied;
  }
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text, key: AppKeys.diagResult)));
}
