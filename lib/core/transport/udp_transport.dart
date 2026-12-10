import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'datagram_transport.dart';

/// [DatagramTransport] over a real UDP socket bound to [controllerPort].
class UdpDatagramTransport implements DatagramTransport {
  UdpDatagramTransport._(this._socket) {
    _socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final d = _socket.receive();
      if (d == null) return;
      _incoming.add(Datagram(DeviceAddress(d.address.address, d.port), d.data));
    });
  }

  static Future<UdpDatagramTransport> bind({
    InternetAddress? address,
    int port = controllerPort,
  }) async {
    final s = await RawDatagramSocket.bind(address ?? InternetAddress.anyIPv4, port);
    s.broadcastEnabled = true;
    return UdpDatagramTransport._(s);
  }

  final RawDatagramSocket _socket;
  final StreamController<Datagram> _incoming = StreamController.broadcast();

  @override
  Stream<Datagram> get incoming => _incoming.stream;

  @override
  void send(DeviceAddress to, Uint8List data) {
    _socket.send(data, InternetAddress(to.host), to.port);
  }

  @override
  Future<void> close() async {
    _socket.close();
    await _incoming.close();
  }
}
