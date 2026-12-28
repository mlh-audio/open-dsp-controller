// Page-level end-to-end tests: operate the real pages and check what
// arrives in the amps.
//
// Every operation goes through [Stage.writes]: it reads the memory of every
// amp before and after and compares ALL parameters. The test therefore fails
// not only when the operated value is wrong, but also when a control changes
// anything else, on this amp or on another one.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/screens/channel_workspace_screen.dart' show WorkspaceChannel;
import 'package:open_dsp_controller/ui/widgets/group_widgets.dart' show GroupLevelSlider;
import 'package:open_dsp_controller/ui/widgets/level_fader.dart';

import '../support/app_harness.dart';

/// Hold times plus a margin (2 s questions).
const Duration dangerHold = Duration(milliseconds: 2300);

/// Memory of one amp at one moment.
class AmpMemory {
  AmpMemory(this.image, this.generation);

  final Uint8List image;
  final PlatformGeneration generation;

  Iterable<DeviceParameter> get parameters => generation == PlatformGeneration.v119
      ? DeviceParameter.allNewerPlatform
      : DeviceParameter.all;

  Object operator [](DeviceParameter p) => p.decode(image);

  /// Parameters whose stored bytes differ from [before].
  Set<DeviceParameter> changedSince(AmpMemory before) => {
    for (final p in parameters)
      if (!_same(p, before)) p,
  };

  bool _same(DeviceParameter p, AmpMemory other) {
    for (var i = p.offset; i < p.offset + p.length; i++) {
      if (image[i] != other.image[i]) return false;
    }
    return true;
  }
}

/// One app window with the amps behind it.
class Stage {
  Stage(this.h, this.hosts, this.readImage, {this.checkUndo = true});

  final AppHarness h;
  final List<String> hosts;

  /// Reads the memory of an amp: directly from a simulated amp, by a fresh
  /// read over the network from an emulated one.
  final Future<Uint8List> Function(String host) readImage;

  /// Undo and redo every step as well and compare the memory again.
  final bool checkUndo;

  WidgetTester get tester => h.tester;

  /// Number of operations checked so far.
  int steps = 0;

  /// The stage of the demo show (four simulated amps).
  factory Stage.demo(AppHarness h, {bool checkUndo = true}) => Stage(
    h,
    h.demo.network.amps.keys.toList(),
    (host) async => Uint8List.fromList(h.demo.amp(host).image),
    checkUndo: checkUndo,
  );

  Future<Map<String, AmpMemory>> snapshot() async => {
    for (final host in hosts) host: AmpMemory(await readImage(host), h.device(host).generation!),
  };

  /// Memory after [act], once it stands still.
  Future<Map<String, AmpMemory>> snapshotAfter(Future<void> Function() act) async {
    steps++;
    await act();
    await h.settle(const Duration(seconds: 2));
    return snapshot();
  }

  Future<Object> stored(String host, DeviceParameter p) async => p.decode(await readImage(host));

  /// Runs [act] and checks that exactly the parameters in [expected] have
  /// changed, to exactly these values, and that the app shows them as
  /// confirmed. [side] names further kinds on the operated amp that may
  /// change with it (documented side effects of the firmware).
  Future<void> writes(
    String what,
    Future<void> Function() act,
    Map<(String, DeviceParameter), Object> expected, {
    Set<ParameterKind> side = const {},
    bool undo = true,
    Duration wait = const Duration(milliseconds: 600),
  }) async {
    steps++;
    final before = await snapshot();
    await act();
    await h.settle(wait);
    var after = await snapshot();
    // Imports and long chains take longer; a wrong result stays wrong.
    for (var i = 0; i < 16 && _problems(before, after, expected, side).isNotEmpty; i++) {
      await h.settle(const Duration(milliseconds: 500));
      after = await snapshot();
    }
    expect(_problems(before, after, expected, side), isEmpty, reason: what);
    for (final (host, p) in expected.keys) {
      expect(
        h.device(host).stateOf(p),
        anyOf(ParameterSyncState.confirmed, ParameterSyncState.unverified),
        reason: '$what: ${p.name} is shown as confirmed',
      );
    }
    if (!checkUndo || !undo) return;
    await _travel(AppKeys.undo);
    await _expectMemory('$what, undone', before);
    await _travel(AppKeys.redo);
    await _expectMemory('$what, done again', after);
  }

  /// Undo or redo. A step that can damage a speaker asks with a red hold.
  Future<void> _travel(Key button) async {
    await tap(button);
    if (find.byKey(AppKeys.undoDangerDialog).evaluate().isNotEmpty) {
      await hold(AppKeys.eqDangerHold);
    }
  }

  /// Runs [act] and checks that no amp changed.
  Future<void> writesNothing(String what, Future<void> Function() act) =>
      writes(what, act, const {}, undo: false);

  Future<void> _expectMemory(String what, Map<String, AmpMemory> want) async {
    List<String> diff(Map<String, AmpMemory> now) => [
      for (final host in hosts)
        for (final p in now[host]!.changedSince(want[host]!))
          '$host ${p.name}: ${now[host]![p]} instead of ${want[host]![p]}',
    ];
    await h.settle(const Duration(milliseconds: 500));
    var now = await snapshot();
    for (var i = 0; i < 16 && diff(now).isNotEmpty; i++) {
      await h.settle(const Duration(milliseconds: 500));
      now = await snapshot();
    }
    expect(diff(now), isEmpty, reason: what);
  }

  List<String> _problems(
    Map<String, AmpMemory> before,
    Map<String, AmpMemory> after,
    Map<(String, DeviceParameter), Object> expected,
    Set<ParameterKind> side,
  ) => [
    for (final e in expected.entries)
      if (!sameValue(after[e.key.$1]![e.key.$2], e.value))
        '${e.key.$1} ${e.key.$2.name}: ${after[e.key.$1]![e.key.$2]} instead of ${e.value}',
    for (final host in hosts)
      for (final p in after[host]!.changedSince(before[host]!))
        if (!expected.containsKey((host, p)) &&
            !(side.contains(p.kind) && expected.keys.any((k) => k.$1 == host)))
          '$host ${p.name} changed from ${before[host]![p]} to ${after[host]![p]}',
  ];

  // -- Operating controls -----------------------------------------------------

  Finder key(Key k) => find.byKey(k);

  Future<void> tap(Key k) => h.tap(find.byKey(k));

  /// Tap into a value, type, Enter.
  Future<void> type(Key k, String text) async {
    await tap(k);
    await tester.enterText(
      find.descendant(of: find.byKey(k), matching: find.byType(EditableText)),
      text,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  /// Types into a dialog's text field.
  Future<void> fill(Key k, String text) async {
    await tester.enterText(find.byKey(k), text);
    await tester.pump();
  }

  /// Drags the value of a field sideways: one step per 8 px.
  Future<void> dragField(Key k, int steps) async {
    await h.reveal(find.byKey(k));
    await tester.ensureVisible(find.byKey(k));
    await tester.pump();
    final g = await tester.startGesture(tester.getCenter(find.byKey(k)));
    // Pass the touch slop first; the field counts from the drag start.
    final sign = steps.sign;
    await g.moveBy(Offset(kDragSlopDefault * sign, 0));
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < steps.abs(); i++) {
      await g.moveBy(Offset(8.0 * sign, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump();
  }

  /// Drags the thumb of a [LevelFader] or [ScaleSlider] to [value].
  Future<void> dragSlider(Key k, double value) async {
    final f = find.byKey(k);
    await h.reveal(f);
    await tester.ensureVisible(f);
    await tester.pump();
    final w = tester.widget(f);
    final box = tester.getRect(f);
    const inset = 10.0;
    double x(double pos) => box.left + inset + pos * (box.width - 2 * inset);
    final (from, to) = switch (w) {
      LevelFader() => (FaderTaper.posOf(w.value!), FaderTaper.posOf(value)),
      ScaleSlider() => ((w.value! - w.min) / (w.max - w.min), (value - w.min) / (w.max - w.min)),
      GroupLevelSlider() => (
        (w.value - w.min) / (w.max - w.min),
        (value - w.min) / (w.max - w.min),
      ),
      _ => throw ArgumentError('$k is no slider: ${w.runtimeType}'),
    };
    await dragFrom(Offset(x(from), box.top + 13), Offset(x(to), box.top + 13));
  }

  /// One drag in ten moves, as a hand does it.
  Future<void> dragFrom(Offset a, Offset b) async {
    final g = await tester.startGesture(a);
    // Past the touch slop at once: a finger that rests first and moves later
    // keeps the slop as distance to the thumb.
    await g.moveTo(a + Offset.fromDirection((b - a).direction, kDragSlopDefault));
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset.lerp(a, b, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump();
  }

  Future<void> choose(Key control, Key item) => h.choose(find.byKey(control), item);

  /// Holds a red or blue hold button until it fires.
  Future<void> hold(Key k) => h.hold(find.byKey(k), dangerHold);

  /// The overview with nothing in front of it: on the iPad the inspector
  /// slides over the table and hides the menus of the amps.
  Future<void> _overview() async {
    if (find.byKey(AppKeys.screenOverview).evaluate().isEmpty) await tap(AppKeys.navOverview);
    if (find.byKey(AppKeys.inspectorDone).hitTestable().evaluate().isNotEmpty) {
      await tap(AppKeys.inspectorDone);
      await h.settle();
    }
  }

  /// Opens a channel page of the amp page from wherever the app is.
  Future<void> openChannel(String host, WorkspaceChannel channel, String block) async {
    if (find.byKey(AppKeys.channelSelect(host, channel.id)).evaluate().isEmpty) {
      await _overview();
      await h.openAmpPage(host);
    }
    await tap(AppKeys.channelSelect(host, channel.id));
    await tap(AppKeys.block(block));
    await h.settle(const Duration(milliseconds: 300));
    expect(OpenDspApp.shellKey.currentState!.workspace!.block.id, block);
  }

  Future<void> openDevicePage(String host) async {
    if (find.byKey(AppKeys.deviceSelect(host)).evaluate().isEmpty) {
      await _overview();
      await h.openAmpPage(host);
    }
    await tap(AppKeys.deviceSelect(host));
    await h.settle(const Duration(milliseconds: 500));
  }
}

/// Touch slop of a drag gesture (mouse and finger, Flutter default).
const double kDragSlopDefault = 20;

/// Equal, with room for float32 rounding.
bool sameValue(Object? a, Object? b) => switch ((a, b)) {
  (final num x, final num y) => (x - y).abs() <= 1e-3 + y.abs() * 1e-5,
  (final FilterBand x, final FilterBand y) =>
    x.type == y.type &&
        x.enabled == y.enabled &&
        sameValue(x.gainDb, y.gainDb) &&
        sameValue(x.freqHz, y.freqHz) &&
        sameValue(x.q, y.q),
  (final List<Object?> x, final List<Object?> y) =>
    x.length == y.length &&
        [for (var i = 0; i < x.length; i++) sameValue(x[i], y[i])].every((e) => e),
  _ => a == b,
};

/// [b] with some fields changed.
FilterBand bandWith(FilterBand b, {int? type, bool? on, double? gain, double? freq, double? q}) =>
    FilterBand(
      type: type ?? b.type,
      enabled: on ?? b.enabled,
      gainDb: gain ?? b.gainDb,
      freqHz: freq ?? b.freqHz,
      q: q ?? b.q,
    );
