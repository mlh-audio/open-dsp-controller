import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/event_log.dart' show LogBlock, LogSubject;
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../log_texts.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'choice_segments.dart';
import 'hold_button.dart';
import 'problems.dart' show SendDanger, sendDanger;
import 'state_badges.dart';

/// `Open show file …`: the file dialog, then a message when the file could
/// not be read.
Future<void> openShowFileWithMessage(BuildContext context, AppController c) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final r = await c.openShowFile();
  if (!context.mounted) return;
  final text = showFileOpenMessage(context, r);
  if (text != null) {
    messenger?.showSnackBar(SnackBar(content: Text(text, key: AppKeys.showFileMessage)));
  }
}

/// What to tell the user after opening (or finding) a show file; null when
/// it worked or was cancelled.
String? showFileOpenMessage(BuildContext context, ShowFileOpen r) {
  final l10n = context.l10n;
  return switch (r) {
    ShowFileOpen.invalid => l10n.showFileInvalid,
    ShowFileOpen.newer => l10n.showFileNewer,
    ShowFileOpen.opened || ShowFileOpen.cancelled => null,
  };
}

/// `Save show file …`: the save dialog, then where it went.
Future<void> saveShowFileWithMessage(BuildContext context, AppController c) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final where = await c.saveShowFile();
  if (where != null) {
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.showFileSaved(where), key: AppKeys.showFileMessage)),
    );
  }
}

/// "Speichern" (⌘S): the show is saved by itself every 30 s; this saves
/// now and says so. A failed save is in the problem list.
Future<void> saveShowNow(BuildContext context, AppController c) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  await c.saveShow();
  if (c.show?.dirty ?? true) return;
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.showAllSaved, key: AppKeys.showFileMessage),
        duration: const Duration(seconds: 2),
      ),
    );
}

/// "Anderen Amp zuordnen …": picks the device that plays the show's amp
/// from now on; nothing is sent.
Future<void> assignAmpWithDialog(BuildContext context, AppController c, String ampId) async {
  final amp = c.show?.show.ampOrNull(ampId);
  if (amp == null) return;
  final l10n = context.l10n;
  final t = AppTokens.of(context);
  final candidates = c.showSync.candidates(ampId);
  final host = await showDialog<String>(
    context: context,
    builder: (context) => AppDialog(
      key: AppKeys.syncAssignDialog,
      title: Text(l10n.syncAssignTitle(amp.label)),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.syncAssignIntro(amp.label),
              style: AppText.body.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: AppSpace.m),
            if (candidates.isEmpty)
              Text(l10n.syncAssignNone, style: AppText.body.copyWith(color: t.textSecondary)),
            for (final d in candidates)
              ListTile(
                key: AppKeys.syncAssignTo(d.host),
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(d.label ?? d.info?.name ?? d.host),
                subtitle: Text(d.host == amp.host ? '${d.host} · ${l10n.syncAssignHere}' : d.host),
                onTap: () => Navigator.of(context).pop(d.host),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel))],
    ),
  );
  if (host != null) c.assignShowAmp(ampId, host);
}

/// "Show und Amps unterscheiden sich" (design v4 12, mockups mac_56,
/// mac_56b/c, ipad_46): one card per amp of the show with the choice "An
/// Amp senden" / "Vom Amp übernehmen" and the differing values, matching
/// amps "passt zur Show", another device at the IP "Anderen Amp zuordnen
/// …". One button applies every choice: a red 2 s hold when sending
/// lowers a protection, a 2 s hold when anything is sent, a normal button
/// when the show only takes. "Später" sends nothing (the bar reminds).
/// Afterwards the result per amp.
class ShowSyncDialog extends StatefulWidget {
  const ShowSyncDialog({super.key, required this.controller});

  final AppController controller;

  static Future<void> open(BuildContext context, AppController c) async {
    c.showSync.markAsked();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ShowSyncDialog(controller: c),
    );
    c.showSync.clearResults();
  }

  @override
  State<ShowSyncDialog> createState() => _ShowSyncDialogState();
}

/// One differing value, ready to show.
typedef _Row = ({String what, String show, String amp, SendDanger? danger, String? channel});

class _ShowSyncDialogState extends State<ShowSyncDialog> {
  final Set<String> _expanded = {};

  AppController get _c => widget.controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_c, _c.showSync]),
      builder: (context, _) {
        final sync = _c.showSync;
        return sync.results.isNotEmpty && !sync.sending ? _result(context) : _choices(context);
      },
    );
  }

  // ------------------------------------------------------------ choices

  Widget _choices(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final sync = _c.showSync;
    final texts = LogTexts.of(context, fleet: _c.fleet);
    final all = sync.all;
    final open = [
      for (final p in all)
        if (p.needsChoice) p,
    ];
    final send = [
      for (final p in open)
        if (sync.choiceOf(p.amp.id) == SyncChoice.send) p,
    ];
    final take = open.length - send.length;
    final dangers = <String>[
      for (final p in send)
        for (final r in _rows(context, texts, p))
          if (r.danger != null) _dangerText(context, r),
    ];
    final locked = _c.uiLocked;
    final busy = sync.sending;
    final summary = [
      if (send.isNotEmpty) l10n.syncSummarySend(send.length),
      if (take > 0) l10n.syncSummaryTake(take),
    ].join(' · ');

    final Widget main;
    if (open.isEmpty) {
      main = FilledButton(
        key: AppKeys.syncClose,
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.syncDone),
      );
    } else if (send.isEmpty) {
      // Only taking: no sound change, a normal button.
      main = FilledButton(
        key: AppKeys.syncApply,
        onPressed: locked || busy ? null : _apply,
        child: Text(l10n.syncApply(summary)),
      );
    } else {
      main = HoldButton(
        key: AppKeys.syncApply,
        icon: Icons.touch_app_outlined,
        label: l10n.syncApplyHold(summary),
        text: l10n.syncApplyHold(summary),
        level: dangers.isEmpty ? HoldLevel.confirm : HoldLevel.danger,
        hold: const Duration(seconds: 2),
        enabled: !locked && !busy,
        onConfirmed: _apply,
      );
    }
    final later = TextButton(
      key: AppKeys.syncLater,
      onPressed: busy ? null : () => Navigator.of(context).pop(),
      child: Text(open.isEmpty ? l10n.close : l10n.syncLater),
    );
    final windows = Theme.of(context).platform == TargetPlatform.windows;
    final small = AppText.label.copyWith(color: t.textSecondary);

    return AppDialog(
      key: AppKeys.syncDialog,
      title: Text(l10n.syncTitle),
      content: SizedBox(
        width: _width(context, touch ? 760 : 680),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.syncIntro, style: AppText.body.copyWith(color: t.textSecondary)),
              const SizedBox(height: AppSpace.m),
              for (final p in all) _card(context, texts, p),
              if (send.isNotEmpty) ...[
                const SizedBox(height: AppSpace.xs),
                _note(context, StatusLevel.info, l10n.syncSendInfo),
              ],
            ],
          ),
        ),
      ),
      actions: [
        SizedBox(
          width: _width(context, touch ? 760 : 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: windows ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Row(
                children: windows
                    ? [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: IntrinsicWidth(child: main),
                          ),
                        ),
                        const SizedBox(width: AppSpace.m),
                        later,
                      ]
                    : [
                        later,
                        const SizedBox(width: AppSpace.m),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: IntrinsicWidth(child: main),
                          ),
                        ),
                      ],
              ),
              if (dangers.isNotEmpty) ...[
                const SizedBox(height: AppSpace.xs),
                Text(l10n.syncHoldNoteDanger, key: AppKeys.syncHoldNote, style: small),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// [preferred], or less in a narrow window.
  static double _width(BuildContext context, double preferred) {
    final w = MediaQuery.sizeOf(context).width - 2 * 64;
    return w < preferred ? w : preferred;
  }

  void _apply() => unawaited(_c.applyShowSync());

  Widget _card(BuildContext context, LogTexts texts, ShowAmpSync p) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final sync = _c.showSync;
    final id = p.amp.id;
    final busy = sync.isSending(id);
    final choice = sync.choiceOf(id);
    final name = AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600);
    final meta = AppText.label.copyWith(color: t.textTertiary);
    final host = p.host ?? '–';

    Widget? trailing;
    String metaText = host;
    final notes = <Widget>[];
    var rows = const <_Row>[];
    if (busy) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
          ),
          const SizedBox(width: AppSpace.s),
          Text(l10n.syncSending, style: AppText.label.copyWith(color: t.textSecondary)),
        ],
      );
    } else if (p.needsChoice) {
      trailing = ChoiceSegments<SyncChoice>(
        key: AppKeys.syncChoice(id),
        label: p.amp.label,
        segments: [
          ChoiceSegment(SyncChoice.send, l10n.syncSend, key: AppKeys.syncSend(id)),
          ChoiceSegment(SyncChoice.take, l10n.syncTake, key: AppKeys.syncTake(id)),
        ],
        value: choice,
        onChanged: _c.uiLocked ? null : (c) => sync.choose(id, c),
      );
    } else if (p.matches) {
      metaText = '$host · ${l10n.syncMatches}';
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusIcon(statusLook(StatusLevel.ok, t), size: 12),
          const SizedBox(width: AppSpace.xs + 2),
          Text(l10n.syncNothingToDo, style: AppText.label.copyWith(color: t.textSecondary)),
        ],
      );
    } else if (p.link == ShowAmpLink.otherDevice) {
      trailing = OutlinedButton(
        key: AppKeys.syncAssign(id),
        onPressed: _c.uiLocked ? null : () => assignAmpWithDialog(context, _c, p.amp.id),
        child: Text(l10n.syncAssign),
      );
      notes.add(_note(context, StatusLevel.warning, l10n.syncOtherDeviceNote(p.amp.label)));
    } else if (p.link == ShowAmpLink.notFound) {
      notes.add(_note(context, StatusLevel.info, l10n.syncNotFoundNote(p.amp.label)));
    } else if (p.link == ShowAmpLink.mismatch) {
      notes.add(_note(context, StatusLevel.warning, l10n.syncMismatchNote(p.amp.label)));
    }

    if (p.needsChoice) {
      rows = _rows(context, texts, p);
      if (choice == SyncChoice.send) {
        for (final r in rows) {
          if (r.danger != null) {
            notes.add(_note(context, StatusLevel.error, _dangerText(context, r)));
          }
        }
      } else {
        notes.add(_note(context, StatusLevel.info, l10n.syncTakeNote));
      }
    }
    final expanded = _expanded.contains(id);
    final shown = expanded ? rows : rows.take(3).toList();
    final others = (p.differences ?? 0) - rows.length;
    final head = AppText.sectionLabel.copyWith(color: t.textTertiary);
    final col = touch ? 120.0 : 100.0;
    final arrow = touch ? 30.0 : 24.0;

    return Container(
      key: AppKeys.syncRow(id),
      margin: const EdgeInsets.only(bottom: AppSpace.s),
      padding: EdgeInsets.fromLTRB(14, touch ? 12 : 10, 14, touch ? 12 : 10),
      decoration: BoxDecoration(
        color: t.bgWell,
        borderRadius: BorderRadius.circular(AppRadii.control + 2),
        border: Border.all(color: t.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(p.amp.label, style: name, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: Text(metaText, style: meta, overflow: TextOverflow.ellipsis),
              ),
              ?trailing,
            ],
          ),
          if (shown.isNotEmpty) ...[
            SizedBox(height: touch ? 10 : 8),
            Row(
              children: [
                const Expanded(child: SizedBox()),
                SizedBox(
                  width: col,
                  child: Text(l10n.syncColShow, style: head),
                ),
                SizedBox(width: arrow),
                SizedBox(
                  width: col,
                  child: Text(l10n.syncColAmp, style: head),
                ),
              ],
            ),
            for (final r in shown) _diffRow(context, r, choice, col, arrow),
            if (expanded && others > 0)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  l10n.syncOtherValues(others),
                  style: AppText.label.copyWith(color: t.textSecondary),
                ),
              ),
            if (rows.length > 3 || (others > 0 && !expanded))
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: AppKeys.syncShowAll(id),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 24),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () =>
                      setState(() => expanded ? _expanded.remove(id) : _expanded.add(id)),
                  child: Text(
                    expanded ? l10n.syncShowLess : l10n.syncShowAll(p.differences ?? rows.length),
                  ),
                ),
              ),
          ],
          for (final n in notes) ...[SizedBox(height: touch ? 8 : 6), n],
        ],
      ),
    );
  }

  Widget _diffRow(BuildContext context, _Row r, SyncChoice choice, double col, double arrow) {
    final t = AppTokens.of(context);
    final touch = TouchLayout.of(context);
    final send = choice == SyncChoice.send;
    TextStyle style(bool active, {bool danger = false}) => AppText.body.copyWith(
      color: active ? (danger ? t.error : t.textPrimary) : t.textSecondary,
      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return SizedBox(
      height: touch ? 30 : 22,
      child: Row(
        children: [
          if (r.danger != null && send) ...[
            StatusIcon(statusLook(StatusLevel.error, t), size: 13),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              r.what,
              style: AppText.body.copyWith(color: t.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: col,
            child: Text(
              r.show,
              style: style(send, danger: r.danger != null),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: arrow,
            child: Icon(
              send ? Icons.arrow_forward : Icons.arrow_back,
              size: 14,
              color: t.textTertiary,
            ),
          ),
          SizedBox(
            width: col,
            child: Text(r.amp, style: style(!send), overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _note(BuildContext context, StatusLevel level, String text) {
    final t = AppTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: StatusIcon(statusLook(level, t), size: 13),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: AppText.label.copyWith(
              color: level == StatusLevel.error ? t.textPrimary : t.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  String _dangerText(BuildContext context, _Row r) {
    final l10n = context.l10n;
    final ch = r.channel ?? r.what;
    return switch (r.danger!) {
      SendDanger.limiterRaise => l10n.syncDangerRaise(ch),
      SendDanger.limiterOff => l10n.syncDangerLimiterOff(ch),
      SendDanger.bypass => l10n.syncDangerBypass(ch),
      SendDanger.highPassOff => l10n.syncDangerHpOff(ch),
      SendDanger.outputMode => l10n.syncDangerOutputMode(ch),
    };
  }

  /// The differing values of [p] in user words: protections first, then
  /// in parameter order; FIR per output.
  List<_Row> _rows(BuildContext context, LogTexts texts, ShowAmpSync p) {
    final l10n = context.l10n;
    final host = p.host;
    String? channel(int? ch, ChannelIo? io) =>
        ch == null || io == null ? null : texts.subject(LogSubject(channel: ch, io: io), host);
    final rows = <_Row>[];
    for (final d in p.values) {
      final param = d.parameter;
      final block = LogBlock.of(param);
      var what =
          texts.subject(LogSubject(channel: param.channel, io: param.io, block: block), host) ??
          texts.blockLabel(block);
      if (param.kind == ParameterKind.filterBand) {
        final slot = param.index ?? 0;
        what =
            '$what ${slot == highPassSlot
                ? 'HP'
                : slot == lowPassSlot
                ? 'LP'
                : '$slot'}';
      }
      rows.add((
        what: what,
        show: _value(context, texts, param, d.showValue),
        amp: _value(context, texts, param, d.deviceValue),
        danger: sendDanger(param, d.showValue, d.deviceValue),
        channel: channel(param.channel, param.io),
      ));
    }
    rows.sort((a, b) => (a.danger == null ? 1 : 0) - (b.danger == null ? 1 : 0));
    final device = host == null ? null : _c.fleet?.device(host);
    final firs = p.amp.firs;
    for (final ch in p.firChannels) {
      final name = channel(ch, ChannelIo.output) ?? l10n.channel(ChannelIo.output, ch);
      rows.add((
        what: '$name · ${texts.blockLabel(LogBlock.fir)}',
        show: _fir(context, firs?[ch]),
        amp: _fir(context, device?.firs[ch]?.filter, other: firs?[ch]),
        danger: null,
        channel: name,
      ));
    }
    return rows;
  }

  String _fir(BuildContext context, FirFilter? f, {FirFilter? other}) {
    final l10n = context.l10n;
    if (f == null) return '–';
    if (f.isUnitImpulse) return l10n.syncFirNone;
    final name = f.name.trim();
    if (name.isEmpty || name == other?.name.trim()) return l10n.syncFirOther;
    return name;
  }

  String _value(BuildContext context, LogTexts texts, DeviceParameter param, Object? v) {
    final l10n = context.l10n;
    if (v is FilterBand) {
      if (!v.enabled) return l10n.syncOff;
      final locale = Localizations.localeOf(context).toLanguageTag();
      final hz = v.freqHz >= 1000
          ? '${formatNumber(v.freqHz / 1000, locale, decimals: 2)} kHz'
          : '${formatNumber(v.freqHz, locale, decimals: 0)} Hz';
      final peq = param.index != highPassSlot && param.index != lowPassSlot;
      return peq ? '$hz ${formatNumber(v.gainDb, locale)} dB' : hz;
    }
    return texts.value(param.kind, v) ?? l10n.syncChanged;
  }

  // ------------------------------------------------------------- result

  Widget _result(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final results = _c.showSync.results;
    final allOk = results.every((r) => r.result != SyncOutcome.failed);
    Widget line(ShowSendResult r) {
      final (level, text) = switch (r.result) {
        // Firmware 1.18 cannot read back a peak limiter after an import:
        // say so instead of claiming it was checked.
        SyncOutcome.sent when r.peakUnverified.isNotEmpty => (
          StatusLevel.unverified,
          '${l10n.syncResultSent(r.values)} · ${l10n.problemLimPeakUnverifiedTitle}',
        ),
        SyncOutcome.sent => (StatusLevel.ok, l10n.syncResultSent(r.values)),
        SyncOutcome.failed => (StatusLevel.warning, l10n.syncResultNotAll(r.remaining)),
        SyncOutcome.taken => (StatusLevel.ok, l10n.syncResultTaken),
        SyncOutcome.matched => (StatusLevel.ok, l10n.syncResultMatched),
        SyncOutcome.unassigned => (StatusLevel.warning, l10n.syncResultUnassigned),
      };
      final p = _c.show?.show.ampOrNull(r.ampId);
      final canAssign =
          r.result == SyncOutcome.unassigned &&
          p != null &&
          _c.showSync.of(p).link == ShowAmpLink.otherDevice;
      return SizedBox(
        key: AppKeys.syncResult(r.ampId),
        height: 32,
        child: Row(
          children: [
            StatusIcon(statusLook(level, t), size: 14),
            const SizedBox(width: AppSpace.s),
            SizedBox(
              width: 120,
              child: Text(
                r.label,
                style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: AppText.body.copyWith(color: t.textSecondary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (canAssign)
              OutlinedButton(
                key: AppKeys.syncAssign(r.ampId),
                onPressed: () {
                  _c.showSync.clearResults();
                  unawaited(assignAmpWithDialog(context, _c, r.ampId));
                },
                child: Text(l10n.syncAssignShort),
              ),
          ],
        ),
      );
    }

    return AppDialog(
      key: AppKeys.syncDialog,
      title: Text(allOk ? l10n.syncDoneTitle : l10n.syncDoneTitlePartial, key: AppKeys.syncAllDone),
      content: SizedBox(
        width: _width(context, 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final r in results) line(r)],
        ),
      ),
      actions: [
        FilledButton(
          key: AppKeys.syncClose,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.syncDone),
        ),
      ],
    );
  }
}
