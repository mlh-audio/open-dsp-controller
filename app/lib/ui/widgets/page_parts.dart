import 'package:material_ui/material_ui.dart';

import '../../core/core.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'state_badges.dart';

/// Building blocks of the design v4 block pages (gate, limiter, output …;
/// mockups mac_41, mac_46, mac_47): a page header with the read-back
/// summary, cards with a title row, labelled rows, notes and messages.

/// `Gate  an · Schwelle −70 dB` above the cards of a block page, with
/// optional actions on the right.
class BlockPageHeader extends StatelessWidget {
  const BlockPageHeader({
    super.key,
    required this.title,
    this.summary,
    this.summaryColor,
    this.unverified,
    this.actions = const [],
  });

  final String title;
  final String? summary;

  /// Summary in another colour (warning: `an · Wirkung nicht geprüft`).
  final Color? summaryColor;

  /// Text of the violet ? after the summary; null: none.
  final String? unverified;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.m),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.m,
        runSpacing: AppSpace.s,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 16),
                ),
              ),
              if (summary != null) ...[
                const SizedBox(width: AppSpace.m),
                Flexible(
                  child: Text(
                    summary!,
                    style: AppText.body.copyWith(color: summaryColor ?? t.textSecondary),
                  ),
                ),
              ],
              if (unverified != null) ...[
                const SizedBox(width: AppSpace.s),
                UnconfirmedMarker(text: unverified),
              ],
            ],
          ),
          if (actions.isNotEmpty)
            Wrap(
              spacing: AppSpace.s,
              runSpacing: AppSpace.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
        ],
      ),
    );
  }
}

/// A card of a block page: title row (with an optional trailing control),
/// hairline, content.
class PageCard extends StatelessWidget {
  const PageCard({
    super.key,
    this.title,
    required this.children,
    this.trailing,
    this.titleExtra,
    this.info,
  });

  /// Null: no title row (the page header right above says it already).
  final String? title;

  /// Explanation behind an `i` after the title.
  final String? info;

  /// Small text after the title (`an`, `aus`).
  final Widget? titleExtra;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.m, AppSpace.m),
              child: Row(
                children: [
                  Semantics(
                    header: true,
                    child: Text(title!, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
                  ),
                  if (info != null) ...[const SizedBox(width: 6), InfoTip(info!)],
                  if (titleExtra != null) ...[const SizedBox(width: AppSpace.s), titleExtra!],
                  // The rest of the row, right-aligned: a trailing Wrap breaks
                  // onto a second line in a narrow window instead of running
                  // off the card.
                  if (trailing == null)
                    const Spacer()
                  else ...[
                    const SizedBox(width: AppSpace.m),
                    Expanded(
                      child: Align(alignment: Alignment.centerRight, child: trailing),
                    ),
                  ],
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: t.borderHairline),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.l, AppSpace.m),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ],
      ),
    );
  }
}

/// A one-sentence note with its status glyph (info `i` or violet `?`).
class PageNote extends StatelessWidget {
  const PageNote(this.text, {super.key, this.level = StatusLevel.info});

  final String text;
  final StatusLevel level;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: StatusIcon(statusLook(level, t), size: 15),
          ),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(text, style: AppText.label.copyWith(color: t.textSecondary)),
          ),
        ],
      ),
    );
  }
}

/// A warning message with one action (sheet ds1, medium size): orange
/// triangle, sentence, button.
class WarnMessage extends StatelessWidget {
  const WarnMessage({super.key, required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.m),
      decoration: BoxDecoration(
        color: t.deviating.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final sentence = Text(text, style: AppText.body.copyWith(color: t.textPrimary));
          // Narrow (side column): the button goes under the sentence.
          final stacked = action != null && box.maxWidth < 460;
          return Row(
            crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              StatusIcon(statusLook(StatusLevel.warning, t), size: 18),
              const SizedBox(width: AppSpace.m),
              Expanded(
                child: stacked
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          sentence,
                          const SizedBox(height: AppSpace.s),
                          action!,
                        ],
                      )
                    : sentence,
              ),
              if (action != null && !stacked) ...[const SizedBox(width: AppSpace.m), action!],
            ],
          );
        },
      ),
    );
  }
}

/// Main column of a block page with a side column (messages, notes) on the
/// right; under each other when the page is narrow or on iPad.
class PageColumns extends StatelessWidget {
  const PageColumns({super.key, required this.main, required this.side});

  final Widget main;
  final List<Widget> side;

  @override
  Widget build(BuildContext context) {
    final sideCol = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: side);
    return LayoutBuilder(
      builder: (context, box) {
        if (side.isEmpty) return main;
        if (TouchLayout.of(context) || box.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              main,
              const SizedBox(height: AppSpace.m),
              sideCol,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: main),
            const SizedBox(width: AppSpace.l),
            Expanded(child: sideCol),
          ],
        );
      },
    );
  }
}

/// The on/off switch of a block page (mockups mac_41, mac_44, mac_45): the
/// read-back value, announced as `name, on, confirmed`.
class PageSwitch extends StatelessWidget {
  const PageSwitch({
    super.key,
    required this.name,
    required this.value,
    required this.state,
    required this.onChanged,
    this.enabled = true,
  });

  final String name;
  final bool? value;
  final ParameterSyncState state;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      label: l10n.toggleSemantics(
        name,
        value == true ? l10n.valueOn : l10n.valueOff,
        l10n.parameterState(state),
      ),
      toggled: value,
      excludeSemantics: true,
      child: Switch(value: value ?? false, onChanged: enabled && value != null ? onChanged : null),
    );
  }
}

/// "vorbereitet, noch nicht gesendet" next to a value changed offline
/// (design v4 11).
class PreparedMark extends StatelessWidget {
  const PreparedMark({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.edit_note_rounded, size: 15, color: t.accent),
        const SizedBox(width: 4),
        Text(context.l10n.fieldPrepared, style: AppText.label.copyWith(color: t.accent)),
      ],
    );
  }
}
