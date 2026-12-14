import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../problem_texts.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'app_dialog.dart';
import 'hold_button.dart';

/// Changes the network setup of one amp (U8, newer platform): edit (DHCP
/// or static), confirm with before/after, then run [NetworkChange] and show
/// its outcome. Returns the address the amp answers at afterwards (null
/// when nothing was sent).
///
/// [current] is the setup read from the amp; it is also the way back. From
/// the discovery list ([opened] false) it is usually unknown.
Future<String?> showNetworkSetupDialog(
  BuildContext context, {
  required AppController controller,
  required String host,
  required String name,
  required List<int> mac,
  NetworkConfig? current,
  bool opened = true,
}) => showDialog<String>(
  context: context,
  barrierDismissible: false,
  builder: (context) => NetworkSetupDialog(
    controller: controller,
    host: host,
    name: name,
    mac: mac,
    current: current,
    opened: opened,
  ),
);

enum _Step { edit, confirm, run }

class NetworkSetupDialog extends StatefulWidget {
  const NetworkSetupDialog({
    super.key,
    required this.controller,
    required this.host,
    required this.name,
    required this.mac,
    this.current,
    this.opened = true,
  });

  final AppController controller;
  final String host;
  final String name;
  final List<int> mac;
  final NetworkConfig? current;
  final bool opened;

  @override
  State<NetworkSetupDialog> createState() => _NetworkSetupDialogState();
}

/// Why a field is not usable.
enum _FieldError { invalid, mask, netOrBroadcast, reserved, gatewayOutside, gatewaySelf, inUse }

class _NetworkSetupDialogState extends State<NetworkSetupDialog> {
  _Step _step = _Step.edit;
  late NetworkMode _mode;
  late final TextEditingController _ip;
  late final TextEditingController _mask;
  late final TextEditingController _gateway;
  List<String>? _local;
  NetworkChange? _change;

  @override
  void initState() {
    super.initState();
    final c = widget.current;
    _mode = c?.mode ?? NetworkMode.staticIp;
    final hasIp = c != null && c.ip.any((b) => b != 0);
    _ip = TextEditingController(text: hasIp ? c.ipText : widget.host);
    _mask = TextEditingController(
      text: c != null && c.mask.any((b) => b != 0) ? c.maskText : '255.255.255.0',
    );
    _gateway = TextEditingController(text: c?.gatewayText ?? '0.0.0.0');
    final local = widget.controller.fleet?.localAddresses;
    if (local != null) {
      local().then((v) {
        if (mounted) setState(() => _local = v);
      });
    }
  }

  @override
  void dispose() {
    _ip.dispose();
    _mask.dispose();
    _gateway.dispose();
    _change?.removeListener(_changed);
    _change?.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  static List<int>? _parse(String s) {
    try {
      return NetworkConfig.parseIpv4(s);
    } on FormatException {
      return null;
    }
  }

  static int _u32(List<int> b) => (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3];

  /// The name of another amp (other MAC) that answers at [ip], if any.
  String? _usedBy(String ip) {
    final fleet = widget.controller.fleet;
    if (fleet == null) return null;
    final own = formatMac(widget.mac);
    for (final d in fleet.discovered) {
      if (d.host == ip && d.info?.macText != own) {
        return fleet.device(d.host)?.displayName ?? d.info?.name ?? d.host;
      }
    }
    for (final d in fleet.devices) {
      if (d.host == ip && d.host != widget.host && d.info?.macText != own) return d.displayName;
    }
    return null;
  }

  /// Field errors of the static form (empty when usable).
  ({_FieldError? ip, _FieldError? mask, _FieldError? gateway, String? usedBy}) _check() {
    final ip = _parse(_ip.text);
    final mask = _parse(_mask.text);
    final gw = _parse(_gateway.text);
    _FieldError? eIp = ip == null ? _FieldError.invalid : null;
    _FieldError? eMask = mask == null ? _FieldError.invalid : null;
    _FieldError? eGw = gw == null ? _FieldError.invalid : null;
    String? usedBy;
    if (mask != null) {
      final m = _u32(mask);
      var bits = 0;
      while (bits < 32 && (m >> (31 - bits)) & 1 == 1) {
        bits++;
      }
      final contiguous = bits > 0 && ((0xFFFFFFFF << (32 - bits)) & 0xFFFFFFFF) == m;
      if (!contiguous || bits > 30) eMask = _FieldError.mask;
    }
    if (ip != null && eIp == null) {
      if (ip[0] == 0 || ip[0] == 127 || ip[0] >= 224) {
        eIp = _FieldError.reserved;
      } else if (mask != null && eMask == null) {
        final m = _u32(mask);
        final hostPart = _u32(ip) & ~m & 0xFFFFFFFF;
        if (hostPart == 0 || hostPart == (~m & 0xFFFFFFFF)) eIp = _FieldError.netOrBroadcast;
      }
      if (eIp == null) {
        usedBy = _usedBy(ip.join('.'));
        if (usedBy != null) eIp = _FieldError.inUse;
      }
    }
    if (gw != null && ip != null && mask != null && eMask == null && _u32(gw) != 0) {
      final m = _u32(mask);
      if ((_u32(gw) & m) != (_u32(ip) & m)) {
        eGw = _FieldError.gatewayOutside;
      } else if (_u32(gw) == _u32(ip)) {
        eGw = _FieldError.gatewaySelf;
      }
    }
    return (ip: eIp, mask: eMask, gateway: eGw, usedBy: usedBy);
  }

  /// The setup the form describes, or null while it is not usable.
  NetworkConfig? _target() {
    if (_mode == NetworkMode.dhcp) return NetworkConfig.dhcp(widget.mac);
    final e = _check();
    if (e.ip != null || e.mask != null || e.gateway != null) return null;
    try {
      return NetworkConfig.staticIp(
        widget.mac,
        ip: _ip.text,
        mask: _mask.text,
        gateway: _gateway.text,
      );
    } on FormatException {
      return null;
    }
  }

  bool _same(NetworkConfig t) {
    final c = widget.current;
    return c != null && NetworkChange.matches(c, t);
  }

  /// False when this computer has no address in the new static subnet
  /// (unknown: true).
  bool get _reachable {
    final local = _local;
    final ip = _parse(_ip.text);
    final mask = _parse(_mask.text);
    if (_mode != NetworkMode.staticIp || local == null || ip == null || mask == null) return true;
    final m = _u32(mask);
    final net = _u32(ip) & m;
    return local.any((a) {
      final b = _parse(a);
      return b != null && (_u32(b) & m) == net;
    });
  }

  String _errorText(_FieldError e, String? usedBy) {
    final l10n = context.l10n;
    return switch (e) {
      _FieldError.invalid => l10n.networkErrInvalid,
      _FieldError.mask => l10n.networkErrMask,
      _FieldError.netOrBroadcast => l10n.networkErrNetOrBroadcast,
      _FieldError.reserved => l10n.networkErrReserved,
      _FieldError.gatewayOutside => l10n.networkErrGatewayOutside,
      _FieldError.gatewaySelf => l10n.networkErrGatewaySelf,
      _FieldError.inUse => l10n.networkErrInUse(usedBy ?? ''),
    };
  }

  void _apply() {
    final target = _target();
    if (target == null) return;
    final change = widget.controller.startNetworkChange(
      widget.host,
      target,
      previous: widget.current,
      opened: widget.opened,
    );
    change.addListener(_changed);
    setState(() {
      _change = change;
      _step = _Step.run;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, content, actions) = switch (_step) {
      _Step.edit => (l10n.networkDialogTitle(widget.name), _edit(context), _editActions(context)),
      _Step.confirm => (
        l10n.networkConfirmTitle(widget.name),
        _confirm(context),
        _confirmActions(context),
      ),
      _Step.run => (l10n.networkDialogTitle(widget.name), _run(context), _runActions(context)),
    };
    // A running change cannot be closed (Escape, back): it ends on its
    // own, with the way back when needed.
    return PopScope(
      canPop: _change?.running != true,
      child: AppDialog(
        key: AppKeys.networkDialog,
        title: Text(title),
        content: SizedBox(width: 460, child: SingleChildScrollView(child: content)),
        actions: actions,
      ),
    );
  }

  // ---------------------------------------------------------------- edit

  Widget _edit(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final static = _mode == NetworkMode.staticIp;
    final e = _check();
    Widget field(
      Key key,
      TextEditingController c,
      String label,
      _FieldError? err, {
      String? hint,
    }) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.m),
      child: TextField(
        key: key,
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          helperText: hint,
          errorText: err == null ? null : _errorText(err, e.usedBy),
          errorMaxLines: 2,
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
    final target = _target();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${l10n.deviceMac} ${formatMac(widget.mac)} · ${widget.host}',
          style: AppText.value.copyWith(color: t.textSecondary),
        ),
        const SizedBox(height: AppSpace.m),
        SegmentedButton<NetworkMode>(
          segments: [
            ButtonSegment(
              value: NetworkMode.dhcp,
              label: Text(l10n.networkModeDhcp, key: AppKeys.networkModeDhcp),
            ),
            ButtonSegment(
              value: NetworkMode.staticIp,
              label: Text(l10n.networkModeStatic, key: AppKeys.networkModeStatic),
            ),
          ],
          selected: {_mode},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        if (static) ...[
          field(AppKeys.networkIpField, _ip, l10n.networkIp, e.ip),
          field(AppKeys.networkMaskField, _mask, l10n.networkMask, e.mask),
          field(
            AppKeys.networkGatewayField,
            _gateway,
            l10n.networkGateway,
            e.gateway,
            hint: l10n.networkGatewayHint,
          ),
          if (!_reachable)
            _note(
              context,
              l10n.networkSubnetWarning,
              key: AppKeys.networkSubnetWarning,
              icon: Icons.warning_amber_rounded,
              color: t.deviating,
            ),
        ] else
          _note(context, l10n.networkDhcpNote),
        if (target != null && _same(target)) _note(context, l10n.networkUnchanged),
      ],
    );
  }

  List<Widget> _editActions(BuildContext context) {
    final l10n = context.l10n;
    final target = _target();
    return [
      TextButton(
        key: AppKeys.networkCancel,
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.cancel),
      ),
      FilledButton(
        key: AppKeys.networkNext,
        onPressed: target != null && !_same(target)
            ? () => setState(() => _step = _Step.confirm)
            : null,
        child: Text(l10n.networkNext),
      ),
    ];
  }

  // ------------------------------------------------------------- confirm

  String _describe(NetworkConfig? c) {
    final l10n = context.l10n;
    if (c == null) return l10n.networkUnknown;
    return switch (c.mode) {
      NetworkMode.dhcp => l10n.networkModeDhcp,
      NetworkMode.staticIp =>
        '${c.ipText} / ${c.maskText}\n${l10n.networkGateway} ${c.gatewayText}',
      null => l10n.networkModeUnknown(c.rawMode ?? 0),
    };
  }

  Widget _confirm(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final target = _target()!;
    final secs = widget.controller.fleet?.networkChangeTimeout.inSeconds ?? 15;
    Widget col(String head, String body, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(head, style: AppText.label.copyWith(color: t.textSecondary)),
          const SizedBox(height: 2),
          Text(body, style: AppText.value.copyWith(color: color)),
        ],
      ),
    );
    final now = widget.current == null && !widget.opened
        ? '${widget.host}\n${l10n.networkUnknown}'
        : _describe(widget.current);
    final bullets = [
      l10n.networkConfirmLoss,
      l10n.networkConfirmOthers,
      if (widget.current != null) l10n.networkConfirmWayBack(secs),
      l10n.networkConfirmUnconfirmed,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: '${l10n.networkNow}: $now. ${l10n.networkNew}: ${_describe(target)}',
          excludeSemantics: true,
          child: Container(
            key: AppKeys.networkConfirmSummary,
            padding: const EdgeInsets.all(AppSpace.m),
            decoration: BoxDecoration(
              color: t.bgSurface,
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(color: t.borderHairline),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                col(l10n.networkNow, now, t.textSecondary),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: AppSpace.m),
                  child: Icon(Icons.arrow_forward_rounded, size: 18, color: t.textSecondary),
                ),
                col(l10n.networkNew, _describe(target), t.textPrimary),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.m),
        for (final b in bullets)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: AppText.body.copyWith(color: t.textSecondary)),
                Expanded(child: Text(b, style: AppText.body)),
              ],
            ),
          ),
        if (widget.current == null)
          _note(
            context,
            l10n.networkNoWayBack,
            key: AppKeys.networkNoWayBack,
            icon: Icons.warning_amber_rounded,
            color: t.deviating,
          ),
        if (target.mode == NetworkMode.dhcp) _note(context, l10n.networkDhcpLater),
      ],
    );
  }

  List<Widget> _confirmActions(BuildContext context) {
    final l10n = context.l10n;
    return [
      TextButton(
        key: AppKeys.networkBack,
        onPressed: () => setState(() => _step = _Step.edit),
        child: Text(l10n.networkBack),
      ),
      // Level 2 (the amp is gone for a moment, DECISIONS 5 / mac_17).
      HoldButton(
        key: AppKeys.networkApply,
        icon: Icons.touch_app_outlined,
        label: l10n.ampNetworkHold,
        text: l10n.ampNetworkHold,
        hold: const Duration(seconds: 2),
        onConfirmed: _apply,
      ),
    ];
  }

  // ----------------------------------------------------------------- run

  Widget _run(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final c = _change!;
    if (c.running) {
      final target = c.target.mode == NetworkMode.staticIp
          ? c.target.ipText
          : l10n.networkNewAddress;
      final text = switch (c.phase) {
        NetworkChangePhase.waitingNew => l10n.networkPhaseWaiting(target),
        NetworkChangePhase.verifying => l10n.networkPhaseVerifying,
        NetworkChangePhase.reverting => l10n.networkPhaseReverting,
        NetworkChangePhase.searching => l10n.networkPhaseSearching,
        NetworkChangePhase.done => '',
      };
      return Semantics(
        label: text,
        liveRegion: true,
        excludeSemantics: true,
        child: Row(
          key: AppKeys.networkProgress,
          children: [
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: AppSpace.m),
            Expanded(child: Text(text, style: AppText.body)),
          ],
        ),
      );
    }
    final host = c.currentHost;
    final (icon, color, title, body) = switch (c.outcome!) {
      NetworkChangeOutcome.applied => (
        Icons.check_circle_outline,
        t.ok,
        l10n.networkAppliedTitle,
        l10n.networkAppliedBody(host),
      ),
      NetworkChangeOutcome.appliedUnverified => (
        Icons.help_outline,
        t.unverified,
        l10n.networkUnverifiedTitle,
        l10n.networkUnverifiedBody(host),
      ),
      NetworkChangeOutcome.found => (
        Icons.check_circle_outline,
        t.ok,
        l10n.networkFoundTitle,
        l10n.networkFoundBody(host),
      ),
      NetworkChangeOutcome.reverted => (
        Icons.undo_rounded,
        t.deviating,
        l10n.networkRevertedTitle,
        l10n.networkRevertedBody(host),
      ),
      NetworkChangeOutcome.notFound => (
        Icons.error_outline,
        t.error,
        l10n.networkNotFoundTitle,
        widget.current == null ? l10n.networkNotFoundNoWayBack : l10n.networkNotFoundBody,
      ),
      NetworkChangeOutcome.failed => (
        Icons.error_outline,
        t.error,
        l10n.networkFailedTitle,
        c.problem != null ? l10n.problemTitle(c.problem!.code) : (c.error ?? ''),
      ),
    };
    return Semantics(
      label: '$title. $body',
      liveRegion: true,
      excludeSemantics: true,
      child: Column(
        key: AppKeys.networkResult,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: Text(title, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s),
          Text(body, style: AppText.body),
          if (c.outcome == NetworkChangeOutcome.applied && c.target.mode == NetworkMode.dhcp)
            _note(context, l10n.networkDhcpLater),
        ],
      ),
    );
  }

  List<Widget> _runActions(BuildContext context) {
    final l10n = context.l10n;
    final c = _change!;
    final live = widget.controller.mode == AppMode.live;
    return [
      if (!c.running && c.outcome == NetworkChangeOutcome.notFound)
        TextButton(
          key: AppKeys.networkSearchAgain,
          onPressed: c.searchAgain,
          child: Text(l10n.networkSearchAgain),
        ),
      if (!c.running && c.outcome == NetworkChangeOutcome.found && live)
        TextButton(
          key: AppKeys.networkOpenAmp,
          onPressed: () {
            widget.controller.openDiscovered(c.currentHost);
            Navigator.of(context).pop(c.currentHost);
          },
          child: Text(l10n.networkOpenAmp),
        ),
      FilledButton(
        key: AppKeys.networkClose,
        onPressed: c.running ? null : () => Navigator.of(context).pop(c.currentHost),
        child: Text(l10n.close),
      ),
    ];
  }

  Widget _note(BuildContext context, String text, {Key? key, IconData? icon, Color? color}) {
    final t = AppTokens.of(context);
    return Padding(
      key: key,
      padding: const EdgeInsets.only(top: AppSpace.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? Icons.info_outline, size: 16, color: color ?? t.textSecondary),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(text, style: AppText.label.copyWith(color: color ?? t.textSecondary)),
          ),
        ],
      ),
    );
  }
}
