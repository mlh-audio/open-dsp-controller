part of 'eq_editor.dart';

// The Weiche page and the PEQ page (R6b, DECISIONS 3b/3c, mockups mac_31,
// mac_32, ipad_19, ipad_20). They share the editor's write path (preview
// while dragging, one undo step per drag, group and preset rules) and
// differ in what they draw and offer.

const Set<int> _passSlots = {highPassSlot, lowPassSlot};

/// Slopes of the crossover picker; Bessel and Linkwitz-Riley exist only at
/// 12, 24 and 48 dB/oct (type codes, project report section 6).
const List<int> _slopes = [12, 18, 24, 36, 48];

/// Ranges of the EQ fields: the same the core checks before sending.
const FilterLimits _limits = FilterLimits();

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

/// Line styles of the legend.
enum _Line { solid, thick, faint, dashed, dotted }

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
    final usable =
        value != null &&
        d.canWrite(p) &&
        !widget.controller.uiLocked &&
        !_passSlots.any(_locked.contains);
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
              height: TouchLayout.of(context) ? 44 : 30,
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
                  UnconfirmedMarker(text: '${l10n.peqBypassNote}. ${l10n.bypassUnverified}'),
                ],
              ),
            ),
          ),
        ),
        if (state != ParameterSyncState.confirmed) ...[
          const SizedBox(width: 4),
          ParameterStateGlyph(state),
        ],
      ],
    );
  }

  Widget _legend(BuildContext context, String main, String context2, {required bool dashed}) {
    final t = AppTokens.of(context);
    return _legendItems(context, [
      (t.accent, _Line.solid, main),
      (t.textSecondary, dashed ? _Line.dashed : _Line.faint, context2),
    ]);
  }

  Widget _legendItems(BuildContext context, List<(Color, _Line, String)> items) {
    final t = AppTokens.of(context);
    Widget seg(Color c, double w, {double h = 2}) => Container(width: w, height: h, color: c);
    Widget line(Color c, _Line kind) => switch (kind) {
      _Line.solid => seg(c, 18),
      _Line.thick => seg(c, 18, h: 3),
      _Line.faint => seg(c.withValues(alpha: 0.6), 18, h: 1.5),
      _Line.dashed => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          seg(c, 5),
          const SizedBox(width: 3),
          seg(c, 5),
          const SizedBox(width: 3),
          seg(c, 5),
        ],
      ),
      _Line.dotted => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Container(
              width: 2.5,
              height: 2.5,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
          ],
        ],
      ),
    };
    final style = AppText.label.copyWith(color: t.textSecondary);
    return ExcludeSemantics(
      child: Wrap(
        spacing: AppSpace.l,
        runSpacing: AppSpace.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (c, kind, text) in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                line(c, kind),
                const SizedBox(width: 6),
                Text(text, style: style),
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

  /// The page's name and its tools in one row (a second one only in a
  /// narrow window). The chain block right above has the summary.
  Widget _header(BuildContext context, String title, List<Widget> tools) {
    final t = AppTokens.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.s,
      runSpacing: AppSpace.xs,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: AppSpace.xs),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 16),
            ),
          ),
        ),
        ...tools,
      ],
    );
  }

  bool get _large => widget.controller.eq.largeGraph;

  static const double _minGraph = 160;

  /// Below this the large graph takes the whole view for the editor.
  static const double _minLarge = 280;

  /// The highest graph whose divider is still on the screen.
  double _maxGraph(BuildContext context) =>
      math.max(_minGraph + 80, MediaQuery.sizeOf(context).height - 380);

  /// The large graph fills the page. Otherwise the height the user set with
  /// the divider, or one that grows with the window: at least [base], more
  /// as soon as the list under it still fits ([fit]: that height at 800).
  double _graphHeight(BuildContext context, {required double base, required double fit}) {
    if (_large) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureFill());
      return _fillHeight ??= _maxGraph(context);
    }
    final window = MediaQuery.sizeOf(context).height;
    final share = widget.controller.settings.eqGraphShare;
    final set = _dragHeight ?? (share > 0 ? share * window : null);
    if (set != null) return set.clamp(_minGraph, _maxGraph(context));
    return TouchLayout.of(context)
        ? (window - 1024 + 325).clamp(300, 470)
        : (window - 800 + fit).clamp(base, base + 180);
  }

  void _measureFill() {
    if (!mounted || !_large) return;
    final page = Scrollable.maybeOf(context, axis: Axis.vertical);
    final box = context.findRenderObject() as RenderBox?;
    final pageBox = page?.context.findRenderObject();
    final now = _fillHeight;
    if (page == null || box == null || !box.hasSize || pageBox == null || now == null) return;
    final position = page.position;
    final top = box.localToGlobal(Offset.zero, ancestor: pageBox).dy + position.pixels;
    // Under the editor: the page's padding, on touch also the panel's.
    final below = AppSpace.s + (TouchLayout.of(context) ? AppSpace.l + 1 : 0);
    final others = top + box.size.height - now + below;
    var next = position.viewportDimension - others;
    // Too low for all rows: the editor alone fills the view, and the rows
    // above it stay one scroll away.
    final alone = next < _minLarge;
    if (alone) next += top - AppSpace.s;
    next = math.max(_minGraph + 80, next).floorToDouble();
    if ((next - now).abs() >= 1) {
      _update(() => _fillHeight = next);
    } else if (_reveal) {
      _reveal = false;
      if (alone) position.jumpTo(position.maxScrollExtent);
    }
  }

  Widget _largeChip(BuildContext context) => _Chip(
    key: AppKeys.eqLarge,
    label: context.l10n.eqLarge,
    tooltip: context.l10n.eqLargeTip,
    icon: _large ? Icons.close_fullscreen : Icons.open_in_full,
    selected: _large,
    onTap: () {
      _reveal = true;
      widget.controller.eq.setLargeGraph(!_large);
    },
  );

  /// Between the graph at [height] and the list under it.
  Widget _divider(BuildContext context, double height) {
    void store(double? h) {
      final c = widget.controller;
      final window = MediaQuery.sizeOf(context).height;
      _update(() => _dragHeight = null);
      c.updateSettings(
        c.settings.copyWith(
          eqGraphShare: h == null ? 0 : h.clamp(_minGraph, _maxGraph(context)) / window,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: Row(
        children: [
          Expanded(
            child: _GraphDivider(
              key: AppKeys.eqDivider,
              height: height,
              onDrag: (dy) => _update(
                () => _dragHeight = ((_dragHeight ?? height) + dy).clamp(
                  _minGraph,
                  _maxGraph(context),
                ),
              ),
              onEnd: () => store(_dragHeight ?? height),
              onStep: (dy) => store(height + dy),
              onReset: () => store(null),
            ),
          ),
          const SizedBox(width: AppSpace.m),
          _largeChip(context),
        ],
      ),
    );
  }

  /// Folded list under the large graph; the chip keeps its place on the
  /// right under the curve.
  Widget _withLargeChip(BuildContext context, Widget row) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: row),
      const SizedBox(width: AppSpace.m),
      _largeChip(context),
    ],
  );

  /// The large graph's row: pick a band, switch it, set its values.
  Widget _bandRow(
    BuildContext context, {
    required List<FilterBand?> drawn,
    required int selected,
    required String name,
    required Set<int> owned,
    required Widget detail,
  }) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final side = TouchLayout.of(context) ? 44.0 : 30.0;
    final b = drawn[selected];
    final on = b?.enabled == true;
    return Wrap(
      spacing: AppSpace.m,
      runSpacing: AppSpace.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in peqSlots)
              Semantics(
                label:
                    '${l10n.slotName(s)}, ${drawn[s]?.enabled == true ? l10n.valueOn : l10n.valueOff}',
                button: true,
                selected: s == selected,
                excludeSemantics: true,
                child: InkWell(
                  key: AppKeys.eqBand(s),
                  onTap: () => _update(() => _selected = s),
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  child: Container(
                    width: side,
                    height: side,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s == selected ? t.selectedFill : null,
                      borderRadius: BorderRadius.circular(AppRadii.control),
                      border: Border.all(
                        color: s == selected
                            ? t.accent
                            : (owned.contains(s) ? t.group : Colors.transparent),
                      ),
                    ),
                    child: UnconstrainedBox(
                      child: _SlotBadge(
                        slot: s,
                        on: drawn[s]?.enabled == true,
                        selected: s == selected,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(width: AppSpace.s),
            Semantics(
              label: l10n.toggleSemantics(
                '$name ${l10n.slotName(selected)}',
                on ? l10n.valueOn : l10n.valueOff,
                l10n.parameterState(widget.device.stateOf(_p(selected))),
              ),
              toggled: on,
              excludeSemantics: true,
              child: Switch(
                key: AppKeys.eqBandSwitch(selected),
                value: on,
                onChanged: b != null && _canWrite && !_locked.contains(selected)
                    ? (v) => _toggle(selected, v)
                    : null,
              ),
            ),
          ],
        ),
        detail,
      ],
    );
  }

  /// Legend and "computed" note inside the graph on the right, at the top or
  /// with [low] at the bottom.
  Widget _withLegend(
    BuildContext context,
    Widget graph,
    Widget legend, {
    String? gestures,
    bool low = false,
  }) {
    final t = AppTokens.of(context);
    return Stack(
      children: [
        graph,
        Positioned(
          top: low ? null : 14,
          bottom: low ? 26 : null,
          left: 44,
          right: _phaseShown ? 48 : 16,
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.l,
            children: [
              // A handle under the legend stays reachable.
              IgnorePointer(child: legend),
              if (gestures != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IgnorePointer(
                      child: Text(
                        context.l10n.eqComputedFs,
                        key: AppKeys.eqComputed,
                        style: AppText.label.copyWith(color: t.textTertiary),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InfoTip(gestures),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  bool get _phaseShown => _isOut && _view == _OutView.response && widget.controller.eq.phaseOverlay;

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
    final out = _isOut ? _outData(context) : null;
    final whole = out?.path.total ?? eq.response(d, _io, _ch, preview: preview).total;
    final cmp = out?.cmp;
    final lockedXo = _passSlots.any(_locked.contains);
    String one(FilterBand? b) =>
        b == null ? '–' : (b.enabled ? formatHz(b.freqHz, locale) : l10n.valueOff);
    final cards = [
      for (final s in const [highPassSlot, lowPassSlot])
        _PassCard(
          key: AppKeys.eqPassCard(s),
          slot: s,
          band: c.drawn[s],
          state: c.states[s],
          channelName: c.name,
          enabled: _canWrite && !_locked.contains(s),
          locked: _locked.contains(s),
          compact: _large || (touch && _isOut),
          onSet: (b) => _set(s, b),
        ),
    ];
    final response = !_isOut || _view == _OutView.response;
    final height = _graphHeight(context, base: 236, fit: 236);
    return Column(
      key: AppKeys.eqEditor,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context, l10n.xoTitle, [
          if (out != null) _viewSeg(context),
          if (out != null && response && widget.controller.eq.phaseOverlay) _phaseChip(context),
          if (!response) _viewRange(context, out!.path, cmp?.other),
          if (out != null) _compareMenu(context, _eqKey, out.cmpName),
          _bypassToggle(context, c.name),
          if (_isOut)
            PopupMenuButton<String>(
              key: AppKeys.xoMore,
              tooltip: l10n.eqMore,
              onSelected: (v) => v == 'overlay'
                  ? _togglePhase()
                  : CrossoverPhaseDialog.open(context, widget.controller, widget.fleet, d, _ch),
              itemBuilder: (context) => [
                if (response) _phaseItem(context),
                PopupMenuItem(
                  key: AppKeys.xoPhase,
                  value: 'phase',
                  enabled: EqAsFirDialog.available(widget.controller, d, _ch),
                  child: Text(l10n.xoPhase),
                ),
              ],
              child: const _ChipBody(label: '', selected: false, icon: Icons.more_horiz),
            ),
        ]),
        if (out?.cmpName != null) ...[
          const SizedBox(height: AppSpace.xs),
          _compareRow(context, out!.cmpName),
        ],
        const SizedBox(height: AppSpace.s),
        if (c.bypassed) _bypassBanner(context),
        if (response) ...[
          _withLegend(
            context,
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
              height: height,
              slots: _passSlots,
              backdrop: whole,
              phase: _phaseOf(xo),
              compare: cmp?.other.total,
              compareLevelDb: cmp?.otherLevelDb ?? 0,
              sum: cmp?.sum,
              enabled: _canWrite && !lockedXo,
              semanticLabel: l10n.xoGraphSemantics(
                c.name,
                l10n.xoSummary(one(c.readBack[highPassSlot]), one(c.readBack[lowPassSlot])),
              ),
              formatCursor: (hz, db) => _cursorText(locale, hz, db, _phaseOf(xo)),
              callbacks: _callbacks,
            ),
            out == null
                ? _legend(context, l10n.legendCrossover, l10n.legendWholeChannel, dashed: false)
                : _legendItems(context, [
                    (t.accent, _Line.solid, c.name),
                    ..._compareLegend(context, out.cmpShort, cmp?.sum != null),
                    (t.textTertiary, _Line.faint, l10n.legendWholePath(c.name)),
                    if (_phaseOf(xo) != null) (t.phase, _Line.solid, l10n.legendPhase),
                  ]),
            gestures: touch ? l10n.xoGesturesTouch : l10n.xoGestures,
            // Pass bands and their sum run along the top.
            low: true,
          ),
        ] else ...[
          _withLegend(
            context,
            _pathGraph(
              context,
              own: out!.path,
              cmp: cmp,
              cmpShort: out.cmpShort,
              height: height,
              dimmed: c.bypassed,
            ),
            _legendItems(context, [
              (t.accent, _Line.solid, c.name),
              ..._compareLegend(context, out.cmpShort, false),
            ]),
          ),
          _pathFootnote(context, out.path),
        ],
        if (lockedXo) ...[
          const SizedBox(height: AppSpace.s),
          Row(
            key: AppKeys.eqXoPresetLocked,
            children: [
              Icon(Icons.lock_outline, size: 14, color: t.textSecondary),
              const SizedBox(width: AppSpace.s),
              Expanded(
                child: Text(
                  l10n.xoPresetLocked(
                    widget.controller.speakerPresets.lockOf(d.host, _ch)?.preset.name ?? '',
                  ),
                  style: AppText.body.copyWith(color: t.textSecondary),
                ),
              ),
            ],
          ),
        ],
        if (_large) const SizedBox(height: AppSpace.s) else _divider(context, height),
        LayoutBuilder(
          builder: (context, box) => _large
              ? _withLargeChip(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      cards[0],
                      const SizedBox(height: AppSpace.xs),
                      cards[1],
                    ],
                  ),
                )
              : box.maxWidth >= 760 && !(touch && _isOut)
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
    final t = AppTokens.of(context);
    final out = _isOut ? _outData(context) : null;
    final cmp = out?.cmp;
    final response = out == null || _view == _OutView.response;
    final height = _graphHeight(context, base: 256, fit: 170);
    final banner = group != null && group.peqSlots.isNotEmpty
        ? _GroupBanner(
            group: group,
            owned: owned,
            enabled: _canWrite,
            onOpen: widget.onOpenGroup == null ? null : () => widget.onOpenGroup!(group.id),
            onExclude: (excluded) {
              final m = _member;
              if (m != null) _groups.setExcluded(group.id, m, excluded: excluded);
            },
          )
        : null;
    final detail = _BandDetail(
      key: AppKeys.eqBandDetail,
      fleet: widget.fleet,
      device: d,
      parameter: _p(selected),
      slot: selected,
      drawn: c.drawn[selected],
      folded: _large,
      enabled: _canWrite && !_locked.contains(selected),
      channelName: c.name,
      onSet: (b) => _set(selected, b),
    );
    return Column(
      key: AppKeys.eqEditor,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context, l10n.peqTitle, [
          if (out != null) _viewSeg(context),
          if (out != null && response && widget.controller.eq.phaseOverlay) _phaseChip(context),
          if (!response)
            _viewRange(context, out.path, cmp?.other)
          else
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
              child: _ChipBody(label: '±$_range dB', selected: false, icon: Icons.unfold_more),
            ),
          if (out != null) _compareMenu(context, _eqKey, out.cmpName),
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
                case 'save':
                  _saveFile(context);
                case 'open':
                  _openFile(context);
                case 'fir':
                  EqAsFirDialog.open(context, widget.controller, widget.fleet, d, _ch);
                case 'reset':
                  _reset(context);
                case 'overlay':
                  _togglePhase();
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
              if (_isOut)
                PopupMenuItem(
                  key: AppKeys.eqAsFir,
                  value: 'fir',
                  enabled: EqAsFirDialog.available(widget.controller, d, _ch),
                  child: Text(l10n.eqAsFir),
                ),
              PopupMenuItem(
                key: AppKeys.eqReset,
                value: 'reset',
                enabled: _canWrite && !_resetPlan.isEmpty,
                child: Text(l10n.eqReset),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                key: AppKeys.eqFileOpen,
                value: 'open',
                enabled: _canWrite,
                child: Text(l10n.eqFileOpen),
              ),
              PopupMenuItem(key: AppKeys.eqFileSave, value: 'save', child: Text(l10n.eqFileSave)),
              const PopupMenuDivider(),
              if (out != null && response) _phaseItem(context),
              PopupMenuItem(
                key: AppKeys.eqZoomReset,
                value: 'zoom',
                enabled: zoomed,
                child: Text(l10n.eqZoomReset),
              ),
            ],
            child: const _ChipBody(label: '', selected: false, icon: Icons.more_horiz),
          ),
        ]),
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
        if (out?.cmpName != null) ...[
          const SizedBox(height: AppSpace.xs),
          _compareRow(context, out!.cmpName),
        ],
        if (banner != null) ...[const SizedBox(height: AppSpace.xs), banner],
        const SizedBox(height: AppSpace.s),
        if (c.bypassed) _bypassBanner(context),
        if (!response) ...[
          _withLegend(
            context,
            _pathGraph(
              context,
              own: out.path,
              cmp: cmp,
              cmpShort: out.cmpShort,
              height: height,
              dimmed: c.bypassed,
            ),
            _legendItems(context, [
              (t.accent, _Line.solid, c.name),
              ..._compareLegend(context, out.cmpShort, false),
            ]),
          ),
          _pathFootnote(context, out.path),
        ] else ...[
          _withLegend(
            context,
            EqGraph(
              key: AppKeys.eqGraph,
              response: peq,
              bands: c.drawn,
              selected: selected,
              states: c.states,
              fMin: _fMin,
              fMax: _fMax,
              dbRange: _range.toDouble(),
              height: height,
              slots: peqSet,
              backdrop: xo.total,
              backdropDashed: true,
              phase: _phaseOf(peq),
              compare: cmp?.other.total,
              compareLevelDb: cmp?.otherLevelDb ?? 0,
              sum: cmp?.sum,
              enabled: _canWrite,
              groupSlots: owned,
              semanticLabel: l10n.eqGraphSemantics(c.name, active),
              formatCursor: (hz, db) => _cursorText(locale, hz, db, _phaseOf(peq)),
              callbacks: _callbacks,
            ),
            out == null
                ? _legend(context, l10n.legendPeqTotal, l10n.legendCrossoverOwnPage, dashed: true)
                : _legendItems(context, [
                    (t.accent, _Line.solid, l10n.legendPeqTotal),
                    if (owned.isNotEmpty && group != null)
                      (t.group, _Line.dotted, l10n.legendGroupBands(group.name)),
                    ..._compareLegend(context, out.cmpShort, cmp?.sum != null),
                    (t.textTertiary, _Line.dashed, l10n.legendCrossoverOwnPage),
                    if (_phaseOf(peq) != null) (t.phase, _Line.solid, l10n.legendPhase),
                  ]),
            gestures: touch ? l10n.peqGesturesTouch : l10n.peqGestures,
          ),
        ],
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
        if (_large) const SizedBox(height: AppSpace.s) else _divider(context, height),
        if (_large)
          _withLargeChip(
            context,
            _bandRow(
              context,
              drawn: c.drawn,
              selected: selected,
              name: c.name,
              owned: owned,
              detail: detail,
            ),
          )
        else if (touch) ...[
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
          detail,
        ] else
          _PeqTable(
            key: AppKeys.eqPeqTable,
            bands: c.drawn,
            states: c.states,
            selected: selected,
            channelName: c.name,
            groupSlots: owned,
            groupName: out == null ? null : group?.name,
            enabled: (s) => _canWrite && !_locked.contains(s),
            onSelect: (s) => _update(() => _selected = s),
            onToggle: _toggle,
            onSet: _set,
          ),
      ],
    );
  }

  // -- Outputs: views, whole path, compare (DECISIONS 4b/4c, R7b) ----------

  bool get _isOut => _io == ChannelIo.output;

  EqChannel get _eqKey => (host: widget.device.host, io: _io, channel: _ch);

  /// The whole path into this output and the compared output (if any).
  ({
    OutputPath path,
    ({OutputPath own, OutputPath other, double otherLevelDb, FrequencyResponse? sum})? cmp,
    String? cmpName,
    String? cmpShort,
  })
  _outData(BuildContext context) {
    final d = widget.device;
    final eq = widget.controller.eq;
    final own = eq.response(d, _io, _ch, preview: _preview.isEmpty ? null : _preview);
    final path = eq.path(d, _ch, own: own);
    final cmpKey = eq.compareOf(_eqKey);
    final od = cmpKey == null ? null : widget.fleet.device(cmpKey.host);
    final cmp = od == null || od.parameters == null
        ? null
        : eq.compareView(
            d,
            _ch,
            od,
            cmpKey!.channel,
            own: own,
            withSum: eq.sumOn(_eqKey) && _view == _OutView.response,
          );
    String? short, name;
    if (od != null) {
      short = channelDisplayName(context, od, WorkspaceChannel.output(cmpKey!.channel));
      name = od.host == d.host ? short : '${od.displayName} · $short';
    }
    return (path: path, cmp: cmp, cmpName: name, cmpShort: short);
  }

  String _pathCaption(BuildContext context, OutputPath p) {
    final l10n = context.l10n;
    final i = p.input;
    if (i == null) return l10n.outPathNoInput;
    final name = channelDisplayName(context, widget.device, WorkspaceChannel.input(i));
    return p.inputCount > 1 ? l10n.outPathFromLoudest(name, p.inputCount) : l10n.outPathFrom(name);
  }

  Widget _viewSeg(BuildContext context) {
    final l10n = context.l10n;
    return ChoiceSegments<_OutView>(
      key: AppKeys.eqView,
      label: l10n.outViewLabel,
      value: _view,
      onChanged: (v) => _update(() => _view = v),
      segments: [
        ChoiceSegment(_OutView.response, l10n.eqResponse, key: AppKeys.eqViewResponse),
        ChoiceSegment(_OutView.phase, l10n.eqViewPhase, key: AppKeys.eqViewPhase),
        ChoiceSegment(_OutView.delay, l10n.eqViewGroupDelay, key: AppKeys.eqViewGroupDelay),
      ],
    );
  }

  /// Shows the phase of the drawn curve over it (outputs only: on an input
  /// it would shift every output the same way, DECISIONS 3b).
  Widget _phaseChip(BuildContext context) {
    final l10n = context.l10n;
    final eq = widget.controller.eq;
    return _Chip(
      key: AppKeys.eqPhaseOverlay,
      label: l10n.eqPhaseOverlayOn,
      tooltip: l10n.eqPhaseOverlayTip,
      selected: true,
      onTap: () => eq.setPhaseOverlay(false),
    );
  }

  /// Turns the overlay on; the `Phase` view next to it stays the only
  /// "phase" in the tool row until then.
  PopupMenuItem<String> _phaseItem(BuildContext context) => CheckedPopupMenuItem(
    key: AppKeys.eqPhaseOverlayItem,
    value: 'overlay',
    checked: widget.controller.eq.phaseOverlay,
    child: Text(context.l10n.eqPhaseOverlay),
  );

  void _togglePhase() => widget.controller.eq.setPhaseOverlay(!widget.controller.eq.phaseOverlay);

  FrequencyResponse? _phaseOf(ChannelEqResponse r) =>
      _isOut && widget.controller.eq.phaseOverlay ? r.total : null;

  String _cursorText(String locale, double hz, double db, FrequencyResponse? phase) => [
    formatHz(hz, locale),
    '${formatNumber(db, locale, decimals: 1)} dB',
    if (phase != null) '${formatNumber(phase.phaseAt(hz), locale, decimals: 0)}°',
  ].join(' · ');

  /// The value range of the phase / delay views (display only).
  Widget _viewRange(BuildContext context, OutputPath path, OutputPath? other) {
    final l10n = context.l10n;
    final label = _view == _OutView.phase
        ? l10n.outPhaseRange
        : l10n.outDelayRange(
            EqPhaseGraph.delayTop(path.total, other?.total, _fMin, _fMax).round().toString(),
          );
    return Text(label, style: AppText.label.copyWith(color: AppTokens.of(context).textSecondary));
  }

  /// `☑ Summe zeigen  sentence`, only while an output is compared.
  Widget _compareRow(BuildContext context, String? cmpName) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final eq = widget.controller.eq;
    final touch = TouchLayout.of(context);
    final resp = _view == _OutView.response;
    final can = cmpName != null && resp;
    final sumOn = eq.sumOn(_eqKey) && cmpName != null;
    return Wrap(
      spacing: AppSpace.m,
      runSpacing: AppSpace.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (cmpName != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                key: AppKeys.eqCompareSum,
                value: sumOn && resp,
                semanticLabel: l10n.outShowSum,
                onChanged: can ? (v) => eq.setSum(_eqKey, v ?? false) : null,
              ),
              Text(
                l10n.outShowSum,
                style: AppText.body.copyWith(color: can ? t.textPrimary : t.textTertiary),
              ),
              const SizedBox(width: AppSpace.m),
              // Wraps in a narrow window.
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Text(
                    key: AppKeys.eqCompareLegend,
                    !resp
                        ? l10n.outSumOnlyResponse
                        : (touch ? l10n.outSumExplainShort : l10n.outSumExplain),
                    style: AppText.label.copyWith(color: t.textSecondary),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  /// Phase or delay of the whole path, with the compared output dashed and
  /// a marker at the crossover between the two (DECISIONS 4b).
  Widget _pathGraph(
    BuildContext context, {
    required OutputPath own,
    required ({OutputPath own, OutputPath other, double otherLevelDb, FrequencyResponse? sum})? cmp,
    required String? cmpShort,
    required double height,
    required bool dimmed,
  }) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final delay = _view == _OutView.delay;
    final name = channelDisplayName(context, widget.device, widget.channel);
    double? marker;
    String? text;
    if (cmp != null) {
      marker = crossoverHz(own.total, cmp.other.total, cmp.otherLevelDb);
      if (marker != null) {
        final f = formatHz(marker, locale);
        if (delay) {
          final diff = own.total.groupDelayAt(marker) - cmp.other.total.groupDelayAt(marker);
          final ms = formatNumber(diff.abs(), locale, decimals: 1);
          text = diff.abs() < 0.05
              ? l10n.outMarkerSame(f)
              : l10n.outMarkerDelay(f, diff > 0 ? name : (cmpShort ?? ''), ms);
        } else {
          var d = (own.total.phaseAt(marker) - cmp.other.total.phaseAt(marker)) % 360;
          if (d > 180) d = 360 - d;
          text = l10n.outMarkerPhase(f, d.round().toString());
        }
      }
    }
    return EqPhaseGraph(
      key: AppKeys.eqPhaseGraph,
      main: own.total,
      compare: cmp?.other.total,
      groupDelay: delay,
      markerHz: marker,
      markerText: text,
      dimmed: dimmed,
      fMin: _fMin,
      fMax: _fMax,
      height: height,
      semanticLabel: l10n.outViewSemantics(
        delay ? l10n.eqViewGroupDelay : l10n.eqViewPhase,
        name,
        _pathCaption(context, own),
      ),
    );
  }

  Widget _pathFootnote(BuildContext context, OutputPath path) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final caption = _pathCaption(context, path);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xs),
      child: Text(
        _view == _OutView.delay ? l10n.outDelayFootnote(caption) : l10n.outPhaseFootnote(caption),
        key: AppKeys.eqPathCaption,
        style: AppText.label.copyWith(color: t.textTertiary),
      ),
    );
  }

  /// Legend entries of the compared output and the sum (response view).
  List<(Color, _Line, String)> _compareLegend(
    BuildContext context,
    String? cmpShort,
    bool withSum,
  ) {
    final t = AppTokens.of(context);
    return [
      if (cmpShort != null) (t.textSecondary, _Line.dashed, cmpShort),
      if (withSum) (t.textPrimary, _Line.thick, context.l10n.legendSum),
    ];
  }

  void _toggle(int s, bool on) {
    final b = _band(s);
    if (b == null) return;
    _set(s, _limits.edit(b, s, enabled: on));
  }
}

/// The line between the graph and the list under it: drag it, or use the
/// arrow keys, to give the curve more or less room.
class _GraphDivider extends StatefulWidget {
  const _GraphDivider({
    super.key,
    required this.height,
    required this.onDrag,
    required this.onEnd,
    required this.onStep,
    required this.onReset,
  });

  final double height;
  final ValueChanged<double> onDrag;
  final VoidCallback onEnd;
  final ValueChanged<double> onStep;
  final VoidCallback onReset;

  @override
  State<_GraphDivider> createState() => _GraphDividerState();
}

class _GraphDividerState extends State<_GraphDivider> {
  static const double _step = 24;
  bool _hover = false;
  bool _focus = false;
  bool _drag = false;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final active = _hover || _focus || _drag;
    final line = Expanded(child: Container(height: 1, color: active ? t.accent : t.borderHairline));
    return Semantics(
      label: l10n.eqDividerSemantics,
      value: '${widget.height.round()}',
      increasedValue: '${(widget.height + _step).round()}',
      decreasedValue: '${(widget.height - _step).round()}',
      onIncrease: () => widget.onStep(_step),
      onDecrease: () => widget.onStep(-_step),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => widget.onStep(_step),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => widget.onStep(-_step),
        },
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.resizeUpDown,
          onShowHoverHighlight: (v) => setState(() => _hover = v),
          onShowFocusHighlight: (v) => setState(() => _focus = v),
          child: Tooltip(
            message: l10n.eqDividerTip,
            waitDuration: const Duration(milliseconds: 600),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onVerticalDragStart: (_) => setState(() => _drag = true),
              onVerticalDragUpdate: (d) => widget.onDrag(d.delta.dy),
              onVerticalDragEnd: (_) {
                setState(() => _drag = false);
                widget.onEnd();
              },
              onVerticalDragCancel: () => setState(() => _drag = false),
              onDoubleTap: widget.onReset,
              child: SizedBox(
                height: touch ? 44 : 16,
                child: Row(
                  children: [
                    line,
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: AppSpace.s),
                      decoration: BoxDecoration(
                        color: active ? t.accent : t.textTertiary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    line,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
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
    this.locked = false,
    this.compact = false,
  });

  final int slot;
  final FilterBand? band;
  final ParameterSyncState state;
  final String channelName;
  final bool enabled;
  final ValueChanged<FilterBand> onSet;

  /// Part of a locked speaker preset (lock glyph, read only).
  final bool locked;

  /// One row with menus (output Weiche on iPad, mockup ipad_32).
  final bool compact;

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
    if (compact && b != null) return _compactRow(context, b, type, sem, title, change);
    Widget row(String label, Widget child) => ConstrainedBox(
      constraints: BoxConstraints(minHeight: TouchLayout.of(context) ? 52 : 36),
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
            padding: EdgeInsets.fromLTRB(
              AppSpace.l,
              TouchLayout.of(context) ? AppSpace.s : 0,
              AppSpace.m,
              TouchLayout.of(context) ? AppSpace.s : 0,
            ),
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
                if (locked) ...[
                  Icon(Icons.lock_outline, size: 14, color: t.textTertiary),
                  const SizedBox(width: AppSpace.s),
                ],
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
                          min: _limits.minFreqHz,
                          max: _limits.maxFreqHz,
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

  Widget _compactRow(
    BuildContext context,
    FilterBand b,
    PassType? type,
    String sem,
    String title,
    FilterBand Function({bool? on, double? freq, int? type}) change,
  ) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    Widget menu<T>({
      required Key key,
      required String label,
      required String value,
      required List<(T, String, Key, bool)> items,
      required ValueChanged<T> onSelected,
    }) => Semantics(
      label: '$label, $value, ${l10n.parameterState(state)}',
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      child: PopupMenuButton<T>(
        key: key,
        enabled: enabled,
        tooltip: label,
        onSelected: onSelected,
        itemBuilder: (context) => [
          for (final (v, text, k, ok) in items)
            PopupMenuItem<T>(key: k, value: v, enabled: ok, child: Text(text)),
        ],
        child: Container(
          constraints: TouchLayout.of(context)
              ? const BoxConstraints(minWidth: 200, minHeight: 52)
              : const BoxConstraints(minWidth: 140, minHeight: 30),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
          decoration: BoxDecoration(
            color: t.bgControl,
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: AppText.body.copyWith(color: enabled ? t.textPrimary : t.textTertiary),
              ),
              const SizedBox(width: AppSpace.m),
              Icon(Icons.unfold_more_rounded, size: 18, color: t.textTertiary),
            ],
          ),
        ),
      ),
    );
    return Container(
      key: AppKeys.eqPassRow(slot),
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.l,
        vertical: TouchLayout.of(context) ? AppSpace.s : 0,
      ),
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.borderHairline),
      ),
      child: Wrap(
        spacing: AppSpace.m,
        runSpacing: AppSpace.s,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: TouchLayout.of(context) ? 150 : 110,
            child: Text(title, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (locked) ...[
                Icon(Icons.lock_outline, size: 14, color: t.textTertiary),
                const SizedBox(width: AppSpace.s),
              ],
              Semantics(
                label: l10n.toggleSemantics(
                  sem,
                  b.enabled ? l10n.valueOn : l10n.valueOff,
                  l10n.parameterState(state),
                ),
                toggled: b.enabled,
                excludeSemantics: true,
                child: Switch(
                  key: AppKeys.eqBandSwitch(slot),
                  value: b.enabled,
                  onChanged: enabled ? (v) => onSet(change(on: v)) : null,
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.eqFreq, style: AppText.body.copyWith(color: t.textSecondary)),
              const SizedBox(width: AppSpace.s),
              SizedBox(
                width: TouchLayout.of(context) ? 180 : 110,
                child: SyncParameterField(
                  key: AppKeys.eqPassFreq(slot),
                  label: l10n.eqFreq,
                  showLabel: false,
                  semanticLabel: '$sem ${l10n.eqFreq}',
                  value: b.freqHz,
                  unit: 'Hz',
                  decimals: b.freqHz < 100 ? 1 : 0,
                  min: _limits.minFreqHz,
                  max: _limits.maxFreqHz,
                  state: state,
                  enabled: enabled,
                  onSubmitted: (v) => onSet(change(freq: v)),
                ),
              ),
            ],
          ),
          menu<PassFamily>(
            key: AppKeys.eqPassFamily(slot),
            label: '$sem ${l10n.passFamilyLabel}',
            value: type == null ? '–' : l10n.passFamily(type.family),
            items: [
              for (final f in PassFamily.values)
                (f, l10n.passFamily(f), AppKeys.eqPassFamilyItem(slot, f.name), true),
            ],
            onSelected: (f) => onSet(change(type: _nearest(f, type?.dbPerOctave ?? 24).code)),
          ),
          menu<int>(
            key: AppKeys.eqPassSlope(slot),
            label: '$sem ${l10n.passSlope}',
            value: type == null ? '–' : '${type.dbPerOctave} ${l10n.slopeUnit}',
            items: [
              for (final v in _slopes)
                (
                  v,
                  '$v ${l10n.slopeUnit}',
                  AppKeys.eqPassSlopeItem(slot, v),
                  type == null || _passOf(type.family, v) != null,
                ),
            ],
            onSelected: (v) {
              final next = type == null ? null : _passOf(type.family, v);
              if (next != null) onSet(change(type: next.code));
            },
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
    this.groupName,
  });

  final List<FilterBand?> bands;
  final List<ParameterSyncState> states;
  final int selected;
  final String channelName;
  final Set<int> groupSlots;

  /// Name of the group owning [groupSlots]; shows the `Gehört zu` column.
  final String? groupName;
  final bool Function(int slot) enabled;
  final ValueChanged<int> onSelect;
  final void Function(int slot, bool on) onToggle;
  final Future<ParameterWriteResult?> Function(int slot, FilterBand band) onSet;

  static const double _on = 48,
      _band = 56,
      _freq = 130,
      _gain = 110,
      _q = 100,
      _state = 28,
      _owner = 170;

  /// Narrowest width the columns fit in (type column at least 110); a
  /// narrower window scrolls the table sideways instead of clipping it.
  double get _minWidth =>
      _on +
      _band +
      110 +
      _freq +
      _gain +
      _q +
      _state +
      5 * AppSpace.s +
      (groupName != null ? _owner + AppSpace.s : 0);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final table = _table(context);
      if (box.maxWidth >= _minWidth) return table;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: _minWidth, child: table),
      );
    },
  );

  Widget _table(BuildContext context) {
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
            padding: const EdgeInsets.fromLTRB(AppSpace.s, 2, AppSpace.s, 4),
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
                if (groupName != null) ...[
                  const SizedBox(width: AppSpace.m),
                  cell(_owner, l10n.peqColGroup),
                ],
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
    FilterBand change({int? type, double? gain, double? freq, double? q}) =>
        _limits.edit(b!, s, type: type, gainDb: gain, freqHz: freq, q: q);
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
        dense: true,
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
          child: SizedBox(
            height: AppSpace.rowDesktop,
            child: Row(
              children: [
                SizedBox(
                  width: _on,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Checkbox(
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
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
                      if (groupSlots.contains(s) && groupName == null) ...[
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
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: DropdownButton<int>(
                                key: AppKeys.eqRowType(s),
                                value: b.type,
                                isDense: true,
                                // Narrow window with the `Gehört zu` column:
                                // the type shortens instead of overflowing.
                                isExpanded: true,
                                selectedItemBuilder: (context) => [
                                  for (final p in PeqType.values)
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        l10n.peqType(p),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                underline: const SizedBox.shrink(),
                                icon: Icon(
                                  Icons.unfold_more_rounded,
                                  size: 14,
                                  color: t.textTertiary,
                                ),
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
                ),
                SizedBox(
                  width: _freq,
                  child: field(
                    key: AppKeys.eqRowFreq(s),
                    what: l10n.eqFreq,
                    value: b?.freqHz,
                    unit: 'Hz',
                    decimals: (b?.freqHz ?? 1000) < 100 ? 1 : 0,
                    min: _limits.minFreqHz,
                    max: _limits.maxFreqHz,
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
                    min: _limits.minGainDb,
                    max: _limits.maxGainDb,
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
                    min: _limits.minQ,
                    max: _limits.maxQFor(s, b?.type ?? 0),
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
                if (groupName != null) ...[
                  const SizedBox(width: AppSpace.m),
                  SizedBox(
                    width: _owner,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: groupSlots.contains(s)
                          ? _GroupChip(key: AppKeys.eqGroupTag(s), name: groupName!)
                          : null,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `◇ Gruppe Subs` in the PEQ table's `Gehört zu` column.
class _GroupChip extends StatelessWidget {
  const _GroupChip({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.borderStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.layers_outlined, size: 14, color: t.group),
          const SizedBox(width: AppSpace.xs),
          Flexible(
            child: Text(
              context.l10n.groupChip(name),
              overflow: TextOverflow.ellipsis,
              style: AppText.label.copyWith(color: t.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
