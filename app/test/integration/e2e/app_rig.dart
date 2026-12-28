// The app (AppController, Fleet and the controllers behind every screen)
// on real UDP against emulated amps, or on the built-in simulated network.
// No widgets: the UI is not part of these runs.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/demo/sim_network.dart';

/// Live fleets on a given transport. Every fleet (every opened show) gets
/// a fresh transport, as the app binds a new socket.
class RigFleetFactory extends FleetFactory {
  RigFleetFactory(this.transport, {this.broadcast = const []});

  final Future<DatagramTransport> Function() transport;
  final List<String> broadcast;

  @override
  Future<Fleet> live() async => Fleet(transport: await transport(), broadcastAddresses: broadcast);

  @override
  DemoFleet demo() => DemoFleet.create(animate: false);
}

/// One app with its amps.
class AppRig {
  AppRig(this.app, this.hosts);

  final AppController app;
  final List<String> hosts;

  Fleet get fleet => app.fleet!;
  FleetDevice device(String host) => fleet.device(host)!;

  /// Starts a new live show and opens [hosts] by manual IP.
  static Future<AppRig> open(FleetFactory factory, List<String> hosts) async {
    final app = AppController(fleetFactory: factory, autosaveEvery: const Duration(hours: 1));
    await app.start(mode: AppMode.live, newShowName: 'E2E');
    for (final h in hosts) {
      expect(app.addManualHost(h), isTrue, reason: h);
    }
    final rig = AppRig(app, hosts);
    await rig.waitAllInSync();
    return rig;
  }

  /// Waits until [test] holds, checking every 50 ms.
  static Future<void> waitFor(
    bool Function() test, {
    Duration timeout = const Duration(seconds: 30),
    Object? reason,
  }) async {
    final end = DateTime.now().add(timeout);
    while (!test()) {
      if (DateTime.now().isAfter(end)) {
        final why = reason is String Function() ? reason() : reason ?? 'condition';
        fail('timeout after $timeout: $why');
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  /// Every amp is read and takes writes; nothing is sending or deviating.
  /// (Health may be "error" from the channel status: the newer-platform
  /// emulator has no power stage and reports every channel as fault.)
  bool ready(String host) {
    final d = fleet.device(host);
    if (d == null || !d.controllable || d.parameters?.store.image == null) return false;
    return d.health != FleetHealth.sending && d.health != FleetHealth.deviating;
  }

  Future<void> waitAllInSync({Duration timeout = const Duration(seconds: 60)}) => waitFor(
    () => hosts.every(ready),
    timeout: timeout,
    reason: () =>
        'ready: ${[for (final h in hosts) '$h=${fleet.device(h)?.health} ${fleet.device(h)?.state}'].join(', ')}',
  );

  Future<void> close() async {
    await app.closeShow();
    app.dispose();
  }
}

/// The built-in simulated amps on a simulated network, without loss unless
/// [loss] is given.
SimNetwork simNetwork({
  int v118 = 2,
  int v119 = 1,
  double loss = 0,
  double duplicate = 0,
  int maxLatencyMs = 4,
}) {
  final net = SimNetwork(
    seed: 5,
    loss: loss,
    duplicate: duplicate,
    minLatency: const Duration(milliseconds: 1),
    maxLatency: Duration(milliseconds: maxLatencyMs),
  );
  for (var i = 0; i < v118; i++) {
    net.addAmp('10.9.0.${11 + i}', ampSeed: 11 + i).discoveryMac = [2, 0, 0, 0, 0, 0x11 + i];
  }
  for (var i = 0; i < v119; i++) {
    net.addAmp('10.9.0.${21 + i}', ampSeed: 21 + i, newerPlatform: true).discoveryMac = [
      2, 0, 0, 0, 0, 0x21 + i, //
    ];
  }
  return net;
}

/// One socket of a fleet on a shared [SimNetwork].
class SimSocket implements DatagramTransport {
  SimSocket(SimNetwork net) : net = net.client() {
    _sub = net.incoming.listen(_in.add);
  }

  final DatagramTransport net;
  final StreamController<Datagram> _in = StreamController.broadcast(sync: true);
  late final StreamSubscription<Datagram> _sub;

  @override
  Stream<Datagram> get incoming => _in.stream;

  @override
  void send(DeviceAddress to, data) => net.send(to, data);

  @override
  Future<void> close() async {
    await _sub.cancel();
    await _in.close();
  }
}
