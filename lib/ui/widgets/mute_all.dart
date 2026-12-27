import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../screens/channel_workspace_screen.dart' show channelDisplayName, WorkspaceChannel;
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'hold_button.dart';
import 'shell_bars.dart';

/// What "Alle stummschalten" acts on right now (DECISIONS 17).
class MuteAllFacts {
  MuteAllFacts._(this.controller, this.fleet);

  factory MuteAllFacts.of(AppController c) => MuteAllFacts._(c, c.fleet);

  final AppController controller;
  final Fleet? fleet;

  List<FleetDevice> get reachable => fleet?.controllableDevices ?? const [];

  /// Amps of the show that cannot be reached now.
  List<FleetDevice> get unreachable => [
    for (final d in fleet?.devices ?? const <FleetDevice>[])
      if (!d.controllable) d,
  ];

  /// Outputs made loud again one by one while all is muted.
  int get loudAgain {
    var n = 0;
    for (final d in reachable) {
      for (var ch = 0; ch < 4; ch++) {
        if (d.outputMuted(ch) == false &&
            d.stateOf(DeviceParameter.mute(ch, ChannelIo.output)) != ParameterSyncState.sending) {
          n++;
        }
      }
    }
    return n;
  }

  bool get offlineMode => controller.mode == AppMode.offline;

  /// Muted by "Alle stummschalten" (snapshot known).
  bool get active => !offlineMode && (fleet?.muteAllActive ?? false);

  /// Every output muted, but not by "Alle stummschalten": the state from
  /// before is not known.
  bool get mutedUnknown => !offlineMode && !active && (fleet?.allOutputsMuted ?? false);

  /// The red bar shows.
  bool get barShown => active || mutedUnknown;

  List<FleetDevice> get unconfirmed {
    final hosts = fleet?.muteUnconfirmed ?? const <String>{};
    return [
      for (final d in fleet?.devices ?? const <FleetDevice>[])
        if (hosts.contains(d.host)) d,
    ];
  }

  /// Outputs that restoring makes loud, per amp, and those that stay
  /// muted (muted before).
  ({int outputs, int amps, List<String> stay}) restorePlan(BuildContext context) {
    final snap = fleet?.muteSnapshot ?? const <String, List<bool>>{};
    var outputs = 0;
    var amps = 0;
    final stay = <String>[];
    for (final d in reachable) {
      final before = snap[d.host];
      if (before == null) continue;
      final loud = before.where((m) => !m).length;
      outputs += loud;
      if (loud > 0) amps++;
      for (var ch = 0; ch < before.length; ch++) {
        if (before[ch]) {
          stay.add(
            '${d.displayName} · ${channelDisplayName(context, d, WorkspaceChannel.output(ch))}',
          );
        }
      }
    }
    return (outputs: outputs, amps: amps, stay: stay);
  }
}

String _hm(BuildContext context, DateTime t) =>
    DateFormat.Hm(Localizations.localeOf(context).toLanguageTag()).format(t.toLocal());

/// "Alle stummschalten" in the top bar (DECISIONS 17): an action, never a
/// state. Hold 1 s; while held a popover says what happens. Works on every
/// lock level (the emergency action), not offline. While all is muted the
/// red bar under the top bar carries the state and the way back, and this
/// button is dimmed.
class MuteAllButton extends StatefulWidget {
  const MuteAllButton({super.key, required this.controller, this.compact = false});
  final AppController controller;
  final bool compact;

  static const Duration hold = Duration(seconds: 1);

  static bool canMute(AppController c) {
    final facts = MuteAllFacts.of(c);
    return !facts.offlineMode && facts.reachable.isNotEmpty && !facts.barShown;
  }

  /// ⇧⌘M (DECISIONS 13: no shortcut changes the sound directly): a dialog
  /// with the same 1 s hold.
  static Future<void> openHoldDialog(BuildContext context, AppController c) async {
    if (!canMute(c)) return;
    final facts = MuteAllFacts.of(c);
    final l10n = context.l10n;
    await showDialog<void>(
      context: context,
      builder: (context) => AppDialog(
        key: AppKeys.muteAllDialog,
        title: Text(l10n.muteAllDialogTitle),
        content: SizedBox(width: 420, child: _MuteHint(facts: facts, withTitle: true)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
          HoldButton(
            key: AppKeys.muteAllDialogHold,
            icon: Icons.volume_off_rounded,
            hold: hold,
            text: l10n.muteAllShort,
            label: l10n.muteAllHold,
            onConfirmed: () {
              Navigator.of(context).pop();
              _runMute(context, c);
            },
          ),
        ],
      ),
    );
  }

  static Future<void> _runMute(BuildContext context, AppController c) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = context.l10n;
    final results = await c.muteAll();
    if (results.isEmpty) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.muteAllNone, key: AppKeys.muteAllResult)));
    }
  }

  @override
  State<MuteAllButton> createState() => _MuteAllButtonState();
}

class _MuteAllButtonState extends State<MuteAllButton> {
  final _hint = OverlayPortalController();
  final _link = LayerLink();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = widget.controller;
    final facts = MuteAllFacts.of(c);
    final enabled = !facts.offlineMode && facts.reachable.isNotEmpty && !facts.barShown;
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _hint,
        overlayChildBuilder: (context) => _Popover(
          link: _link,
          child: _MuteHint(facts: MuteAllFacts.of(c), withTitle: true),
        ),
        child: HoldButton(
          key: AppKeys.muteAll,
          quiet: true,
          icon: Icons.volume_off_rounded,
          hold: MuteAllButton.hold,
          enabled: enabled,
          text: widget.compact ? null : l10n.muteAllShort,
          label: l10n.muteAllHold,
          onHolding: (on) => on ? _hint.show() : _hint.hide(),
          onConfirmed: () => MuteAllButton._runMute(context, c),
        ),
      ),
    );
  }
}

/// The popover under a hold button (right-aligned to it).
class _Popover extends StatelessWidget {
  const _Popover({required this.link, required this.child});
  final LayerLink link;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return CompositedTransformFollower(
      link: link,
      targetAnchor: Alignment.bottomRight,
      followerAnchor: Alignment.topRight,
      offset: const Offset(0, 4),
      child: Align(
        alignment: Alignment.topRight,
        child: IgnorePointer(
          child: Material(
            key: AppKeys.holdPopover,
            color: t.bgElevated,
            elevation: 8,
            shadowColor: t.shadow,
            borderRadius: BorderRadius.circular(AppRadii.tile),
            child: Container(
              width: 460,
              padding: const EdgeInsets.all(AppSpace.l),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.tile),
                border: Border.all(color: t.borderHairline),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text, {this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: color ?? t.textSecondary),
          ),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(text, style: AppText.body.copyWith(color: t.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _MuteHint extends StatelessWidget {
  const _MuteHint({required this.facts, this.withTitle = false});
  final MuteAllFacts facts;
  final bool withTitle;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final reach = facts.reachable;
    final off = facts.unreachable;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (withTitle)
          Text(
            l10n.muteAllHintTitle(reach.length * 4, reach.length),
            style: AppText.cardHeader.copyWith(color: t.textPrimary),
          ),
        _Line(Icons.info_outline, l10n.muteAllHintHold),
        _Line(Icons.info_outline, l10n.muteAllHintMemory),
        if (off.isNotEmpty)
          _Line(
            Icons.radio_button_unchecked,
            l10n.muteAllHintOffline(off.length, off.map((d) => d.displayName).join(', ')),
            color: t.textTertiary,
          ),
        if (off.isNotEmpty) _Line(Icons.info_outline, l10n.muteAllHintReturn),
      ],
    );
  }
}

/// The red state bar under the top bar while all is muted (DECISIONS 17):
/// since when, how many amps confirmed, which are offline, and "2 s
/// halten: Wiederherstellen" with a preview of what gets loud. A partial
/// mute says which amp may still play and offers "Erneut versuchen".
/// Muted another way (state from before unknown): "Alle wieder laut" with
/// a warning. Restoring needs Betrieb or Bearbeiten.
class MuteAllBar extends StatefulWidget {
  const MuteAllBar({super.key, required this.controller});
  final AppController controller;

  @override
  State<MuteAllBar> createState() => _MuteAllBarState();
}

class _MuteAllBarState extends State<MuteAllBar> {
  final _preview = OverlayPortalController();
  final _link = LayerLink();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = widget.controller;
    final facts = MuteAllFacts.of(c);
    if (!facts.barShown) return const SizedBox.shrink();
    final known = facts.active;
    final unconfirmed = facts.unconfirmed;
    final reach = facts.reachable;
    final off = facts.unreachable;
    final since = c.muteAllSince;
    final String title;
    final String text;
    if (known && unconfirmed.isNotEmpty) {
      title = l10n.muteBarPartialTitle;
      text = l10n.muteBarPartial(
        unconfirmed.length,
        unconfirmed.map((d) => d.displayName).join(', '),
      );
    } else if (known) {
      final ok = reach.where((d) => !unconfirmed.contains(d)).length;
      title = l10n.muteBarTitle;
      text = [
        if (since != null) l10n.muteBarSince(_hm(context, since)),
        l10n.muteBarConfirmed(ok, reach.length),
        if (facts.loudAgain case final n when n > 0) l10n.muteBarLoud(n),
        if (off.isNotEmpty) l10n.muteBarOffline(off.map((d) => d.displayName).join(', ')),
      ].join(' · ');
    } else {
      title = l10n.muteBarTitle;
      text = l10n.muteBarUnknown;
    }
    final canRestore = !c.operateLocked;
    final hold = CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _preview,
        overlayChildBuilder: (context) => _Popover(
          link: _link,
          child: known ? _RestorePreview(controller: c) : _UnmutePreview(facts: facts),
        ),
        child: HoldButton(
          key: AppKeys.unmuteAll,
          icon: Icons.volume_up_rounded,
          hold: const Duration(seconds: 2),
          onAlert: true,
          enabled: canRestore,
          text: known ? l10n.unmuteRestoreHold : l10n.unmuteAllHold,
          label: known ? l10n.unmuteRestoreHold : l10n.unmuteAllHold,
          onHolding: (on) => on ? _preview.show() : _preview.hide(),
          onConfirmed: () => _restoreMutes(context, c, known: known),
        ),
      ),
    );
    return ShellBar(
      key: AppKeys.muteAllBar,
      tone: ShellBarTone.alert,
      icon: unconfirmed.isNotEmpty ? Icons.error : Icons.volume_off_rounded,
      title: title,
      text: text,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (known && unconfirmed.isNotEmpty) ...[
            TextButton(
              key: AppKeys.muteAllRetry,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              // Muting again is safer: no hold.
              onPressed: c.muteAll,
              child: Text(l10n.muteBarRetry),
            ),
            const SizedBox(width: AppSpace.s),
          ],
          hold,
        ],
      ),
    );
  }
}

class _RestorePreview extends StatelessWidget {
  const _RestorePreview({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final plan = MuteAllFacts.of(controller).restorePlan(context);
    final since = controller.muteAllSince;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.restorePreviewTitle(since == null ? '–' : _hm(context, since)),
          style: AppText.cardHeader.copyWith(color: t.textPrimary),
        ),
        _Line(
          Icons.warning_amber_rounded,
          l10n.restorePreviewLoud(plan.outputs, plan.amps),
          color: t.deviating,
        ),
        if (plan.stay.isNotEmpty)
          _Line(
            Icons.volume_off_rounded,
            l10n.restorePreviewStay(plan.stay.join(', ')),
            color: t.mute,
          ),
        _Line(Icons.info_outline, l10n.restorePreviewKept),
      ],
    );
  }
}

class _UnmutePreview extends StatelessWidget {
  const _UnmutePreview({required this.facts});
  final MuteAllFacts facts;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final n = facts.reachable.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.unmuteAllPreviewTitle(n * 4, n),
          style: AppText.cardHeader.copyWith(color: t.textPrimary),
        ),
        _Line(Icons.warning_amber_rounded, l10n.unmuteAllPreviewWarn, color: t.deviating),
        _Line(Icons.info_outline, l10n.restorePreviewKept),
      ],
    );
  }
}

Future<void> _restoreMutes(BuildContext context, AppController c, {required bool known}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  final results = known ? await c.restoreMutes() : await c.muteAll(muted: false);
  if (results.isEmpty) return;
  final ok = results.where((r) => r.ok).length;
  final failed = [
    for (final r in results)
      if (!r.ok) r.device.displayName,
  ];
  final head = l10n.unmuteAllResult(ok, results.length);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          failed.isEmpty ? head : '$head. ${l10n.muteAllFailed(failed.join(', '))}',
          key: AppKeys.muteAllResult,
        ),
      ),
    );
}

/// "Stummschaltung wiederherstellen …" of the menu: what gets loud, with
/// the same 2 s hold as the red bar.
Future<void> openRestoreMutesDialog(BuildContext context, AppController c) async {
  final l10n = context.l10n;
  await showDialog<void>(
    context: context,
    builder: (dialog) => AppDialog(
      key: AppKeys.restoreMutesDialog,
      title: Text(l10n.restoreMutesTitle),
      content: SizedBox(width: 420, child: _RestorePreview(controller: c)),
      actions: [
        TextButton(onPressed: () => Navigator.of(dialog).pop(), child: Text(l10n.cancel)),
        HoldButton(
          key: AppKeys.restoreMutesHold,
          icon: Icons.volume_up_rounded,
          hold: const Duration(seconds: 2),
          text: l10n.unmuteRestoreHold,
          label: l10n.unmuteRestoreHold,
          onConfirmed: () {
            Navigator.of(dialog).pop();
            _restoreMutes(context, c, known: true);
          },
        ),
      ],
    ),
  );
}
