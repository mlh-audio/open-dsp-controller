import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';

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

/// The prepared show against the amps after offline work (spec 8.3): per
/// amp the number of differences or why it cannot be sent, `Send to amp`
/// and `Take from amp`, `Send to all`; results per amp. Nothing is sent
/// without a confirmation.
class ShowSyncDialog extends StatelessWidget {
  const ShowSyncDialog({super.key, required this.controller});

  final AppController controller;

  static Future<void> open(BuildContext context, AppController c) => showDialog<void>(
    context: context,
    builder: (context) => ShowSyncDialog(controller: c),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final t = AppTokens.of(context);
        final l10n = context.l10n;
        final sync = controller.showSync;
        final pending = sync.pending;
        final sendable = [
          for (final p in pending)
            if (p.canSend && (p.differences ?? 0) > 0 && !sync.isSending(p.amp.id)) p,
        ];
        final locked = controller.uiLocked;
        return AppDialog(
          key: AppKeys.syncDialog,
          title: Text(l10n.syncTitle),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.syncIntro, style: AppText.body.copyWith(color: t.textSecondary)),
                  const SizedBox(height: AppSpace.m),
                  if (pending.isEmpty)
                    Row(
                      key: AppKeys.syncAllDone,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, size: 18, color: t.ok),
                        const SizedBox(width: AppSpace.s),
                        Expanded(
                          child: Text(
                            l10n.syncAllDone,
                            style: AppText.body.copyWith(color: t.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  for (final p in pending) _row(context, p, locked),
                  for (final r in sync.results)
                    Padding(
                      key: AppKeys.syncResult(r.ampId),
                      padding: const EdgeInsets.only(top: AppSpace.xs),
                      child: Text(
                        r.ok
                            ? l10n.syncResultOk(r.label)
                            : l10n.syncResultFailed(r.label, r.remaining),
                        style: AppText.body.copyWith(color: r.ok ? t.ok : t.deviating),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              key: AppKeys.syncClose,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.close),
            ),
            if (sendable.length > 1)
              FilledButton(
                key: AppKeys.syncSendAll,
                onPressed: locked ? null : () => _confirmSend(context, sendable),
                child: Text(l10n.syncSendAll(sendable.length)),
              ),
          ],
        );
      },
    );
  }

  Widget _row(BuildContext context, ShowAmpSync p, bool locked) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final sync = controller.showSync;
    final busy = sync.isSending(p.amp.id);
    final status = busy
        ? l10n.syncSending
        : switch (p.link) {
            ShowAmpLink.bound => l10n.syncDifferences(p.differences ?? 0),
            ShowAmpLink.notFound => l10n.syncNotFound(p.host ?? '–'),
            ShowAmpLink.otherDevice => l10n.syncOtherDevice,
            ShowAmpLink.mismatch => l10n.syncMismatch,
          };
    return Padding(
      key: AppKeys.syncRow(p.amp.id),
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.amp.label,
                  style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  status,
                  style: AppText.label.copyWith(
                    color: p.canSend || busy ? t.textSecondary : t.deviating,
                  ),
                ),
              ],
            ),
          ),
          if (busy)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
            )
          else if (p.canSend) ...[
            TextButton(
              key: AppKeys.syncTake(p.amp.id),
              onPressed: locked ? null : () => _confirmTake(context, p),
              child: Text(l10n.syncTake),
            ),
            const SizedBox(width: AppSpace.xs),
            FilledButton.tonal(
              key: AppKeys.syncSend(p.amp.id),
              onPressed: locked ? null : () => _confirmSend(context, [p]),
              child: Text(l10n.syncSend),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmSend(BuildContext context, List<ShowAmpSync> amps) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.syncSendTitle),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.syncSendBody),
              const SizedBox(height: AppSpace.m),
              for (final a in amps) Text('· ${l10n.syncSendItem(a.amp.label, a.differences ?? 0)}'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.syncSendConfirm,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(amps.length == 1 ? l10n.syncSend : l10n.syncSendAll(amps.length)),
          ),
        ],
      ),
    );
    if (ok ?? false) unawaited(controller.sendShow([for (final a in amps) a.amp.id]));
  }

  Future<void> _confirmTake(BuildContext context, ShowAmpSync p) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.syncTakeTitle(p.amp.label)),
        content: SizedBox(width: 400, child: Text(l10n.syncTakeBody)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(
            key: AppKeys.syncTakeConfirm,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.syncTake),
          ),
        ],
      ),
    );
    if (ok ?? false) controller.takeShowAmp(p.amp.id);
  }
}
