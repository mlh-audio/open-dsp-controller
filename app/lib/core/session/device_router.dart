import 'dart:async';

import '../transport/datagram_transport.dart';
import 'device_session.dart';

/// Owns the shared socket and hands each incoming datagram to the session of
/// the device it came from. Datagrams from unknown hosts are ignored.
class DeviceRouter {
  DeviceRouter(this.transport) {
    _sub = transport.incoming.listen(_route);
  }

  final DatagramTransport transport;
  final Map<String, DeviceSession> _sessions = {};
  late final StreamSubscription<Datagram> _sub;

  Iterable<DeviceSession> get sessions => _sessions.values;

  /// The session for [address], created on first use.
  DeviceSession session(DeviceAddress address, {SessionConfig config = const SessionConfig()}) =>
      _sessions.putIfAbsent(
        address.host,
        () => DeviceSession(address, transport.send, config: config),
      );

  void _route(Datagram d) => _sessions[d.from.host]?.handleDatagram(d.data);

  Future<void> close() async {
    await _sub.cancel();
    for (final s in _sessions.values) {
      await s.close();
    }
  }
}
