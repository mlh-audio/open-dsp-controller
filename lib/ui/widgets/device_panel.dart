import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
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
import 'hold_button.dart';
import 'network_setup_dialog.dart';
import 'state_badges.dart';

/// The amp page (design v4, DECISIONS 5; mockups mac_48, ipad_38): what
/// concerns the whole amp, in two columns on Mac and iPad landscape. Left:
/// Amp (names, identify), Amp-Daten (read only), Leistung und Brücke.
/// Right: Netzwerk, Bedienung am Amp, Speicherplätze und Dateien im Amp.
///
/// Opening it reads device info, identify, the amp's own name, the network
/// setup and the slot directory (read only). Functions of firmware 1.19
/// stay visible on a 1.18 amp, greyed with "nur Firmware 1.19".
class DevicePanel extends StatefulWidget {
  const DevicePanel({super.key, required this.fleet, required this.device, this.controller});

  final Fleet fleet;
  final FleetDevice device;

  /// Show data (names, rated voltage) and the slot and file tools; without
  /// it those parts are left out (widget tests of single sections).
  final AppController? controller;

  /// Width from which the page shows two columns.
  static const double twoColumnWidth = 860;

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

  bool get _offline => widget.controller?.mode == AppMode.offline;

  /// After the first frame: the reads notify the fleet.
  void _read() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _offline) return;
    final d = widget.device;
    if (d.controllable && widget.controller != null) {
      widget.fleet.readSceneDirectory(d.host);
    }
    if (!d.hasDeviceFunctions) return;
    widget.fleet.readDeviceInfo(d.host);
    widget.fleet.readIdentify(d.host);
    widget.fleet.readCustomerName(d.host);
    widget.fleet.readNetworkConfig(d.host);
  });

  /// Opens the network setup (U8; confirm step = 2 s hold). When the amp
  /// answers at another address afterwards, the amp page follows it.
  Future<void> _editNetwork() async {
    final d = widget.device;
    final shell = context.findAncestorStateOfType<AppShellState>();
    final controller = shell?.widget.controller ?? widget.controller;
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = widget.device;
    final left = <Widget>[_amp(context), _data(context), _power(context)];
    final right = <Widget>[
      _network(context),
      _operation(context),
      if (widget.controller != null) DeviceToolsSection(controller: widget.controller!, device: d),
    ];
    Widget column(List<Widget> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, w) in items.indexed) ...[if (i > 0) const SizedBox(height: AppSpace.l), w],
      ],
    );
    return Column(
      key: AppKeys.devicePanel(d.host),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!d.controllable && !_offline)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.m),
            child: AmpNote(l10n.deviceNotControllable, level: StatusLevel.offline),
          ),
        LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < DevicePanel.twoColumnWidth) return column([...left, ...right]);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: column(left)),
                const SizedBox(width: AppSpace.l),
                Expanded(child: column(right)),
              ],
            );
          },
        ),
      ],
    );
  }

  // -- Amp ---------------------------------------------------------------------

  Widget _amp(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final c = widget.controller;
    final newer = d.hasDeviceFunctions;
    final live = d.controllable && !_offline;
    final secs = widget.fleet.identifyAutoOff.inSeconds;
    final on = d.identify == true;
    final identifyStatus = d.identify == null
        ? '–'
        : on
        ? (d.identifyTimerRunning ? l10n.identifyOnFor(secs) : l10n.identifyOn)
        : l10n.ampIdentifyOff(secs);
    return AmpSection(
      title: l10n.deviceSegment,
      children: [
        if (c != null) ...[
          AmpRow(
            label: l10n.ampNameInShow,
            child: _CommitField(
              key: AppKeys.ampNameField(d.host),
              value: d.displayName,
              semanticLabel: l10n.ampNameInShow,
              maxLength: 40,
              onCommit: (v) => v.trim().isNotEmpty && c.renameAmp(d.host, v.trim()),
            ),
          ),
          AmpRow(
            label: l10n.ampLocation,
            child: _CommitField(
              key: AppKeys.ampLocationField(d.host),
              value: c.locationOf(d.host),
              semanticLabel: l10n.ampLocation,
              placeholder: l10n.addLocation,
              maxLength: 40,
              onCommit: (v) => c.setAmpLocation(d.host, v.trim()),
            ),
          ),
        ],
        AmpRow(
          label: l10n.ampNameInAmp,
          help: l10n.ampNameInAmpHelp,
          child: Row(
            children: [
              Flexible(
                child: _CommitField(
                  key: AppKeys.ampCustomerName(d.host),
                  value: newer ? (d.customerName ?? '') : '',
                  semanticLabel: l10n.ampNameInAmp,
                  enabled: newer && live && d.customerName != null && !d.customerNameBusy,
                  maxLength: 32,
                  validate: (v) {
                    try {
                      const ParameterCommands().customerName(v);
                      return null;
                    } on ValidationException {
                      return l10n.ampNameInAmpInvalid;
                    }
                  },
                  onCommit: (v) {
                    widget.fleet.setCustomerName(d.host, v);
                    return true;
                  },
                ),
              ),
              const SizedBox(width: AppSpace.m),
              Text(
                l10n.ampNameInAmpOnlyNewer,
                style: AppText.label.copyWith(color: t.textTertiary),
              ),
            ],
          ),
        ),
        if (d.customerNameProblem != null)
          AmpNote(l10n.ampNameInAmpFailed, level: StatusLevel.error),
        AmpRow(
          label: l10n.identifyTitle,
          help: l10n.ampIdentifyHelp(secs),
          child: Row(
            children: [
              Semantics(
                label: l10n.identifySemantics(d.displayName, identifyStatus),
                button: true,
                excludeSemantics: true,
                child: OutlinedButton.icon(
                  key: AppKeys.identify(d.host),
                  onPressed: newer && live && !d.identifyBusy
                      ? () => widget.fleet.setIdentify(d.host, !on)
                      : null,
                  icon: Icon(on ? Icons.lightbulb : Icons.lightbulb_outline, size: 16),
                  label: Text(on ? l10n.identifyStop : l10n.identifyStart),
                ),
              ),
              const SizedBox(width: AppSpace.m),
              Flexible(
                child: Text(
                  newer ? identifyStatus : l10n.ampNameInAmpOnlyNewer,
                  key: AppKeys.identifyState(d.host),
                  style: AppText.label.copyWith(color: on ? t.accent : t.textTertiary),
                ),
              ),
            ],
          ),
        ),
        if (d.identifyProblem != null) AmpNote(l10n.identifyFailed, level: StatusLevel.error),
      ],
    );
  }

  // -- Amp-Daten -----------------------------------------------------------------

  Widget _data(BuildContext context) {
    final l10n = context.l10n;
    final d = widget.device;
    final newer = d.hasDeviceFunctions;
    final info = d.deviceInfo;
    final minutes = info?.runTimeMinutes;
    final locale = Localizations.localeOf(context).toString();
    final firmware = switch (d.generation) {
      PlatformGeneration.v118 => '1.18',
      PlatformGeneration.v119 => '1.19',
      _ => '–',
    };
    final rows = <(Key?, String, String?, String)>[
      (null, l10n.ampModel, null, l10n.ampModelValue(4, DeviceParameter.channelCount)),
      (null, l10n.ampFirmware, null, firmware),
      if (newer) ...[
        (
          AppKeys.deviceSerial(d.host),
          l10n.deviceSerial,
          null,
          info == null ? '–' : (info.serial ?? l10n.deviceSerialUnset),
        ),
        (
          AppKeys.deviceRunTime(d.host),
          l10n.deviceRunTime,
          l10n.ampRunTimeHelp,
          info == null
              ? '–'
              : minutes == null
              ? l10n.deviceSerialUnset
              : l10n.ampRunTimeHours(NumberFormat.decimalPattern(locale).format(minutes ~/ 60)),
        ),
        (AppKeys.deviceMac(d.host), l10n.deviceMac, null, info?.macText ?? '–'),
      ],
    ];
    return AmpSection(
      title: l10n.deviceInfoTitle,
      trailing: newer
          ? _RefreshButton(
              key: AppKeys.deviceInfoRead(d.host),
              busy: d.deviceInfoReading,
              onPressed: d.controllable && !_offline
                  ? () => widget.fleet.readDeviceInfo(d.host)
                  : null,
            )
          : null,
      children: [
        for (final (key, label, help, value) in rows)
          Semantics(
            container: true,
            label: '$label, $value',
            excludeSemantics: true,
            child: AmpRow(
              label: label,
              help: help,
              child: _Value(value, id: key),
            ),
          ),
        if (d.deviceInfoProblem != null) AmpNote(l10n.deviceInfoFailed, level: StatusLevel.error),
        AmpNote(newer ? l10n.ampDataNote : l10n.ampDataOlder),
      ],
    );
  }

  // -- Leistung und Brücke ---------------------------------------------------------

  Widget _power(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final locale = Localizations.localeOf(context).toString();
    String v(double x) => formatNumber(x, locale);
    final cls = d.classMaximum(0);
    final rated = widget.controller?.ratedVrmsOf(d.host);
    final mismatch = cls != null && rated != null && cls.mismatches(rated);
    return AmpSection(
      key: AppKeys.classSection(d.host),
      title: l10n.ampPowerTitle,
      children: [
        AmpRow(
          label: l10n.ampMaxVoltage,
          help: l10n.ampMaxVoltageHelp,
          child: Wrap(
            spacing: AppSpace.m,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Value(cls == null ? '–' : l10n.classMaxValue(v(cls.rmsVolts), v(cls.peakVolts))),
              if (cls != null)
                Text(l10n.ampReportedByAmp, style: AppText.label.copyWith(color: t.textTertiary)),
            ],
          ),
        ),
        if (widget.controller != null)
          AmpRow(
            label: l10n.ampRated,
            child: Wrap(
              spacing: AppSpace.m,
              runSpacing: AppSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (rated == null)
                  Text(l10n.ampRatedNone, style: AppText.body.copyWith(color: t.textTertiary))
                else
                  _Value('${v(rated)} Vrms'),
                if (rated != null && cls != null)
                  StatusText(
                    mismatch ? StatusLevel.warning : StatusLevel.ok,
                    mismatch ? l10n.ampRatedDiffers : l10n.ampRatedFits,
                  ),
                OutlinedButton(
                  key: AppKeys.classRated(d.host),
                  onPressed: () => _editRated(context, rated),
                  child: Text(rated == null ? l10n.ampRatedEnter : l10n.ampRatedChange),
                ),
              ],
            ),
          ),
        if (cls == null)
          AmpNote(l10n.classNoMax)
        else if (mismatch)
          AmpNote(
            l10n.ampRatedMismatch(v(cls.rmsVolts), v(rated), v(80), v(cls.estimateReal(80, rated))),
            key: AppKeys.classMismatch(d.host),
            level: StatusLevel.warning,
          ),
        for (var pair = 0; pair < 2; pair++)
          AmpRow(
            label: l10n.ampBridge(pair * 2 + 1, pair * 2 + 2),
            help: l10n.ampBridgeHelp,
            child: _Value(
              switch (d.bridge(pair)) {
                null => '–',
                0 => l10n.bridgeOff,
                _ => l10n.ampBridgeOn,
              },
              id: AppKeys.bridgeState(d.host, pair),
              color: (d.bridge(pair) ?? 0) != 0 ? t.deviating : null,
            ),
          ),
        AmpNote(l10n.ampBridgeWiring, level: StatusLevel.warning),
      ],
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

  // -- Netzwerk ------------------------------------------------------------------

  Widget _network(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final d = widget.device;
    final fleet = widget.fleet;
    final newer = d.hasDeviceFunctions;
    final cfg = d.networkConfig;
    final mode = switch (cfg?.mode) {
      null when cfg == null => '–',
      NetworkMode.dhcp => l10n.networkModeDhcp,
      NetworkMode.staticIp => l10n.networkModeStatic,
      null => l10n.networkModeUnknown(cfg!.rawMode ?? 0),
    };
    final ipProblem = fleet.discovery[d.host]?.info?.ipProblem ?? false;
    final rows = <(Key, String, String)>[
      if (newer) (AppKeys.networkMode(d.host), l10n.networkModeLabel, mode),
      (AppKeys.networkIp(d.host), l10n.networkIp, cfg?.ipText ?? d.host),
      if (newer) ...[
        (AppKeys.networkMask(d.host), l10n.networkMask, cfg?.maskText ?? '–'),
        (AppKeys.networkGateway(d.host), l10n.networkGateway, cfg?.gatewayText ?? '–'),
      ],
    ];
    final live = d.controllable && !_offline;
    return AmpSection(
      key: AppKeys.networkSection(d.host),
      title: l10n.networkTitle,
      trailing: newer
          ? _RefreshButton(
              key: AppKeys.networkRead(d.host),
              busy: d.networkReading,
              onPressed: live ? () => fleet.readNetworkConfig(d.host) : null,
            )
          : null,
      children: [
        for (final (key, label, value) in rows)
          Semantics(
            container: true,
            label: '$label, $value',
            excludeSemantics: true,
            child: AmpRow(
              label: label,
              child: _Value(value, id: key),
            ),
          ),
        if (ipProblem)
          AmpNote(
            l10n.networkIpProblemNote,
            key: AppKeys.networkIpProblem(d.host),
            level: StatusLevel.warning,
          ),
        if (d.networkProblem != null) AmpNote(l10n.networkReadFailed, level: StatusLevel.error),
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s),
          child: Row(
            children: [
              Semantics(
                label: l10n.ampField(d.displayName, l10n.networkEdit),
                button: true,
                excludeSemantics: true,
                child: OutlinedButton(
                  key: AppKeys.networkEdit(d.host),
                  onPressed: newer && live && cfg != null && cfg.mode != null ? _editNetwork : null,
                  child: Text(l10n.networkEdit),
                ),
              ),
              if (!newer) ...[
                const SizedBox(width: AppSpace.m),
                Flexible(
                  child: Text(
                    l10n.ampNameInAmpOnlyNewer,
                    style: AppText.label.copyWith(color: t.textTertiary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // -- Bedienung am Amp -------------------------------------------------------------

  Widget _operation(BuildContext context) {
    final l10n = context.l10n;
    final d = widget.device;
    final fleet = widget.fleet;
    final host = d.host;
    final lock = DeviceParameter.rotaryLock;
    final lockBlock = d.writeBlock(lock);
    final standby = d.standby;
    final canStandby = d.canWrite(DeviceParameter.standby) && !_offline && standby != null;
    final sending = d.stateOf(DeviceParameter.standby) == ParameterSyncState.sending;
    return AmpSection(
      title: l10n.ampOperationTitle,
      children: [
        AmpRow(
          label: l10n.rotaryLock,
          child: Builder(
            builder: (context) {
              final locked = d.value(lock) as bool?;
              final usable = d.canWrite(lock) && !_offline && locked != null;
              final word = locked == true ? l10n.ampRotaryLocked : l10n.ampRotaryFree;
              return Semantics(
                label: l10n.toggleSemantics(
                  l10n.ampField(d.displayName, l10n.rotaryLock),
                  word,
                  l10n.parameterState(d.stateOf(lock)),
                ),
                toggled: locked,
                enabled: usable,
                excludeSemantics: true,
                child: Row(
                  children: [
                    Switch(
                      key: AppKeys.rotaryLock(host),
                      value: locked == true,
                      onChanged: usable ? (v) => fleet.setParameter(host, lock, v) : null,
                    ),
                    const SizedBox(width: AppSpace.m),
                    Flexible(
                      child: Text(
                        word,
                        style: AppText.label.copyWith(color: AppTokens.of(context).textTertiary),
                      ),
                    ),
                    const SizedBox(width: 4),
                    ParameterStateGlyph(d.stateOf(lock)),
                  ],
                ),
              );
            },
          ),
        ),
        if (lockBlock == null && d.parameters?.writePathOf(lock) == WritePath.stateImport)
          AmpNote(l10n.rotaryLockImportNote),
        if (lockBlock == WriteBlock.notTakenByImport) AmpNote(l10n.rotaryLockNotTaken),
        AmpRow(
          label: l10n.standby,
          child: Wrap(
            spacing: AppSpace.m,
            runSpacing: AppSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                label: l10n.ampField(d.displayName, l10n.standby),
                button: true,
                excludeSemantics: true,
                child: OutlinedButton.icon(
                  key: AppKeys.deviceStandby(host),
                  onPressed: canStandby && !sending
                      ? () => showStandbyDialog(context, fleet, d, on: !standby)
                      : null,
                  icon: const Icon(Icons.power_settings_new_rounded, size: 16),
                  label: Text(standby == true ? l10n.ampStandbyOff : l10n.ampStandbyOn),
                ),
              ),
              if (standby == true)
                StatusText(StatusLevel.warning, l10n.ampStandbyActive)
              else if (sending)
                StatusText(StatusLevel.sending, l10n.paramSending),
            ],
          ),
        ),
        AmpNote(l10n.ampStandbyNote),
      ],
    );
  }
}

/// Asks before standby goes on or off (DECISIONS 5, guard level 2: the
/// whole amp suddenly silent or loud): 2 s hold, Esc cancels, Enter never
/// fires. Sends and verifies through the fleet.
Future<void> showStandbyDialog(
  BuildContext context,
  Fleet fleet,
  FleetDevice device, {
  required bool on,
}) async {
  final l10n = context.l10n;
  final signal = [
    for (var ch = 0; ch < DeviceParameter.channelCount; ch++)
      if (device.carriesSignalOn(ch)) channelName(context, device, ch),
  ];
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AppDialog(
      key: AppKeys.standbyDialog,
      title: Text(
        on
            ? l10n.standbyConfirmTitle(device.displayName)
            : l10n.ampStandbyOffTitle(device.displayName),
      ),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              !on
                  ? l10n.ampStandbyOffBody
                  : signal.isEmpty
                  ? l10n.ampStandbyBodyQuiet
                  : l10n.standbyConfirmBody,
            ),
            if (on && signal.isNotEmpty)
              AmpNote(l10n.ampStandbyAffected(signal.join(', ')), level: StatusLevel.warning),
            AmpNote(l10n.ampHoldKeysNote, plain: true),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.standbyCancel,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        HoldButton(
          key: AppKeys.standbyHold,
          icon: Icons.touch_app_outlined,
          label: on ? l10n.ampStandbyHold : l10n.ampStandbyOffHold,
          text: on ? l10n.ampStandbyHold : l10n.ampStandbyOffHold,
          hold: const Duration(seconds: 2),
          onConfirmed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
  if (ok != true) return;
  await fleet.setStandby(device.host, on);
}

/// Name of output [ch] of [d] as the user named it, else "Ausgang n".
String channelName(BuildContext context, FleetDevice d, int ch) {
  final stored = d.speakerName(ch);
  return stored == null || stored.trim().isEmpty
      ? context.l10n.channel(ChannelIo.output, ch)
      : stored;
}

// -- Building blocks of the amp page ----------------------------------------------

/// One section of the amp page: flat panel, title row with an optional
/// action on the right, hairline, rows.
class AmpSection extends StatelessWidget {
  const AmpSection({super.key, required this.title, required this.children, this.trailing});

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: title,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.bgSurface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: t.borderHairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 48,
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpace.l, right: AppSpace.s),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 15),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: t.borderHairline),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.s, AppSpace.l, AppSpace.m),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label and value of the amp page. [help] adds the violet "?" (not yet
/// verified on an amp) with the explanation as tooltip.
class AmpRow extends StatelessWidget {
  const AmpRow({super.key, required this.label, required this.child, this.help});

  final String label;
  final String? help;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: LayoutBuilder(
        builder: (context, box) {
          final labelWidth = (box.maxWidth * 0.34).clamp(130.0, 250.0);
          return Row(
            children: [
              SizedBox(
                width: labelWidth,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(label, style: AppText.body.copyWith(color: t.textSecondary)),
                    ),
                    if (help != null) ...[const SizedBox(width: 6), UnverifiedMark(help!)],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: Align(alignment: Alignment.centerLeft, child: child),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The small violet question mark of "noch nicht am Amp geprüft"; the
/// explanation is its tooltip and screen reader text.
class UnverifiedMark extends StatelessWidget {
  const UnverifiedMark(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final look = statusLook(StatusLevel.unverified, t);
    return Tooltip(
      message: text,
      child: Semantics(
        label: text,
        child: Icon(look.icon, size: 15, color: look.color),
      ),
    );
  }
}

/// A note line with the status glyph of [level] (design v4: glyph + colour
/// + text). [plain] = no glyph (small print under dialog buttons).
class AmpNote extends StatelessWidget {
  const AmpNote(this.text, {super.key, this.level = StatusLevel.info, this.plain = false});

  final String text;
  final StatusLevel level;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final look = statusLook(level, t);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!plain) ...[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(look.icon, size: look.sizeFor(16), color: look.color),
            ),
            const SizedBox(width: AppSpace.s),
          ],
          Expanded(
            child: Text(
              text,
              style: AppText.label.copyWith(
                color: level == StatusLevel.error || level == StatusLevel.warning
                    ? t.textPrimary
                    : t.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Glyph and word of a state, inline after a value ("● passt").
class StatusText extends StatelessWidget {
  const StatusText(this.level, this.text, {super.key});
  final StatusLevel level;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final look = statusLook(level, t);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(look.icon, size: look.sizeFor(14), color: look.color),
        const SizedBox(width: 5),
        Text(
          text,
          style: AppText.label.copyWith(
            color: level == StatusLevel.ok ? t.textTertiary : look.color,
          ),
        ),
      ],
    );
  }
}

/// A read value; [id] keys the text itself (tests read it).
class _Value extends StatelessWidget {
  const _Value(this.text, {this.id, this.color});
  final String text;
  final Key? id;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SelectableText(
      text,
      key: id,
      style: AppText.value.copyWith(color: color ?? t.textPrimary),
    );
  }
}

class _RefreshButton extends StatelessWidget {
  const _RefreshButton({super.key, required this.busy, required this.onPressed});
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.readAgain,
    visualDensity: VisualDensity.compact,
    onPressed: busy ? null : onPressed,
    icon: busy
        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
        : const Icon(Icons.refresh_rounded, size: 18),
  );
}

/// A text field that takes its value on Enter or when focus leaves it;
/// Escape brings the old value back. [onCommit] returns false when the
/// value was not taken (the field shows the old value again).
class _CommitField extends StatefulWidget {
  const _CommitField({
    super.key,
    required this.value,
    required this.onCommit,
    required this.semanticLabel,
    this.enabled = true,
    this.placeholder,
    this.maxLength,
    this.validate,
  });

  final String value;
  final bool Function(String value) onCommit;
  final String semanticLabel;
  final bool enabled;
  final String? placeholder;
  final int? maxLength;

  /// An error text for an invalid value, or null.
  final String? Function(String value)? validate;

  @override
  State<_CommitField> createState() => _CommitFieldState();
}

class _CommitFieldState extends State<_CommitField> {
  late final TextEditingController _text = TextEditingController(text: widget.value);
  late final FocusNode _focus = FocusNode(
    onKeyEvent: (node, e) {
      if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
        _revert();
        node.unfocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    },
  )..addListener(_focusChanged);
  String? _error;

  @override
  void didUpdateWidget(_CommitField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && widget.value != _text.text) _text.text = widget.value;
  }

  void _focusChanged() {
    if (!_focus.hasFocus) _commit();
  }

  void _revert() => setState(() {
    _text.text = widget.value;
    _error = null;
  });

  void _commit() {
    final v = _text.text;
    if (v == widget.value) {
      if (_error != null) setState(() => _error = null);
      return;
    }
    final error = widget.validate?.call(v);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    if (!widget.onCommit(v)) _revert();
    setState(() => _error = null);
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Semantics(
        label: widget.semanticLabel,
        textField: true,
        child: TextField(
          controller: _text,
          focusNode: _focus,
          enabled: widget.enabled,
          maxLength: widget.maxLength,
          style: AppText.body,
          decoration: InputDecoration(
            hintText: widget.placeholder,
            counterText: '',
            errorText: _error,
            errorMaxLines: 3,
          ),
          onSubmitted: (_) => _commit(),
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
      title: Text(l10n.ampRatedDialogTitle(widget.amp)),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.ampRatedDialogBody),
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

/// `Amp` segment next to the channel selector of the amp page.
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
