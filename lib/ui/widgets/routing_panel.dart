import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'state_badges.dart';
import 'sync_parameter_field.dart';

/// Input & routing of one input (UI spec 5.1): source, priority chain with
/// one switch-over threshold, gain matching per source.
///
/// None of these has a known single command: they are written through the
/// verified full import (workaround), which the panel says once. The newer
/// platform does not take the priority chain from an import, so there it
/// is read only. Fields whose meaning is open (analog matrix byte, gain
/// floats in the image tail) are not shown.
class RoutingPanel extends StatelessWidget {
  const RoutingPanel({super.key, required this.fleet, required this.device, required this.input});

  final Fleet fleet;
  final FleetDevice device;
  final int input;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final prioritiesBlocked =
        device.writeBlock(DeviceParameter.priorityFirst(input)) == WriteBlock.notTakenByImport;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          key: AppKeys.importHint,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 16, color: t.hint),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l10n.importHint, style: AppText.label.copyWith(color: t.textSecondary)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Section(
              title: l10n.sourceLabel,
              child: _SourcePicker(
                fleet: fleet,
                device: device,
                parameter: DeviceParameter.source(input),
                pickerKey: AppKeys.source(device.host, input),
                itemKey: (code) => AppKeys.sourceItem(device.host, input, code),
                label: l10n.sourceLabel,
              ),
            ),
            _Section(
              title: l10n.priorityTitle,
              child: _PriorityChain(
                fleet: fleet,
                device: device,
                input: input,
                readOnly: prioritiesBlocked,
              ),
            ),
            _Section(
              title: l10n.gainMatchTitle,
              child: _GainMatching(fleet: fleet, device: device, input: input),
            ),
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 460),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: t.borderHairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: AppText.sectionLabel.copyWith(color: t.textSecondary),
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Dropdown of the sources the amp offers; a stored code the amp does not
/// offer stays visible (marked) instead of being replaced silently.
class _SourcePicker extends StatelessWidget {
  const _SourcePicker({
    required this.fleet,
    required this.device,
    required this.parameter,
    required this.pickerKey,
    required this.itemKey,
    required this.label,
    this.readOnly = false,
  });

  final Fleet fleet;
  final FleetDevice device;
  final DeviceParameter parameter;
  final Key pickerKey;
  final Key Function(int code) itemKey;
  final String label;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final current = device.value(parameter) as int?;
    final state = device.stateOf(parameter);
    final offered = device.offeredSources;
    final codes = [...offered, if (current != null && !offered.contains(current)) current];
    final enabled = !readOnly && device.canWrite(parameter);
    final valueText = current == null ? '–' : l10n.source(current);
    return Semantics(
      label: '$label, $valueText, ${l10n.parameterState(state)}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 220,
            // Value-driven (not a form field): the picker always shows the
            // read-back, also when the device kept another value.
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                isDense: true,
                enabled: enabled,
                suffixIcon: const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: UnconfirmedMarker(),
                ),
                suffixIconConstraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  key: pickerKey,
                  value: current,
                  isExpanded: true,
                  isDense: true,
                  style: AppText.body.copyWith(color: t.textPrimary),
                  items: [
                    for (final code in codes)
                      DropdownMenuItem(
                        key: itemKey(code),
                        value: code,
                        child: Text(
                          offered.contains(code)
                              ? l10n.source(code)
                              : l10n.sourceNotOffered(l10n.source(code)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: enabled
                      ? (v) {
                          if (v != null && v != current) {
                            fleet.setParameter(device.host, parameter, v);
                          }
                        }
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          ParameterStateGlyph(state),
        ],
      ),
    );
  }
}

/// First, second and backup source plus one switch-over threshold for the
/// chain, with the chain as a one-line flow.
class _PriorityChain extends StatelessWidget {
  const _PriorityChain({
    required this.fleet,
    required this.device,
    required this.input,
    required this.readOnly,
  });

  final Fleet fleet;
  final FleetDevice device;
  final int input;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = device.host;
    final steps = [
      (DeviceParameter.priorityFirst(input), l10n.priorityFirst),
      (DeviceParameter.prioritySecond(input), l10n.prioritySecond),
      (DeviceParameter.priorityBackup(input), l10n.priorityBackup),
    ];
    final thrP = DeviceParameter.priorityThreshold(input);
    final thr = device.value(thrP) as int?;
    final range = device.limits.priorityThresholdDb;
    String name(DeviceParameter p) {
      final v = device.value(p) as int?;
      return v == null ? '–' : l10n.source(v);
    }

    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.priorityFlow(
            name(steps[0].$1),
            name(steps[1].$1),
            name(steps[2].$1),
            thr == null ? '–' : formatNumber(thr.toDouble(), locale, decimals: 0),
          ),
          key: AppKeys.priorityFlow(host, input),
          style: AppText.value.copyWith(color: t.textPrimary),
        ),
        const SizedBox(height: 8),
        if (readOnly)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              key: AppKeys.readOnlyHint,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline, size: 16, color: t.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.readOnlyPriorities,
                    style: AppText.label.copyWith(color: t.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        for (final (i, (p, label)) in steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _SourcePicker(
              fleet: fleet,
              device: device,
              parameter: p,
              pickerKey: AppKeys.priority(host, input, i),
              itemKey: (code) => AppKeys.priorityItem(host, input, i, code),
              label: label,
              readOnly: readOnly,
            ),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SyncParameterField(
              key: AppKeys.priorityThreshold(host, input),
              label: l10n.priorityThreshold,
              value: thr?.toDouble(),
              state: device.stateOf(thrP),
              unit: 'dB',
              decimals: 0,
              min: range.min,
              max: range.max,
              enabled: !readOnly && device.canWrite(thrP),
              onSubmitted: (v) => fleet.setParameter(host, thrP, v.round()),
            ),
            Tooltip(message: l10n.priorityThresholdHint, child: const UnconfirmedMarker()),
          ],
        ),
      ],
    );
  }
}

/// Level and delay per source the amp offers (3-row table at most).
class _GainMatching extends StatelessWidget {
  const _GainMatching({required this.fleet, required this.device, required this.input});

  final Fleet fleet;
  final FleetDevice device;
  final int input;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final host = device.host;
    final limits = device.limits;
    final header = AppText.sectionLabel.copyWith(color: t.textSecondary);
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FixedColumnWidth(88),
        1: FixedColumnWidth(136),
        2: FixedColumnWidth(136),
      },
      children: [
        TableRow(
          children: [
            ExcludeSemantics(child: Text(l10n.sourceLabel.toUpperCase(), style: header)),
            ExcludeSemantics(child: Text(l10n.fieldLevel.toUpperCase(), style: header)),
            ExcludeSemantics(child: Text(l10n.fieldDelay.toUpperCase(), style: header)),
          ],
        ),
        for (final s in device.offeredSources)
          TableRow(
            children: [
              Text(l10n.source(s), style: AppText.body.copyWith(color: t.textPrimary)),
              _field(
                context,
                key: AppKeys.gainMatchLevel(host, input, s),
                p: DeviceParameter.gainMatchingLevel(input, s),
                semantic: l10n.gainMatchSemantics(l10n.source(s), l10n.fieldLevel),
                unit: 'dB',
                decimals: 1,
                range: limits.gainMatchingDb,
                step: 0.5,
              ),
              _field(
                context,
                key: AppKeys.gainMatchDelay(host, input, s),
                p: DeviceParameter.gainMatchingDelay(input, s),
                semantic: l10n.gainMatchSemantics(l10n.source(s), l10n.fieldDelay),
                unit: 'ms',
                decimals: 2,
                range: limits.gainMatchingDelayMs,
                step: 0.1,
              ),
            ],
          ),
      ],
    );
  }

  Widget _field(
    BuildContext context, {
    required Key key,
    required DeviceParameter p,
    required String semantic,
    required String unit,
    required int decimals,
    required ValueRange range,
    required double step,
  }) => Align(
    alignment: Alignment.centerLeft,
    child: SyncParameterField(
      key: key,
      label: semantic,
      showLabel: false,
      value: device.value(p) as double?,
      state: device.stateOf(p),
      unit: unit,
      decimals: decimals,
      min: range.min,
      max: range.max,
      dragStep: step,
      enabled: device.canWrite(p),
      onSubmitted: (v) => fleet.setParameter(device.host, p, v),
    ),
  );
}
