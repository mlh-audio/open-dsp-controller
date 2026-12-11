import 'dart:async';
import 'dart:typed_data';

import '../problem/problem.dart';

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
///
/// [send] throws [TransportException] when the operating system refuses
/// the datagram (no route, interface gone); it never throws anything else.
abstract interface class DatagramTransport {
  void send(DeviceAddress to, Uint8List data);
  Stream<Datagram> get incoming;
  Future<void> close();
}

/// The socket could not be opened, could not send, or was lost.
///
/// Codes: [ProblemCode.netPortInUse], [ProblemCode.netBindFailed],
/// [ProblemCode.netSendFailed], [ProblemCode.netSocketLost].
class TransportException extends DeviceCommException {
  TransportException(super.message, {required this.code, this.errno, this.host, this.cause});

  final ProblemCode code;

  /// Operating system error number, if any.
  final int? errno;

  /// Target of a failed send.
  final String? host;
  final Object? cause;

  @override
  AppProblem get problem => AppProblem(
    code,
    facts: {ProblemFact.errno: ?errno, ProblemFact.host: ?host},
    technical: message,
    cause: cause ?? this,
  );

  @override
  String toString() => 'TransportException(${code.id}): $message';
}

/// Something wrong with a transport that is not tied to one send: the
/// socket reported an error or was closed (interface gone, sleep).
///
/// Transports that can fail this way implement it; the app listens and
/// shows a banner ([ProblemCode.netSocketLost]).
abstract interface class TransportHealth {
  Stream<AppProblem> get problems;
}
