import 'package:material_ui/material_ui.dart';

import '../../app/event_log.dart' show LogBlock;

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

  /// The junction to the central matrix page (DECISIONS 3d): last block of
  /// an input chain, first block of an output chain. Opens a menu, not a
  /// block page.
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

  /// The parameter blocks this page edits (offline change count, design
  /// v4 11).
  Set<LogBlock> get logBlocks => switch (this) {
    ChainBlock.source => const {LogBlock.source},
    ChainBlock.matrix => const {LogBlock.matrix},
    ChainBlock.noiseGate => const {LogBlock.gate},
    ChainBlock.hpLp => const {LogBlock.crossover},
    ChainBlock.peq => const {LogBlock.peq},
    ChainBlock.fir => const {LogBlock.fir},
    ChainBlock.dynamicEq => const {LogBlock.dynamicEq},
    ChainBlock.limiter => const {LogBlock.limiter},
    ChainBlock.output => const {
      LogBlock.output,
      LogBlock.level,
      LogBlock.mute,
      LogBlock.delay,
      LogBlock.polarity,
    },
  };

  /// `source`, `hplp`, … used in widget keys.
  String get id => name.toLowerCase();

  /// Symbol before the title (design v4, DECISIONS 3d). Decoration only:
  /// the title is always shown.
  IconData get icon => switch (this) {
    source => Icons.input_rounded,
    matrix => Icons.grid_on_rounded,
    noiseGate => Icons.noise_control_off_rounded,
    hpLp => Icons.call_split_rounded,
    peq => Icons.graphic_eq_rounded,
    fir => Icons.waves_rounded,
    dynamicEq => Icons.tune_rounded,
    limiter => Icons.compress_rounded,
    output => Icons.speaker_outlined,
  };

  /// Inputs: source, crossover, PEQ, then the matrix they feed. Outputs:
  /// the matrix that feeds them, the noise gate (where it sits in the DSP
  /// is not known), crossover, PEQ, FIR, with [dynamicEq] the dynamic EQ
  /// before the limiters (U5), limiter and output. Level, mute and delay
  /// are in the channel bar above the chain.
  static List<ChainBlock> chainOf(WorkspaceChannel ref, {bool dynamicEq = false}) => ref.isInput
      ? const [source, hpLp, peq, matrix]
      : [matrix, noiseGate, hpLp, peq, fir, if (dynamicEq) ChainBlock.dynamicEq, limiter, output];

  /// The dynamic EQ block shows on [device] (newer platform) for output
  /// [channel] when the amp reports it on, or when the user enabled
  /// unconfirmed functions (DECISIONS 4e: off = no block, no page).
  static bool showsDynamicEq(
    FleetDevice? device,
    WorkspaceChannel channel, {
    required bool unconfirmed,
  }) {
    if (device?.generation != PlatformGeneration.v119 || channel.isInput) return false;
    return unconfirmed || dynamicEqOn(device!, channel.index);
  }

  /// The amp reports the dynamic EQ of output [ch] on (factory: off).
  static bool dynamicEqOn(FleetDevice device, int ch) =>
      device.value(DeviceParameter.deq(ParameterKind.deqBypass, ch)) == false;

  /// The block that opens first: the first processing block of the chain
  /// (the matrix junction is a menu, not a page).
  static ChainBlock defaultOf(WorkspaceChannel ref) => ref.isInput ? source : noiseGate;

  /// Blocks that open a page below the chain.
  bool get hasPage => this != matrix;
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

  String _name(WorkspaceChannel ref) {
    final stored = ref.isInput ? device.sourceName(ref.index) : device.speakerName(ref.index);
    return stored == null || stored.trim().isEmpty ? _l10n.channel(ref.io, ref.index) : stored;
  }

  String _num(double v, {int decimals = 0}) => formatNumber(v, _locale, decimals: decimals);

  /// `90 Hz`, `1,2 kHz`.
  String freq(double hz) =>
      hz >= 1000 ? '${_num(hz / 1000, decimals: hz % 1000 == 0 ? 0 : 1)} kHz' : '${_num(hz)} Hz';

  FilterBand? band(int slot) =>
      device.value(DeviceParameter.filterBand(channel.index, channel.io, slot)) as FilterBand?;

  /// Weiche and PEQ are bypassed together ("Filter überbrücken").
  bool bypassed(ChainBlock b) =>
      (b == ChainBlock.hpLp || b == ChainBlock.peq) &&
      device.value(DeviceParameter.channelBypass(channel.index, channel.io)) == true;

  /// Summary in the warning colour: Weiche/PEQ bypassed, dynamic EQ on.
  bool warn(ChainBlock b) =>
      bypassed(b) || (b == ChainBlock.dynamicEq && ChainBlock.dynamicEqOn(device, channel.index));

  String summary(ChainBlock b) {
    final l = _l10n;
    final ch = channel.index;
    if (device.parameters?.store.image == null) return '–';
    switch (b) {
      case ChainBlock.source:
        final s = device.value(DeviceParameter.source(ch)) as int?;
        return s == null ? '–' : l.source(s);
      case ChainBlock.matrix:
        // Where the signal goes (input) or comes from (output), by name.
        if (channel.isInput) {
          final outs = fedOutputs();
          return outs.isEmpty
              ? l.chainNoRoute
              : '→ ${outs.map((o) => _name(WorkspaceChannel.output(o))).join(', ')}';
        }
        final ins = feedingInputs();
        return ins.isEmpty
            ? l.chainNoRoute
            : '← ${ins.map((i) => _name(WorkspaceChannel.input(i))).join(', ')}';
      case ChainBlock.hpLp || ChainBlock.peq when bypassed(b):
        return l.chainBypassed;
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
        return bypassed == null ? '–' : (bypassed ? l.valueOff : l.chainDeqOn);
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

/// The block chain as navigation (design v4 strip, mockups mac_30 /
/// mac_35): one block per step, joined by chevrons; the open block has the
/// neutral selection fill. The matrix is a junction block (outlined, with a
/// menu arrow) where it really sits: at the end of an input chain and at
/// the start of an output chain. Its menu opens the central matrix page or
/// goes straight on to the channels on the other side.
class BlockChainRow extends StatelessWidget {
  const BlockChainRow({
    super.key,
    required this.device,
    required this.channel,
    required this.open,
    required this.onOpen,
    required this.onOpenMatrix,
    required this.onOpenChannel,
    this.dynamicEq = false,
    this.locked = const {},
  });

  final FleetDevice device;
  final WorkspaceChannel channel;
  final ChainBlock open;
  final ValueChanged<ChainBlock> onOpen;

  /// Opens the central matrix page with this channel marked.
  final VoidCallback onOpenMatrix;

  /// Opens another channel of the amp (matrix menu).
  final ValueChanged<WorkspaceChannel> onOpenChannel;

  /// Blocks locked by the channel's speaker preset (lock glyph).
  final Set<ChainBlock> locked;

  /// Show the dynamic EQ block (see [ChainBlock.showsDynamicEq]).
  final bool dynamicEq;

  /// Narrower blocks than this wrap to a second line.
  static const double minTile = 112;

  /// Room between two blocks for the chevron.
  static const double gap = 22;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final sum = ChainSummary(context, device, channel);
    final blocks = ChainBlock.chainOf(channel, dynamicEq: dynamicEq);
    Widget tile(ChainBlock b) {
      if (b == ChainBlock.matrix) {
        return _MatrixJunction(
          device: device,
          channel: channel,
          summary: sum,
          onOpenMatrix: onOpenMatrix,
          onOpenChannel: onOpenChannel,
        );
      }
      return BlockTile(
        key: AppKeys.block(b.id),
        icon: b.icon,
        title: sum.title(b),
        summary: sum.summary(b),
        warn: sum.warn(b),
        state: sum.state(b),
        selected: b == open,
        locked: locked.contains(b),
        onTap: () => onOpen(b),
      );
    }

    // Arrow into or out of the matrix (signal flow), chevron elsewhere.
    Widget joint(int i) {
      final toMatrix = blocks[i + 1] == ChainBlock.matrix || blocks[i] == ChainBlock.matrix;
      return SizedBox(
        width: gap,
        height: BlockTile.height,
        child: Center(
          child: Icon(
            toMatrix ? Icons.arrow_forward_rounded : Icons.chevron_right_rounded,
            size: toMatrix ? 15 : 16,
            color: t.textTertiary,
          ),
        ),
      );
    }

    return Container(
      key: AppKeys.chainStrip,
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: LayoutBuilder(
        builder: (context, c) {
          final fit = ((c.maxWidth + gap) / (minTile + gap)).floor().clamp(1, blocks.length);
          if (fit >= blocks.length) {
            return Row(
              children: [
                for (final (i, b) in blocks.indexed) ...[
                  Expanded(child: tile(b)),
                  if (i < blocks.length - 1) joint(i),
                ],
              ],
            );
          }
          // Narrow window: as many rows as needed, blocks spread evenly.
          final rows = (blocks.length / fit).ceil();
          final perRow = (blocks.length / rows).ceil();
          final width = (c.maxWidth - (perRow - 1) * gap) / perRow;
          return Wrap(
            runSpacing: AppSpace.xs,
            children: [
              for (final (i, b) in blocks.indexed) ...[
                SizedBox(width: width, child: tile(b)),
                if (i < blocks.length - 1 && (i + 1) % perRow != 0) joint(i),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The matrix junction block and its menu (DECISIONS 3d, mockup mac_35):
/// `Matrix-Seite öffnen`, then the channels on the other side of the matrix
/// with their matrix level (`Weiter zum Ausgang` / `Zurück zum Eingang`).
class _MatrixJunction extends StatelessWidget {
  const _MatrixJunction({
    required this.device,
    required this.channel,
    required this.summary,
    required this.onOpenMatrix,
    required this.onOpenChannel,
  });

  final FleetDevice device;
  final WorkspaceChannel channel;
  final ChainSummary summary;
  final VoidCallback onOpenMatrix;
  final ValueChanged<WorkspaceChannel> onOpenChannel;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final others = channel.isInput
        ? [for (final o in summary.fedOutputs()) WorkspaceChannel.output(o)]
        : [for (final i in summary.feedingInputs()) WorkspaceChannel.input(i)];
    String detail(WorkspaceChannel other) {
      final input = channel.isInput ? channel.index : other.index;
      final output = channel.isInput ? other.index : channel.index;
      final g = device.value(DeviceParameter.matrixGain(output, input)) as double?;
      final long = other.isInput
          ? l10n.channelInLong(other.index + 1)
          : l10n.channelOutLong(other.index + 1);
      return g == null ? long : '$long · ${formatNumber(g, locale, decimals: 1)} dB';
    }

    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: [
        MenuItemButton(
          key: AppKeys.matrixMenuOpen,
          leadingIcon: const Icon(Icons.grid_on_rounded, size: 18),
          onPressed: onOpenMatrix,
          child: Text(l10n.matrixOpenPage),
        ),
        if (others.isNotEmpty) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.m, AppSpace.s, AppSpace.m, 2),
            child: Text(
              channel.isInput ? l10n.matrixGoToOutput : l10n.matrixBackToInput,
              style: AppText.label.copyWith(color: t.textTertiary),
            ),
          ),
          for (final other in others)
            MenuItemButton(
              key: AppKeys.matrixMenuChannel(other.id),
              trailingIcon: const Icon(Icons.chevron_right_rounded, size: 18),
              onPressed: () => onOpenChannel(other),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 200),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channelName(context, device, other),
                      style: AppText.body.copyWith(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(detail(other), style: AppText.label.copyWith(color: t.textSecondary)),
                  ],
                ),
              ),
            ),
        ],
      ],
      builder: (context, menu, _) => BlockTile(
        key: AppKeys.block(ChainBlock.matrix.id),
        icon: ChainBlock.matrix.icon,
        title: summary.title(ChainBlock.matrix),
        summary: summary.summary(ChainBlock.matrix),
        state: summary.state(ChainBlock.matrix),
        selected: false,
        junction: true,
        onTap: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

/// A channel's name, or `Ein n` / `Aus n` when it has none.
String channelName(BuildContext context, FleetDevice d, WorkspaceChannel ref) {
  final stored = ref.isInput ? d.sourceName(ref.index) : d.speakerName(ref.index);
  return stored == null || stored.trim().isEmpty ? context.l10n.channel(ref.io, ref.index) : stored;
}

/// One block: symbol, title, summary line and state glyph. Flat (design v4
/// sheet ds2): no outline in the strip; selected = neutral selection fill;
/// a [junction] (matrix) has an outline and a menu arrow.
class BlockTile extends StatelessWidget {
  const BlockTile({
    super.key,
    this.icon,
    required this.title,
    required this.summary,
    required this.state,
    required this.selected,
    required this.onTap,
    this.locked = false,
    this.junction = false,
    this.warn = false,
  });

  /// Summary in the warning colour (Weiche/PEQ bypassed, dynamic EQ on).
  final bool warn;

  final IconData? icon;
  final String title;
  final String summary;
  final ParameterSyncState state;
  final bool selected;
  final VoidCallback onTap;

  /// Belongs to the channel's speaker preset and is locked.
  final bool locked;

  /// The matrix junction: outlined, with a menu arrow.
  final bool junction;

  /// Room for the title and two short summary lines.
  static const double height = 50;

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
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
            decoration: BoxDecoration(
              borderRadius: r,
              color: selected ? t.bgSelected : null,
              border: junction ? Border.all(color: t.borderStrong) : null,
            ),
            child: Row(
              children: [
                if (icon != null)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.s),
                    child: Icon(icon, size: 16, color: selected ? t.textPrimary : t.textSecondary),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: AppText.cardHeader.copyWith(
                                fontSize: 13,
                                color: t.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (locked)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(Icons.lock_rounded, size: 13, color: t.textTertiary),
                            ),
                          if (state != ParameterSyncState.confirmed) ...[
                            const SizedBox(width: 4),
                            SizedBox(width: 16, height: 16, child: ParameterStateGlyph(state)),
                          ],
                        ],
                      ),
                      const SizedBox(height: 1),
                      Tooltip(
                        message: summary,
                        child: Text(
                          // Keep numbers with their label and unit on one line.
                          summary.replaceAll(_noBreak, ' ').replaceAll('-', '‑'),
                          style: AppText.label.copyWith(
                            color: warn
                                ? t.deviating
                                : (selected ? t.textSecondary : t.textTertiary),
                            fontFeatures: const [FontFeature.tabularFigures()],
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                if (junction)
                  Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: t.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Spaces before a number or a unit.
final RegExp _noBreak = RegExp(r' (?=[0-9Ω]|V\b|Hz\b|kHz\b|dB\b|ms\b)');
