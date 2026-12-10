import 'package:material_ui/material_ui.dart';

import '../../app/event_log.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Bottom event log (section 3.2): collapsed by default, opens by itself on
/// errors. Newest entry first.
class EventLogPanel extends StatefulWidget {
  const EventLogPanel({super.key, required this.log});

  final EventLog log;

  @override
  State<EventLogPanel> createState() => _EventLogPanelState();
}

class _EventLogPanelState extends State<EventLogPanel> {
  bool _open = false;
  bool _onlyProblems = false;

  @override
  void initState() {
    super.initState();
    widget.log.addListener(_onLog);
  }

  @override
  void didUpdateWidget(EventLogPanel old) {
    super.didUpdateWidget(old);
    if (old.log != widget.log) {
      old.log.removeListener(_onLog);
      widget.log.addListener(_onLog);
    }
  }

  @override
  void dispose() {
    widget.log.removeListener(_onLog);
    super.dispose();
  }

  void _onLog() {
    if (widget.log.openRequested) {
      widget.log.acknowledgeOpenRequest();
      _open = true;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final events = widget.log.events.reversed.where((e) => !_onlyProblems || e.isProblem).toList();
    final latest = widget.log.events.isEmpty ? null : widget.log.events.last;
    return Material(
      key: AppKeys.eventLogPanel,
      color: t.bgSurface,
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
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Icon(
                        _open ? Icons.expand_more : Icons.expand_less,
                        size: 18,
                        color: t.textSecondary,
                        semanticLabel: _open ? l10n.eventLogHide : l10n.eventLogShow,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.eventLogTitle.toUpperCase(),
                        style: AppText.sectionLabel.copyWith(color: t.textSecondary),
                      ),
                      const SizedBox(width: 12),
                      if (!_open && latest != null)
                        Expanded(
                          child: Text(
                            _line(context, latest),
                            style: AppText.label.copyWith(color: _color(t, latest.severity)),
                            overflow: TextOverflow.ellipsis,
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
                        const SizedBox(width: 8),
                        TextButton(
                          key: AppKeys.eventLogClear,
                          onPressed: widget.log.clear,
                          child: Text(l10n.eventLogClear),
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

  Color _color(AppTokens t, EventSeverity s) => switch (s) {
    EventSeverity.info => t.textSecondary,
    EventSeverity.warning => t.deviating,
    EventSeverity.error => t.error,
  };
}
