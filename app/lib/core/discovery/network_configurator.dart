import 'dart:async';

import '../model/validation.dart';
import '../platform/device_info.dart';
import '../problem/problem.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import '../transport/datagram_transport.dart';
import 'device_discovery.dart';

/// Outcome of [NetworkConfigurator.apply].
class NetworkConfigResult {
  NetworkConfigResult({
    required this.requested,
    required this.datagramsSent,
    this.found,
    this.error,
    this.problem,
  });

  final NetworkConfig requested;

  /// Datagrams handed to the transport (all targets and repeats).
  final int datagramsSent;

  /// The device with the requested MAC as discovery found it after the
  /// write (null if it did not answer in time). For a static setup it is
  /// only set when it answered from the requested IP.
  final DiscoveredDevice? found;
  final String? error;

  /// Why it failed, with a code (see [ProblemCode]); null when it worked.
  final AppProblem? problem;

  /// The device answered discovery at its new address. That is the only
  /// proof this app has: when the device applies the setup (at once or after
  /// a restart) and whether it keeps it is not verified (emulator could not
  /// run that part of the firmware).
  bool get ok => found != null && error == null;

  @override
  String toString() =>
      'NetworkConfigResult(${requested.macText} ${requested.mode?.name} '
      '${requested.mode == NetworkMode.staticIp ? requested.ipText : ''} '
      'found=${found?.host}${error == null ? '' : ' error=$error'})';
}

/// Changes the network setup of a newer-platform device (function 4).
///
/// Like the vendor software, the write goes to the broadcast address with
/// the device's MAC in the body: the firmware only takes it if the MAC is
/// its own, and a device with a wrong address may not be reachable by
/// unicast. Afterwards discovery is repeated until the device answers at
/// its new address, or [timeout] passes.
///
/// **Not verified:** when the setup takes effect and whether it survives a
/// restart. In the emulator a matching write changed the mode at once; IP,
/// mask and gateway are handed to the main loop, which the emulator does
/// not run. Function 78 (sets only the IP and forces a /24 mask and .1
/// gateway) is deliberately not used. The app's flow around it (confirm,
/// read back, send the previous setup again when the device is not found)
/// is `NetworkChange` (U8).
class NetworkConfigurator {
  NetworkConfigurator(
    this.discovery, {
    this.targets = const ['255.255.255.255'],
    this.repeats = 2,
    this.gap = const Duration(milliseconds: 100),
    this.timeout = const Duration(seconds: 15),
  });

  final DeviceDiscovery discovery;

  /// Where the write goes: broadcast by default. Tests and the emulator
  /// bridge use the device's own address.
  final List<String> targets;

  /// The write is sent this many times per target ([gap] apart): it carries
  /// no sequence and is idempotent, so a repeat only covers datagram loss.
  final int repeats;
  final Duration gap;

  /// Placeholder: how long the device may take to answer at its new
  /// address. Not known.
  final Duration timeout;

  /// Length of each discovery scan while waiting.
  static const Duration scanWindow = Duration(milliseconds: 1500);

  DatagramTransport get transport => discovery.transport;

  /// The command (status 1, function 4, global) with the exact 23-byte body.
  static Command command(NetworkConfig config) => Command(
    function: FunctionCode.networkConfig,
    status: CommandStatus.write,
    body: config.encode(),
  );

  /// Sends [config] and waits for the device to answer discovery at its new
  /// address. A static setup is checked first ([ValidationException],
  /// nothing sent). Besides the broadcast, discovery also asks the new
  /// static IP directly and every address in [alsoProbe].
  Future<NetworkConfigResult> apply(
    NetworkConfig config, {
    Iterable<String> alsoProbe = const [],
  }) async {
    if (config.mode == null) {
      throw ValidationException('network mode ${config.rawMode} is not known');
    }
    if (config.mode == NetworkMode.staticIp) {
      try {
        config.validateStatic();
      } on FormatException catch (e) {
        throw ValidationException(
          e.message,
          code: ProblemCode.discInvalidIp,
          facts: {ProblemFact.host: config.ipText},
        );
      }
    }
    final datagrams = command(config).encodeDatagrams(Packetisation.v119);
    var sent = 0;
    for (var r = 0; r < repeats; r++) {
      if (r > 0) await Future<void>.delayed(gap);
      for (final t in targets) {
        for (final d in datagrams) {
          try {
            transport.send(DeviceAddress(t), d);
            sent++;
          } on TransportException catch (e) {
            if (r == repeats - 1 && sent == 0) {
              return NetworkConfigResult(
                requested: config,
                datagramsSent: 0,
                error: e.message,
                problem: e.problem,
              );
            }
          }
        }
      }
    }
    final mac = config.macText;
    final also = {if (config.mode == NetworkMode.staticIp) config.ipText, ...alsoProbe};
    for (var waited = Duration.zero; waited < timeout; waited += scanWindow) {
      final answered = await discovery.scan(window: scanWindow, also: also);
      for (final d in answered) {
        if (d.info?.macText != mac) continue;
        if (config.mode == NetworkMode.staticIp && d.host != config.ipText) continue;
        return NetworkConfigResult(requested: config, datagramsSent: sent, found: d);
      }
    }
    return NetworkConfigResult(
      requested: config,
      datagramsSent: sent,
      error: 'device $mac did not answer at its new address within ${timeout.inSeconds} s',
      problem: AppProblem(
        ProblemCode.devNoAnswer,
        facts: {if (config.mode == NetworkMode.staticIp) ProblemFact.host: config.ipText},
        technical: 'no discovery reply from $mac after the network setup',
      ),
    );
  }

  /// Looks for the device with [mac] at any address for [within] (no write).
  /// Returns the entry that answered, or null.
  Future<DiscoveredDevice?> find(
    List<int> mac, {
    Duration within = const Duration(seconds: 6),
    Iterable<String> alsoProbe = const [],
  }) async {
    final text = formatMac(mac);
    for (var waited = Duration.zero; waited < within; waited += scanWindow) {
      final answered = await discovery.scan(window: scanWindow, also: alsoProbe);
      for (final d in answered) {
        if (d.info?.macText == text) return d;
      }
    }
    return null;
  }
}
