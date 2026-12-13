import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/event_log.dart';
import '../../app/fleet.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import 'problems.dart' show saveDiagnostics;

/// Status bar with the event log (section 3.2, design v4 F16): collapsed
/// it shows the latest entry (time, glyph, text) and, on the right, the
/// amps summary ("4 Amps · 3 synchron"; offline: "… in der Show · nicht
/// verbunden"). Collapsed by default. It does not open
/// by itself (decision 2026-12-11): problems show at their spot and in the
/// top bar counter, whose list opens the log ("Full log") through [open].
/// Newest entry first.
class EventLogPanel extends StatefulWidget {
  const EventLogPanel({super.key, required this.log, this.open, this.controller});

  final EventLog log;

  /// Open state shared with the shell (the counter's "Full log").
  final ValueNotifier<bool>? open;

  /// For "save diagnostic file"; without it the button is hidden.
  final AppController? controller;

  @override
  State<EventLogPanel> createState() => _EventLogPanelState();
}

class _EventLogPanelState extends State<EventLogPanel> {
  final ValueNotifier<bool> _ownOpen = ValueNotifier(false);
  bool _onlyProblems = false;

  ValueNotifier<bool> get _openState => widget.open ?? _ownOpen;
  bool get _open => _openState.value;
  set _open(bool v) => _openState.value = v;

  @override
  void initState() {
    super.initState();
    widget.log.addListener(_onLog);
    _openState.addListener(_onLog);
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
    _ownOpen.dispose();
    super.dispose();
  }

  void _onLog() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final events = widget.log.events.reversed.where((e) => !_onlyProblems || e.isProblem).toList();
    final latest = widget.log.events.isEmpty ? null : widget.log.events.last;
    final c = widget.controller;
    final offline = c?.mode == AppMode.offline;
    final summary = c == null ? null : statusSummary(context, c);
    return Material(
      key: AppKeys.eventLogPanel,
      color: t.bgToolbar,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: t.borderHairline)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              key: AppKeys.eventLogToggle,
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: TouchLayout.of(context) ? 44 : 34),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
                  child: Row(
                    children: [
                      Icon(
                        _open ? Icons.expand_more : Icons.expand_less,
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
                      if (!_open && offline)
                        Expanded(
                          child: _Latest(
                            icon: Icons.info_outline,
                            color: t.textSecondary,
                            text: l10n.statusBarOfflineMode,
                          ),
                        )
                      else if (!_open && latest != null)
                        Expanded(
                          child: _Latest(
                            time: _time(context, latest),
                            icon: _icon(latest.severity),
                            color: _color(t, latest.severity),
                            text: _text(context, latest),
                          ),
                        )
                      else
                        const Spacer(),
                      if (_open) ...[
                        FilterChip(
                          key: AppKeys.eventLogOnlyProblems,
                          label: Text(l10n.eventLogOnlyProblems),
                          selected: _onlyProblems,
                          onSelected: (v) => setState(() => _onlyProblems = v),
                        ),
                        if (widget.controller != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            key: AppKeys.eventLogDiagSave,
                            tooltip: l10n.diagSave,
                            onPressed: () => saveDiagnostics(context, widget.controller!),
                            icon: const Icon(Icons.save_alt_rounded, size: 18),
                          ),
                        ],
                        const SizedBox(width: 8),
                        TextButton(
                          key: AppKeys.eventLogClear,
                          onPressed: widget.log.clear,
                          child: Text(l10n.eventLogClear),
                        ),
                      ],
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
            if (_open)
              SizedBox(
                height: 160,
                child: events.isEmpty
                    ? Center(
                        child: Text(
                          l10n.eventLogEmpty,
                          style: AppText.label.copyWith(color: t.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        itemCount: events.length,
                        itemExtent: 24,
                        itemBuilder: (context, i) {
                          final e = events[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              _line(context, e),
                              style: AppText.label.copyWith(color: _color(t, e.severity)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ),
              ),
          ],
        ),
      ),
    );
  }

  String _line(BuildContext context, LogEvent e) {
    final l10n = context.l10n;
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(e.time), alwaysUse24HourFormat: true);
    final device = e.device == null ? '' : '${e.device} · ';
    return '$time  ${l10n.severity(e.severity)}  $device${l10n.event(e)}';
  }

  String _time(BuildContext context, LogEvent e) =>
      MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(e.time), alwaysUse24HourFormat: true);

  String _text(BuildContext context, LogEvent e) {
    final device = e.device == null ? '' : '${e.device} · ';
    return '$device${context.l10n.event(e)}';
  }

  IconData _icon(EventSeverity s) => switch (s) {
    EventSeverity.info => Icons.info_outline,
    EventSeverity.warning => Icons.warning_amber_rounded,
    EventSeverity.error => Icons.error,
  };

  Color _color(AppTokens t, EventSeverity s) => switch (s) {
    EventSeverity.info => t.textSecondary,
    EventSeverity.warning => t.deviating,
    EventSeverity.error => t.error,
  };
}

/// The latest log entry in the collapsed status bar: time, glyph, text.
class _Latest extends StatelessWidget {
  const _Latest({this.time, required this.icon, required this.color, required this.text});
  final String? time;
  final IconData icon;
  final Color color;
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
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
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
