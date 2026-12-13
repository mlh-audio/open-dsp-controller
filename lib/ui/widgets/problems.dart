import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../problem_texts.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';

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
/// ("1 Problem", "Keine Probleme"). A tap opens the compact list; each
/// entry jumps to its spot, "Protokoll öffnen" at the bottom opens the
/// log. Touch layout (iPad): a framed 44 pt button with glyph and number.
class ProblemCounter extends StatelessWidget {
  const ProblemCounter({
    super.key,
    required this.controller,
    required this.onJump,
    required this.onOpenLog,
    this.compact = false,
  });

  final AppController controller;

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
        final worst = center.worst;
        final look = worst == null ? null : problemLook(worst, t);
        final label = count == 0 ? l10n.problemsNone : l10n.problemsCount(count);
        final touch = TouchLayout.of(context);
        return MenuAnchor(
          alignmentOffset: const Offset(0, 6),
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
                  text: compact || touch
                      ? (count == 0 ? null : '$count')
                      : (count == 0 ? l10n.problemsNoneShort : label),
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
  });

  final int count;
  final StateLookOf? look;
  final String? text;
  final bool touch;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final color = look?.color ?? t.textSecondary;
    final icon = look?.icon ?? Icons.check_circle_outline;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: touch ? 20 : 16, color: count == 0 ? t.textTertiary : color),
        if (text != null) ...[
          const SizedBox(width: 6),
          Text(
            text!,
            key: count == 0 ? null : AppKeys.problemCount,
            style: (touch ? AppText.body : AppText.label).copyWith(
              color: count == 0 ? t.textSecondary : color,
              fontWeight: count == 0 ? FontWeight.w500 : FontWeight.w600,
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
        color: count == 0 ? t.bgControl : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.control + 3),
        border: Border.all(color: count == 0 ? Colors.transparent : color.withValues(alpha: 0.6)),
      ),
      child: Center(widthFactor: 1, child: row),
    );
  }
}

/// The compact list of current problems (top bar counter).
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

  static const double width = 400;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller.problems,
      builder: (context, _) {
        final items = controller.problems.current;
        return SizedBox(
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.s),
                child: Text(
                  l10n.problemsTitle,
                  style: AppText.sectionLabel.copyWith(color: t.textSecondary),
                ),
              ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.l, 0, AppSpace.l, AppSpace.m),
                  child: Text(
                    l10n.problemsEmpty,
                    key: AppKeys.problemListEmpty,
                    style: AppText.body.copyWith(color: t.textSecondary),
                  ),
                )
              else
                // The menu panel scrolls by itself; a lazy list cannot sit
                // inside its intrinsic width.
                for (final p in items)
                  _ProblemTile(
                    problem: p,
                    onTap: () {
                      MenuController.maybeOf(context)?.close();
                      onJump(p);
                    },
                    onHelp: () {
                      MenuController.maybeOf(context)?.close();
                      ProblemHelp.open(context, controller, p, onJump: onJump);
                    },
                    onDismiss: p.dismissible ? () => controller.problems.dismiss(p.key) : null,
                  ),
              Divider(height: 1, color: t.borderHairline),
              TextButton.icon(
                key: AppKeys.problemFullLog,
                style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: 14),
                ),
                onPressed: () {
                  MenuController.maybeOf(context)?.close();
                  onOpenLog();
                },
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: Text(l10n.problemsFullLog),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProblemTile extends StatelessWidget {
  const _ProblemTile({
    required this.problem,
    required this.onTap,
    required this.onHelp,
    this.onDismiss,
  });

  final ActiveProblem problem;
  final VoidCallback onTap;
  final VoidCallback onHelp;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final look = problemLook(problem.severity, t);
    final where = problemPlaceText(context, problem);
    final since = l10n.problemSince(
      DateFormat.Hm(Localizations.localeOf(context).toLanguageTag()).format(problem.since),
    );
    return InkWell(
      key: AppKeys.problemItem(problem.key),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.s, AppSpace.s, AppSpace.s),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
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
                  Text(
                    [?where, since].join(' · '),
                    style: AppText.label.copyWith(color: t.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              key: AppKeys.problemHelp(problem.key),
              tooltip: l10n.problemHelp,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.help_outline, size: 18),
              onPressed: onHelp,
            ),
            if (onDismiss != null)
              IconButton(
                key: AppKeys.problemDismiss(problem.key),
                tooltip: l10n.problemDismiss,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 18),
                onPressed: onDismiss,
              ),
          ],
        ),
      ),
    );
  }
}

/// `Amp 1 · Out 2` for a problem, or null for an app-wide one.
String? problemPlaceText(BuildContext context, ActiveProblem p) {
  final l10n = context.l10n;
  final ch = p.channel;
  final io = p.io;
  return [
    ?p.deviceName,
    if (ch != null && io != null) l10n.channel(io, ch),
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

/// The help page of one problem (offline): what happened, what to do, the
/// facts (set value, amp value, range …), the code and the technical text
/// to copy, and the diagnostic file for support.
abstract final class ProblemHelp {
  static Future<void> open(
    BuildContext context,
    AppController controller,
    ActiveProblem problem, {
    ProblemJump? onJump,
  }) => showDialog<void>(
    context: context,
    builder: (context) =>
        _ProblemHelpDialog(controller: controller, problem: problem, onJump: onJump),
  );
}

class _ProblemHelpDialog extends StatelessWidget {
  const _ProblemHelpDialog({required this.controller, required this.problem, this.onJump});

  final AppController controller;
  final ActiveProblem problem;
  final ProblemJump? onJump;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final code = problem.code;
    final look = problemLook(problem.severity, t);
    final facts = problemFacts(context, problem);
    final technical = problem.problem.technical;
    final where = problemPlaceText(context, problem);
    final copyText = [code.id, ?where, ?technical].join('\n');
    final fleet = controller.fleet;
    final p = problem.parameter;
    final host = problem.host;
    final canFixParameter =
        p != null && host != null && code == ProblemCode.writeDeviating && fleet != null;
    final canRetryDevice =
        host != null && (code == ProblemCode.devNoAnswer || code == ProblemCode.devOffline);
    final canRetryNetwork =
        problem.place == ProblemPlace.network && controller.mode == AppMode.live;

    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.sectionLabel.copyWith(color: t.textSecondary)),
          const SizedBox(height: 4),
          Text(body, style: AppText.body.copyWith(color: t.textPrimary)),
        ],
      ),
    );

    return AppDialog(
      key: AppKeys.problemHelpSheet,
      icon: Icon(look.icon, color: look.color),
      title: Text(l10n.problemTitle(code)),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (where != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.m),
                  child: Text(where, style: AppText.label.copyWith(color: t.textSecondary)),
                ),
              section(l10n.problemWhatHappened, l10n.problemCause(code)),
              section(l10n.problemWhatToDo, l10n.problemAction(code)),
              if (facts.isNotEmpty) ...[
                Text(
                  l10n.problemDetails,
                  style: AppText.sectionLabel.copyWith(color: t.textSecondary),
                ),
                const SizedBox(height: 4),
                for (final (label, value) in facts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 140,
                          child: Text(label, style: AppText.label.copyWith(color: t.textSecondary)),
                        ),
                        Expanded(
                          child: Text(value, style: AppText.label.copyWith(color: t.textPrimary)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpace.m),
              ],
              Text(
                l10n.problemTechnical,
                style: AppText.sectionLabel.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SelectableText(
                      technical == null ? code.id : '${code.id}\n$technical',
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
            ],
          ),
        ),
      ),
      actionsOverflowAlignment: OverflowBarAlignment.end,
      actions: [
        TextButton.icon(
          key: AppKeys.diagSave,
          onPressed: () => saveDiagnostics(context, controller),
          icon: const Icon(Icons.save_alt_rounded, size: 18),
          label: Text(l10n.diagSave),
        ),
        if (canFixParameter) ...[
          OutlinedButton(
            key: AppKeys.problemAccept,
            onPressed: () {
              fleet.acceptDeviceValue(host, p);
              Navigator.of(context).pop();
            },
            child: Text(l10n.problemAcceptDevice),
          ),
          if (problem.problem.facts[ProblemFact.requested] != null)
            FilledButton(
              key: AppKeys.problemSetAgain,
              onPressed: () {
                fleet.setParameter(host, p, problem.problem.facts[ProblemFact.requested]!);
                Navigator.of(context).pop();
              },
              child: Text(l10n.problemSetAgain),
            ),
        ],
        if (canRetryDevice)
          FilledButton(
            key: AppKeys.problemRetry,
            onPressed: () {
              fleet?.retry(host);
              Navigator.of(context).pop();
            },
            child: Text(l10n.problemRetry),
          ),
        if (canRetryNetwork)
          FilledButton(
            key: AppKeys.problemRetry,
            onPressed: () {
              controller.retryNetwork();
              Navigator.of(context).pop();
            },
            child: Text(l10n.problemRetry),
          ),
        if (onJump != null && problem.host != null)
          TextButton(
            key: AppKeys.problemShowMe,
            onPressed: () {
              Navigator.of(context).pop();
              onJump!(problem);
            },
            child: Text(l10n.problemShowMe),
          ),
        TextButton(
          key: AppKeys.problemHelpClose,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

/// The facts of a problem as label/value pairs in the user's language.
List<(String, String)> problemFacts(BuildContext context, ActiveProblem p) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final f = p.problem.facts;
  String value(Object? v) => switch (v) {
    null => '–',
    final double d => formatNumber(d, locale, decimals: d == d.roundToDouble() ? 0 : 2),
    final bool b => b ? l10n.factOn : l10n.factOff,
    final List<Object?> l => l.join(', '),
    _ => v.toString(),
  };
  final unit = f[ProblemFact.unit] as String?;
  String withUnit(Object? v) => unit == null ? value(v) : '${value(v)} $unit';
  final min = f[ProblemFact.min];
  final max = f[ProblemFact.max];
  return [
    if (f[ProblemFact.host] != null) (l10n.factIp, value(f[ProblemFact.host])),
    if (f[ProblemFact.parameter] != null) (l10n.factParameter, value(f[ProblemFact.parameter])),
    if (f.containsKey(ProblemFact.requested) && f[ProblemFact.requested] != null)
      (l10n.factRequested, withUnit(f[ProblemFact.requested])),
    if (f.containsKey(ProblemFact.deviceValue))
      (l10n.factDeviceValue, withUnit(f[ProblemFact.deviceValue])),
    if (min != null || max != null) (l10n.factRange, '${withUnit(min)} … ${withUnit(max)}'),
    if (f[ProblemFact.attempts] != null) (l10n.factAttempts, value(f[ProblemFact.attempts])),
    if (f[ProblemFact.firmware] != null) (l10n.factFirmware, value(f[ProblemFact.firmware])),
    if (f[ProblemFact.fields] != null) (l10n.factFields, value(f[ProblemFact.fields])),
    if (f[ProblemFact.slot] != null) (l10n.factSlot, value(f[ProblemFact.slot])),
    if (f[ProblemFact.count] != null) (l10n.factCount, value(f[ProblemFact.count])),
    if (p.code == ProblemCode.muteAllPartial && f[ProblemFact.deviceName] != null)
      (l10n.factAmps, value(f[ProblemFact.deviceName])),
    if (f[ProblemFact.statusCode] != null) (l10n.factStatusCode, value(f[ProblemFact.statusCode])),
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
