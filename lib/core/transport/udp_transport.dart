import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../problem/problem.dart';
import 'datagram_transport.dart';

/// [DatagramTransport] over a real UDP socket bound to [controllerPort].
///
/// Socket errors never escape as raw exceptions: [bind] and [send] throw
/// [TransportException] with a code, and errors or a close reported by the
/// socket itself arrive on [problems].
class UdpDatagramTransport implements DatagramTransport, TransportHealth {
  UdpDatagramTransport._(this._socket) {
    _socket.listen(
      (event) {
        switch (event) {
          case RawSocketEvent.read:
            final d = _socket.receive();
            if (d == null) return;
            _incoming.add(Datagram(DeviceAddress(d.address.address, d.port), d.data));
          case RawSocketEvent.closed || RawSocketEvent.readClosed:
            if (!_closing) _report(ProblemCode.netSocketLost, 'socket closed by the system');
          default:
        }
      },
      onError: (Object e) => _report(
        ProblemCode.netSocketLost,
        'socket error: $e',
        errno: e is SocketException ? e.osError?.errorCode : null,
        cause: e,
      ),
      onDone: () {
        if (!_closing) _report(ProblemCode.netSocketLost, 'socket stream ended');
      },
    );
  }

  /// Opens the socket. Throws [TransportException] with
  /// [ProblemCode.netPortInUse] when another program (another controller,
  /// a second instance of this app) holds the port, otherwise
  /// [ProblemCode.netBindFailed].
  static Future<UdpDatagramTransport> bind({
    InternetAddress? address,
    int port = controllerPort,
  }) async {
    final RawDatagramSocket s;
    try {
      // No address reuse: a second program on the same port would silently
      // take some of the amps' replies. A clear "port in use" is better.
      s = await RawDatagramSocket.bind(
        address ?? InternetAddress.anyIPv4,
        port,
        reuseAddress: false,
      );
    } on SocketException catch (e) {
      throw bindException(e, port);
    }
    s.broadcastEnabled = true;
    return UdpDatagramTransport._(s);
  }

  /// "Address in use" on macOS/BSD (48), Linux/Android (98) and Windows
  /// (WSAEADDRINUSE 10048).
  static const Set<int> addressInUseErrnos = {48, 98, 10048};

  /// Maps a failed bind to its problem code (public for tests).
  static TransportException bindException(SocketException e, int port) {
    final errno = e.osError?.errorCode;
    final inUse = errno != null && addressInUseErrnos.contains(errno);
    return TransportException(
      inUse ? 'UDP port $port is in use: ${e.message}' : 'cannot open UDP port $port: $e',
      code: inUse ? ProblemCode.netPortInUse : ProblemCode.netBindFailed,
      errno: errno,
      cause: e,
    );
  }

  final RawDatagramSocket _socket;
  final StreamController<Datagram> _incoming = StreamController.broadcast();
  final StreamController<AppProblem> _problems = StreamController.broadcast();
  bool _closing = false;

  @override
  Stream<Datagram> get incoming => _incoming.stream;

  @override
  Stream<AppProblem> get problems => _problems.stream;

  void _report(ProblemCode code, String message, {int? errno, Object? cause}) {
    if (_problems.isClosed) return;
    _problems.add(
      AppProblem(code, facts: {ProblemFact.errno: ?errno}, technical: message, cause: cause),
    );
  }

  @override
  void send(DeviceAddress to, Uint8List data) {
    try {
      // A return of 0 bytes means the socket buffer was full: the datagram
      // is lost as on the wire, and the session's resend handles it.
      _socket.send(data, InternetAddress(to.host), to.port);
    } on SocketException catch (e) {
      throw TransportException(
        'send to $to failed: ${e.osError?.message ?? e.message}',
        code: ProblemCode.netSendFailed,
        errno: e.osError?.errorCode,
        host: to.host,
        cause: e,
      );
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    _socket.close();
    await _incoming.close();
    await _problems.close();
  }
}
