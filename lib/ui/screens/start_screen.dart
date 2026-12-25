import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/app_version.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/show_file_drop.dart';
import '../widgets/show_sync_dialog.dart' show openShowFileWithMessage, showFileOpenMessage;
import '../widgets/show_versions_dialog.dart';
import 'about_screen.dart';
import 'settings_screen.dart';

/// Start screen (design v4 section 1, mockups mac_09*, ipad_07*): "Neue
/// Show …" and "Show-Datei öffnen …", the recently opened shows as a table
/// (row menu: open, rename, duplicate, show in Finder, delete; a show whose
/// file is gone says so and offers "Suchen …"), then the demo show.
/// Settings, version and "Über die App" sit bottom left. Finding amps and
/// the group templates moved: templates into the "Neue Show" dialog, the
/// amp search into the overview.
///
/// Keyboard: arrow keys move the selection, Return opens it. On the desktop
/// a click selects and a double click opens; on iPad a tap opens. Show
/// files dragged into the window open like "Show-Datei öffnen …" (macOS,
/// Windows).
class StartScreen extends StatefulWidget {
  const StartScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  /// The selected row (by show id); null: the newest show.
  String? _selected;
  final FocusNode _focus = FocusNode(debugLabel: 'start');

  AppController get _c => widget.controller;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  ShowEntry? _selectedEntry(List<ShowEntry> shows) {
    if (shows.isEmpty) return null;
    return shows.where((e) => e.id == _selected).firstOrNull ?? shows.first;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final shows = _c.recentShows;
    final current = _selectedEntry(shows);
    if (current == null) return KeyEventResult.ignored;
    final i = shows.indexOf(current);
    if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _selected = shows[(i + 1).clamp(0, shows.length - 1)].id);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() => _selected = shows[(i - 1).clamp(0, shows.length - 1)].id);
      return KeyEventResult.handled;
    }
    if (e is KeyDownEvent &&
        (e.logicalKey == LogicalKeyboardKey.enter ||
            e.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      unawaited(_open(current));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _open(ShowEntry e) => openShowEntry(context, _c, e);

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final shows = _c.recentShows;
    final selected = _selectedEntry(shows);
    final desktop = !touch && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

    final content = ListView(
      padding: EdgeInsets.fromLTRB(AppSpace.xxl, touch ? 96 : 88, AppSpace.xxl, AppSpace.xxl),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.appTitle,
                  style: AppText.displayTitle.copyWith(color: t.textPrimary, fontSize: 26),
                ),
                const SizedBox(height: AppSpace.xxl),
                Wrap(
                  spacing: AppSpace.s,
                  runSpacing: AppSpace.s,
                  children: [
                    FilledButton.icon(
                      key: AppKeys.startNewShow,
                      onPressed: () => unawaited(newShowWithDialog(context, _c)),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.newShowButton),
                    ),
                    OutlinedButton.icon(
                      key: AppKeys.startOpenShowFile,
                      onPressed: () => unawaited(openShowFileWithMessage(context, _c)),
                      icon: const Icon(Icons.folder_outlined, size: 18),
                      label: Text(l10n.menuOpenShowFile),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xxl + AppSpace.s),
                Text(l10n.recentShows, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
                const SizedBox(height: AppSpace.m),
                _ShowTable(
                  controller: _c,
                  shows: shows,
                  selected: selected?.id,
                  touch: touch,
                  onSelect: (e) {
                    setState(() => _selected = e.id);
                    _focus.requestFocus();
                  },
                  onOpen: (e) => unawaited(_open(e)),
                  onFind: (e) => unawaited(_open(e)),
                ),
                const SizedBox(height: AppSpace.s),
                if (desktop)
                  Text(
                    l10n.startHintDrop,
                    key: AppKeys.startHint,
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
                const SizedBox(height: AppSpace.xxl),
                Divider(height: 1, color: t.borderHairline),
                const SizedBox(height: AppSpace.l),
                Wrap(
                  spacing: AppSpace.l,
                  runSpacing: AppSpace.s,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      key: AppKeys.startDemo,
                      onPressed: () => unawaited(_c.openDemoShow(l10n.connectionDemo)),
                      icon: const Icon(Icons.science_outlined, size: 18),
                      label: Text(l10n.menuOpenDemo),
                    ),
                    Text(l10n.startDemoBody, style: AppText.body.copyWith(color: t.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final footer = Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.l, 0, AppSpace.l, AppSpace.l),
      child: Wrap(
        spacing: AppSpace.m,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton.icon(
            key: AppKeys.startSettings,
            onPressed: () => openStartSettings(context, _c),
            icon: const Icon(Icons.settings_outlined, size: 18),
            label: Text(l10n.navSettings),
          ),
          Text(l10n.startVersion(appVersion), style: AppText.label.copyWith(color: t.textTertiary)),
          ExcludeSemantics(
            child: Text('·', style: AppText.label.copyWith(color: t.textTertiary)),
          ),
          TextButton(
            key: AppKeys.startAbout,
            style: TextButton.styleFrom(
              foregroundColor: t.accent,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
            ),
            onPressed: () => AboutScreen.open(context),
            child: Text(l10n.startAbout),
          ),
        ],
      ),
    );

    return Scaffold(
      key: AppKeys.screenStart,
      backgroundColor: t.bgCanvas,
      body: ShowFileDropTarget(
        enabled: desktop,
        onDropped: (file) => unawaited(_openDropped(file)),
        child: TouchButtons(
          child: Focus(
            focusNode: _focus,
            autofocus: true,
            onKeyEvent: _onKey,
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(child: content),
                  Align(alignment: Alignment.centerLeft, child: footer),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openDropped(PickedFile file) async {
    final r = await _c.openPickedShowFile(file);
    if (mounted) _sayOpened(context, r);
  }
}

void _sayOpened(BuildContext context, ShowFileOpen r) {
  final text = showFileOpenMessage(context, r);
  if (text == null) return;
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text, key: AppKeys.showFileMessage)));
}

/// Opens a show of the library; asks for the file when it is missing.
Future<void> openShowEntry(BuildContext context, AppController c, ShowEntry e) async {
  if (!e.missing) {
    await c.openShow(e.id);
    return;
  }
  final r = await c.relinkShow(e.id);
  if (context.mounted) _sayOpened(context, r);
}

/// "Neue Show …": the dialog, then the new show (an open one is saved and
/// closed).
Future<void> newShowWithDialog(BuildContext context, AppController c) async {
  final r = await NewShowDialog.open(context, today: c.eventLog.now());
  if (r != null) await c.newShow(r.name, findAmps: false, groups: r.groups);
}

/// The settings as a page of their own while no show is open.
void openStartSettings(BuildContext context, AppController controller) => unawaited(
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.navSettings)),
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => SettingsScreen(controller: controller),
        ),
      ),
    ),
  ),
);

/// Column widths of the show table (desktop; iPad a bit wider).
abstract final class _Col {
  static const double icon = 36;
  static const double saved = 240;
  static const double count = 96;
  static const double menu = 52;
  static const double savedCompact = 200;

  /// Below this table width the count columns are left out.
  static const double compactBelow = 760;
}

class _ShowTable extends StatelessWidget {
  const _ShowTable({
    required this.controller,
    required this.shows,
    required this.selected,
    required this.touch,
    required this.onSelect,
    required this.onOpen,
    required this.onFind,
  });

  final AppController controller;
  final List<ShowEntry> shows;
  final String? selected;
  final bool touch;
  final ValueChanged<ShowEntry> onSelect;
  final ValueChanged<ShowEntry> onOpen;
  final ValueChanged<ShowEntry> onFind;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final head = AppText.label.copyWith(color: t.textTertiary, fontWeight: FontWeight.w500);
    Widget num(String s) => SizedBox(
      width: _Col.count,
      child: Text(s, style: head, textAlign: TextAlign.right),
    );
    return LayoutBuilder(
      builder: (context, c) =>
          _table(context, t, l10n, head, num, compact: c.maxWidth < _Col.compactBelow),
    );
  }

  Widget _table(
    BuildContext context,
    AppTokens t,
    AppLocalizations l10n,
    TextStyle head,
    Widget Function(String) num, {
    required bool compact,
  }) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              height: touch ? 40 : 34,
              child: Row(
                children: [
                  const SizedBox(width: AppSpace.m + _Col.icon),
                  Expanded(child: Text(l10n.startColShow, style: head)),
                  SizedBox(
                    width: compact ? _Col.savedCompact : _Col.saved,
                    child: Text(l10n.startColSaved, style: head),
                  ),
                  if (!compact) ...[
                    num(l10n.startColAmps),
                    num(l10n.startColGroups),
                    num(l10n.startColScenes),
                  ],
                  const SizedBox(width: _Col.menu + AppSpace.s),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: t.borderHairline),
          if (shows.isEmpty)
            Padding(
              key: AppKeys.startNoShows,
              padding: const EdgeInsets.symmetric(vertical: AppSpace.xxl + AppSpace.s),
              child: Column(
                children: [
                  Icon(Icons.description_outlined, size: 28, color: t.textTertiary),
                  const SizedBox(height: AppSpace.m),
                  Text(
                    l10n.startEmptyTitle,
                    style: AppText.cardHeader.copyWith(color: t.textPrimary),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    l10n.startEmptyBody,
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: t.textSecondary),
                  ),
                ],
              ),
            )
          else
            for (final (i, e) in shows.indexed) ...[
              if (i > 0) Divider(height: 1, color: t.borderHairline),
              _ShowRow(
                controller: controller,
                entry: e,
                selected: e.id == selected,
                touch: touch,
                compact: compact,
                onSelect: () => onSelect(e),
                onOpen: () => onOpen(e),
                onFind: () => onFind(e),
              ),
            ],
        ],
      ),
    );
  }
}

class _ShowRow extends StatelessWidget {
  const _ShowRow({
    required this.controller,
    required this.entry,
    required this.selected,
    required this.touch,
    required this.compact,
    required this.onSelect,
    required this.onOpen,
    required this.onFind,
  });

  final AppController controller;
  final ShowEntry entry;
  final bool selected;
  final bool touch;

  /// Narrow window: the count columns are left out (the screen reader
  /// label still names them).
  final bool compact;
  final VoidCallback onSelect;
  final VoidCallback onOpen;
  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final when = entry.modified.toLocal();
    final date = '${DateFormat.yMMMd(locale).format(when)}, ${DateFormat.Hm(locale).format(when)}';
    final missing = entry.missing;
    final valueStyle = AppText.body.copyWith(
      color: t.textSecondary,
      fontSize: 14,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget num(int n) => SizedBox(
      width: _Col.count,
      child: Text('$n', style: valueStyle, textAlign: TextAlign.right),
    );
    final semantics = missing
        ? l10n.startFindFileSemantics(entry.name)
        : l10n.startRowSemantics(
            entry.name,
            date,
            l10n.ampsInShow(entry.ampCount),
            l10n.groupsInShow(entry.groupCount),
            l10n.scenesInShow(entry.sceneCount),
          );
    return Material(
      key: AppKeys.recentShow(entry.id),
      color: selected ? Color.alphaBlend(t.selectedFill, t.bgSurface) : Colors.transparent,
      child: InkWell(
        // Desktop: click selects, double click opens (Finder); iPad: tap opens.
        onTap: touch ? onOpen : onSelect,
        onDoubleTap: touch ? null : onOpen,
        child: SizedBox(
          height: touch ? 56 : 46,
          child: Row(
            children: [
              const SizedBox(width: AppSpace.m),
              SizedBox(
                width: _Col.icon,
                child: ExcludeSemantics(
                  child: Icon(
                    missing ? Icons.warning_amber_rounded : Icons.description_outlined,
                    size: 20,
                    color: missing ? t.deviating : t.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  label: semantics,
                  button: true,
                  selected: selected,
                  excludeSemantics: true,
                  child: Text(
                    entry.name,
                    style: AppText.cardHeader.copyWith(
                      fontSize: 15,
                      color: missing ? t.textSecondary : t.textPrimary,
                      fontWeight: missing ? FontWeight.w500 : FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              SizedBox(
                width: compact ? _Col.savedCompact : _Col.saved,
                child: missing
                    ? Row(
                        children: [
                          Flexible(
                            child: Text(
                              l10n.startMissingFile,
                              style: valueStyle,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpace.xs),
                          TextButton(
                            key: AppKeys.recentShowFind(entry.id),
                            style: TextButton.styleFrom(
                              foregroundColor: t.accent,
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
                            ),
                            onPressed: onFind,
                            child: Text(l10n.startFindFile),
                          ),
                        ],
                      )
                    : Text(date, style: valueStyle, overflow: TextOverflow.ellipsis),
              ),
              if (!compact) ...[num(entry.ampCount), num(entry.groupCount), num(entry.sceneCount)],
              const SizedBox(width: AppSpace.s),
              SizedBox(
                width: _Col.menu,
                child: _RowMenu(controller: controller, entry: entry, onOpen: onOpen),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The row's "…" menu (mockup mac_09d).
class _RowMenu extends StatelessWidget {
  const _RowMenu({required this.controller, required this.entry, required this.onOpen});

  final AppController controller;
  final ShowEntry entry;
  final VoidCallback onOpen;

  static String revealLabel(AppLocalizations l10n, TargetPlatform platform) => switch (platform) {
    TargetPlatform.windows => l10n.showMenuRevealExplorer,
    TargetPlatform.iOS => l10n.showMenuRevealFiles,
    _ => l10n.showMenuRevealFinder,
  };

  Future<void> _rename(BuildContext context) async {
    final name = await RenameShowDialog.open(context, entry.name);
    if (name == null) return;
    await controller.renameLibraryShow(entry.id, name);
  }

  Future<void> _reveal(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = context.l10n.showRevealFailed;
    if (await controller.revealShow(entry.id)) return;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failed)));
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => TouchButtons(
        child: AppDialog(
          title: Text(l10n.deleteShowTitle(entry.name)),
          content: Text(entry.missing ? l10n.deleteShowMissingBody : l10n.deleteShowBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            DangerButton(
              key: AppKeys.recentShowDeleteConfirm,
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.deleteShowConfirm),
            ),
          ],
        ),
      ),
    );
    if (ok ?? false) await controller.deleteShow(entry.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final missing = entry.missing;
    final platform = Theme.of(context).platform;
    return MenuAnchor(
      alignmentOffset: const Offset(-180, 0),
      menuChildren: [
        MenuItemButton(
          key: AppKeys.recentShowOpen(entry.id),
          onPressed: missing ? null : onOpen,
          trailingIcon: const Icon(Icons.keyboard_return_rounded, size: 16),
          child: Text(l10n.showMenuOpen),
        ),
        MenuItemButton(
          key: AppKeys.recentShowRename(entry.id),
          onPressed: missing ? null : () => unawaited(_rename(context)),
          child: Text(l10n.showMenuRename),
        ),
        MenuItemButton(
          key: AppKeys.recentShowDuplicate(entry.id),
          onPressed: missing
              ? null
              : () => unawaited(controller.duplicateShow(entry.id, l10n.showCopyWord)),
          child: Text(l10n.showMenuDuplicate),
        ),
        // Also for a missing or damaged file: the way back to its content.
        MenuItemButton(
          key: AppKeys.recentShowVersions(entry.id),
          onPressed: () => unawaited(
            showVersionsWithDialog(context, controller, id: entry.id, name: entry.name),
          ),
          child: Text(l10n.showVersionsMenu),
        ),
        MenuItemButton(
          key: AppKeys.recentShowReveal(entry.id),
          onPressed: missing ? null : () => unawaited(_reveal(context)),
          child: Text(revealLabel(l10n, platform)),
        ),
        const Divider(height: 1),
        MenuItemButton(
          key: AppKeys.recentShowDelete(entry.id),
          onPressed: () => unawaited(_delete(context)),
          child: Text(l10n.showMenuDelete, style: TextStyle(color: t.error)),
        ),
      ],
      builder: (context, menu, _) => Center(
        child: IconButton(
          key: AppKeys.recentShowMenu(entry.id),
          tooltip: l10n.showMenuSemantics(entry.name),
          style: IconButton.styleFrom(
            backgroundColor: t.bgControl,
            // Desktop: a small button like the mockup; iPad: 44 pt target.
            fixedSize: TouchLayout.of(context) ? const Size(44, 44) : const Size(34, 28),
            minimumSize: Size.zero,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
          ),
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          icon: Icon(Icons.more_horiz_rounded, size: 18, color: t.textSecondary),
        ),
      ),
    );
  }
}

/// What the "Neue Show" dialog returns.
typedef NewShowChoice = ({String name, List<String> groups});

enum _Template { none, topSub, monitor }

/// "Neue Show" (mockup mac_09b): the name, prefilled with today's date,
/// and which empty groups to create (DECISIONS 1: the templates moved
/// here from the start screen). Nothing reaches an amp.
class NewShowDialog extends StatefulWidget {
  const NewShowDialog({super.key, required this.today});

  /// The date in the suggested name (the app's clock, fixed in tests).
  final DateTime today;

  static Future<NewShowChoice?> open(BuildContext context, {required DateTime today}) =>
      showDialog<NewShowChoice>(
        context: context,
        builder: (_) => TouchButtons(child: NewShowDialog(today: today)),
      );

  @override
  State<NewShowDialog> createState() => _NewShowDialogState();
}

class _NewShowDialogState extends State<NewShowDialog> {
  TextEditingController? _name;
  _Template _template = _Template.none;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_name != null) return;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = DateFormat.yMd(locale).format(widget.today.toLocal());
    final text = context.l10n.newShowDefaultName(today);
    _name = TextEditingController(text: text)
      ..selection = TextSelection(baseOffset: 0, extentOffset: text.length);
  }

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  List<String> _groups(AppLocalizations l10n) => switch (_template) {
    _Template.none => const [],
    _Template.topSub => [l10n.templateGroupSubs, l10n.templateGroupTops],
    _Template.monitor => [l10n.templateGroupWedges, l10n.templateGroupSidefills],
  };

  void _create() {
    final name = _name!.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop<NewShowChoice>((name: name, groups: _groups(context.l10n)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final touch = TouchLayout.of(context);
    final l10n = context.l10n;
    final groups = _groups(l10n);
    final hint = groups.isEmpty
        ? l10n.newShowGroupsNoneHint
        : l10n.newShowGroupsHint(groups[0], groups[1]);
    return AppDialog(
      title: Text(l10n.newShow),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.showNameLabel, style: AppText.label.copyWith(color: t.textSecondary)),
            const SizedBox(height: AppSpace.xs),
            ValueListenableBuilder(
              valueListenable: _name!,
              builder: (context, _, _) => TextField(
                key: AppKeys.newShowName,
                controller: _name,
                autofocus: true,
                maxLength: 80,
                buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                decoration: InputDecoration(hintText: l10n.untitledShow),
                onSubmitted: (_) => _create(),
              ),
            ),
            const SizedBox(height: AppSpace.l),
            Text(l10n.newShowGroups, style: AppText.label.copyWith(color: t.textSecondary)),
            const SizedBox(height: AppSpace.xs),
            SegmentedButton<_Template>(
              key: AppKeys.newShowGroups,
              showSelectedIcon: false,
              // Mockup mac_09b: the chosen segment is a lighter filled pill
              // in bold text (not colour alone); iPad: 44 pt high.
              style: ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size(0, touch ? 44 : 32)),
                visualDensity: touch ? VisualDensity.standard : VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected)
                      ? Color.alphaBlend(t.textPrimary.withValues(alpha: 0.16), t.bgControl)
                      : t.bgControl,
                ),
                textStyle: WidgetStateProperty.resolveWith(
                  (s) => AppText.label.copyWith(
                    fontSize: touch ? 15 : 13,
                    fontWeight: s.contains(WidgetState.selected)
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ),
              segments: [
                ButtonSegment(
                  value: _Template.none,
                  label: Text(l10n.newShowGroupsNone, key: AppKeys.newShowGroupsNone),
                ),
                ButtonSegment(
                  value: _Template.topSub,
                  label: Text(l10n.templateTopSub, key: AppKeys.newShowGroupsTopSub),
                ),
                ButtonSegment(
                  value: _Template.monitor,
                  label: Text(l10n.templateMonitor, key: AppKeys.newShowGroupsMonitor),
                ),
              ],
              selected: {_template},
              onSelectionChanged: (s) => setState(() => _template = s.single),
            ),
            const SizedBox(height: AppSpace.s),
            Text(hint, style: AppText.label.copyWith(color: t.textSecondary)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        ValueListenableBuilder(
          valueListenable: _name!,
          builder: (context, v, _) => FilledButton(
            key: AppKeys.newShowCreate,
            onPressed: v.text.trim().isEmpty ? null : _create,
            child: Text(l10n.newShowCreate),
          ),
        ),
      ],
    );
  }
}

/// "Show umbenennen?" from the row menu.
class RenameShowDialog extends StatefulWidget {
  const RenameShowDialog({super.key, required this.name});
  final String name;

  static Future<String?> open(BuildContext context, String name) => showDialog<String>(
    context: context,
    builder: (_) => TouchButtons(child: RenameShowDialog(name: name)),
  );

  @override
  State<RenameShowDialog> createState() => _RenameShowDialogState();
}

class _RenameShowDialogState extends State<RenameShowDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.name)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final v = _name.text.trim();
    if (v.isNotEmpty) Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppDialog(
      title: Text(l10n.renameShowTitle),
      content: SizedBox(
        width: 400,
        child: TextField(
          key: AppKeys.renameShowField,
          controller: _name,
          autofocus: true,
          maxLength: 80,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          decoration: InputDecoration(labelText: l10n.showNameLabel),
          onSubmitted: (_) => _done(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        ValueListenableBuilder(
          valueListenable: _name,
          builder: (context, v, _) => FilledButton(
            key: AppKeys.renameShowConfirm,
            onPressed: v.text.trim().isEmpty ? null : _done,
            child: Text(l10n.renameShowConfirm),
          ),
        ),
      ],
    );
  }
}
