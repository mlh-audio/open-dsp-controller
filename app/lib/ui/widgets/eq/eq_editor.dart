import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../app/fleet.dart';
import '../../../core/core.dart';
import '../../keys.dart';
import '../../l10n_ext.dart';
import '../../screens/channel_workspace_screen.dart' show WorkspaceChannel, channelDisplayName;
import '../../theme/app_theme.dart';
import '../../theme/layout.dart';
import '../../theme/tokens.dart';
import '../app_dialog.dart';
import '../choice_segments.dart';
import '../danger_dialog.dart';
import '../state_badges.dart';
import '../sync_parameter_field.dart';
import 'crossover_phase_dialog.dart';
import 'eq_as_fir_dialog.dart';
import 'eq_graph.dart';

part 'eq_pages.dart';

/// Texts for filter types and values, shared by the editor and the block
/// chain.
extension EqTexts on AppLocalizations {
  String passFamily(PassFamily f) => switch (f) {
    PassFamily.butterworth => eqFamilyButterworth,
    PassFamily.bessel => eqFamilyBessel,
    PassFamily.linkwitzRiley => eqFamilyLr,
  };

  String passFamilyShort(PassFamily f) => switch (f) {
    PassFamily.butterworth => 'BW',
    PassFamily.bessel => 'BE',
    PassFamily.linkwitzRiley => 'LR',
  };

  String peqType(PeqType t) => switch (t) {
    PeqType.peaking => eqPeqPeaking,
    PeqType.lowShelf => eqPeqLowShelf,
    PeqType.highShelf => eqPeqHighShelf,
    PeqType.allpass1 => eqPeqAllpass1,
    PeqType.allpass2 => eqPeqAllpass2,
    PeqType.genericLow => eqPeqGenericLow,
    PeqType.genericHigh => eqPeqGenericHigh,
    PeqType.butterworthLow => eqPeqBwLow,
    PeqType.butterworthHigh => eqPeqBwHigh,
    PeqType.besselLow => eqPeqBesselLow,
    PeqType.besselHigh => eqPeqBesselHigh,
  };

  /// Type of [band] in [slot], long or short (`BW 24`).
  String bandType(int slot, int type, {bool short = false}) {
    if (slot == highPassSlot || slot == lowPassSlot) {
      final t = PassType.fromCode(type);
      if (t == null) return '#$type';
      return short
          ? eqPassShort(passFamilyShort(t.family), t.dbPerOctave)
          : eqPassName(passFamily(t.family), t.dbPerOctave);
    }
    final t = PeqType.fromCode(type);
    return t == null ? '#$type' : peqType(t);
  }

  /// `HP`, `1` … `8`, `LP` in tiles; `High-pass`, `Band 1` … in texts.
  String slotShort(int slot) => slot == highPassSlot
      ? eqHpShort
      : slot == lowPassSlot
      ? eqLpShort
      : '$slot';

  String slotName(int slot) => slot == highPassSlot
      ? filterHighPass
      : slot == lowPassSlot
      ? filterLowPass
      : filterBand(slot);
}

String formatHz(double hz, String locale) => hz >= 1000
    ? '${formatNumber(hz / 1000, locale, decimals: hz >= 10000 ? 1 : 2)} kHz'
    : '${formatNumber(hz, locale, decimals: hz < 100 ? 1 : 0)} Hz';

/// The EQ of one channel (U4, spec 5.3, addendum 9/10): the computed
/// response with numbered handles, optional phase or group delay, and the
/// band strip with on/off switches and exact entry. Every value shown is
/// the read-back (principle 1); a drag shows the finger's value until its
/// write is confirmed. HP/LP and the parametric bands share the graph.
class EqEditor extends StatefulWidget {
  const EqEditor({
    super.key,
    required this.controller,
    required this.fleet,
    required this.device,
    required this.channel,
    this.initialSlot = 1,
    this.onOpenGroup,
    this.mode = EqEditorMode.peq,
  });

  /// Which part of the filter block this editor shows (R6b).
  final EqEditorMode mode;

  final AppController controller;
  final Fleet fleet;
  final FleetDevice device;
  final WorkspaceChannel channel;
  final int initialSlot;

  /// Opens the page of a group (bands that belong to a group).
  final ValueChanged<String>? onOpenGroup;

  @override
  State<EqEditor> createState() => _EqEditorState();
}

/// What the output pages draw (DECISIONS 4b): the magnitude with handles,
/// or the phase / delay of the whole path (view only).
enum _OutView { response, phase, delay }

/// [crossover]: the Weiche page (HP + LP only, DECISIONS 3b / 4b). [peq]:
/// the PEQ page (bands 1–8, table on desktop, DECISIONS 3c / 4c).
enum EqEditorMode { crossover, peq }

/// Answer to `Band belongs to group …`.
enum _GroupChoice { group, detach }

class _EqEditorState extends State<EqEditor> {
  late int _selected = switch (widget.mode) {
    EqEditorMode.peq when !peqSlots.contains(widget.initialSlot) => peqSlots.first,
    EqEditorMode.crossover when peqSlots.contains(widget.initialSlot) => highPassSlot,
    _ => widget.initialSlot,
  };

  /// setState for the page builders in eq_pages.dart.
  void _update(VoidCallback f) => setState(f);

  /// Values of a drag in progress, shown until their write is confirmed.
  final Map<int, FilterBand> _preview = {};
  final Map<int, FilterBand> _dragFrom = {};
  Future<ParameterWriteResult?>? _inFlight;
  bool _sendAgain = false;

  _OutView _view = _OutView.response;
  int _range = 12;
  double _fMin = 20;
  double _fMax = 20000;

  /// Height of the graph while its divider is dragged.
  double? _dragHeight;

  /// What the large graph gets: the page minus everything else on it,
  /// measured after the layout (the rows above wrap in narrow windows).
  double? _fillHeight;

  /// The large graph was just switched on: scroll to it if it is alone.
  bool _reveal = false;

  ChannelIo get _io => widget.channel.io;
  int get _ch => widget.channel.index;
  DeviceParameter _p(int slot) => DeviceParameter.filterBand(_ch, _io, slot);
  FilterBand? _band(int slot) => widget.device.value(_p(slot)) as FilterBand?;

  bool get _canWrite => widget.device.canWrite(_p(0)) && !widget.controller.uiLocked;

  @override
  void initState() {
    super.initState();
    // Outputs: the FIR curve belongs on the graph; read it once if unknown.
    final d = widget.device;
    if (_io == ChannelIo.output && d.firs[_ch] == null && !d.firActivity.containsKey(_ch)) {
      scheduleMicrotask(() {
        if (mounted) widget.fleet.readFir(d.host, _ch);
      });
    }
  }

  // -- Writes ---------------------------------------------------------------

  // Group bands (U6): an output channel in a group with a group EQ has
  // bands the group owns. A change there asks first: for the whole group,
  // or leave this channel out of the group EQ and change it here only.

  GroupController get _groups => widget.controller.groups;
  GroupChannel get _ref => (host: widget.device.host, io: _io, channel: _ch);
  ShowGroup? get _group => _io == ChannelIo.output ? _groups.groupOf(_ref) : null;
  GroupMember? get _member => _groups.memberOf(_ref);

  /// Slots the group writes on this channel.
  Set<int> get _owned {
    final g = _group, m = _member;
    if (g == null || m == null) return const {};
    return {
      for (final s in g.peqSlots)
        if (g.owns(m, s)) s,
    };
  }

  /// Slots locked by the channel's speaker preset (outputs only).
  Set<int> get _locked => _io == ChannelIo.output
      ? widget.controller.speakerPresets.lockOf(widget.device.host, _ch)?.slots ?? const {}
      : const {};

  void _sayLocked() {
    final lock = widget.controller.speakerPresets.lockOf(widget.device.host, _ch);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(context.l10n.presetBlockLocked(lock?.preset.name ?? '')),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<_GroupChoice?> _askGroup(int slot) {
    final g = _group!;
    return showDialog<_GroupChoice>(
      context: context,
      builder: (context) => _GroupAskDialog(group: g, slot: slot, channel: _channelName(context)),
    );
  }

  String _channelName(BuildContext context) =>
      channelDisplayName(context, widget.device, widget.channel);

  /// Bulk changes (paste, A/B) write every band: this channel leaves the
  /// group EQ first, after a confirmation. False if the user cancels.
  Future<bool> _detachFirst() async {
    final g = _group, m = _member;
    if (g == null || m == null || _owned.isEmpty) return true;
    final ok = await showDialog<_GroupChoice>(
      context: context,
      builder: (context) => _GroupAskDialog(group: g, slot: null, channel: _channelName(context)),
    );
    if (ok != _GroupChoice.detach) return false;
    await _groups.setExcluded(g.id, m, excluded: true);
    return true;
  }

  Future<ParameterWriteResult?> _set(int slot, FilterBand band) async {
    if (_locked.contains(slot)) {
      _sayLocked();
      return null;
    }
    // Level 3 (DECISIONS 3b/4b): switching an active high-pass off.
    final before = _band(slot);
    if (slot == highPassSlot && before != null && before.enabled && !band.enabled) {
      if (!await _confirmHighPassOff(before)) return null;
    }
    if (_owned.contains(slot)) {
      final choice = await _askGroup(slot);
      final g = _group, m = _member;
      if (choice == null || g == null || m == null) return null;
      if (choice == _GroupChoice.group) {
        await _groups.setBand(g.id, slot, band);
        return null;
      }
      await _groups.setExcluded(g.id, m, excluded: true);
    }
    return widget.fleet.setBands(widget.device.host, {_p(slot): band});
  }

  /// Outputs this input feeds (open matrix cells); empty for outputs.
  List<int> get _fedOutputs => _io == ChannelIo.input
      ? [
          for (var o = 0; o < PresetV118.channelCount; o++)
            if (widget.device.value(DeviceParameter.matrixMute(o, _ch)) == false) o,
        ]
      : const [];

  String _outputNames(BuildContext context, List<int> outs) {
    final names = [
      for (final o in outs) channelDisplayName(context, widget.device, WorkspaceChannel.output(o)),
    ];
    if (names.length == 1) return names.first;
    return context.l10n.namesAnd(names.sublist(0, names.length - 1).join(', '), names.last);
  }

  /// A high-pass protects speakers only where the signal goes: an input
  /// that feeds no output, or is muted nowhere, needs no question.
  bool get _highPassMatters => _io == ChannelIo.output || _fedOutputs.isNotEmpty;

  Future<bool> _confirmHighPassOff(FilterBand hp) async {
    if (!_highPassMatters) return true;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final name = channelDisplayName(context, widget.device, widget.channel);
    final outs = _fedOutputs;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => DangerDialog(
        key: AppKeys.eqHpOffDialog,
        title: l10n.hpOffTitle(name),
        body: _io == ChannelIo.input
            ? l10n.hpOffBodyInput(name, _outputNames(context, outs))
            : null,
        warning: _io == ChannelIo.input
            ? l10n.hpOffWarnInput(formatHz(hp.freqHz, locale), _outputNames(context, outs))
            : l10n.hpOffWarnOutput(formatHz(hp.freqHz, locale)),
        holdText: l10n.hpOffHold,
      ),
    );
    return ok == true;
  }

  /// "Filter überbrücken" (channel bypass, fn 36). Switching it on while
  /// the high-pass is active asks first (level 3); switching it off (back
  /// to safer) is always instant.
  Future<void> _setBypass(bool on) async {
    final d = widget.device;
    final p = DeviceParameter.channelBypass(_ch, _io);
    final hp = _band(highPassSlot);
    if (on && hp != null && hp.enabled && _highPassMatters) {
      final l10n = context.l10n;
      final locale = Localizations.localeOf(context).toLanguageTag();
      final name = channelDisplayName(context, d, widget.channel);
      final outs = _fedOutputs;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => DangerDialog(
          key: AppKeys.eqBypassDialog,
          title: l10n.bypassTitle(name),
          body: _io == ChannelIo.input
              ? l10n.bypassBodyInput(_outputNames(context, outs))
              : l10n.bypassBodyOutput,
          warning: _io == ChannelIo.input
              ? l10n.hpOffWarnInput(formatHz(hp.freqHz, locale), _outputNames(context, outs))
              : l10n.hpOffWarnOutput(formatHz(hp.freqHz, locale)),
          unverified: l10n.bypassUnverified,
          holdText: l10n.bypassHold,
        ),
      );
      if (ok != true) return;
    }
    await widget.fleet.setParameter(d.host, p, on);
  }

  void _drag(int slot, FilterBand band) {
    if (_locked.contains(slot)) return;
    _dragFrom.putIfAbsent(slot, () => _band(slot) ?? band);
    setState(() => _preview[slot] = band);
    // A group band is only previewed; the question comes on release.
    if (!_owned.contains(slot)) _sendPreview(slot);
  }

  /// At most one intermediate write on its way; the latest value goes next.
  void _sendPreview(int slot) {
    if (_inFlight != null) {
      _sendAgain = true;
      return;
    }
    final band = _preview[slot];
    if (band == null) return;
    final f = widget.fleet.setBands(widget.device.host, {_p(slot): band}, record: false);
    _inFlight = f;
    f.whenComplete(() {
      if (!mounted) return;
      _inFlight = null;
      if (_sendAgain && _dragFrom.containsKey(slot)) {
        _sendAgain = false;
        _sendPreview(slot);
      }
    });
  }

  Future<void> _dragEnd(int slot) async {
    if (_locked.contains(slot)) {
      _sayLocked();
      return;
    }
    final band = _preview[slot];
    final from = _dragFrom.remove(slot);
    _sendAgain = false;
    if (band == null) return;
    if (_owned.contains(slot)) {
      final choice = await _askGroup(slot);
      final g = _group, m = _member;
      if (choice == _GroupChoice.group && g != null) {
        await _groups.setBand(g.id, slot, band);
      } else if (choice == _GroupChoice.detach && g != null && m != null) {
        await _groups.setExcluded(g.id, m, excluded: true);
        await widget.fleet.setBands(widget.device.host, {_p(slot): band});
      }
      if (mounted && identical(_preview[slot], band)) setState(() => _preview.remove(slot));
      return;
    }
    // The final value is one undo step from the value before the drag.
    unawaited(
      widget.fleet
          .setBands(widget.device.host, {
            _p(slot): band,
          }, undoBefore: from == null ? null : {_p(slot): from})
          .whenComplete(() {
            if (mounted && identical(_preview[slot], band)) setState(() => _preview.remove(slot));
          }),
    );
  }

  Future<void> _editValues(int slot) async {
    final b = _band(slot);
    if (b == null) return;
    final next = await showDialog<FilterBand>(
      context: context,
      builder: (context) => _ValuesDialog(slot: slot, band: b),
    );
    if (next != null && next != b) await _set(slot, next);
  }

  // -- Build ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.controller.eq,
        widget.controller.groups,
        widget.controller.speakerPresets,
      ]),
      builder: (context, _) => switch (widget.mode) {
        EqEditorMode.crossover => _buildCrossover(context),
        EqEditorMode.peq => _buildPeq(context),
      },
    );
  }

  /// `Compare`: picks another output (any Amp) to draw under this curve.
  Widget _compareMenu(BuildContext context, EqChannel key, String? current) {
    final l10n = context.l10n;
    final eq = widget.controller.eq;
    final items = <(EqChannel, String)>[
      for (final od in widget.fleet.devices.where((x) => x.parameters != null))
        for (var ch = 0; ch < PresetV118.channelCount; ch++)
          if (!(od.host == key.host && ch == key.channel))
            (
              (host: od.host, io: ChannelIo.output, channel: ch),
              '${od.displayName} · ${channelDisplayName(context, od, WorkspaceChannel.output(ch))}',
            ),
    ];
    // A null item value reads as "menu closed"; "none" has its own value.
    const none = (host: '', io: ChannelIo.output, channel: -1);
    return PopupMenuButton<EqChannel>(
      key: AppKeys.eqCompare,
      tooltip: l10n.eqCompareTip,
      onSelected: (v) {
        if (v == none) {
          eq.setCompare(key, null);
          return;
        }
        eq.setCompare(key, v);
        final od = widget.fleet.device(v.host);
        if (od != null && od.firs[v.channel] == null && !od.firActivity.containsKey(v.channel)) {
          widget.fleet.readFir(od.host, v.channel);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<EqChannel>(
          key: AppKeys.eqCompareNone,
          value: none,
          child: Text(l10n.eqCompareNone),
        ),
        for (final (k, label) in items)
          PopupMenuItem<EqChannel>(
            key: AppKeys.eqCompareItem(k.host, 'out${k.channel + 1}'),
            value: k,
            child: Text(label),
          ),
      ],
      child: _ChipBody(
        label: current ?? l10n.eqCompareNone,
        selected: current != null,
        icon: Icons.compare_arrows_rounded,
      ),
    );
  }

  /// Everything a reset may change: not the group's bands and not those a
  /// speaker preset locks.
  EqPastePlan get _resetPlan =>
      widget.controller.eq.resetPlan(widget.device, _io, _ch, keep: {..._owned, ..._locked});

  /// Level 1 (undo brings the bands back).
  Future<void> _reset(BuildContext context) async {
    final plan = _resetPlan;
    if (plan.isEmpty) return;
    final done = context.l10n.eqResetDone(_channelName(context));
    final messenger = ScaffoldMessenger.maybeOf(context);
    final r = await widget.fleet.setBands(widget.device.host, plan.bands);
    if (r?.ok ?? false) _say(messenger, done);
  }

  static void _say(ScaffoldMessengerState? messenger, String text) => messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        key: AppKeys.eqFileResult,
        content: Text(text),
        duration: const Duration(seconds: 3),
      ),
    );

  Future<void> _saveFile(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final bands = EqWorkbench.bandsOf(widget.device, _io, _ch);
    if (bands.any((b) => b == null)) return;
    final name = '${widget.device.displayName} · ${_channelName(context)}';
    final file = EqFile(name: name, bands: bands.cast<FilterBand>());
    try {
      final where = await widget.controller.showFiles.saveEq(
        showFileName('EQ ${name.replaceAll(' · ', ' ')}')
            .replaceFirst(RegExp(r'\.\w+$'), '.$eqFileExtension'),
        utf8.encode(file.encode()),
      );
      if (where != null) _say(messenger, l10n.eqFileSaved);
    } on Object {
      _say(messenger, l10n.settingsExportFailed);
    }
  }

  /// The bands of a file go the same way as a paste: a question that says
  /// what changes, the crossover only when asked for.
  Future<void> _openFile(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final picked = await widget.controller.showFiles.openEq();
    if (picked == null) return;
    final EqFile file;
    try {
      if (picked.bytes.length > eqFileMaxBytes) throw ShowFormatException('file too large');
      file = EqFile.decode(utf8.decode(picked.bytes));
    } on ShowFormatException {
      return _say(messenger, l10n.eqFileBad);
    } on FormatException {
      return _say(messenger, l10n.eqFileBad); // not text
    }
    if (!context.mounted) return;
    await _paste(
      context,
      from: EqClipboard(source: picked.name, bands: file.bands),
    );
  }

  Future<void> _paste(BuildContext context, {EqClipboard? from}) async {
    final eq = widget.controller.eq;
    final clip = from ?? eq.clipboard;
    if (clip == null) return;
    final d = widget.device;
    final l10n = context.l10n;
    final target = '${d.displayName} · ${l10n.channel(_io, _ch)}';
    final ok = await showDialog<EqPastePlan>(
      context: context,
      builder: (context) => _PasteDialog(
        source: clip.source,
        target: target,
        plan: (hpLp) => eq.pastePlan(d, _io, _ch, includeHpLp: hpLp, from: clip),
      ),
    );
    if (ok == null || ok.isEmpty) return;
    final locked = _locked;
    final bands = {
      for (final e in ok.bands.entries)
        if (!locked.contains(e.key.index)) e.key: e.value,
    };
    if (bands.length != ok.bands.length) _sayLocked();
    if (bands.isEmpty) return;
    // Level 3 like the switch on the crossover page.
    final hp = _band(highPassSlot);
    final next = bands[_p(highPassSlot)];
    if (hp != null && hp.enabled && next != null && !next.enabled) {
      if (!await _confirmHighPassOff(hp)) return;
    }
    if (bands.keys.any((p) => _owned.contains(p.index)) && !await _detachFirst()) return;
    await widget.fleet.setBands(d.host, bands);
  }
}

class _ChipBody extends StatelessWidget {
  const _ChipBody({required this.label, required this.selected, this.icon});
  final String label;
  final bool selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      // One shape for every tool of the row (sheet ds2).
      height: TouchLayout.of(context) ? 44 : 30,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: selected ? t.selectedFill : t.bgControl,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: selected ? t.accent : Colors.transparent),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: t.textSecondary),
            if (label.isNotEmpty) const SizedBox(width: 6),
          ],
          Text(
            label,
            style: AppText.label.copyWith(
              color: selected ? t.textPrimary : t.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.tooltip,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final chip = Semantics(
      label: label,
      button: true,
      selected: selected,
      enabled: onTap != null,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Opacity(
          opacity: onTap == null ? 0.5 : 1,
          child: _ChipBody(label: label, selected: selected, icon: icon),
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip!, child: chip);
  }
}

/// A/B bar: which set is on the amp, switch, keep (addendum 8).
class _AbBar extends StatelessWidget {
  const _AbBar({
    required this.ab,
    required this.enabled,
    required this.onSwitch,
    required this.onKeep,
  });

  final EqAb ab;
  final bool enabled;
  final VoidCallback onSwitch;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final on = ab.activeIsA ? 'A' : 'B';
    final other = ab.activeIsA ? 'B' : 'A';
    return Container(
      key: AppKeys.eqAbHint,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
      decoration: BoxDecoration(
        color: t.selectedFill,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        border: Border.all(color: t.borderHairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(l10n.eqAbHint(on), style: AppText.label.copyWith(color: t.textSecondary)),
          ),
          const SizedBox(width: AppSpace.s),
          OutlinedButton(key: AppKeys.eqAbKeep, onPressed: onKeep, child: Text(l10n.eqAbKeep(on))),
          const SizedBox(width: AppSpace.s),
          FilledButton(
            key: AppKeys.eqAbSwitch,
            onPressed: enabled ? onSwitch : null,
            child: Text(l10n.eqAbSwitch(other)),
          ),
        ],
      ),
    );
  }
}

/// HP, PEQ 1–8, LP as tiles with on/off (mockup F2).
class _BandStrip extends StatelessWidget {
  const _BandStrip({
    required this.bands,
    this.groupSlots = const {},
    this.groupName,
    required this.states,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    required this.onToggle,
    this.slots,
  });

  /// Slots shown (null = all ten).
  final List<int>? slots;

  final List<FilterBand?> bands;
  final Set<int> groupSlots;
  final String? groupName;
  final List<ParameterSyncState> states;
  final int selected;
  final bool enabled;
  final ValueChanged<int> onSelect;
  final void Function(int slot, bool on) onToggle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const minTile = 76.0;
        final shown = slots ?? [for (var s = 0; s < filterSlotCount; s++) s];
        final fits = c.maxWidth / shown.length >= minTile;
        final tiles = [
          for (final s in shown)
            _BandTile(
              slot: s,
              band: bands[s],
              group: groupSlots.contains(s) ? groupName : null,
              state: states[s],
              selected: s == selected,
              enabled: enabled,
              onTap: () => onSelect(s),
              onToggle: (on) => onToggle(s, on),
            ),
        ];
        Widget row(List<Widget> tiles) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, w) in tiles.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(child: w),
              ],
            ],
          ),
        );
        if (fits) return row(tiles);
        // Narrow (split view): two rows, so no band is out of sight.
        final half = (tiles.length / 2).ceil();
        return Column(
          children: [
            row(tiles.sublist(0, half)),
            const SizedBox(height: 6),
            row(tiles.sublist(half)),
          ],
        );
      },
    );
  }
}

class _BandTile extends StatelessWidget {
  const _BandTile({
    required this.slot,
    required this.band,
    this.group,
    required this.state,
    required this.selected,
    required this.enabled,
    required this.onTap,
    required this.onToggle,
  });

  final int slot;
  final FilterBand? band;

  /// Name of the group that owns this band, if any.
  final String? group;
  final ParameterSyncState state;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final b = band;
    final on = b?.enabled == true;
    final isPass = slot == highPassSlot || slot == lowPassSlot;
    final dim = on ? t.textPrimary : t.textTertiary;
    final valueText = b == null
        ? l10n.eqUnknown
        : [
            formatHz(b.freqHz, locale),
            if (!isPass) '${formatNumber(b.gainDb, locale, decimals: 1)} dB',
            if (!isPass) 'Q ${formatNumber(b.q, locale, decimals: 2)}',
          ].join(', ');
    return Semantics(
      label: l10n.eqHandleSemantics(
        l10n.slotName(slot),
        '${b == null ? '' : '${on ? l10n.valueOn : l10n.valueOff}, ${l10n.bandType(slot, b.type)}, '}$valueText',
        [l10n.parameterState(state), if (group != null) l10n.groupTagSemantics(group!)].join(', '),
      ),
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: InkWell(
        key: AppKeys.eqBand(slot),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 0, 0, 8),
          decoration: BoxDecoration(
            color: selected ? t.selectedFill : t.bgSurface,
            borderRadius: BorderRadius.circular(AppRadii.tile),
            border: Border.all(
              color: state == ParameterSyncState.deviating
                  ? t.deviating
                  : (selected ? t.accent : (group != null ? t.group : t.borderHairline)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _SlotBadge(slot: slot, on: on, selected: selected),
                  const Spacer(),
                  ExcludeSemantics(
                    // The switch is drawn small; the finger has 44 pt.
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: enabled && b != null ? () => onToggle(!on) : null,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: SizedBox(
                            height: 28,
                            width: 38,
                            child: FittedBox(
                              child: Switch(
                                key: AppKeys.eqBandSwitch(slot),
                                value: on,
                                onChanged: enabled && b != null ? onToggle : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (group != null) ...[
                          Icon(
                            Icons.layers_outlined,
                            key: AppKeys.eqGroupTag(slot),
                            size: 14,
                            color: t.group,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            b == null ? '–' : l10n.bandType(slot, b.type, short: true),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label.copyWith(color: t.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        b == null ? '–' : formatHz(b.freqHz, locale),
                        maxLines: 1,
                        style: AppText.value.copyWith(
                          color: dim,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final line in [
                                if (b != null && !isPass) ...[
                                  '${formatNumber(b.gainDb, locale, decimals: 1)} dB',
                                  'Q ${formatNumber(b.q, locale, decimals: 2)}',
                                ] else ...[
                                  '',
                                  '',
                                ],
                              ])
                                Text(
                                  line,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.fade,
                                  style: AppText.value.copyWith(
                                    color: t.textTertiary,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        ParameterStateGlyph(state),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotBadge extends StatelessWidget {
  const _SlotBadge({required this.slot, required this.on, required this.selected});
  final int slot;
  final bool on;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final isPass = slot == highPassSlot || slot == lowPassSlot;
    final fg = selected && on ? t.onAccent : (on ? t.textPrimary : t.textTertiary);
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected && on ? t.accent : null,
        borderRadius: BorderRadius.circular(isPass ? 4 : 10),
        border: Border.all(color: on ? (selected ? t.accent : t.textSecondary) : t.borderHairline),
      ),
      child: Text(
        l10n.slotShort(slot),
        style: AppText.label.copyWith(color: fg, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// The selected band: type, on/off, exact values with drag and entry, and
/// the set-vs-amp comparison with Retry / Accept (error catalogue F1b).
class _BandDetail extends StatelessWidget {
  const _BandDetail({
    super.key,
    required this.fleet,
    required this.device,
    required this.parameter,
    required this.slot,
    required this.enabled,
    required this.channelName,
    required this.onSet,
    this.drawn,
    this.folded = false,
  });

  /// Next to the band numbers of the large graph: no name, as wide as its
  /// fields.
  final bool folded;

  /// The band as the graph draws it: a handle being dragged is ahead of the
  /// read-back.
  final FilterBand? drawn;

  final Fleet fleet;
  final FleetDevice device;
  final DeviceParameter parameter;
  final int slot;
  final bool enabled;
  final String channelName;
  final ValueChanged<FilterBand> onSet;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final b = drawn ?? device.value(parameter) as FilterBand?;
    final state = device.stateOf(parameter);
    final entry = device.parameters?.store.entry(parameter);
    if (b == null) {
      return Text(l10n.eqUnknown, style: AppText.body.copyWith(color: t.textSecondary));
    }
    final isPass = slot == highPassSlot || slot == lowPassSlot;
    final peq = isPass ? null : PeqType.fromCode(b.type);
    final types = isPass
        ? [for (final p in PassType.byFamily) p.code]
        : [for (final p in PeqType.values) p.code];
    const lim = FilterLimits();
    FilterBand withValues({int? type, double? gain, double? freq, double? q}) =>
        lim.edit(b, slot, type: type, gainDb: gain, freqHz: freq, q: q);
    final semName = '$channelName ${l10n.slotName(slot)}';
    final gainUsed = peq?.usesGain ?? false;
    final qUsed = peq?.usesQ ?? false;

    Widget unused(bool used) => used
        ? const SizedBox.shrink()
        : Tooltip(
            message: l10n.eqNotInModel,
            child: Icon(Icons.info_outline, size: 14, color: t.textTertiary),
          );

    final target = entry?.target;
    final deviating = state == ParameterSyncState.deviating && target is FilterBand;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: folded ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: folded ? AppSpace.m : AppSpace.l,
          runSpacing: AppSpace.xs,
          children: [
            if (!folded)
              Text(l10n.slotName(slot), style: AppText.cardHeader.copyWith(color: t.textPrimary)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!folded) ...[
                  Text(l10n.eqType, style: AppText.label.copyWith(color: t.textSecondary)),
                  const SizedBox(width: 8),
                ],
                Semantics(
                  label: '$semName ${l10n.eqType}, ${l10n.bandType(slot, b.type)}',
                  button: true,
                  excludeSemantics: true,
                  child: DropdownButton<int>(
                    key: AppKeys.eqType,
                    value: b.type,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    onChanged: enabled
                        ? (v) => v == null ? null : onSet(withValues(type: v))
                        : null,
                    items: [
                      for (final c in types)
                        DropdownMenuItem(
                          key: AppKeys.eqTypeItem(c),
                          value: c,
                          child: Text(l10n.bandType(slot, c), style: AppText.body),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SyncParameterField(
                  key: AppKeys.eqFreq,
                  label: l10n.eqFreq,
                  semanticLabel: '$semName ${l10n.eqFreq}',
                  value: b.freqHz,
                  unit: 'Hz',
                  decimals: b.freqHz < 100 ? 1 : 0,
                  min: lim.minFreqHz,
                  max: lim.maxFreqHz,
                  state: state,
                  enabled: enabled,
                  onSubmitted: (v) => onSet(withValues(freq: v)),
                ),
              ],
            ),
            if (!isPass)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SyncParameterField(
                    key: AppKeys.eqGain,
                    label: l10n.eqGain,
                    semanticLabel: '$semName ${l10n.eqGain}',
                    value: b.gainDb,
                    unit: 'dB',
                    min: lim.minGainDb,
                    max: lim.maxGainDb,
                    dragStep: 0.5,
                    state: state,
                    enabled: enabled,
                    onSubmitted: (v) => onSet(withValues(gain: v)),
                  ),
                  unused(gainUsed),
                ],
              ),
            if (!isPass)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SyncParameterField(
                    key: AppKeys.eqQ,
                    label: l10n.eqQ,
                    semanticLabel: '$semName ${l10n.eqQ}',
                    value: b.q,
                    decimals: 2,
                    min: lim.minQ,
                    max: lim.maxQFor(slot, b.type),
                    dragStep: 0.05,
                    state: state,
                    enabled: enabled,
                    onSubmitted: (v) => onSet(withValues(q: v)),
                  ),
                  unused(qUsed),
                ],
              ),
          ],
        ),
        if (deviating)
          Container(
            key: AppKeys.eqDeviation,
            margin: const EdgeInsets.only(top: AppSpace.s),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
            decoration: BoxDecoration(
              color: t.deviating.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadii.tile),
              border: Border.all(color: t.deviating.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: t.deviating),
                const SizedBox(width: AppSpace.s),
                Expanded(
                  child: Text(
                    l10n.eqDeviating(
                      _bandText(context, target, locale),
                      _bandText(context, b, locale),
                    ),
                    style: AppText.body.copyWith(color: t.textPrimary),
                  ),
                ),
                const SizedBox(width: AppSpace.s),
                OutlinedButton(
                  key: AppKeys.eqAccept,
                  onPressed: () => fleet.acceptDeviceValue(device.host, parameter),
                  child: Text(l10n.problemAcceptDevice),
                ),
                const SizedBox(width: AppSpace.s),
                FilledButton(
                  key: AppKeys.eqRetry,
                  onPressed: enabled ? () => onSet(target) : null,
                  child: Text(l10n.problemSetAgain),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _bandText(BuildContext context, FilterBand b, String locale) {
    final l10n = context.l10n;
    return [
      if (!b.enabled) l10n.valueOff,
      l10n.bandType(slot, b.type, short: true),
      formatHz(b.freqHz, locale),
      if (slot != highPassSlot && slot != lowPassSlot) ...[
        '${formatNumber(b.gainDb, locale, decimals: 1)} dB',
        'Q ${formatNumber(b.q, locale, decimals: 2)}',
      ],
    ].join(' · ');
  }
}

/// Numeric entry of frequency, gain and Q (double-click on a handle).
class _ValuesDialog extends StatefulWidget {
  const _ValuesDialog({required this.slot, required this.band});
  final int slot;
  final FilterBand band;

  @override
  State<_ValuesDialog> createState() => _ValuesDialogState();
}

class _ValuesDialogState extends State<_ValuesDialog> {
  late final TextEditingController _f;
  late final TextEditingController _g;
  late final TextEditingController _q;
  String? _error;

  static const FilterLimits _limits = FilterLimits();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(double v, int d) => formatNumber(v, locale, decimals: d).replaceAll('−', '-');
    final b = widget.band;
    _f = TextEditingController(text: n(b.freqHz, b.freqHz < 100 ? 1 : 0));
    _g = TextEditingController(text: n(b.gainDb, 1));
    _q = TextEditingController(text: n(b.q, 2));
  }

  @override
  void dispose() {
    _f.dispose();
    _g.dispose();
    _q.dispose();
    super.dispose();
  }

  void _save() {
    final f = parseNumber(_f.text);
    final g = parseNumber(_g.text);
    final q = parseNumber(_q.text);
    final b = widget.band;
    final lim = FilterLimits(maxQ: _limits.maxQFor(widget.slot, b.type));
    final next = FilterBand(
      type: b.type,
      enabled: b.enabled,
      gainDb: g ?? double.nan,
      freqHz: f ?? double.nan,
      q: q ?? double.nan,
    );
    try {
      lim.validate(
        BandTarget(
          freqHz: next.freqHz,
          gainDb: next.gainDb,
          // A stored Q = 0 on HP/LP stays (not used there).
          q: next.q == b.q ? null : next.q,
        ),
        slot: widget.slot,
      );
    } on ValidationException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    Navigator.of(context).pop(
      _limits.edit(
        next,
        widget.slot,
        gainDb: next.gainDb == b.gainDb ? null : next.gainDb,
        q: next.q == b.q ? null : next.q,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isPass = widget.slot == highPassSlot || widget.slot == lowPassSlot;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(double v) =>
        formatNumber(v, locale, decimals: v == v.roundToDouble() ? 0 : (v * 10 % 1 == 0 ? 1 : 2));
    InputDecoration dec(String label, String unit, double min, double max) => InputDecoration(
      labelText: label,
      suffixText: unit,
      helperText: '${n(min)} – ${min < 0 ? '+' : ''}${n(max)}',
    );
    return AppDialog(
      key: AppKeys.eqValuesDialog,
      title: Text('${l10n.slotName(widget.slot)} · ${l10n.eqEditValues}'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: AppKeys.eqValuesFreq,
              controller: _f,
              autofocus: true,
              decoration: dec(l10n.eqFreq, 'Hz', _limits.minFreqHz, _limits.maxFreqHz),
              onSubmitted: (_) => _save(),
            ),
            if (!isPass) ...[
              TextField(
                key: AppKeys.eqValuesGain,
                controller: _g,
                decoration: dec(l10n.eqGain, 'dB', _limits.minGainDb, _limits.maxGainDb),
                onSubmitted: (_) => _save(),
              ),
              TextField(
                key: AppKeys.eqValuesQ,
                controller: _q,
                decoration: dec(
                  l10n.eqQ,
                  '',
                  _limits.minQ,
                  _limits.maxQFor(widget.slot, widget.band.type),
                ),
                onSubmitted: (_) => _save(),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s),
                child: Text(_error!, style: TextStyle(color: AppTokens.of(context).error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(key: AppKeys.eqValuesSave, onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}

class _PasteDialog extends StatefulWidget {
  const _PasteDialog({required this.source, required this.target, required this.plan});
  final String source;
  final String target;
  final EqPastePlan Function(bool includeHpLp) plan;

  @override
  State<_PasteDialog> createState() => _PasteDialogState();
}

class _PasteDialogState extends State<_PasteDialog> {
  bool _hpLp = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final plan = widget.plan(_hpLp);
    return AppDialog(
      title: Text(l10n.eqPasteTitle(widget.source)),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              plan.isEmpty
                  ? l10n.eqPasteNothing
                  : l10n.eqPasteBody(plan.bands.length, widget.target),
            ),
            const SizedBox(height: AppSpace.s),
            CheckboxListTile(
              key: AppKeys.eqPasteHpLp,
              contentPadding: EdgeInsets.zero,
              value: _hpLp,
              onChanged: (v) => setState(() => _hpLp = v ?? false),
              title: Text(l10n.eqPasteHpLp),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: AppKeys.eqPasteCancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: AppKeys.eqPasteConfirm,
          onPressed: plan.isEmpty ? null : () => Navigator.of(context).pop(plan),
          child: Text(l10n.eqPasteConfirm),
        ),
      ],
    );
  }
}

/// Says which bands belong to the channel's group (group colour), with
/// `Open group` and `Leave out of group EQ`; or that the channel is left
/// out, with `Take back in`.
class _GroupBanner extends StatelessWidget {
  const _GroupBanner({
    required this.group,
    required this.owned,
    required this.enabled,
    required this.onOpen,
    required this.onExclude,
  });

  final ShowGroup group;
  final Set<int> owned;
  final bool enabled;
  final VoidCallback? onOpen;
  final ValueChanged<bool> onExclude;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final excluded = owned.isEmpty;
    final slots = owned.toList()..sort();
    final text = excluded
        ? l10n.eqGroupExcluded(group.name)
        : l10n.eqGroupBanner(slots.length, slots.join(', '), group.name);
    return Container(
      key: AppKeys.eqGroupBanner,
      padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.xs, AppSpace.xs, AppSpace.xs),
      decoration: BoxDecoration(
        color: t.group.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.group.withValues(alpha: 0.35)),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.s,
        children: [
          Icon(Icons.layers_outlined, size: 16, color: t.group),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
              child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
            ),
          ),
          if (onOpen != null)
            TextButton(key: AppKeys.eqGroupOpen, onPressed: onOpen, child: Text(l10n.eqGroupOpen)),
          TextButton(
            key: AppKeys.eqGroupDetach,
            onPressed: enabled ? () => onExclude(!excluded) : null,
            child: Text(excluded ? l10n.groupTakeBackIn : l10n.groupLeaveOut),
          ),
        ],
      ),
    );
  }
}

/// `Band 3 belongs to group Tops`: whole group, only this channel (leaves
/// the group EQ) or cancel. Without a slot (paste, A/B) only `Only this
/// channel` is offered.
class _GroupAskDialog extends StatelessWidget {
  const _GroupAskDialog({required this.group, required this.slot, required this.channel});
  final ShowGroup group;
  final int? slot;
  final String channel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = slot;
    return AppDialog(
      key: AppKeys.eqGroupAsk,
      title: Text(
        s == null ? l10n.eqGroupAskBulkTitle(group.name) : l10n.eqGroupAskTitle(s, group.name),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s == null ? l10n.eqGroupAskBulkBody : l10n.eqGroupAskBody(group.members.length)),
          if (s != null) ...[
            const SizedBox(height: AppSpace.s),
            Text(
              l10n.eqGroupAskDetachNote(channel),
              style: AppText.label.copyWith(color: AppTokens.of(context).textSecondary),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        OutlinedButton(
          key: AppKeys.eqGroupAskDetach,
          onPressed: () => Navigator.of(context).pop(_GroupChoice.detach),
          child: Text(l10n.eqGroupAskDetach),
        ),
        if (s != null)
          FilledButton(
            key: AppKeys.eqGroupAskGroup,
            onPressed: () => Navigator.of(context).pop(_GroupChoice.group),
            child: Text(l10n.eqGroupAskGroup),
          ),
      ],
    );
  }
}
