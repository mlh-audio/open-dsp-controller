import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../screens/channel_workspace_screen.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';

/// `Copy channel` and `Paste` next to the channel selector (addendum 4.3
/// and 10): copies EQ, crossover, delay, polarity, gate and limiters of one
/// channel and pastes them into one or more channels of any Amp, with a
/// preview of the changes.
class ChannelCopyButtons extends StatelessWidget {
  const ChannelCopyButtons({
    super.key,
    required this.controller,
    required this.device,
    required this.channel,
  });

  final AppController controller;
  final FleetDevice device;
  final WorkspaceChannel channel;

  @override
  Widget build(BuildContext context) {
    final clip = controller.clipboard;
    return ListenableBuilder(
      listenable: clip,
      builder: (context, _) {
        final l10n = context.l10n;
        final copy = clip.copy;
        final canPaste =
            copy != null &&
            copy.io == channel.io &&
            !controller.uiLocked &&
            controller.fleet != null;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ToolChip(
              key: AppKeys.channelCopy,
              label: l10n.channelCopy,
              tooltip: l10n.channelCopyTip,
              icon: Icons.copy_outlined,
              onTap: () => copyChannelValues(context, controller, device, channel),
            ),
            if (copy != null && copy.io == channel.io) ...[
              const SizedBox(width: AppSpace.s),
              ToolChip(
                key: AppKeys.channelPaste,
                label: l10n.channelPaste,
                tooltip: l10n.channelPasteTip(copy.source),
                icon: Icons.content_paste_outlined,
                onTap: canPaste
                    ? () => pasteChannelValues(context, controller, device, channel)
                    : null,
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Copies the values of [channel] (button, menu ⌥⌘C).
void copyChannelValues(
  BuildContext context,
  AppController controller,
  FleetDevice device,
  WorkspaceChannel channel,
) {
  final l10n = context.l10n;
  final source = '${device.displayName} · ${channelDisplayName(context, device, channel)}';
  final ok = controller.clipboard.copyFrom(device, channel.io, channel.index, source);
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text(ok ? l10n.channelCopied(source) : l10n.channelCopyUnknown),
      duration: const Duration(seconds: 2),
    ),
  );
}

/// Pastes the copied values after the preview dialog (button, menu ⌥⌘V).
Future<void> pasteChannelValues(
  BuildContext context,
  AppController controller,
  FleetDevice device,
  WorkspaceChannel channel,
) async {
  final fleet = controller.fleet;
  final copy = controller.clipboard.copy;
  if (fleet == null || copy == null) return;
  final plans = await showDialog<List<ChannelPastePlan>>(
    context: context,
    builder: (_) => ChannelPasteDialog(
      controller: controller,
      fleet: fleet,
      copy: copy,
      initialTarget: (host: device.host, io: channel.io, channel: channel.index),
    ),
  );
  if (plans == null || plans.isEmpty || !context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  final failed = <String>[];
  final results = await ChannelClipboard.paste(fleet, plans);
  for (final (i, p) in plans.indexed) {
    final r = results[i];
    if (r != null && !r.ok) {
      final d = fleet.device(p.host);
      failed.add('${d?.displayName ?? p.host} · ${l10n.channel(copy.io, p.channel)}');
    }
  }
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        failed.isEmpty
            ? l10n.channelPasteDone(plans.length)
            : l10n.channelPasteFailed(failed.join(', ')),
      ),
      duration: const Duration(seconds: 3),
    ),
  );
}

/// Paste dialog: what (sections), into which channels (every Amp of the
/// show, same direction), and the changes per channel. Returns the plans
/// to send, or null.
class ChannelPasteDialog extends StatefulWidget {
  const ChannelPasteDialog({
    super.key,
    required this.controller,
    required this.fleet,
    required this.copy,
    required this.initialTarget,
  });

  final AppController controller;
  final Fleet fleet;
  final ChannelCopy copy;
  final GroupChannel initialTarget;

  @override
  State<ChannelPasteDialog> createState() => _ChannelPasteDialogState();
}

class _ChannelPasteDialogState extends State<ChannelPasteDialog> {
  late Set<ChannelSection> _sections = ChannelSection.defaults(widget.copy.io);
  late final Set<GroupChannel> _targets = {
    if (!_isSource(widget.initialTarget)) widget.initialTarget,
  };

  bool _isSource(GroupChannel c) =>
      c.host == widget.copy.host && c.io == widget.copy.io && c.channel == widget.copy.channel;

  Set<int> _reserved(GroupChannel c) {
    final groups = widget.controller.groups;
    final g = c.io == ChannelIo.output ? groups.groupOf(c) : null;
    final m = groups.memberOf(c);
    if (g == null || m == null) return const {};
    return {
      for (final s in g.peqSlots)
        if (g.owns(m, s)) s,
    };
  }

  List<ChannelPastePlan> _plans() {
    final clip = widget.controller.clipboard;
    final out = <ChannelPastePlan>[];
    for (final c in _targets) {
      final d = widget.fleet.device(c.host);
      if (d == null || !d.controllable) continue;
      final lock = c.io == ChannelIo.output
          ? widget.controller.speakerPresets.lockOf(c.host, c.channel)
          : null;
      out.add(
        clip.plan(
          d,
          c.channel,
          _sections,
          reservedSlots: _reserved(c),
          lockedSlots: lock?.slots ?? const {},
          limiterLocked: lock?.limiter ?? false,
        ),
      );
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final io = widget.copy.io;
    final plans = _plans();
    final sending = plans.where((p) => !p.isEmpty).toList();
    final amps = widget.fleet.devices.where((d) => d.parameters != null).toList();

    String sectionLabel(ChannelSection s) => switch (s) {
      ChannelSection.eq => l10n.channelPasteSectionEq,
      ChannelSection.level => l10n.channelPasteSectionLevel,
      ChannelSection.delay => l10n.channelPasteSectionDelay,
      ChannelSection.polarity => l10n.channelPasteSectionPolarity,
      ChannelSection.noiseGate => l10n.channelPasteSectionNoiseGate,
      ChannelSection.limiters => l10n.channelPasteSectionLimiters,
    };

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.m, bottom: AppSpace.xs),
      child: Text(text, style: AppText.label.copyWith(color: t.textTertiary, letterSpacing: 0.8)),
    );

    return AppDialog(
      key: AppKeys.channelPasteDialog,
      title: Text(l10n.channelPasteTitle(widget.copy.source)),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading(l10n.channelPasteWhat),
              Wrap(
                spacing: AppSpace.s,
                runSpacing: AppSpace.xs,
                children: [
                  for (final s in ChannelSection.of(io))
                    FilterChip(
                      key: AppKeys.channelPasteSection(s.name),
                      label: Text(sectionLabel(s)),
                      selected: _sections.contains(s),
                      checkmarkColor: t.textPrimary,
                      onSelected: (on) => setState(() {
                        _sections = {..._sections};
                        on ? _sections.add(s) : _sections.remove(s);
                      }),
                    ),
                ],
              ),
              heading(l10n.channelPasteWhere),
              for (final d in amps)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.xs),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 140,
                        child: Text(
                          d.displayName,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body.copyWith(color: t.textSecondary),
                        ),
                      ),
                      Expanded(
                        child: Wrap(
                          spacing: AppSpace.xs,
                          runSpacing: AppSpace.xs,
                          children: [
                            for (var ch = 0; ch < PresetV118.channelCount; ch++)
                              _targetChip(context, d, (host: d.host, io: io, channel: ch)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              heading(l10n.channelPastePreview),
              Container(
                key: AppKeys.channelPastePreview,
                padding: const EdgeInsets.all(AppSpace.m),
                decoration: BoxDecoration(
                  color: t.bgElevated,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  border: Border.all(color: t.borderHairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_targets.isEmpty)
                      Text(
                        l10n.channelPasteNoTarget,
                        style: AppText.body.copyWith(color: t.textSecondary),
                      )
                    else if (sending.isEmpty)
                      Text(
                        l10n.channelPasteNothing,
                        style: AppText.body.copyWith(color: t.textSecondary),
                      ),
                    for (final p in plans) ..._previewOf(context, p, sectionLabel),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s),
              Text(l10n.channelPasteHint, style: AppText.label.copyWith(color: t.textTertiary)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.channelPasteCancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: AppKeys.channelPasteConfirm,
          onPressed: sending.isEmpty ? null : () => Navigator.of(context).pop(sending),
          child: Text(l10n.channelPasteConfirm(sending.length)),
        ),
      ],
    );
  }

  Widget _targetChip(BuildContext context, FleetDevice d, GroupChannel c) {
    final ref = WorkspaceChannel(c.io, c.channel);
    final number = context.l10n.channel(c.io, c.channel);
    final name = channelDisplayName(context, d, ref);
    final source = _isSource(c);
    final on = _targets.contains(c);
    return Tooltip(
      message: name == number ? number : '$number · $name',
      child: FilterChip(
        key: AppKeys.channelPasteTarget(d.host, ref.id),
        label: Text(number),
        selected: on,
        checkmarkColor: AppTokens.of(context).textPrimary,
        onSelected: source || !d.controllable
            ? null
            : (v) => setState(() => v ? _targets.add(c) : _targets.remove(c)),
      ),
    );
  }

  List<Widget> _previewOf(
    BuildContext context,
    ChannelPastePlan p,
    String Function(ChannelSection) sectionLabel,
  ) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final d = widget.fleet.device(p.host);
    final where =
        '${d?.displayName ?? p.host} · '
        '${d == null ? l10n.channel(widget.copy.io, p.channel) : channelDisplayName(context, d, WorkspaceChannel(widget.copy.io, p.channel))}';
    final bySection = <ChannelSection, List<PasteChange>>{};
    for (final c in p.changes) {
      (bySection[c.section] ??= []).add(c);
    }

    String value(Object? v, DeviceParameter param) => switch (v) {
      null => '–',
      final bool b when param.kind == ParameterKind.polarity =>
        b ? l10n.polarityInverted : l10n.polarityNormal,
      final bool b => b ? l10n.valueOn : l10n.valueOff,
      final num n when param.kind == ParameterKind.delay =>
        '${formatNumber(n.toDouble(), locale, decimals: 2)} ms',
      final num n when param.kind == ParameterKind.volume =>
        '${formatNumber(n.toDouble(), locale)} dB',
      final num n => formatNumber(n.toDouble(), locale),
      _ => '$v',
    };

    final parts = <String>[
      for (final e in bySection.entries)
        if (e.value.length == 1 && e.key != ChannelSection.eq)
          '${sectionLabel(e.key).split(' (').first} ${l10n.channelPasteFromTo(value(e.value.single.from, e.value.single.parameter), value(e.value.single.to, e.value.single.parameter))}'
        else
          '${sectionLabel(e.key).split(' (').first}: ${e.key == ChannelSection.eq ? l10n.channelPasteBands(e.value.length) : l10n.channelPasteCount(e.value.length)}',
    ];
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.xs),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$where  ',
                style: AppText.body.copyWith(color: t.textPrimary, fontWeight: FontWeight.w600),
              ),
              TextSpan(
                text: parts.isEmpty ? l10n.channelPasteNothing : parts.join(' · '),
                style: AppText.body.copyWith(color: t.textSecondary),
              ),
            ],
          ),
        ),
      ),
      if (p.skips.contains(PasteSkip.groupBands))
        Text(l10n.channelPasteGroupBands(where), style: AppText.label.copyWith(color: t.hint)),
      if (p.skips.contains(PasteSkip.presetLocked))
        Text(l10n.presetPasteLocked(where), style: AppText.label.copyWith(color: t.hint)),
      if (p.skips.contains(PasteSkip.notOnPlatform))
        Text(l10n.channelPasteNotOnPlatform(where), style: AppText.label.copyWith(color: t.hint)),
    ];
  }
}

class ToolChip extends StatelessWidget {
  const ToolChip({
    super.key,
    required this.label,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.iconOnly = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  /// Only the icon; [label] moves into the tooltip.
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final chip = Semantics(
      label: label,
      button: true,
      enabled: onTap != null,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Opacity(
          opacity: onTap == null ? 0.5 : 1,
          child: Container(
            height: TouchLayout.of(context) ? 44 : 30,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
            decoration: BoxDecoration(
              color: t.bgSurface,
              borderRadius: BorderRadius.circular(AppRadii.control + 1),
              border: Border.all(color: t.borderHairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: t.textSecondary),
                if (!iconOnly) ...[
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppText.label.copyWith(
                      color: t.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    final tip = tooltip ?? (iconOnly ? label : null);
    return tip == null ? chip : Tooltip(message: tip, child: chip);
  }
}
