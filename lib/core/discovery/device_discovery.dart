import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../platform/device_identity.dart';
import '../problem/problem.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import '../transport/datagram_transport.dart';

/// Decoded discovery reply (function 0, status 1).
///
/// Body (79 bytes): device name (32 bytes, zero padded), a second text
/// (32 bytes, zero padded) and 15 info bytes. Decoded by changing name and
/// settings of emulated devices and reading their replies, and by watching
/// how another controller program lists them (Dec 2026). Confirm on a
/// device.
///
/// | Body offset | Meaning (observed) |
/// |---|---|
/// | 32-63 | newer platform: the customer name; older one: a fixed text |
/// | 64-69 | MAC address; the key of the device list. All zero: not listed |
/// | 70 | maximum gain in dB (gain class of the name) |
/// | 71-73 | analog inputs, digital inputs, outputs |
/// | 74 | list status code, see [DiscoveryStatus] |
/// | 75 | vendor code of the name, its two digits read as hex |
/// | 76 | newer platform, bits: 0 IP address needs a setup, 3 identify on, 4 static address |
/// | 77-78 | not known, always 0 |
///
/// The other program lists a device only if its name has three parts
/// separated by "-"; [DeviceIdentity] does its own name parsing.
class DiscoveryInfo {
  DiscoveryInfo._(this.name, this.modelText, this.extra, this.raw)
    : identity = DeviceIdentity.parse(name);

  static const int nameLength = 32;
  static const int modelTextLength = 32;

  /// Documented body length.
  static const int length = 79;

  static const int macOffset = 64;
  static const int macLength = 6;
  static const int statusOffset = 74;
  static const int maxGainOffset = 70;
  static const int vendorCodeOffset = 75;
  static const int networkFlagsOffset = 76;

  static const int ipProblemBit = 0x01;
  static const int identifyBit = 0x08;
  static const int staticIpBit = 0x10;

  final String name;
  final DeviceIdentity identity;

  /// Second 32-byte text, empty if the body is too short. See
  /// [customerName].
  final String modelText;

  /// Bytes after name and model text, kept raw.
  final Uint8List extra;
  final Uint8List raw;

  /// MAC address bytes, or null if the body is too short.
  Uint8List? get mac => raw.length >= macOffset + macLength
      ? Uint8List.fromList(raw.sublist(macOffset, macOffset + macLength))
      : null;

  /// True if a MAC is present and not all zero. The other program does not
  /// list a device without one.
  bool get hasMac => mac?.any((b) => b != 0) ?? false;

  /// MAC as "aa:bb:cc:dd:ee:ff", or null without a usable MAC.
  String? get macText =>
      hasMac ? mac!.map((b) => b.toRadixString(16).padLeft(2, '0')).join(':') : null;

  /// Raw list status code (byte 74), null if the body is too short.
  int? get statusCode => raw.length > statusOffset ? raw[statusOffset] : null;

  DiscoveryStatus? get status {
    final c = statusCode;
    return c == null ? null : DiscoveryStatus.fromCode(c);
  }

  int? _byte(int offset) => raw.length > offset ? raw[offset] : null;
  bool? _flag(int bit) => switch (_byte(networkFlagsOffset)) {
    final int v => v & bit != 0,
    null => null,
  };

  /// Maximum gain in dB the amp derives from its name.
  int? get maxGainDb => _byte(maxGainOffset);
  int? get analogInputs => _byte(maxGainOffset + 1);
  int? get digitalInputs => _byte(maxGainOffset + 2);
  int? get outputs => _byte(maxGainOffset + 3);

  /// Vendor code as in the name ("06"), or null if the body is too short.
  String? get vendorCode => _byte(vendorCodeOffset)?.toRadixString(16).padLeft(2, '0');

  /// The amp reports a problem with its IP configuration (seen with a
  /// link-local address). The other program then offers only the IP setup.
  /// Null if the body is too short.
  bool? get ipProblem => _flag(ipProblemBit);

  /// The amp is being identified (its display blinks), newer platform.
  bool? get identifying => _flag(identifyBit);

  /// Static address (true) or DHCP (false). Null on the older platform,
  /// which does not report it.
  bool? get staticIp => identity.generation == PlatformGeneration.v119 ? _flag(staticIpBit) : null;

  /// Name the user gave the amp, empty if there is none or the platform
  /// does not send it (the older one sends a fixed text there).
  String get customerName =>
      identity.generation == PlatformGeneration.v119 && !modelText.contains('\u00ff')
      ? modelText
      : '';

  /// Key for one physical device: the MAC if usable, otherwise null (use the
  /// host then).
  String? get deviceKey => macText;

  /// Returns null if [body] cannot hold a device name.
  static DiscoveryInfo? tryParse(Uint8List body) {
    if (body.length < nameLength) return null;
    final name = _text(body.sublist(0, nameLength));
    if (name.isEmpty) return null;
    final model = body.length >= nameLength + modelTextLength
        ? _text(body.sublist(nameLength, nameLength + modelTextLength))
        : '';
    final extraStart = (nameLength + modelTextLength).clamp(0, body.length);
    return DiscoveryInfo._(
      name,
      model,
      Uint8List.fromList(body.sublist(extraStart)),
      Uint8List.fromList(body),
    );
  }

  static String _text(Uint8List bytes) {
    final end = bytes.indexOf(0);
    final used = end < 0 ? bytes : bytes.sublist(0, end);
    return latin1.decode(used, allowInvalid: true).trim();
  }

  /// Builds the 15 info bytes (for simulations and tests).
  static List<int> encodeInfo({
    List<int> mac = const [0, 0, 0, 0, 0, 0],
    int status = 0,
    int maxGainDb = 39,
    int vendorCode = 6,
    bool ipProblem = false,
    bool identifying = false,
    bool staticIp = false,
  }) {
    assert(mac.length == macLength);
    final flags =
        (ipProblem ? ipProblemBit : 0) |
        (identifying ? identifyBit : 0) |
        (staticIp ? staticIpBit : 0);
    return [...mac, maxGainDb, 4, 0, 4, status, vendorCode, flags, 0, 0];
  }

  /// Builds a body (for simulations and tests).
  static Uint8List encode(String name, {String modelText = '', List<int> extra = const []}) {
    final b = Uint8List(nameLength + modelTextLength + extra.length);
    final n = latin1.encode(name);
    final m = latin1.encode(modelText);
    b.setRange(0, n.length.clamp(0, nameLength), n);
    b.setRange(nameLength, nameLength + m.length.clamp(0, modelTextLength), m);
    b.setRange(nameLength + modelTextLength, b.length, extra);
    return b;
  }
}

/// List status code of a discovery reply (byte 74), as another controller
/// program labels it (observed against an emulator with injected values).
/// Code 3 was shown as "normal" there. Unknown codes map to [unknown].
enum DiscoveryStatus {
  normal('Normal'),
  standby('Standby'),
  fault('Fault'),
  clip('Clip'),
  temperature('Temp'),
  sleep('Sleep'),
  unknown('?');

  const DiscoveryStatus(this.label);
  final String label;

  static DiscoveryStatus fromCode(int code) => switch (code) {
    0 || 3 => normal,
    1 => standby,
    2 => fault,
    5 => clip,
    9 => temperature,
    11 => sleep,
    _ => unknown,
  };
}

/// One entry of the discovery registry.
class DiscoveredDevice {
  DiscoveredDevice({
    required this.host,
    required this.manual,
    this.info,
    this.firstSeen,
    this.lastSeen,
  });

  final String host;

  /// Added by the user as a manual IP (also true if it later answered a
  /// broadcast as well).
  final bool manual;

  /// Null for a manual IP that has not answered yet.
  final DiscoveryInfo? info;

  /// Times on the discovery's clock.
  final Duration? firstSeen;
  final Duration? lastSeen;

  DeviceAddress get address => DeviceAddress(host);
  bool get answered => info != null;
  DeviceIdentity? get identity => info?.identity;

  DiscoveredDevice copyWith({
    bool? manual,
    DiscoveryInfo? info,
    Duration? firstSeen,
    Duration? lastSeen,
  }) => DiscoveredDevice(
    host: host,
    manual: manual ?? this.manual,
    info: info ?? this.info,
    firstSeen: firstSeen ?? this.firstSeen,
    lastSeen: lastSeen ?? this.lastSeen,
  );

  @override
  String toString() =>
      'DiscoveredDevice($host ${info?.name ?? '(no answer)'}${manual ? ' manual' : ''})';
}

/// Finds amplifiers by broadcast and by probing manual IPs, and keeps a
/// registry of everything that answered.
///
/// The request is a discovery read (function 0, status 2). The device answers
/// with a data frame (to the broadcast address on the newer platform) and
/// does not ACK the request, so a lost request or reply is only caught by
/// sending again: [scan] repeats the probe.
///
/// Replies are read straight from the transport, so devices answer even if
/// no session exists for them yet. A reply caused by another controller's
/// broadcast is taken as well.
class DeviceDiscovery {
  DeviceDiscovery(
    this.transport, {
    List<String> broadcastAddresses = const ['255.255.255.255'],
    Duration Function()? now,
  }) : _broadcastAddresses = List.unmodifiable(broadcastAddresses),
       _now = now ?? _stopwatchClock() {
    _sub = transport.incoming.listen(_onDatagram);
  }

  static Duration Function() _stopwatchClock() {
    final sw = Stopwatch()..start();
    return () => sw.elapsed;
  }

  final DatagramTransport transport;

  /// Where [probe] broadcasts to. The app sets it from the chosen network
  /// connection (design v4 DECISIONS 10): all directed broadcasts plus
  /// 255.255.255.255, or the directed broadcast of one connection.
  List<String> get broadcastAddresses => _broadcastAddresses;
  set broadcastAddresses(List<String> value) => _broadcastAddresses = List.unmodifiable(value);
  List<String> _broadcastAddresses;
  final Duration Function() _now;
  late final StreamSubscription<Datagram> _sub;

  final Map<String, DiscoveredDevice> _devices = {};
  final Map<String, FrameReassembler> _assemblers = {};
  final StreamController<DiscoveredDevice> _changes = StreamController.broadcast();

  /// Every device that answered, plus every manual IP.
  List<DiscoveredDevice> get devices => List.unmodifiable(_devices.values);

  DiscoveredDevice? operator [](String host) => _devices[host];

  /// Emits an entry whenever it is added or changes (new answer, new name,
  /// manual flag).
  Stream<DiscoveredDevice> get changes => _changes.stream;

  Iterable<String> get manualHosts => _devices.values.where((d) => d.manual).map((d) => d.host);

  /// Adds a manual IP (IPv4 dotted quad). Throws [FormatException] for
  /// anything else. Does not probe; call [probe] or [scan].
  void addManualHost(String host) {
    final h = host.trim();
    if (!isValidIpv4(h)) throw FormatException('not an IPv4 address', host);
    final old = _devices[h];
    final next = old == null ? DiscoveredDevice(host: h, manual: true) : old.copyWith(manual: true);
    _devices[h] = next;
    _emit(next);
  }

  /// Removes a manual IP and its entry. A device that answers a later
  /// broadcast is added again as a discovered device.
  void removeManualHost(String host) {
    final old = _devices[host];
    if (old == null || !old.manual) return;
    _devices.remove(host);
    _assemblers.remove(host);
  }

  /// Sends one discovery request to every broadcast address and every
  /// manual IP, plus [also] (addresses probed once, not kept as manual IPs:
  /// the network setup asks the address it just gave an amp).
  ///
  /// A target the system refuses to send to (no route, interface gone) is
  /// skipped and reported on [problems]; the others are still probed.
  void probe({Iterable<String> also = const []}) {
    final datagrams = request.encodeDatagrams();
    final targets = {...broadcastAddresses, ...manualHosts, ...also};
    for (final target in targets) {
      try {
        for (final d in datagrams) {
          transport.send(DeviceAddress(target), d);
        }
      } on TransportException catch (e) {
        probeErrors++;
        if (!_problems.isClosed) _problems.add(e.problem);
      }
    }
  }

  final StreamController<AppProblem> _problems = StreamController.broadcast();

  /// Probes the system refused to send ([ProblemCode.netSendFailed]).
  Stream<AppProblem> get problems => _problems.stream;

  /// Targets that could not be probed since this discovery started.
  int probeErrors = 0;

  /// Probes [repeats] times, [gap] apart, then waits until [window] has
  /// passed since the first probe. Returns the devices that answered during
  /// the scan. [also] as in [probe].
  Future<List<DiscoveredDevice>> scan({
    int repeats = 3,
    Duration gap = const Duration(milliseconds: 250),
    Duration window = const Duration(milliseconds: 1500),
    Iterable<String> also = const [],
  }) async {
    final start = _now();
    for (var i = 0; i < repeats; i++) {
      if (i > 0) await Future<void>.delayed(gap);
      probe(also: also);
    }
    final rest = window - (_now() - start);
    if (rest > Duration.zero) await Future<void>.delayed(rest);
    return [
      for (final d in _devices.values)
        if (d.lastSeen != null && d.lastSeen! >= start) d,
    ];
  }

  /// Broadcast period another controller program uses while its device
  /// list is shown (observed: every 4.0 s, paused while a device page is
  /// open). A reasonable default for a periodic rescan.
  static const Duration observedRescanInterval = Duration(seconds: 4);

  /// The entry whose reply carried [mac] ("aa:bb:..."), if any. A device
  /// that changes its IP shows up under a new host with the same MAC.
  DiscoveredDevice? byMac(String mac) {
    for (final d in _devices.values) {
      if (d.info?.macText == mac) return d;
    }
    return null;
  }

  static final Command request = Command(
    function: FunctionCode.discovery,
    status: CommandStatus.read,
  );

  static bool isValidIpv4(String s) {
    final parts = s.split('.');
    if (parts.length != 4) return false;
    for (final p in parts) {
      if (p.isEmpty || p.length > 3 || !RegExp(r'^\d+$').hasMatch(p)) return false;
      if (int.parse(p) > 255) return false;
    }
    return true;
  }

  void _onDatagram(Datagram d) {
    final nd = NetworkData.tryParse(d.data);
    if (nd == null || nd.isAck) return;
    final frame = (_assemblers[d.from.host] ??= FrameReassembler()).add(d.data);
    if (frame == null || frame.header.function != FunctionCode.discovery) return;
    // Our own request (status 2) can come back on some networks; only the
    // device's answer carries a name.
    if (frame.header.status == CommandStatus.read) return;
    final info = DiscoveryInfo.tryParse(frame.body);
    if (info == null) return;
    final host = d.from.host;
    final now = _now();
    final old = _devices[host];
    final next = old == null
        ? DiscoveredDevice(host: host, manual: false, info: info, firstSeen: now, lastSeen: now)
        : old.copyWith(info: info, firstSeen: old.firstSeen ?? now, lastSeen: now);
    _devices[host] = next;
    _emit(next);
  }

  void _emit(DiscoveredDevice d) {
    if (!_changes.isClosed) _changes.add(d);
  }

  Future<void> close() async {
    await _sub.cancel();
    await _changes.close();
    await _problems.close();
  }
}
