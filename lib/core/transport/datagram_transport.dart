import 'dart:async';
import 'dart:typed_data';

/// Port the amplifier listens on.
const int devicePort = 45455;

/// Port the amplifier answers to.
const int controllerPort = 45454;

/// Network address of one device.
class DeviceAddress {
  const DeviceAddress(this.host, [this.port = devicePort]);
  final String host;
  final int port;

  @override
  bool operator ==(Object other) =>
      other is DeviceAddress && other.host == host && other.port == port;

  @override
  int get hashCode => Object.hash(host, port);

  @override
  String toString() => '$host:$port';
}

class Datagram {
  Datagram(this.from, this.data);

  /// Source address. Replies come from the device's IP; the port is ignored
  /// when routing (see [DeviceRouter]).
  final DeviceAddress from;
  final Uint8List data;
}

/// Minimal datagram socket abstraction so the engine can run against a real
/// UDP socket or a simulated network.
abstract interface class DatagramTransport {
  void send(DeviceAddress to, Uint8List data);
  Stream<Datagram> get incoming;
  Future<void> close();
}
