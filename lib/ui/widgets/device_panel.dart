import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../app_shell.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'device_tools.dart';
import 'dynamics_panels.dart';
import 'network_setup_dialog.dart';
import 'sync_toggle.dart';

/// `Device` on the amp page (coordinator placement approved by Marvin,
/// Dec 2026): what concerns the whole amp. Identify, serial number and run
/// time exist on the newer platform only and are hidden on the older one.
/// Opening it reads device info and identify state (read only).
class DevicePanel extends StatefulWidget {
  const DevicePanel({super.key, required this.fleet, required this.device, this.controller});

  final Fleet fleet;
  final FleetDevice device;

  /// For `Tools` (scene slots, .sd files); without it the section is left
  /// out.
  final AppController? controller;

  @override
  State<DevicePanel> createState() => _DevicePanelState();
}

class _DevicePanelState extends State<DevicePanel> {
  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(DevicePanel old) {
    super.didUpdateWidget(old);
    if (old.device.host != widget.device.host) _read();
  }

  /// After the first frame: the reads notify the fleet.
  void _read() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final d = widget.device;
    if (!d.hasDeviceFunctions) return;
    widget.fleet.readDeviceInfo(d.host);
    widget.fleet.readIdentify(d.host);
    widget.fleet.readNetworkConfig(d.host);
  });

  /// Opens the network setup (U8). When the amp answers at another
  /// address afterwards, the amp page follows it.
  Future<void> _editNetwork() async {
    final d = widget.device;
    final shell = context.findAncestorStateOfType<AppShellState>();
    final controller = shell?.widget.controller;
    final current = d.networkConfig;
    if (controller == null || current == null) return;
    final at = await showNetworkSetupDialog(
      context,
      controller: controller,
      host: d.host,
      name: d.displayName,
      mac: current.mac,
      current: current,
    );
    if (at != null && at != d.host && shell != null && shell.mounted) shell.openDevice(at);
  }

  Future<void> _standby(bool on) async {
    final d = widget.device;
    final l10n = context.l10n;
    // Spec 9: confirm standby when any output carries signal.
    if (on && d.carriesSignal) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AppDialog(
          title: Text(l10n.standbyConfirmTitle(d.displayName)),
          content: Text(l10n.standbyConfirmBody),
          actions: [
            TextButton(
              key: AppKeys.standbyCancel,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: AppKeys.standbyConfirm,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.standby),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await widget.fleet.setStandby(d.host, on);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final fleet = widget.fleet;
    final host = d.host;
    final newer = d.hasDeviceFunctions;
    final can = d.controllable;
    final lock = DeviceParameter.rotaryLock;
    final lockBlock = d.writeBlock(lock);

    final sections = <Widget>[
      if (newer) _identify(context),
      if (newer) _info(context),
      if (newer) _network(context),
      BlockSection(
        title: l10n.deviceOperation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BlockRow(
              label: l10n.rotaryLock,
              child: SyncToggle(
                valueOnly: true,
                key: AppKeys.rotaryLock(host),
                label: l10n.rotaryLock,
                semanticLabel: l10n.ampField(d.displayName, l10n.rotaryLock),
                value: d.value(lock) as bool?,
                state: d.stateOf(lock),
                icon: Icons.lock_outline,
                onText: l10n.rotaryLocked,
                offText: l10n.rotaryFree,
                enabled: d.canWrite(lock),
                onChanged: (v) => fleet.setParameter(host, lock, v),
              ),
            ),
            if (lockBlock == null && d.parameters?.writePathOf(lock) == WritePath.stateImport)
              BlockNote(l10n.rotaryLockImportNote),
            if (lockBlock == WriteBlock.notTakenByImport) BlockNote(l10n.rotaryLockNotTaken),
            BlockRow(
              label: l10n.standby,
              child: SyncToggle(
                valueOnly: true,
                key: AppKeys.deviceStandby(host),
                label: l10n.standby,
                semanticLabel: l10n.ampField(d.displayName, l10n.standby),
                value: d.standby,
                state: d.stateOf(DeviceParameter.standby),
                icon: Icons.power_settings_new_rounded,
                activeColor: t.deviating,
                enabled: d.canWrite(DeviceParameter.standby),
                onChanged: _standby,
              ),
            ),
            BlockNote(l10n.standbyNote),
          ],
        ),
      ),
      _classAndBridge(context),
      if (widget.controller != null) DeviceToolsSection(controller: widget.controller!, device: d),
    ];

    return Column(
      key: AppKeys.devicePanel(host),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(spacing: AppSpace.m, runSpacing: AppSpace.m, children: sections),
        if (!can) BlockNote(l10n.deviceNotControllable, icon: Icons.cloud_off_outlined),
      ],
    );
  }

  /// Power class (from the name), the limiter maxima the Amp reports, the
  /// rated voltage the user enters, and the bridge state with the wiring
  /// warning (tools package). Read only towards the Amp.
  Widget _classAndBridge(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final locale = Localizations.localeOf(context).toString();
    String v(double x) => formatNumber(x, locale);
    final id = d.identity;
    final cls = d.classMaximum(0);
    final rated = widget.controller?.ratedVrmsOf(d.host);
    final gain = id?.maxGainDb;
    Widget text(String s, {Key? key, Color? color}) => Text(
      s,
      key: key,
      style: AppText.body.copyWith(color: color ?? t.textPrimary),
    );
    return BlockSection(
      key: AppKeys.classSection(d.host),
      title: l10n.classTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BlockRow(
            label: l10n.classFromName,
            child: text(
              id?.gainClass == null || gain == null
                  ? l10n.classUnknown
                  : [
                      l10n.classValue(id!.gainClass!, gain),
                      if (id.isHighVoltageVariant) l10n.classHighVoltage,
                    ].join(' · '),
            ),
          ),
          BlockRow(
            label: l10n.classMaxLabel,
            child: text(cls == null ? '–' : l10n.classMaxValue(v(cls.rmsVolts), v(cls.peakVolts))),
          ),
          BlockRow(
            label: l10n.classRated,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: AppKeys.classRated(d.host),
                onPressed: widget.controller == null ? null : () => _editRated(context, rated),
                child: Text(rated == null ? l10n.classRatedEnter : '${v(rated)} Vrms'),
              ),
            ),
          ),
          if (cls == null)
            BlockNote(l10n.classNoMax)
          else if (rated != null && cls.mismatches(rated))
            BlockNote(
              l10n.classMismatch(v(cls.rmsVolts), v(rated), v(80), v(cls.estimateReal(80, rated))),
              key: AppKeys.classMismatch(d.host),
              icon: Icons.warning_amber_rounded,
              color: t.error,
            )
          else if (rated != null)
            BlockNote(l10n.classMatches, icon: Icons.check_circle_outline, color: t.ok),
          for (var pair = 0; pair < 2; pair++)
            BlockRow(
              label: l10n.bridgePair(pair * 2 + 1, pair * 2 + 2),
              child: text(
                switch (d.bridge(pair)) {
                  null => '–',
                  0 => l10n.bridgeOff,
                  final b => l10n.bridgeOn(b),
                },
                key: AppKeys.bridgeState(d.host, pair),
                color: (d.bridge(pair) ?? 0) != 0 ? t.deviating : null,
              ),
            ),
          BlockNote(l10n.bridgeWiring, icon: Icons.cable_rounded, color: t.deviating),
          BlockNote(l10n.bridgeDerived, icon: Icons.help_outline, color: t.unverified),
        ],
      ),
    );
  }

  Future<void> _editRated(BuildContext context, double? current) async {
    final c = widget.controller;
    if (c == null) return;
    final result = await showDialog<(double?,)>(
      context: context,
      builder: (_) => _RatedDialog(amp: widget.device.displayName, current: current),
    );
    if (result == null) return;
    c.setRatedVrms(widget.device.host, result.$1);
  }

  Widget _identify(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final on = d.identify == true;
    final busy = d.identifyBusy;
    final secs = widget.fleet.identifyAutoOff.inSeconds;
    final status = d.identify == null
        ? '–'
        : on
        ? (d.identifyTimerRunning ? l10n.identifyOnFor(secs) : l10n.identifyOn)
        : l10n.identifyOff;
    return BlockSection(
      title: l10n.identifyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                label: l10n.identifySemantics(d.displayName, status),
                button: true,
                excludeSemantics: true,
                child: FilledButton.tonalIcon(
                  key: AppKeys.identify(d.host),
                  onPressed: d.controllable && !busy
                      ? () => widget.fleet.setIdentify(d.host, !on)
                      : null,
                  icon: Icon(on ? Icons.lightbulb : Icons.lightbulb_outline, size: 18),
                  label: Text(on ? l10n.identifyStop : l10n.identifyStart),
                ),
              ),
              const SizedBox(width: AppSpace.m),
              Expanded(
                child: Text(
                  status,
                  key: AppKeys.identifyState(d.host),
                  style: AppText.label.copyWith(color: on ? t.accent : t.textTertiary),
                ),
              ),
            ],
          ),
          BlockNote(l10n.identifyNote(secs)),
          if (d.identifyProblem != null)
            BlockNote(l10n.identifyFailed, icon: Icons.error_outline, color: t.error),
        ],
      ),
    );
  }

  Widget _info(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final info = d.deviceInfo;
    final minutes = info?.runTimeMinutes;
    final rows = <(Key, String, String)>[
      (
        AppKeys.deviceSerial(d.host),
        l10n.deviceSerial,
        info == null ? '–' : (info.serial ?? l10n.deviceSerialUnset),
      ),
      (
        AppKeys.deviceRunTime(d.host),
        l10n.deviceRunTime,
        info == null
            ? '–'
            : (minutes == null
                  ? l10n.deviceSerialUnset
                  : l10n.runTime(minutes ~/ 60, minutes % 60)),
      ),
      (AppKeys.deviceMac(d.host), l10n.deviceMac, info?.macText ?? '–'),
    ];
    return BlockSection(
      title: l10n.deviceInfoTitle,
      trailing: IconButton(
        key: AppKeys.deviceInfoRead(d.host),
        tooltip: l10n.readAgain,
        visualDensity: VisualDensity.compact,
        onPressed: d.controllable && !d.deviceInfoReading
            ? () => widget.fleet.readDeviceInfo(d.host)
            : null,
        icon: d.deviceInfoReading
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.refresh_rounded, size: 18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (key, label, value) in rows)
            Semantics(
              label: '$label, $value',
              excludeSemantics: true,
              child: BlockRow(
                label: label,
                child: SelectableText(
                  value,
                  key: key,
                  style: AppText.value.copyWith(color: t.textPrimary),
                ),
              ),
            ),
          if (d.deviceInfoProblem != null)
            BlockNote(l10n.deviceInfoFailed, icon: Icons.error_outline, color: t.error),
          BlockNote(l10n.deviceInfoNote),
        ],
      ),
    );
  }

  Widget _network(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final fleet = widget.fleet;
    final cfg = d.networkConfig;
    final mode = switch (cfg?.mode) {
      null when cfg == null => '–',
      NetworkMode.dhcp => l10n.networkModeDhcp,
      NetworkMode.staticIp => l10n.networkModeStatic,
      null => l10n.networkModeUnknown(cfg!.rawMode ?? 0),
    };
    final ipProblem = fleet.discovery[d.host]?.info?.ipProblem ?? false;
    final rows = <(Key, String, String)>[
      (AppKeys.networkMode(d.host), l10n.networkModeLabel, mode),
      (AppKeys.networkIp(d.host), l10n.networkIp, cfg?.ipText ?? '–'),
      (AppKeys.networkMask(d.host), l10n.networkMask, cfg?.maskText ?? '–'),
      (AppKeys.networkGateway(d.host), l10n.networkGateway, cfg?.gatewayText ?? '–'),
    ];
    return BlockSection(
      key: AppKeys.networkSection(d.host),
      title: l10n.networkTitle,
      trailing: IconButton(
        key: AppKeys.networkRead(d.host),
        tooltip: l10n.readAgain,
        visualDensity: VisualDensity.compact,
        onPressed: d.controllable && !d.networkReading
            ? () => fleet.readNetworkConfig(d.host)
            : null,
        icon: d.networkReading
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.refresh_rounded, size: 18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (key, label, value) in rows)
            Semantics(
              label: '$label, $value',
              excludeSemantics: true,
              child: BlockRow(
                label: label,
                child: SelectableText(
                  value,
                  key: key,
                  style: AppText.value.copyWith(color: t.textPrimary),
                ),
              ),
            ),
          if (ipProblem)
            BlockNote(
              l10n.networkIpProblemNote,
              key: AppKeys.networkIpProblem(d.host),
              icon: Icons.warning_amber_rounded,
              color: t.deviating,
            ),
          if (d.networkProblem != null)
            BlockNote(l10n.networkReadFailed, icon: Icons.error_outline, color: t.error),
          const SizedBox(height: AppSpace.s),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: l10n.ampField(d.displayName, l10n.networkEdit),
              button: true,
              excludeSemantics: true,
              child: OutlinedButton.icon(
                key: AppKeys.networkEdit(d.host),
                onPressed: d.controllable && cfg != null && cfg.mode != null ? _editNetwork : null,
                icon: const Icon(Icons.lan_outlined, size: 18),
                label: Text(l10n.networkEdit),
              ),
            ),
          ),
          BlockNote(l10n.networkNote),
        ],
      ),
    );
  }
}

/// `Device` segment next to the channel selector of the amp page.
class DeviceSegment extends StatelessWidget {
  const DeviceSegment({super.key, required this.selected, required this.onTap, required this.host});

  final bool selected;
  final VoidCallback onTap;
  final String host;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Semantics(
      label: l10n.deviceSegment,
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: t.bgSurface,
          borderRadius: BorderRadius.circular(AppRadii.control + 1),
          border: Border.all(color: t.borderHairline),
        ),
        child: InkWell(
          key: AppKeys.deviceSelect(host),
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.control - 2),
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
            decoration: BoxDecoration(
              color: selected ? t.bgElevated : null,
              borderRadius: BorderRadius.circular(AppRadii.control - 2),
              border: selected ? Border.all(color: t.borderHairline) : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.memory_rounded,
                  size: 15,
                  color: selected ? t.textPrimary : t.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  l10n.deviceSegment,
                  style: AppText.label.copyWith(
                    color: selected ? t.textPrimary : t.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Entry of the rated output voltage (Vrms, 10–400; empty removes it).
/// Returns `(volts,)` or null when cancelled.
class _RatedDialog extends StatefulWidget {
  const _RatedDialog({required this.amp, required this.current});
  final String amp;
  final double? current;

  @override
  State<_RatedDialog> createState() => _RatedDialogState();
}

class _RatedDialogState extends State<_RatedDialog> {
  late final TextEditingController _field = TextEditingController();
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final v = widget.current;
    if (v != null) _field.text = formatNumber(v, Localizations.localeOf(context).toString());
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final raw = _field.text.trim();
    final parsed = raw.isEmpty ? null : parseNumber(raw);
    final ok = raw.isEmpty || (parsed != null && parsed >= 10 && parsed <= 400);
    return AppDialog(
      title: Text(l10n.classRatedDialogTitle(widget.amp)),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.classRatedDialogBody),
            const SizedBox(height: AppSpace.m),
            TextField(
              key: AppKeys.classRatedField,
              controller: _field,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                suffixText: 'Vrms',
                errorText: ok ? null : l10n.classRatedInvalid,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppKeys.classRatedSave,
          onPressed: ok ? () => Navigator.of(context).pop((parsed,)) : null,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
