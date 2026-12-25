import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:open_dsp_controller/core/core.dart';

import 'simulated_amp.dart';

/// Lossy, jittery virtual network between one controller and many
/// [SimulatedAmp]s. Delivery uses [Timer]s so tests can drive it with
/// fake time.
///
/// Every datagram in either direction is independently dropped with
/// probability [loss], duplicated with probability [duplicate], and delayed
/// by a uniform random latency in [minLatency, maxLatency]. Independent delays
/// mean datagrams are also reordered.
class SimNetwork implements DatagramTransport {
  SimNetwork({
    required int seed,
    this.loss = 0.15,
    this.duplicate = 0.02,
    this.minLatency = const Duration(milliseconds: 1),
    this.maxLatency = const Duration(milliseconds: 40),
  }) : _rng = Random(seed);

  final Random _rng;
  final double loss;
  final double duplicate;
  final Duration minLatency;
  final Duration maxLatency;

  final Map<String, SimulatedAmp> amps = {};
  final StreamController<(Object?, Datagram)> _incoming = StreamController.broadcast(sync: true);

  int sent = 0;
  int dropped = 0;

  /// Every datagram the controller handed to [send], in order, per host
  /// (before loss). Lets tests check what the engine sent and when.
  final Map<String, List<Uint8List>> clientLog = {};
  int duplicated = 0;

  /// Adds an amp. With [followNetworkSetup], a static network setup the
  /// amp takes moves it to its new address at once (the real device's
  /// timing is not known).
  SimulatedAmp addAmp(
    String host, {
    int ampSeed = 1,
    bool newerPlatform = false,
    bool followNetworkSetup = false,
  }) => amps[host] = SimulatedAmp(
    DeviceAddress(host),
    seed: ampSeed,
    newerPlatform: newerPlatform,
    onNetworkConfig: followNetworkSetup ? _move : null,
    (amp, data) {
      // The answer goes to whoever asked (see [client]).
      final to = Zone.current[#simClient];
      _carry(data, (d) {
        if (!_incoming.isClosed) {
          _incoming.add((to, Datagram(DeviceAddress(amp.address.host, devicePort), d)));
        }
      });
    },
  );

  void _move(SimulatedAmp amp, NetworkConfig config) {
    if (config.mode != NetworkMode.staticIp) return;
    amps.remove(amp.address.host);
    amp.address = DeviceAddress(config.ipText);
    amps[config.ipText] = amp;
  }

  @override
  Stream<Datagram> get incoming => _incoming.stream.map((x) => x.$2);

  /// A second controller on this network: it gets only the answers to its
  /// own datagrams, as with a socket of its own.
  DatagramTransport client() => _SimClient(this);

  @override
  void send(DeviceAddress to, Uint8List data) {
    (clientLog[to.host] ??= []).add(Uint8List.fromList(data));
    if (to.host.endsWith('.255')) {
      // Broadcast: every amp gets its own (independently lossy) copy.
      for (final amp in amps.values) {
        _carry(data, amp.receive);
      }
      return;
    }
    final amp = amps[to.host];
    _carry(data, (d) => amp?.receive(d));
  }

  void _carry(Uint8List data, void Function(Uint8List) deliver) {
    sent++;
    if (_rng.nextDouble() < loss) {
      dropped++;
      return;
    }
    var copies = 1;
    if (_rng.nextDouble() < duplicate) {
      copies = 2;
      duplicated++;
    }
    final span = maxLatency.inMicroseconds - minLatency.inMicroseconds;
    for (var i = 0; i < copies; i++) {
      final delay = Duration(microseconds: minLatency.inMicroseconds + _rng.nextInt(span + 1));
      final copy = Uint8List.fromList(data);
      Timer(delay, () => deliver(copy));
    }
  }

  @override
  Future<void> close() => _incoming.close();
}

class _SimClient implements DatagramTransport {
  _SimClient(this._net);
  final SimNetwork _net;

  @override
  Stream<Datagram> get incoming =>
      _net._incoming.stream.where((x) => identical(x.$1, this)).map((x) => x.$2);

  @override
  void send(DeviceAddress to, Uint8List data) =>
      runZoned(() => _net.send(to, data), zoneValues: {#simClient: this});

  /// The network stays up for the others.
  @override
  Future<void> close() async {}
}
