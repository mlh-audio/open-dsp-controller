// Shared harness for UI tests, goldens and integration_test (UI spec 15).
//
// Rules for every UI test:
// * Find controls by AppKeys (lib/ui/keys.dart), never by text, so the same
//   test runs in English and German.
// * The app runs on the demo fleet (simulated amps on a simulated network)
//   or on a fake transport; nothing goes to a real network.
// * The fleet's clock follows the test's fake time (package:clock), so
//   timeouts such as "offline after 3.5 s" are deterministic.
// * The demo meters poll every 200 ms, so the tree never "settles": use
//   [AppHarness.settle] (fixed pumps) instead of pumpAndSettle.
// * Every test ends with [AppHarness.dispose], which stops all timers.

import 'dart:async';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart' show MethodCall;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/app/host_system.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/app_menus.dart' show AppMenuBar;
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/screens/overview_screen.dart';
import 'package:open_dsp_controller/ui/widgets/inspector.dart';
import 'package:open_dsp_controller/ui/widgets/sidebar.dart';

/// Fixed wall clock for event log times in goldens.
final DateTime harnessEpoch = DateTime(2026, 12, 10, 14, 0);

/// Transport that sends nothing anywhere: live mode in tests.
class NullTransport implements DatagramTransport {
  final StreamController<Datagram> _in = StreamController.broadcast(sync: true);
  final List<(DeviceAddress, Uint8List)> sent = [];

  @override
  Stream<Datagram> get incoming => _in.stream;

  @override
  void send(DeviceAddress to, Uint8List data) => sent.add((to, data));

  @override
  Future<void> close() => _in.close();
}

/// Fleet factory for tests: demo without random meter movement unless
/// [animate], live on a [NullTransport], clock from package:clock.
class TestFleetFactory implements FleetFactory {
  TestFleetFactory({this.animate = false, this.liveFails = false, this.liveNetwork});

  final bool animate;
  final bool liveFails;

  /// Live mode on this simulated network (with broadcast) instead of a
  /// null transport: discovery tests.
  final SimNetwork? liveNetwork;
  final DateTime _start = clock.now();
  NullTransport? liveTransport;

  Duration _now() => clock.now().difference(_start);

  @override
  Future<Fleet> live() async {
    if (liveFails) throw const SocketLikeError('port 45454 in use');
    final net = liveNetwork;
    if (net != null) {
      // Each fleet (each opened show) gets its own "socket" on the shared
      // simulated network, as the app binds a new UDP socket.
      return Fleet(transport: _SimSocket(net), broadcastAddresses: const ['10.0.0.255'], now: _now);
    }
    return Fleet(transport: liveTransport = NullTransport(), now: _now);
  }

  @override
  DemoFleet demo() => DemoFleet.create(now: _now, animate: animate);

  /// Offline stand-ins on the fake clock.
  @override
  DemoFleet offline(List<ShowAmp> amps) => offlineFleet(amps, now: _now);
}

/// A live network for discovery tests (documentation-range IPs). Amp .21
/// is normal; .22 reports a fault, another vendor code and an IP problem; .23
/// sends no MAC.
SimNetwork discoveryNetwork() {
  final net = SimNetwork(
    seed: 3,
    loss: 0,
    duplicate: 0,
    minLatency: const Duration(milliseconds: 1),
    maxLatency: const Duration(milliseconds: 3),
  );
  net.addAmp('10.0.0.21', ampSeed: 21).discoveryMac = [0x02, 0, 0, 0, 0, 0x21];
  net.addAmp('10.0.0.22', ampSeed: 22)
    ..discoveryMac = [0x02, 0, 0, 0, 0, 0x22]
    ..discoveryStatus = 2
    ..discoveryVendorCode = 0x11
    ..discoveryIpProblem = true;
  net.addAmp('10.0.0.23', ampSeed: 23).discoveryMac = [0, 0, 0, 0, 0, 0];
  return net;
}

class SocketLikeError implements Exception {
  const SocketLikeError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Desktop and iPad sizes used by goldens and layout tests.
abstract final class TestSizes {
  static const desktop = Size(1280, 800);
  static const wide = Size(1600, 1000);
  static const ipad = Size(1024, 1366);

  /// iPad Pro 12.9" held sideways (design v4: landscape and portrait).
  static const ipadLandscape = Size(1366, 1024);
  static const narrow = Size(600, 900);

  static bool isIpad(Size size) => size == ipad || size == ipadLandscape;
}

class AppHarness {
  AppHarness._(this.tester, this.controller, this.factory);

  final WidgetTester tester;
  final AppController controller;
  final TestFleetFactory factory;

  DemoFleet get demo => controller.demoFleet!;

  /// Pumps the app in [mode] with [settings] at [size]. [liveFleet] makes
  /// the live fleets instead of the [factory] (emulated amps).
  static Future<AppHarness> pump(
    WidgetTester tester, {
    AppMode? mode = AppMode.demo,
    AppSettings settings = const AppSettings(language: AppLanguage.english),
    ShowLibrary? library,
    Size? size = TestSizes.desktop,
    bool animate = false,
    bool liveFails = false,
    SimNetwork? liveNetwork,
    Duration warmUp = const Duration(seconds: 1),
    HostSystem? hostSystem,
    AppMenuBar menuBar = AppMenuBar.none,
    FleetFactory? liveFleet,
  }) async {
    if (size != null) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    // integration_test does not register the test keyboard (it leaves the
    // real one alone); the flows type IPs with enterText, so register it.
    if (tester.binding is LiveTestWidgetsFlutterBinding && !tester.testTextInput.isRegistered) {
      tester.testTextInput.register();
      addTearDown(tester.testTextInput.unregister);
    }
    final factory = TestFleetFactory(
      animate: animate,
      liveFails: liveFails,
      liveNetwork: liveNetwork,
    );
    final controller = AppController(
      fleetFactory: liveFleet ?? factory,
      initialSettings: settings,
      library: library,
      eventLog: EventLog(clock: () => harnessEpoch),
      hostSystem: hostSystem,
    );
    await tester.pumpWidget(
      OpenDspApp(
        controller: controller,
        menuBar: menuBar,
        touch: size != null && TestSizes.isIpad(size),
      ),
    );
    unawaited(controller.start(mode: mode));
    final h = AppHarness._(tester, controller, factory);
    await h.settle(warmUp);
    return h;
  }

  /// On a device (integration_test) time is real.
  bool get _realTime => tester.binding is LiveTestWidgetsFlutterBinding;

  /// Advances fake time in 50 ms steps (timers, network, frames); on a
  /// device it waits the real time.
  Future<void> settle([Duration d = const Duration(milliseconds: 500)]) async {
    if (_realTime) {
      final end = DateTime.now().add(d);
      while (DateTime.now().isBefore(end)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
      return;
    }
    final steps = (d.inMilliseconds / 50).ceil();
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Builds [f] by scrolling the screen's lazy list when it is not built
  /// yet (long screens such as settings, rows below a tall panel in a small
  /// window).
  Future<void> reveal(Finder f) async {
    if (f.evaluate().isNotEmpty) return;
    // The screen's own list, not the sidebar's or the inspector's.
    final screenList = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    final outside = find.byWidgetPredicate((w) => w is Sidebar || w is ChannelInspector);
    final candidates = screenList.evaluate().where(
      (e) => outside.evaluate().every((o) {
        var inside = false;
        e.visitAncestorElements((a) {
          if (a == o) inside = true;
          return !inside;
        });
        return !inside;
      }),
    );
    // Looked up once: the predicate runs for every element of the app.
    final list = candidates.first;
    await tester.scrollUntilVisible(f, 200, scrollable: find.byElementPredicate((e) => e == list));
  }

  /// Taps [f]; scrolls the lazy list it lives in first when it is not
  /// built yet (long screens such as settings).
  Future<void> tap(Finder f) async {
    await reveal(f);
    // In the overview a row scrolled to the top edge would sit under the
    // pinned header row: centre it there.
    if (find.ancestor(of: f, matching: find.byType(OverviewScreen)).evaluate().isNotEmpty) {
      await centre(f);
    } else {
      await tester.ensureVisible(f);
    }
    await tester.pump();
    await tester.tap(f);
    // A single tap on a control that also takes a double tap (inline
    // names: tap opens, double tap renames) fires only after the
    // double-tap timeout (300 ms). In fake time 300 ms reach it exactly;
    // on a device (real time, a busy runner) a margin is needed, or the
    // next check runs before the tap took effect (matrix flow on the Mac
    // runner: "workspace null").
    await settle(_realTime ? const Duration(milliseconds: 700) : const Duration(milliseconds: 300));
  }

  /// Scrolls [f] to the middle of its list: in the overview a row at the
  /// top edge would sit under the pinned header row.
  Future<void> centre(Finder f) async {
    await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
    await tester.pump();
  }

  /// Opens [item] of the amp's "…" menu in the overview (mockup mac_01g).
  Future<void> ampMenu(String host, Key item) async {
    await centre(find.byKey(AppKeys.ampMenu(host)));
    await tap(find.byKey(AppKeys.ampMenu(host)));
    await settle(const Duration(milliseconds: 200));
    await tap(find.byKey(item));
  }

  /// Demo: picks scenario [id] in the amp's menu ("Demo-Szenario").
  Future<void> demoScenario(String host, String id) async {
    await centre(find.byKey(AppKeys.ampMenu(host)));
    await tap(find.byKey(AppKeys.ampMenu(host)));
    await settle(const Duration(milliseconds: 200));
    await tap(find.byKey(AppKeys.scenario(host)));
    await settle(const Duration(milliseconds: 200));
    await tap(find.byKey(AppKeys.scenarioItem(host, id)));
  }

  /// "Amp-Seite öffnen" from the amp's menu.
  Future<void> openAmpPage(String host) => ampMenu(host, AppKeys.openWorkspace(host));

  /// Double-taps [f] (start screen: a double click opens a show on the
  /// desktop; a single click selects it).
  Future<void> doubleTap(Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(f);
    await settle(const Duration(milliseconds: 400));
  }

  /// Files dropped onto the window, as the native side reports them
  /// (`open_dsp/files` "dropped").
  Future<void> dropFiles(List<Map<String, Object?>> files) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      nativeFilesChannel.name,
      nativeFilesChannel.codec.encodeMethodCall(MethodCall('dropped', files)),
      (_) {},
    );
    await settle();
  }

  /// Opens the show [id] from the start screen's list.
  Future<void> openRecent(String id) => doubleTap(find.byKey(AppKeys.recentShow(id)));

  /// Creates a new show from the start screen through the "Neue Show"
  /// dialog; [name] replaces the suggested name, [template] picks the
  /// groups (a segment key).
  Future<void> newShowFromStart({String? name, Key? template}) async {
    await tap(find.byKey(AppKeys.startNewShow));
    await settle(const Duration(milliseconds: 300));
    if (name != null) await tester.enterText(find.byKey(AppKeys.newShowName), name);
    if (template != null) await tap(find.byKey(template));
    await tap(find.byKey(AppKeys.newShowCreate));
    await settle(const Duration(milliseconds: 500));
  }

  /// Opens a dropdown or popup and picks the item with [itemKey]; scrolls
  /// the open menu when the item is not built.
  Future<void> choose(Finder control, Key itemKey) async {
    await tap(control);
    // Let the menu's opening animation finish (real time on a device).
    await settle(const Duration(milliseconds: 400));
    final item = find.byKey(itemKey);
    for (final dy in [80.0, -80.0]) {
      for (var i = 0; i < 30 && item.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).last, Offset(0, dy), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    await tap(item.last);
  }

  FleetHealth health(String host) => controller.fleet!.device(host)!.health;

  FleetDevice device(String host) => controller.fleet!.device(host)!;

  /// Awaits [f] while the fake clock runs for [seconds].
  Future<T> run<T>(Future<T> f, [int seconds = 5]) async {
    T? r;
    unawaited(f.then((v) => r = v));
    await settle(Duration(seconds: seconds));
    return r as T;
  }

  /// Presses [f] for [hold] (hold buttons: mute all, unlock).
  Future<void> hold(Finder f, [Duration hold = const Duration(milliseconds: 1200)]) async {
    await tester.ensureVisible(f);
    final g = await tester.startGesture(tester.getCenter(f));
    await settle(hold);
    await g.up();
    await settle();
  }

  /// Stops every timer; call at the end of each test.
  Future<void> dispose() async {
    await tester.pumpWidget(const SizedBox());
    await controller.shutdown();
    await settle(const Duration(milliseconds: 200));
    controller.dispose();
    // Jobs still queued in a device session when the network closed (an
    // idle re-read of an amp that just went offline) time out on their own,
    // attempt by attempt; let them run out.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }
}

/// testWidgets wrapper that pumps the app and always disposes it.
void testApp(
  String description,
  Future<void> Function(AppHarness h) body, {
  AppMode? mode = AppMode.demo,
  AppSettings settings = const AppSettings(language: AppLanguage.english),
  ShowLibrary Function()? library,
  Size size = TestSizes.desktop,
  bool liveFails = false,
  SimNetwork Function()? liveNetwork,
  HostSystem Function()? hostSystem,
  AppMenuBar menuBar = AppMenuBar.none,
}) {
  testWidgets(description, (tester) async {
    final h = await AppHarness.pump(
      tester,
      mode: mode,
      settings: settings,
      library: library?.call(),
      size: size,
      liveFails: liveFails,
      liveNetwork: liveNetwork?.call(),
      hostSystem: hostSystem?.call(),
      menuBar: menuBar,
    );
    try {
      await body(h);
    } finally {
      await h.dispose();
    }
  });
}

/// A closable view of a shared [SimNetwork]: closing it stops this
/// fleet's traffic and leaves the network (and its amps) running.
class _SimSocket implements DatagramTransport {
  _SimSocket(this.net) {
    _sub = net.incoming.listen(_incoming.add);
  }

  final SimNetwork net;
  final StreamController<Datagram> _incoming = StreamController.broadcast(sync: true);
  late final StreamSubscription<Datagram> _sub;

  @override
  Stream<Datagram> get incoming => _incoming.stream;

  @override
  void send(DeviceAddress to, Uint8List data) {
    if (!_incoming.isClosed) net.send(to, data);
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    await _incoming.close();
  }
}
