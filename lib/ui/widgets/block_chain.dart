import 'package:material_ui/material_ui.dart';

import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../screens/channel_workspace_screen.dart' show WorkspaceChannel;
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'state_badges.dart';

/// A block of a channel's signal chain (design addendum 4.3). Each block
/// shows one summary line read from the device and its sync state; click
/// opens it below the chain.
enum ChainBlock {
  /// Inputs: source and priority chain.
  source,

  /// Outputs: the inputs that feed this output.
  input,
  matrix,

  /// Outputs: noise gate (on/off; newer platform also a threshold). The
  /// device has one gate per output, none per input (Gesamtbericht 5.3).
  noiseGate,
  hpLp,
  peq,
  fir,

  /// Outputs, newer platform, only with "show unconfirmed functions".
  dynamicEq,
  limiter,
  output;

  /// `source`, `hplp`, … used in widget keys.
  String get id => name.toLowerCase();

  /// Inputs: source, HP/LP, PEQ, then the matrix they feed. Level, mute
  /// and delay are in the channel card (inspector), the one place for them.
  /// Outputs: the full chain of the addendum plus the noise gate after the
  /// matrix (where it sits in the DSP is not known) and, with [dynamicEq],
  /// the dynamic EQ before the limiters (U5).
  static List<ChainBlock> chainOf(WorkspaceChannel ref, {bool dynamicEq = false}) => ref.isInput
      ? const [source, hpLp, peq, matrix]
      : [
          input,
          matrix,
          noiseGate,
          hpLp,
          peq,
          fir,
          if (dynamicEq) ChainBlock.dynamicEq,
          limiter,
          output,
        ];

  /// The dynamic EQ block shows on [device] (newer platform) when the user
  /// enabled unconfirmed functions.
  static bool showsDynamicEq(FleetDevice? device, {required bool unconfirmed}) =>
      unconfirmed && device?.generation == PlatformGeneration.v119;

  /// The block that opens first: routing for inputs, the matrix for
  /// outputs (as in U3).
  static ChainBlock defaultOf(WorkspaceChannel ref) => ref.isInput ? source : matrix;
}

/// Read-back summaries of the blocks. Every text comes from the device
/// state; nothing is assumed (design rule: only what the device proves).
class ChainSummary {
  ChainSummary(this.context, this.device, this.channel);

  final BuildContext context;
  final FleetDevice device;
  final WorkspaceChannel channel;

  AppLocalizations get _l10n => context.l10n;
  String get _locale => Localizations.localeOf(context).toLanguageTag();

  String title(ChainBlock b) => switch (b) {
    ChainBlock.source => _l10n.blockSource,
    ChainBlock.input => _l10n.blockInput,
    ChainBlock.matrix => _l10n.blockMatrix,
    ChainBlock.noiseGate => _l10n.blockNoiseGate,
    ChainBlock.dynamicEq => _l10n.blockDynamicEq,
    ChainBlock.hpLp => _l10n.blockHpLp,
    ChainBlock.peq => _l10n.blockPeq,
    ChainBlock.fir => _l10n.blockFir,
    ChainBlock.limiter => _l10n.blockLimiter,
    ChainBlock.output => _l10n.blockOutput,
  };

  /// Device parameters a block shows (for its sync state).
  List<DeviceParameter> parameters(ChainBlock b) {
    final ch = channel.index;
    final io = channel.io;
    return switch (b) {
      ChainBlock.source => [
        DeviceParameter.source(ch),
        DeviceParameter.priorityFirst(ch),
        DeviceParameter.prioritySecond(ch),
        DeviceParameter.priorityBackup(ch),
      ],
      ChainBlock.input => [for (var i = 0; i < 4; i++) DeviceParameter.matrixMute(ch, i)],
      ChainBlock.matrix =>
        channel.isInput
            ? [
                for (var o = 0; o < 4; o++) ...[
                  DeviceParameter.matrixGain(o, ch),
                  DeviceParameter.matrixMute(o, ch),
                ],
              ]
            : [
                for (var i = 0; i < 4; i++) ...[
                  DeviceParameter.matrixGain(ch, i),
                  DeviceParameter.matrixMute(ch, i),
                ],
              ],
      ChainBlock.hpLp => [
        DeviceParameter.filterBand(ch, io, highPassSlot),
        DeviceParameter.filterBand(ch, io, lowPassSlot),
      ],
      ChainBlock.peq => [for (final s in peqSlots) DeviceParameter.filterBand(ch, io, s)],
      ChainBlock.fir => [DeviceParameter.firBypass(ch)],
      ChainBlock.noiseGate => [
        DeviceParameter.noiseGate(ch),
        if (device.generation == PlatformGeneration.v119) DeviceParameter.noiseGateThreshold(ch),
      ],
      ChainBlock.dynamicEq => [
        DeviceParameter.deq(ParameterKind.deqBypass, ch),
        for (var b = 0; b < DeviceParameter.deqBandCount; b++)
          for (final k in const [
            ParameterKind.deqAttack,
            ParameterKind.deqHold,
            ParameterKind.deqRelease,
            ParameterKind.deqKnee,
            ParameterKind.deqPoints,
          ])
            DeviceParameter.deq(k, ch, b),
      ],
      ChainBlock.limiter => [
        for (final k in DeviceParameter.limiterKinds)
          if (k != ParameterKind.rmsAuto || device.supportsRmsAuto) DeviceParameter.limiter(k, ch),
      ],
      ChainBlock.output => [DeviceParameter.outputMode(ch), DeviceParameter.load(ch)],
    };
  }

  /// The most important sync state of the block's parameters: anything
  /// that needs attention wins over confirmed.
  ParameterSyncState state(ChainBlock b) {
    const order = [
      ParameterSyncState.deviating,
      ParameterSyncState.unverified,
      ParameterSyncState.sending,
      ParameterSyncState.changedOnDevice,
      ParameterSyncState.unknown,
    ];
    final states = parameters(b).map(device.stateOf).toSet();
    for (final s in order) {
      if (states.contains(s)) return s;
    }
    return ParameterSyncState.confirmed;
  }

  /// Inputs whose matrix cell into this output is open.
  List<int> feedingInputs() => [
    for (var i = 0; i < 4; i++)
      if (device.value(DeviceParameter.matrixMute(channel.index, i)) == false) i,
  ];

  /// Outputs this input feeds.
  List<int> fedOutputs() => [
    for (var o = 0; o < 4; o++)
      if (device.value(DeviceParameter.matrixMute(o, channel.index)) == false) o,
  ];

  String _num(double v, {int decimals = 0}) => formatNumber(v, _locale, decimals: decimals);

  /// `90 Hz`, `1,2 kHz`.
  String freq(double hz) =>
      hz >= 1000 ? '${_num(hz / 1000, decimals: hz % 1000 == 0 ? 0 : 1)} kHz' : '${_num(hz)} Hz';

  FilterBand? band(int slot) =>
      device.value(DeviceParameter.filterBand(channel.index, channel.io, slot)) as FilterBand?;

  String summary(ChainBlock b) {
    final l = _l10n;
    final ch = channel.index;
    if (device.parameters?.store.image == null) return '–';
    switch (b) {
      case ChainBlock.source:
        final s = device.value(DeviceParameter.source(ch)) as int?;
        return s == null ? '–' : l.source(s);
      case ChainBlock.input:
        final ins = feedingInputs();
        if (ins.isEmpty) return l.chainNoRoute;
        if (ins.length == 1) {
          final s = device.value(DeviceParameter.source(ins.first)) as int?;
          final name = l.channelIn(ins.first + 1);
          return s == null ? name : '$name · ${l.source(s)}';
        }
        return ins.map((i) => l.channelIn(i + 1)).join(' + ');
      case ChainBlock.matrix:
        if (channel.isInput) {
          final outs = fedOutputs();
          return outs.isEmpty
              ? l.chainNoRoute
              : '→ ${outs.map((o) => l.channelOut(o + 1)).join(', ')}';
        }
        final ins = feedingInputs();
        return ins.isEmpty
            ? l.chainNoRoute
            // The output is the open channel: its inputs say it all.
            : ins.map((i) => l.channelIn(i + 1)).join(' + ');
      case ChainBlock.hpLp:
        String one(FilterBand? f) => f == null ? '–' : (f.enabled ? freq(f.freqHz) : l.valueOff);
        return l.chainHpLp(one(band(highPassSlot)), one(band(lowPassSlot)));
      case ChainBlock.peq:
        final on = peqSlots.where((s) => band(s)?.enabled ?? false).length;
        return l.chainPeq(on, peqSlots.length);
      case ChainBlock.fir:
        final bypassed = device.value(DeviceParameter.firBypass(ch)) as bool?;
        return bypassed == null ? '–' : (bypassed ? l.chainFirBypassed : l.chainFirActive);
      case ChainBlock.noiseGate:
        final on = device.value(DeviceParameter.noiseGate(ch)) as bool?;
        if (on == null) return '–';
        if (!on) return l.valueOff;
        final thr = device.generation == PlatformGeneration.v119
            ? device.value(DeviceParameter.noiseGateThreshold(ch)) as int?
            : null;
        return thr == null ? l.valueOn : '${l.valueOn} · ${_num(thr.toDouble())} dB';
      case ChainBlock.dynamicEq:
        final bypassed = device.value(DeviceParameter.deq(ParameterKind.deqBypass, ch)) as bool?;
        return bypassed == null ? '–' : (bypassed ? l.chainFirBypassed : l.chainFirActive);
      case ChainBlock.limiter:
        String one(ParameterKind thr, ParameterKind byp) {
          final v = device.value(DeviceParameter.limiter(thr, ch)) as double?;
          final off = device.value(DeviceParameter.limiter(byp, ch)) as bool?;
          if (v == null) return '–';
          return off == true ? l.valueOff : '${_num(v)} V';
        }
        return l.chainLimiter(
          one(ParameterKind.rmsThreshold, ParameterKind.rmsBypass),
          one(ParameterKind.peakThreshold, ParameterKind.peakBypass),
        );
      case ChainBlock.output:
        final mode = device.value(DeviceParameter.outputMode(ch)) as int?;
        final load = device.value(DeviceParameter.load(ch)) as double?;
        final m = mode == null ? '–' : outputModeName(mode);
        return load == null ? m : '$m · ${_num(load)} Ω';
    }
  }

  String outputModeName(int code) => switch (OutputMode.fromCode(code)) {
    OutputMode.lowZ => _l10n.outputModeLowZ,
    OutputMode.line70V => '70 V',
    OutputMode.line100V => '100 V',
    null => _l10n.sourceUnknown(code),
  };
}

/// The block chain as navigation (addendum 4.3): one tile per block,
/// connected by a hairline; the open block is marked with the accent.
class BlockChainRow extends StatelessWidget {
  const BlockChainRow({
    super.key,
    required this.device,
    required this.channel,
    required this.open,
    required this.onOpen,
    this.dynamicEq = false,
    this.locked = const {},
  });

  final FleetDevice device;
  final WorkspaceChannel channel;
  final ChainBlock open;
  final ValueChanged<ChainBlock> onOpen;

  /// Blocks locked by the channel's speaker preset (lock glyph).
  final Set<ChainBlock> locked;

  /// Show the dynamic EQ block (see [ChainBlock.showsDynamicEq]).
  final bool dynamicEq;

  /// Narrower tiles than this wrap to a second line.
  static const double minTile = 124;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final sum = ChainSummary(context, device, channel);
    final blocks = ChainBlock.chainOf(channel, dynamicEq: dynamicEq);
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 8.0;
        // As many rows as needed, then the blocks spread evenly over them
        // (9 output blocks: 5 + 4, not 7 + 2), so the tiles stay wide
        // enough for their summaries.
        final fit = ((c.maxWidth + gap) / (minTile + gap)).floor().clamp(1, blocks.length);
        final rows = (blocks.length / fit).ceil();
        final perRow = (blocks.length / rows).ceil();
        final width = (c.maxWidth - (perRow - 1) * gap) / perRow;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (i, b) in blocks.indexed)
              SizedBox(
                width: width,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    BlockTile(
                      key: AppKeys.block(b.id),
                      title: sum.title(b),
                      summary: sum.summary(b),
                      state: sum.state(b),
                      selected: b == open,
                      locked: locked.contains(b),
                      onTap: () => onOpen(b),
                    ),
                    // Connector to the next block on the same line.
                    if (i < blocks.length - 1 && (i + 1) % perRow != 0)
                      Positioned(
                        right: -gap,
                        top: BlockTile.height / 2,
                        child: Container(width: gap, height: 1, color: t.borderStrong),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One block: title, summary line and state glyph.
class BlockTile extends StatelessWidget {
  const BlockTile({
    super.key,
    required this.title,
    required this.summary,
    required this.state,
    required this.selected,
    required this.onTap,
    this.locked = false,
  });

  final String title;
  final String summary;
  final ParameterSyncState state;
  final bool selected;
  final VoidCallback onTap;

  /// Belongs to the channel's speaker preset and is locked.
  final bool locked;

  /// Room for the title and two summary lines.
  static const double height = 76;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final r = BorderRadius.circular(AppRadii.tile);
    return Semantics(
      label: [
        l10n.blockSemantics(title, summary, l10n.parameterState(state)),
        if (locked) l10n.presetLockedShort,
      ].join(', '),
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: r,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.short),
            curve: AppMotion.curve,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: selected
                    ? [
                        Color.alphaBlend(t.selectedFill, t.bgSurfaceTop),
                        Color.alphaBlend(t.selectedFill, t.bgSurface),
                      ]
                    : [t.bgSurfaceTop, t.bgSurface],
              ),
              border: Border.all(
                color: selected ? t.accent.withValues(alpha: 0.7) : t.borderHairline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppText.cardHeader.copyWith(fontSize: 13, color: t.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (locked)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(Icons.lock_rounded, size: 13, color: t.textTertiary),
                      ),
                    if (state != ParameterSyncState.confirmed)
                      SizedBox(width: 16, height: 16, child: ParameterStateGlyph(state)),
                  ],
                ),
                const SizedBox(height: 2),
                // Two lines: narrow tiles (seven blocks on a laptop) keep
                // the whole summary; the tooltip has it too.
                Tooltip(
                  message: summary,
                  child: Text(
                    // Keep numbers with their label and unit (`Ein 1`, `8 Ω`)
                    // on one line; `a · b` becomes two lines.
                    summary
                        .replaceAll(' · ', '\n')
                        .replaceAll(_noBreak, '\u00A0')
                        .replaceAll('-', '\u2011'),
                    style: AppText.label.copyWith(
                      color: selected ? t.accent : t.textTertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

/// Read-only view of a block whose editor comes later (filters U4,
/// limiter and output U5): the values the device holds, so nothing is
/// hidden, and a line saying where editing comes.
class BlockReadout extends StatelessWidget {
  const BlockReadout({super.key, required this.device, required this.channel, required this.block});

  final FleetDevice device;
  final WorkspaceChannel channel;
  final ChainBlock block;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final sum = ChainSummary(context, device, channel);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String n(double v, int d) => formatNumber(v, locale, decimals: d);
    final ch = channel.index;

    final rows = <(String, String, ParameterSyncState)>[];
    void filter(String name, int slot) {
      final p = DeviceParameter.filterBand(ch, channel.io, slot);
      final f = sum.band(slot);
      final text = f == null
          ? '–'
          : [
              if (!f.enabled) l10n.valueOff,
              sum.freq(f.freqHz),
              if (slot != highPassSlot && slot != lowPassSlot) '${n(f.gainDb, 1)} dB',
              'Q ${n(f.q, 2)}',
            ].join(' · ');
      rows.add((name, text, device.stateOf(p)));
    }

    switch (block) {
      case ChainBlock.hpLp:
        filter(l10n.filterHighPass, highPassSlot);
        filter(l10n.filterLowPass, lowPassSlot);
      case ChainBlock.peq:
        for (final (i, s) in peqSlots.indexed) {
          filter(l10n.filterBand(i + 1), s);
        }
      case ChainBlock.limiter:
        for (final (name, thr, byp) in [
          (l10n.limiterRms, ParameterKind.rmsThreshold, ParameterKind.rmsBypass),
          (l10n.limiterPeak, ParameterKind.peakThreshold, ParameterKind.peakBypass),
        ]) {
          final tp = DeviceParameter.limiter(thr, ch);
          final v = device.value(tp) as double?;
          final off = device.value(DeviceParameter.limiter(byp, ch)) as bool?;
          rows.add((
            name,
            v == null ? '–' : '${n(v, 1)} V${off == true ? ' · ${l10n.valueOff}' : ''}',
            device.stateOf(tp),
          ));
        }
      case ChainBlock.fir:
      case ChainBlock.output:
      case ChainBlock.noiseGate:
      case ChainBlock.dynamicEq:
        rows.add((sum.title(block), sum.summary(block), sum.state(block)));
      case ChainBlock.source:
      case ChainBlock.input:
      case ChainBlock.matrix:
        break;
    }

    final area = sum.title(block);
    return Column(
      key: AppKeys.blockReadout(block.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (name, value, state) in rows)
          Semantics(
            label: '$name, $value, ${l10n.parameterState(state)}',
            excludeSemantics: true,
            child: SizedBox(
              height: AppSpace.rowDesktop,
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(name, style: AppText.label.copyWith(color: t.textSecondary)),
                  ),
                  Expanded(
                    child: Text(value, style: AppText.value.copyWith(color: t.textPrimary)),
                  ),
                  ParameterStateGlyph(state),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpace.m),
        Text(l10n.blockReadOnly(area), style: AppText.label.copyWith(color: t.textTertiary)),
      ],
    );
  }
}

/// Spaces before a number or a unit.
final RegExp _noBreak = RegExp(r' (?=[0-9Ω]|V\b|Hz\b|kHz\b|dB\b|ms\b)');
