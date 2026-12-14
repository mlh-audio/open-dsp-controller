import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/event_log.dart';
import '../../app/fleet.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../log_texts.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'choice_segments.dart';
import 'problems.dart' show saveDiagnostics;
import 'state_badges.dart';

/// Status bar with the event log (section 3.2, design v4 9 + F16).
/// Collapsed it shows the latest entry (time, glyph, amp, text) and, on
/// the right, the amps summary ("4 Amps · 3 synchron"; offline: "… in der
/// Show · nicht verbunden"). Opened, a table rises above the status bar:
/// Zeit · glyph · Amp · Ereignis, newest first, with Alle / Nur Probleme,
/// an amp filter, "Diagnosedatei speichern …" and "Ansicht leeren" (the log
/// on disk stays). iPad: the table is a sheet with "Fertig".
///
/// It never opens by itself (decision 2026-12-11): problems show at their
/// spot and in the top bar counter, whose list opens the log ([open]).
class EventLogPanel extends StatefulWidget {
  const EventLogPanel({super.key, required this.log, this.open, this.controller});

  final EventLog log;

  /// Open state shared with the shell (the counter's "Protokoll öffnen").
  final ValueNotifier<bool>? open;

  /// For channel names, the amp filter and the diagnostic file.
  final AppController? controller;

  /// Height of the opened table on Mac and Windows.
  static const double tableHeight = 260;

  @override
  State<EventLogPanel> createState() => _EventLogPanelState();
}

class _EventLogPanelState extends State<EventLogPanel> {
  final ValueNotifier<bool> _ownOpen = ValueNotifier(false);
  final _filter = _LogFilter();
  bool _sheetShown = false;

  ValueNotifier<bool> get _openState => widget.open ?? _ownOpen;
  bool get _open => _openState.value;
  set _open(bool v) => _openState.value = v;

  @override
  void initState() {
    super.initState();
    widget.log.addListener(_onLog);
    _openState.addListener(_onLog);
    _filter.addListener(_onLog);
  }

  @override
  void didUpdateWidget(EventLogPanel old) {
    super.didUpdateWidget(old);
    if (old.log != widget.log) {
      old.log.removeListener(_onLog);
      widget.log.addListener(_onLog);
    }
    if (old.open != widget.open) {
      (old.open ?? _ownOpen).removeListener(_onLog);
      _openState.addListener(_onLog);
    }
  }

  @override
  void dispose() {
    widget.log.removeListener(_onLog);
    _openState.removeListener(_onLog);
    _filter.dispose();
    _ownOpen.dispose();
    super.dispose();
  }

  void _onLog() {
    if (!mounted) return;
    setState(() {});
    if (_open && TouchLayout.of(context) && !_sheetShown) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showSheet());
    }
  }

  /// iPad: the log as a sheet with "Fertig" (design v4 9).
  Future<void> _showSheet() async {
    if (!mounted || _sheetShown || !_open) return;
    _sheetShown = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 1100),
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.92,
        child: _LogSheet(log: widget.log, filter: _filter, controller: widget.controller),
      ),
    );
    _sheetShown = false;
    if (mounted) _open = false;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final latest = widget.log.events.isEmpty ? null : widget.log.events.last;
    final c = widget.controller;
    final offline = c?.mode == AppMode.offline;
    final summary = c == null ? null : statusSummary(context, c);
    final texts = LogTexts.of(context, fleet: c?.fleet);
    final showTable = _open && !touch;
    return Material(
      key: AppKeys.eventLogPanel,
      color: t.bgToolbar,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showTable)
            DecoratedBox(
              decoration: BoxDecoration(
                color: t.bgBase,
                border: Border(top: BorderSide(color: t.borderHairline)),
              ),
              child: SizedBox(
                height: EventLogPanel.tableHeight,
                child: _LogTable(
                  log: widget.log,
                  filter: _filter,
                  controller: c,
                  onClose: () => setState(() => _open = false),
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.borderHairline)),
            ),
            child: InkWell(
              key: AppKeys.eventLogToggle,
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: touch ? 44 : 34),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
                  child: Row(
                    children: [
                      Icon(
                        _open && !touch ? Icons.expand_more : Icons.expand_less,
                        size: 16,
                        color: t.textSecondary,
                        semanticLabel: _open ? l10n.eventLogHide : l10n.eventLogShow,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.eventLogTitle,
                        style: AppText.label.copyWith(
                          color: t.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: AppSpace.m),
                      if (offline)
                        Expanded(
                          child: _Latest(level: StatusLevel.info, text: l10n.statusBarOfflineMode),
                        )
                      else if (latest != null)
                        Expanded(
                          child: _Latest(
                            time: _hm(context, latest.time),
                            level: eventLevel(latest),
                            text: [?latest.device, texts.event(latest)].join(' · '),
                          ),
                        )
                      else
                        const Spacer(),
                      if (summary != null) ...[
                        const SizedBox(width: AppSpace.m),
                        Text(
                          summary,
                          key: AppKeys.statusBarSummary,
                          style: AppText.label.copyWith(
                            color: t.textTertiary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _hm(BuildContext context, DateTime t) =>
      MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(t), alwaysUse24HourFormat: true);
}

/// The view filter of the log (shared by the table and the iPad sheet).
class _LogFilter extends ChangeNotifier {
  bool _onlyProblems = false;
  String? _amp;

  bool get onlyProblems => _onlyProblems;
  set onlyProblems(bool v) {
    _onlyProblems = v;
    notifyListeners();
  }

  /// The amp shown (its name in the log), or null for all.
  String? get amp => _amp;
  set amp(String? v) {
    _amp = v;
    notifyListeners();
  }

  List<LogEvent> apply(List<LogEvent> events) => [
    for (final e in events.reversed)
      if ((!_onlyProblems || e.isProblem) && (_amp == null || e.device == _amp)) e,
  ];
}

/// Tool row + table of the opened log.
class _LogTable extends StatelessWidget {
  const _LogTable({
    required this.log,
    required this.filter,
    required this.controller,
    this.onClose,
    this.title = true,
  });

  final EventLog log;
  final _LogFilter filter;
  final AppController? controller;
  final VoidCallback? onClose;

  /// The "Protokoll" title in the tool row (Mac/Windows; the sheet has its
  /// own).
  final bool title;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([log, filter]),
      builder: (context, _) {
        final events = filter.apply(log.events);
        final amps = <String>{for (final e in log.events) ?e.device}.toList()..sort();
        final texts = LogTexts.of(context, fleet: controller?.fleet);
        final locale = Localizations.localeOf(context).toLanguageTag();
        final rowH = touch ? 44.0 : 26.0;
        final timeW = touch ? 96.0 : 76.0;
        final ampW = touch ? 180.0 : 150.0;
        final head = AppText.sectionLabel.copyWith(color: t.textTertiary);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.s, AppSpace.m, AppSpace.s),
              child: LayoutBuilder(
                builder: (context, box) {
                  // Narrow windows: the side buttons as icons.
                  final narrow = box.maxWidth < 880;
                  return Row(
                    children: [
                      if (title && onClose != null)
                        IconButton(
                          tooltip: l10n.eventLogHide,
                          visualDensity: VisualDensity.compact,
                          onPressed: onClose,
                          icon: const Icon(Icons.expand_more, size: 18),
                        ),
                      if (title && !narrow) ...[
                        Text(
                          l10n.eventLogTitle,
                          style: AppText.body.copyWith(
                            color: t.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: AppSpace.m),
                      ],
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceSegments<bool>(
                                key: AppKeys.eventLogOnlyProblems,
                                label: l10n.eventLogTitle,
                                segments: [
                                  ChoiceSegment(
                                    false,
                                    l10n.eventLogAll,
                                    key: AppKeys.eventLogShowAll,
                                  ),
                                  ChoiceSegment(
                                    true,
                                    l10n.eventLogOnlyProblems,
                                    key: AppKeys.eventLogShowProblems,
                                  ),
                                ],
                                value: filter.onlyProblems,
                                onChanged: (v) => filter.onlyProblems = v,
                              ),
                              const SizedBox(width: AppSpace.s),
                              _AmpFilter(amps: amps, filter: filter),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s),
                      if (controller != null) ...[
                        if (narrow)
                          IconButton(
                            key: AppKeys.eventLogDiagSave,
                            tooltip: l10n.diagSave,
                            onPressed: () => saveDiagnostics(context, controller!),
                            icon: const Icon(Icons.download_outlined, size: 18),
                          )
                        else
                          OutlinedButton.icon(
                            key: AppKeys.eventLogDiagSave,
                            onPressed: () => saveDiagnostics(context, controller!),
                            icon: const Icon(Icons.download_outlined, size: 16),
                            label: Text(l10n.diagSave),
                          ),
                        const SizedBox(width: AppSpace.s),
                      ],
                      OutlinedButton(
                        key: AppKeys.eventLogClear,
                        onPressed: log.clear,
                        child: Text(l10n.eventLogClear),
                      ),
                    ],
                  );
                },
              ),
            ),
            Container(height: 1, color: t.borderHairline),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: timeW,
                    child: Text(l10n.eventLogColTime.toUpperCase(), style: head),
                  ),
                  SizedBox(width: touch ? 36 : 26),
                  SizedBox(
                    width: ampW,
                    child: Text(l10n.eventLogColAmp.toUpperCase(), style: head),
                  ),
                  Expanded(child: Text(l10n.eventLogColEvent.toUpperCase(), style: head)),
                  Text(
                    l10n.eventLogToday(DateFormat.Md(locale).format(log.now())),
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: t.borderHairline),
            Expanded(
              child: events.isEmpty
                  ? Center(
                      child: Text(
                        l10n.eventLogEmpty,
                        style: AppText.label.copyWith(color: t.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      itemCount: events.length,
                      itemExtent: rowH,
                      itemBuilder: (context, i) {
                        final e = events[i];
                        final style = (touch ? AppText.body : AppText.label).copyWith(
                          color: t.textPrimary,
                        );
                        return Container(
                          key: AppKeys.eventLogRow(i),
                          color: i.isOdd ? t.bgControl.withValues(alpha: 0.35) : null,
                          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
                          child: Row(
                            children: [
                              SizedBox(
                                width: timeW,
                                child: Text(
                                  texts.time(e.time),
                                  style: style.copyWith(
                                    color: t.textSecondary,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: touch ? 36 : 26,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: StatusIcon(
                                    statusLook(eventLevel(e), t),
                                    size: touch ? 18 : 14,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: ampW,
                                child: Text(
                                  e.device ?? '–',
                                  style: style,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  texts.event(e),
                                  style: style.copyWith(color: eventTextColor(e, t)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// "Alle Amps" / one amp of the log.
class _AmpFilter extends StatelessWidget {
  const _AmpFilter({required this.amps, required this.filter});

  final List<String> amps;
  final _LogFilter filter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(onPressed: () => filter.amp = null, child: Text(l10n.eventLogAllAmps)),
        for (final a in amps) MenuItemButton(onPressed: () => filter.amp = a, child: Text(a)),
      ],
      builder: (context, menu, _) => OutlinedButton.icon(
        key: AppKeys.eventLogAmpFilter,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: const Icon(Icons.unfold_more, size: 16),
        label: Text(filter.amp ?? l10n.eventLogAllAmps),
      ),
    );
  }
}

/// The iPad log sheet: title, "Fertig", tools and table.
class _LogSheet extends StatelessWidget {
  const _LogSheet({required this.log, required this.filter, required this.controller});

  final EventLog log;
  final _LogFilter filter;
  final AppController? controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Material(
      key: AppKeys.eventLogSheet,
      color: t.bgElevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.m, AppSpace.s, AppSpace.s),
            child: Row(
              children: [
                Text(l10n.eventLogTitle, style: AppText.screenTitle.copyWith(color: t.textPrimary)),
                const Spacer(),
                TextButton(
                  key: AppKeys.eventLogDone,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    l10n.eventLogDone,
                    style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: t.accent),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: t.borderHairline),
          Expanded(
            child: _LogTable(log: log, filter: filter, controller: controller, title: false),
          ),
        ],
      ),
    );
  }
}

/// The latest log entry in the collapsed status bar: time, glyph, text.
class _Latest extends StatelessWidget {
  const _Latest({this.time, required this.level, required this.text});
  final String? time;
  final StatusLevel level;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      children: [
        if (time != null) ...[
          Text(
            time!,
            style: AppText.label.copyWith(
              color: t.textTertiary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: AppSpace.s),
        ],
        StatusIcon(statusLook(level, t), size: 14),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            key: AppKeys.eventLogLatest,
            style: AppText.label.copyWith(color: t.textSecondary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Right side of the status bar: how many amps, how many in sync; offline:
/// how many in the show, not connected. Null without a show.
String? statusSummary(BuildContext context, AppController c) {
  final l10n = context.l10n;
  final fleet = c.fleet;
  if (fleet == null || c.show == null) return null;
  final total = fleet.devices.length;
  if (c.mode == AppMode.offline) return l10n.statusBarOfflineAmps(total);
  if (total == 0) return l10n.summaryNoDevices;
  final inSync = fleet.devices.where((d) => d.health == FleetHealth.inSync).length;
  return l10n.statusBarAmps(total, inSync);
}
