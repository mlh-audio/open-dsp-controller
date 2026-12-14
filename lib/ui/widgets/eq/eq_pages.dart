part of 'eq_editor.dart';

// The Weiche page and the PEQ page (R6b, DECISIONS 3b/3c, mockups mac_31,
// mac_32, ipad_19, ipad_20). They share the editor's write path (preview
// while dragging, one undo step per drag, group and preset rules) and
// differ in what they draw and offer.

const Set<int> _passSlots = {highPassSlot, lowPassSlot};

/// Slopes of the crossover picker; Bessel and Linkwitz-Riley exist only at
/// 12, 24 and 48 dB/oct (type codes, project report section 6).
const List<int> _slopes = [12, 18, 24, 36, 48];

PassType? _passOf(PassFamily f, int slope) =>
    PassType.values.where((t) => t.family == f && t.dbPerOctave == slope).firstOrNull;

/// The type of [f] closest to [slope] (ties go to the steeper one).
PassType _nearest(PassFamily f, int slope) {
  final ofFamily = PassType.values.where((t) => t.family == f).toList();
  ofFamily.sort((a, b) {
    final d = (a.dbPerOctave - slope).abs().compareTo((b.dbPerOctave - slope).abs());
    return d != 0 ? d : b.dbPerOctave.compareTo(a.dbPerOctave);
  });
  return ofFamily.first;
}

extension _EqPages on _EqEditorState {
  // -- shared ---------------------------------------------------------------

  ({
    List<FilterBand?> readBack,
    List<FilterBand?> drawn,
    List<ParameterSyncState> states,
    String name,
    bool bypassed,
  })
  _common(BuildContext context) {
    final d = widget.device;
    final readBack = EqWorkbench.bandsOf(d, _io, _ch);
    return (
      readBack: readBack,
      drawn: [for (var s = 0; s < filterSlotCount; s++) _preview[s] ?? readBack[s]],
      states: [
        for (var s = 0; s < filterSlotCount; s++)
          _preview.containsKey(s) ? ParameterSyncState.sending : d.stateOf(_p(s)),
      ],
      name: channelDisplayName(context, d, widget.channel),
      bypassed: d.value(DeviceParameter.channelBypass(_ch, _io)) == true,
    );
  }

  EqGraphCallbacks get _callbacks => EqGraphCallbacks(
    onSelect: (s) => _update(() => _selected = s),
    onDrag: _drag,
    onDragEnd: _dragEnd,
    onQ: _set,
    onEditValues: _editValues,
    onZoom: (lo, hi) => _update(() {
      _fMin = lo;
      _fMax = hi;
    }),
  );

  Widget _bypassToggle(BuildContext context, String name) {
    final d = widget.device;
    final p = DeviceParameter.channelBypass(_ch, _io);
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final value = d.value(p) as bool?;
    final on = value == true;
    final state = d.stateOf(p);
    final usable = value != null && d.canWrite(p) && !widget.controller.uiLocked;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: l10n.toggleSemantics(
            '$name ${l10n.filterBypass}',
            on ? l10n.valueOn : l10n.valueOff,
            l10n.parameterState(state),
          ),
          button: true,
          toggled: value,
          enabled: usable,
          excludeSemantics: true,
          child: InkWell(
            key: AppKeys.eqBypass,
            onTap: usable ? () => _setBypass(!on) : null,
            borderRadius: BorderRadius.circular(AppRadii.control),
            child: Container(
              height: TouchLayout.of(context) ? 44 : 32,
              padding: const EdgeInsets.only(left: 2, right: AppSpace.s),
              decoration: BoxDecoration(
                color: on ? t.deviating.withValues(alpha: 0.12) : t.bgControl,
                borderRadius: BorderRadius.circular(AppRadii.control),
                border: Border.all(color: on ? t.deviating : Colors.transparent),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IgnorePointer(
                    child: Transform.scale(
                      scale: 0.7,
                      child: Switch(
                        value: on,
                        activeTrackColor: t.deviating,
                        onChanged: usable ? (_) {} : null,
                      ),
                    ),
                  ),
                  Text(
                    l10n.filterBypass,
                    style: AppText.body.copyWith(
                      color: usable ? t.textPrimary : t.textTertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Tooltip(message: l10n.bypassUnverified, child: const UnconfirmedMarker()),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        ParameterStateGlyph(state),
      ],
    );
  }

  Widget _legend(BuildContext context, String main, String context2, {required bool dashed}) {
    final t = AppTokens.of(context);
    Widget seg(Color c, double w) => Container(width: w, height: 2, color: c);
    Widget line(Color c, {bool dash = false}) => dash
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              seg(c, 5),
              const SizedBox(width: 3),
              seg(c, 5),
              const SizedBox(width: 3),
              seg(c, 5),
            ],
          )
        : seg(c, 18);
    final style = AppText.label.copyWith(color: t.textSecondary);
    return ExcludeSemantics(
      child: Wrap(
        spacing: AppSpace.l,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              line(t.accent),
              const SizedBox(width: 6),
              Text(main, style: style),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              line(t.textSecondary, dash: dashed),
              const SizedBox(width: 6),
              Text(context2, style: style),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bypassBanner(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Container(
      key: AppKeys.eqBypassBanner,
      margin: const EdgeInsets.only(bottom: AppSpace.s),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.xs),
      decoration: BoxDecoration(
        color: t.deviating.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.deviating.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 16, color: t.deviating),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(l10n.bypassBanner, style: AppText.body.copyWith(color: t.textPrimary)),
          ),
          const SizedBox(width: AppSpace.s),
          OutlinedButton(
            key: AppKeys.eqBypassReenable,
            onPressed: widget.controller.uiLocked ? null : () => _setBypass(false),
            child: Text(l10n.bypassReenable),
          ),
        ],
      ),
    );
  }

  Widget _footnote(BuildContext context, String gestures) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final style = AppText.label.copyWith(color: t.textTertiary);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xs),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpace.m,
        children: [
          Text(l10n.eqComputedFs, key: AppKeys.eqComputed, style: style),
          Text(gestures, style: style),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, String title, String subtitle, List<Widget> actions) {
    final t = AppTokens.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.m,
      runSpacing: AppSpace.s,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 16),
              ),
            ),
            const SizedBox(width: AppSpace.m),
            Flexible(
              child: Text(subtitle, style: AppText.body.copyWith(color: t.textSecondary)),
            ),
          ],
        ),
        Wrap(
          spacing: AppSpace.s,
          runSpacing: AppSpace.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        ),
      ],
    );
  }

  // -- Weiche ---------------------------------------------------------------

  Widget _buildCrossover(BuildContext context) {
    final l10n = context.l10n;
    final t = AppTokens.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final touch = TouchLayout.of(context);
    final d = widget.device;
    final eq = widget.controller.eq;
    final c = _common(context);
    final preview = _preview.isEmpty ? null : _preview;
    final xo = eq.partial(d, _io, _ch, _passSlots, preview: preview);
    final whole = eq.response(d, _io, _ch, preview: preview);
    String one(FilterBand? b) =>
        b == null ? '–' : (b.enabled ? _hz(b.freqHz, locale) : l10n.valueOff);
    final cards = [
      for (final s in const [highPassSlot, lowPassSlot])
        _PassCard(
          key: AppKeys.eqPassCard(s),
          slot: s,
          band: c.drawn[s],
          state: c.states[s],
          channelName: c.name,
          enabled: _canWrite && !_locked.contains(s),
          onSet: (b) => _set(s, b),
        ),
    ];
    return Column(
      key: AppKeys.eqEditor,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(
          context,
          l10n.xoTitle,
          l10n.xoSummary(one(c.readBack[highPassSlot]), one(c.readBack[lowPassSlot])),
          [
            _ChipBody(label: l10n.xoRange, selected: false, icon: Icons.unfold_more),
            _bypassToggle(context, c.name),
          ],
        ),
        const SizedBox(height: AppSpace.m),
        if (c.bypassed) _bypassBanner(context),
        Center(
          child: _legend(context, l10n.legendCrossover, l10n.legendWholeChannel, dashed: false),
        ),
        const SizedBox(height: AppSpace.xs),
        EqGraph(
          key: AppKeys.eqGraph,
          response: xo,
          bands: c.drawn,
          selected: _passSlots.contains(_selected) ? _selected : highPassSlot,
          states: c.states,
          fMin: _fMin,
          fMax: _fMax,
          dbRange: 30,
          dbTop: 6,
          height: touch ? 300 : 340,
          slots: _passSlots,
          backdrop: whole.total,
          enabled: _canWrite,
          semanticLabel: l10n.xoGraphSemantics(
            c.name,
            l10n.xoSummary(one(c.readBack[highPassSlot]), one(c.readBack[lowPassSlot])),
          ),
          formatCursor: (hz, db) =>
              '${_hz(hz, locale)} · ${formatNumber(db, locale, decimals: 1)} dB',
          callbacks: _callbacks,
        ),
        _footnote(context, touch ? l10n.xoGesturesTouch : l10n.xoGestures),
        const SizedBox(height: AppSpace.m),
        LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 760
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: AppSpace.m),
                      Expanded(child: cards[1]),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cards[0],
                    const SizedBox(height: AppSpace.m),
                    cards[1],
                  ],
                ),
        ),
        const SizedBox(height: AppSpace.s),
        Text(l10n.xoFooter, style: AppText.label.copyWith(color: t.textTertiary)),
      ],
    );
  }

  // -- PEQ ------------------------------------------------------------------

  Widget _buildPeq(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final touch = TouchLayout.of(context);
    final d = widget.device;
    final eq = widget.controller.eq;
    final c = _common(context);
    final preview = _preview.isEmpty ? null : _preview;
    final peqSet = peqSlots.toSet();
    final peq = eq.partial(d, _io, _ch, peqSet, preview: preview);
    final xo = eq.partial(d, _io, _ch, _passSlots);
    final active = [for (final s in peqSlots) c.readBack[s]]
        .where((b) => b?.enabled == true)
        .length;
    final key = (host: d.host, io: _io, channel: _ch);
    final ab = eq.ab(key);
    final zoomed = _fMin > 20.5 || _fMax < 19999;
    final selected = peqSet.contains(_selected) ? _selected : peqSlots.first;
    final owned = _owned;
    final group = _group;
    return Column(
      key: AppKeys.eqEditor,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(
          context,
          l10n.peqTitle,
          touch
              ? l10n.eqActiveBands(active)
              : '${l10n.eqActiveBands(active)} · ${l10n.peqBypassNote}',
          [
            PopupMenuButton<int>(
              key: AppKeys.eqRange,
              tooltip: l10n.eqRange(_range),
              initialValue: _range,
              onSelected: (v) => _update(() => _range = v),
              itemBuilder: (context) => [
                for (final r in const [3, 6, 12, 24])
                  PopupMenuItem(
                    key: AppKeys.eqRangeItem(r),
                    value: r,
                    child: Text(l10n.eqRange(r)),
                  ),
              ],
              child: _ChipBody(
                label: l10n.eqRange(_range),
                selected: false,
                icon: Icons.unfold_more,
              ),
            ),
            _Chip(
              key: AppKeys.eqAb,
              label: l10n.eqAb,
              tooltip: l10n.eqAbStartTip,
              selected: ab != null,
              onTap: _canWrite && ab == null && !peqSlots.any(_locked.contains)
                  ? () => eq.startAb(d, _io, _ch)
                  : null,
            ),
            _bypassToggle(context, c.name),
            PopupMenuButton<String>(
              key: AppKeys.eqMore,
              tooltip: l10n.eqMore,
              onSelected: (v) {
                switch (v) {
                  case 'copy':
                    final source = '${d.displayName} · ${c.name}';
                    if (eq.copy(d, _io, _ch, source)) {
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                        SnackBar(
                          content: Text(l10n.eqCopied(source)),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  case 'paste':
                    _paste(context);
                  case 'zoom':
                    _update(() {
                      _fMin = 20;
                      _fMax = 20000;
                    });
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(key: AppKeys.eqCopy, value: 'copy', child: Text(l10n.eqCopy)),
                PopupMenuItem(
                  key: AppKeys.eqPaste,
                  value: 'paste',
                  enabled: eq.clipboard != null && _canWrite,
                  child: Text(l10n.eqPaste),
                ),
                PopupMenuItem(
                  key: AppKeys.eqZoomReset,
                  value: 'zoom',
                  enabled: zoomed,
                  child: Text(l10n.eqZoomReset),
                ),
              ],
              child: const _ChipBody(label: '', selected: false, icon: Icons.more_horiz),
            ),
          ],
        ),
        if (ab != null) ...[
          const SizedBox(height: AppSpace.s),
          _AbBar(
            ab: ab,
            enabled: _canWrite,
            onSwitch: () async {
              if (await _detachFirst()) await eq.switchAb(widget.fleet, d, _io, _ch);
            },
            onKeep: () => eq.keepAb(key),
          ),
        ],
        const SizedBox(height: AppSpace.m),
        if (c.bypassed) _bypassBanner(context),
        Center(
          child: _legend(context, l10n.legendPeqTotal, l10n.legendCrossoverOwnPage, dashed: true),
        ),
        const SizedBox(height: AppSpace.xs),
        EqGraph(
          key: AppKeys.eqGraph,
          response: peq,
          bands: c.drawn,
          selected: selected,
          states: c.states,
          fMin: _fMin,
          fMax: _fMax,
          dbRange: _range.toDouble(),
          height: touch ? 300 : 280,
          slots: peqSet,
          backdrop: xo.total,
          backdropDashed: true,
          enabled: _canWrite,
          groupSlots: owned,
          semanticLabel: l10n.eqGraphSemantics(c.name, active),
          formatCursor: (hz, db) =>
              '${_hz(hz, locale)} · ${formatNumber(db, locale, decimals: 1)} dB',
          callbacks: _callbacks,
        ),
        _footnote(context, touch ? l10n.peqGesturesTouch : l10n.peqGestures),
        if (_locked.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s),
          Text(
            l10n.presetEqLocked(
              widget.controller.speakerPresets.lockOf(d.host, _ch)?.preset.name ?? '',
            ),
            key: AppKeys.eqPresetLocked,
            style: AppText.label.copyWith(color: AppTokens.of(context).textSecondary),
          ),
        ],
        if (group != null && group.peqSlots.isNotEmpty) ...[
          const SizedBox(height: AppSpace.m),
          _GroupBanner(
            group: group,
            owned: owned,
            enabled: _canWrite,
            onOpen: widget.onOpenGroup == null ? null : () => widget.onOpenGroup!(group.id),
            onExclude: (excluded) {
              final m = _member;
              if (m != null) _groups.setExcluded(group.id, m, excluded: excluded);
            },
          ),
        ],
        const SizedBox(height: AppSpace.m),
        if (touch) ...[
          _BandStrip(
            bands: c.drawn,
            slots: peqSlots,
            groupSlots: owned,
            groupName: group?.name,
            states: c.states,
            selected: selected,
            enabled: _canWrite,
            onSelect: (s) => _update(() => _selected = s),
            onToggle: _toggle,
          ),
          const SizedBox(height: AppSpace.m),
          _BandDetail(
            key: AppKeys.eqBandDetail,
            fleet: widget.fleet,
            device: d,
            parameter: _p(selected),
            slot: selected,
            enabled: _canWrite && !_locked.contains(selected),
            channelName: c.name,
            onSet: (b) => _set(selected, b),
          ),
        ] else
          _PeqTable(
            key: AppKeys.eqPeqTable,
            bands: c.drawn,
            states: c.states,
            selected: selected,
            channelName: c.name,
            groupSlots: owned,
            enabled: (s) => _canWrite && !_locked.contains(s),
            onSelect: (s) => _update(() => _selected = s),
            onToggle: _toggle,
            onSet: _set,
          ),
      ],
    );
  }

  void _toggle(int s, bool on) {
    final b = _band(s);
    if (b == null) return;
    _set(s, FilterBand(type: b.type, enabled: on, gainDb: b.gainDb, freqHz: b.freqHz, q: b.q));
  }
}

// =============================================================================
// Weiche: one card per pass filter

class _PassCard extends StatelessWidget {
  const _PassCard({
    super.key,
    required this.slot,
    required this.band,
    required this.state,
    required this.channelName,
    required this.enabled,
    required this.onSet,
  });

  final int slot;
  final FilterBand? band;
  final ParameterSyncState state;
  final String channelName;
  final bool enabled;
  final ValueChanged<FilterBand> onSet;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final b = band;
    final title = slot == highPassSlot ? l10n.passCardHp : l10n.passCardLp;
    final type = b == null ? null : PassType.fromCode(b.type);
    final sem = '$channelName ${l10n.slotName(slot)}';
    FilterBand change({bool? on, double? freq, int? type}) => FilterBand(
      type: type ?? b!.type,
      enabled: on ?? b!.enabled,
      gainDb: b!.gainDb,
      freqHz: freq ?? b.freqHz,
      q: b.q,
    );
    Widget row(String label, Widget child) => ConstrainedBox(
      constraints: BoxConstraints(minHeight: TouchLayout.of(context) ? 52 : 44),
      child: Row(
        children: [
          Text(label, style: AppText.body.copyWith(color: t.textSecondary)),
          const SizedBox(width: AppSpace.m),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: child),
          ),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.l, AppSpace.s, AppSpace.m, AppSpace.s),
            child: Row(
              children: [
                Text(title, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
                const SizedBox(width: AppSpace.s),
                Text(
                  b == null ? '–' : (b.enabled ? l10n.valueOn : l10n.valueOff),
                  style: AppText.body.copyWith(color: t.textSecondary),
                ),
                const SizedBox(width: AppSpace.xs),
                ParameterStateGlyph(state),
                const Spacer(),
                Semantics(
                  label: l10n.toggleSemantics(
                    sem,
                    b?.enabled == true ? l10n.valueOn : l10n.valueOff,
                    l10n.parameterState(state),
                  ),
                  toggled: b?.enabled,
                  excludeSemantics: true,
                  child: Switch(
                    key: AppKeys.eqBandSwitch(slot),
                    value: b?.enabled ?? false,
                    onChanged: enabled && b != null ? (v) => onSet(change(on: v)) : null,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: t.borderHairline),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: AppSpace.xs),
            child: b == null
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.m),
                    child: Text(
                      l10n.eqUnknown,
                      style: AppText.body.copyWith(color: t.textSecondary),
                    ),
                  )
                : Column(
                    children: [
                      row(
                        l10n.eqFreq,
                        SyncParameterField(
                          key: AppKeys.eqPassFreq(slot),
                          label: l10n.eqFreq,
                          showLabel: false,
                          semanticLabel: '$sem ${l10n.eqFreq}',
                          value: b.freqHz,
                          unit: 'Hz',
                          decimals: b.freqHz < 100 ? 1 : 0,
                          min: 10,
                          max: 24000,
                          state: state,
                          enabled: enabled,
                          onSubmitted: (v) => onSet(change(freq: v)),
                        ),
                      ),
                      row(
                        l10n.passFamilyLabel,
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: ChoiceSegments<PassFamily>(
                            key: AppKeys.eqPassFamily(slot),
                            label: '$sem ${l10n.passFamilyLabel}',
                            stateText: l10n.parameterState(state),
                            value: type?.family,
                            enabled: enabled,
                            onChanged: (f) =>
                                onSet(change(type: _nearest(f, type?.dbPerOctave ?? 24).code)),
                            segments: [
                              for (final f in PassFamily.values)
                                ChoiceSegment(
                                  f,
                                  l10n.passFamily(f),
                                  key: AppKeys.eqPassFamilyItem(slot, f.name),
                                ),
                            ],
                          ),
                        ),
                      ),
                      row(
                        l10n.passSlope,
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ChoiceSegments<int>(
                              key: AppKeys.eqPassSlope(slot),
                              label: '$sem ${l10n.passSlope}',
                              stateText: l10n.parameterState(state),
                              value: type?.dbPerOctave,
                              enabled: enabled && type != null,
                              onChanged: (v) {
                                final next = type == null ? null : _passOf(type.family, v);
                                if (next != null) onSet(change(type: next.code));
                              },
                              segments: [
                                for (final v in _slopes)
                                  ChoiceSegment(
                                    v,
                                    '$v',
                                    key: AppKeys.eqPassSlopeItem(slot, v),
                                    enabled: type == null || _passOf(type.family, v) != null,
                                    tooltip: type != null && _passOf(type.family, v) == null
                                        ? l10n.slopeNotForFamily
                                        : null,
                                  ),
                              ],
                            ),
                            const SizedBox(width: AppSpace.s),
                            Text(
                              l10n.slopeUnit,
                              style: AppText.label.copyWith(color: t.textTertiary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// PEQ: all eight bands as a table (desktop)

class _PeqTable extends StatelessWidget {
  const _PeqTable({
    super.key,
    required this.bands,
    required this.states,
    required this.selected,
    required this.channelName,
    required this.groupSlots,
    required this.enabled,
    required this.onSelect,
    required this.onToggle,
    required this.onSet,
  });

  final List<FilterBand?> bands;
  final List<ParameterSyncState> states;
  final int selected;
  final String channelName;
  final Set<int> groupSlots;
  final bool Function(int slot) enabled;
  final ValueChanged<int> onSelect;
  final void Function(int slot, bool on) onToggle;
  final Future<ParameterWriteResult?> Function(int slot, FilterBand band) onSet;

  static const double _on = 48, _band = 56, _freq = 130, _gain = 110, _q = 100, _state = 28;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final head = AppText.label.copyWith(color: t.textSecondary);
    Widget cell(double w, String s, {bool right = false}) => SizedBox(
      width: w,
      child: Text(s, style: head, textAlign: right ? TextAlign.right : TextAlign.left),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: AppSpace.xs),
            child: Row(
              children: [
                cell(_on, l10n.peqColOn),
                cell(_band, l10n.peqColBand),
                Expanded(child: Text(l10n.eqType, style: head)),
                cell(_freq, l10n.peqColFreq, right: true),
                const SizedBox(width: AppSpace.s),
                cell(_gain, l10n.peqColGain, right: true),
                const SizedBox(width: AppSpace.s),
                cell(_q, l10n.eqQ, right: true),
                const SizedBox(width: _state),
              ],
            ),
          ),
        ),
        for (final s in peqSlots) _row(context, s),
      ],
    );
  }

  Widget _row(BuildContext context, int s) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final b = bands[s];
    final on = b?.enabled == true;
    final sel = s == selected;
    final can = enabled(s) && b != null;
    final peq = b == null ? null : PeqType.fromCode(b.type);
    final sem = '$channelName ${l10n.slotName(s)}';
    final fg = on ? t.textPrimary : t.textTertiary;
    FilterBand change({int? type, double? gain, double? freq, double? q}) => FilterBand(
      type: type ?? b!.type,
      enabled: b!.enabled,
      gainDb: gain ?? b.gainDb,
      freqHz: freq ?? b.freqHz,
      q: q ?? b.q,
    );
    Widget field({
      required Key key,
      required String what,
      required double? value,
      required String unit,
      required int decimals,
      required double min,
      required double max,
      double? step,
      bool used = true,
      required ValueChanged<double> onSubmitted,
    }) => Align(
      alignment: Alignment.centerRight,
      child: SyncParameterField(
        key: key,
        label: what,
        showLabel: false,
        semanticLabel: '$sem $what',
        value: value,
        unit: unit,
        decimals: decimals,
        min: min,
        max: max,
        dragStep: step,
        state: ParameterSyncState.confirmed,
        enabled: can && used,
        onSubmitted: onSubmitted,
      ),
    );
    return Material(
      color: sel ? t.bgSelected : (s.isEven ? t.bgSurface : Colors.transparent),
      child: InkWell(
        key: AppKeys.eqBand(s),
        onTap: () => onSelect(s),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: 2),
          child: Row(
            children: [
              SizedBox(
                width: _on,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Checkbox(
                    key: AppKeys.eqBandSwitch(s),
                    value: on,
                    semanticLabel: l10n.toggleSemantics(
                      sem,
                      on ? l10n.valueOn : l10n.valueOff,
                      l10n.parameterState(states[s]),
                    ),
                    onChanged: can ? (v) => onToggle(s, v ?? false) : null,
                  ),
                ),
              ),
              SizedBox(
                width: _band,
                child: Row(
                  children: [
                    Text(
                      '$s',
                      style: AppText.value.copyWith(color: fg, fontWeight: FontWeight.w600),
                    ),
                    if (groupSlots.contains(s)) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.layers_outlined,
                        key: AppKeys.eqGroupTag(s),
                        size: 14,
                        color: t.group,
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: b == null
                      ? Text('–', style: AppText.body.copyWith(color: fg))
                      : Semantics(
                          label: '$sem ${l10n.eqType}, ${l10n.bandType(s, b.type)}',
                          button: true,
                          excludeSemantics: true,
                          child: DropdownButton<int>(
                            key: AppKeys.eqRowType(s),
                            value: b.type,
                            isDense: true,
                            underline: const SizedBox.shrink(),
                            icon: Icon(Icons.unfold_more_rounded, size: 14, color: t.textTertiary),
                            style: AppText.body.copyWith(color: fg),
                            onChanged: can
                                ? (v) => v == null ? null : onSet(s, change(type: v))
                                : null,
                            items: [
                              for (final p in PeqType.values)
                                DropdownMenuItem(
                                  key: AppKeys.eqRowTypeItem(s, p.code),
                                  value: p.code,
                                  child: Text(l10n.peqType(p)),
                                ),
                            ],
                          ),
                        ),
                ),
              ),
              SizedBox(
                width: _freq,
                child: field(
                  key: AppKeys.eqRowFreq(s),
                  what: l10n.eqFreq,
                  value: b?.freqHz,
                  unit: 'Hz',
                  decimals: (b?.freqHz ?? 1000) < 100 ? 1 : 0,
                  min: 10,
                  max: 24000,
                  onSubmitted: (v) => onSet(s, change(freq: v)),
                ),
              ),
              const SizedBox(width: AppSpace.s),
              SizedBox(
                width: _gain,
                child: field(
                  key: AppKeys.eqRowGain(s),
                  what: l10n.eqGain,
                  value: b?.gainDb,
                  unit: 'dB',
                  decimals: 1,
                  min: -30,
                  max: 15,
                  step: 0.5,
                  used: peq?.usesGain ?? true,
                  onSubmitted: (v) => onSet(s, change(gain: v)),
                ),
              ),
              const SizedBox(width: AppSpace.s),
              SizedBox(
                width: _q,
                child: field(
                  key: AppKeys.eqRowQ(s),
                  what: l10n.eqQ,
                  value: b?.q,
                  unit: '',
                  decimals: 2,
                  min: 0.1,
                  max: 20,
                  step: 0.05,
                  used: peq?.usesQ ?? true,
                  onSubmitted: (v) => onSet(s, change(q: v)),
                ),
              ),
              SizedBox(
                width: _state,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ParameterStateGlyph(states[s]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Level 3 question (red 2 s hold + consequence; DECISIONS 14)

class _DangerDialog extends StatelessWidget {
  const _DangerDialog({
    super.key,
    required this.title,
    required this.warning,
    required this.holdText,
    this.body,
    this.unverified,
  });

  final String title;
  final String? body;
  final String warning;
  final String? unverified;
  final String holdText;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    Widget line(IconData icon, Color c, String s) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: c),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(s, style: AppText.body.copyWith(color: t.textPrimary)),
          ),
        ],
      ),
    );
    return AppDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (body != null) Text(body!, style: AppText.body.copyWith(color: t.textSecondary)),
            line(Icons.warning_amber_rounded, t.deviating, warning),
            if (unverified != null) line(Icons.help_outline, t.unverified, unverified!),
            const SizedBox(height: AppSpace.m),
            Text(l10n.dangerFooter, style: AppText.label.copyWith(color: t.textTertiary)),
          ],
        ),
      ),
      actions: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              key: AppKeys.eqDangerCancel,
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancel),
            ),
            const SizedBox(width: AppSpace.s),
            HoldButton(
              key: AppKeys.eqDangerHold,
              icon: Icons.touch_app_outlined,
              label: holdText,
              text: holdText,
              level: HoldLevel.danger,
              hold: const Duration(seconds: 2),
              onConfirmed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ],
    );
  }
}
