import 'dart:convert';
import 'dart:typed_data';

import '../problem/problem.dart';

/// Device info of the newer platform, function 71 read (93 bytes).
///
/// Layout from the newer-platform emulator and the vendor software's
/// display of the same reply (E1 analysis, Dec 2026):
///
/// | Offset | Size | Content |
/// |---|---|---|
/// | 0 | 4 | IP |
/// | 4 | 6 | MAC |
/// | 10 | 32 | serial number, text (0xFF in an unset device; the vendor software does not show it) |
/// | 42 | 32 | device name |
/// | 74 | 4 | run time, u32 minutes (125 was shown as "2h-5min") |
/// | 78 | 3 | not known |
/// | 81 | 12 | identifier (shown as 01-02-...-0C) |
///
/// The function is never written by this app: a write is a factory
/// function that overwrites serial and run time (a short body zeroes them,
/// emulator). Whether the run time counts during standby, and whether it
/// counts at all on a device, is open (the emulator lets no time pass).
class DeviceInfo {
  DeviceInfo._(this.raw);

  static const int length = 93;

  /// Decodes a reply body. Throws [FormatException] for other lengths.
  factory DeviceInfo.decode(Uint8List body) {
    if (body.length != length) {
      throw FormatException('device info must be $length bytes, got ${body.length}');
    }
    return DeviceInfo._(Uint8List.fromList(body));
  }

  final Uint8List raw;

  ByteData get _b => ByteData.sublistView(raw);

  String get ip => raw.sublist(0, 4).join('.');

  Uint8List get mac => Uint8List.fromList(raw.sublist(4, 10));

  String get macText => formatMac(mac);

  /// Serial number, or null when the field is unset (all 0xFF or empty).
  String? get serial => _text(raw.sublist(10, 42));

  String get name => _text(raw.sublist(42, 74)) ?? '';

  /// Run time in minutes, or null when unset (0xFFFFFFFF).
  int? get runTimeMinutes {
    final v = _b.getUint32(74, Endian.little);
    return v == 0xFFFFFFFF ? null : v;
  }

  Duration? get runTime {
    final m = runTimeMinutes;
    return m == null ? null : Duration(minutes: m);
  }

  /// Run time as "2 h 5 min" (null when unset).
  String? get runTimeText {
    final m = runTimeMinutes;
    return m == null ? null : '${m ~/ 60} h ${m % 60} min';
  }

  Uint8List get identifier => Uint8List.fromList(raw.sublist(81, 93));

  /// Identifier as the vendor software shows it ("01-02-...").
  String get identifierText =>
      identifier.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join('-');

  static String? _text(List<int> bytes) {
    if (bytes.every((b) => b == 0xFF)) return null;
    final end = bytes.indexOf(0);
    final t = latin1.decode(end < 0 ? bytes : bytes.sublist(0, end), allowInvalid: true).trim();
    return t.isEmpty ? null : t;
  }

  /// Builds a body (simulations and tests).
  static Uint8List encode({
    List<int> ip = const [169, 254, 0, 10],
    List<int> mac = const [2, 0, 0, 0, 0, 1],
    String? serial,
    String name = '',
    int? runTimeMinutes,
    List<int> identifier = const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  }) {
    final b = Uint8List(length);
    b.setRange(0, 4, ip);
    b.setRange(4, 10, mac);
    if (serial == null) {
      b.fillRange(10, 42, 0xFF);
    } else {
      final s = latin1.encode(serial);
      b.setRange(10, 10 + s.length, s);
    }
    final n = latin1.encode(name);
    b.setRange(42, 42 + n.length, n);
    ByteData.sublistView(b).setUint32(74, runTimeMinutes ?? 0xFFFFFFFF, Endian.little);
    b.fillRange(78, 80, 0xFF);
    b.setRange(81, 93, identifier);
    return b;
  }
}

/// Address mode of the network setup (function 4).
enum NetworkMode {
  dhcp(1),
  staticIp(2);

  const NetworkMode(this.code);
  final int code;

  static NetworkMode? fromCode(int code) => values.where((m) => m.code == code).firstOrNull;
}

/// Network setup of the newer platform, function 4 (23 bytes):
/// MAC (6), mode (1 = DHCP, 2 = static), IP (4), netmask (4), gateway (4),
/// 4 more bytes (read: 03 00 00 00, meaning open; written as zeros like the
/// vendor software does).
///
/// Evidence: the vendor software's packets (static form) and the
/// newer-platform emulator, where a write with the device's own MAC switched
/// the mode at once but IP, mask and gateway are only applied by the main
/// loop, which the emulator does not run. When a write takes effect (at
/// once or after a restart) and whether it is kept is **not verified**.
class NetworkConfig {
  NetworkConfig({
    required List<int> mac,
    required this.mode,
    List<int> ip = const [0, 0, 0, 0],
    List<int> mask = const [0, 0, 0, 0],
    List<int> gateway = const [0, 0, 0, 0],
    List<int> trailer = const [0, 0, 0, 0],
    this.rawMode,
  }) : mac = List.unmodifiable(mac),
       ip = List.unmodifiable(ip),
       mask = List.unmodifiable(mask),
       gateway = List.unmodifiable(gateway),
       trailer = List.unmodifiable(trailer) {
    if (this.mac.length != 6) throw ArgumentError.value(mac, 'mac', 'must be 6 bytes');
    for (final (n, v) in [('ip', this.ip), ('mask', this.mask), ('gateway', this.gateway)]) {
      if (v.length != 4) throw ArgumentError.value(v, n, 'must be 4 bytes');
    }
  }

  /// DHCP request for the device with [mac] (address fields zero).
  factory NetworkConfig.dhcp(List<int> mac) => NetworkConfig(mac: mac, mode: NetworkMode.dhcp);

  /// Static address for the device with [mac]. Throws [FormatException] for
  /// invalid addresses (see [validateStatic]).
  factory NetworkConfig.staticIp(
    List<int> mac, {
    required String ip,
    required String mask,
    required String gateway,
  }) {
    final c = NetworkConfig(
      mac: mac,
      mode: NetworkMode.staticIp,
      ip: parseIpv4(ip),
      mask: parseIpv4(mask),
      gateway: parseIpv4(gateway),
    );
    c.validateStatic();
    return c;
  }

  static const int length = 23;

  /// Decodes a read reply. Throws [FormatException] for other lengths.
  factory NetworkConfig.decode(Uint8List body) {
    if (body.length != length) {
      throw FormatException('network setup must be $length bytes, got ${body.length}');
    }
    return NetworkConfig(
      mac: body.sublist(0, 6),
      mode: NetworkMode.fromCode(body[6]),
      rawMode: body[6],
      ip: body.sublist(7, 11),
      mask: body.sublist(11, 15),
      gateway: body.sublist(15, 19),
      trailer: body.sublist(19, 23),
    );
  }

  final List<int> mac;

  /// Null for a mode byte this app does not know ([rawMode]).
  final NetworkMode? mode;
  final int? rawMode;
  final List<int> ip;
  final List<int> mask;
  final List<int> gateway;
  final List<int> trailer;

  String get macText => formatMac(mac);
  String get ipText => ip.join('.');
  String get maskText => mask.join('.');
  String get gatewayText => gateway.join('.');

  /// The body of a write: always exactly [length] bytes (the firmware does
  /// not check lengths), last 4 bytes zero.
  Uint8List encode() {
    final m = mode;
    if (m == null) throw StateError('unknown network mode $rawMode cannot be written');
    return Uint8List.fromList([
      ...mac,
      m.code,
      ...(m == NetworkMode.dhcp ? const [0, 0, 0, 0] : ip),
      ...(m == NetworkMode.dhcp ? const [0, 0, 0, 0] : mask),
      ...(m == NetworkMode.dhcp ? const [0, 0, 0, 0] : gateway),
      0,
      0,
      0,
      0,
    ]);
  }

  /// Checks a static setup: contiguous netmask (/1../30), IP neither network
  /// nor broadcast address, not 0.x/127.x/multicast, gateway (if not
  /// 0.0.0.0) inside the subnet and not the device's own IP. Throws
  /// [FormatException].
  void validateStatic() {
    final ipV = _u32(ip);
    final maskV = _u32(mask);
    final gwV = _u32(gateway);
    final bits = _prefixLength(maskV);
    if (bits == null || bits < 1 || bits > 30) {
      throw FormatException('netmask $maskText is not a usable contiguous mask');
    }
    if (ip[0] == 0 || ip[0] == 127 || ip[0] >= 224) {
      throw FormatException('IP $ipText cannot be a device address');
    }
    final host = ipV & ~maskV & 0xFFFFFFFF;
    if (host == 0 || host == (~maskV & 0xFFFFFFFF)) {
      throw FormatException('IP $ipText is the network or broadcast address of its subnet');
    }
    if (gwV != 0) {
      if ((gwV & maskV) != (ipV & maskV)) {
        throw FormatException('gateway $gatewayText is outside the subnet of $ipText/$bits');
      }
      if (gwV == ipV) throw FormatException('gateway $gatewayText is the device IP');
    }
  }

  static int _u32(List<int> b) => (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3];

  static int? _prefixLength(int mask) {
    var bits = 0;
    var seenZero = false;
    for (var i = 31; i >= 0; i--) {
      final one = (mask >> i) & 1 == 1;
      if (one && seenZero) return null;
      if (one) {
        bits++;
      } else {
        seenZero = true;
      }
    }
    return bits;
  }

  /// Parses "a.b.c.d". Throws [FormatException].
  static List<int> parseIpv4(String s) {
    final parts = s.trim().split('.');
    if (parts.length != 4) throw FormatException('not an IPv4 address: $s');
    return [
      for (final p in parts)
        if (RegExp(r'^\d{1,3}$').hasMatch(p) && int.parse(p) <= 255)
          int.parse(p)
        else
          throw FormatException('not an IPv4 address: $s'),
    ];
  }

  @override
  String toString() =>
      'NetworkConfig($macText ${mode?.name ?? 'mode $rawMode'} $ipText/$maskText gw $gatewayText)';
}

/// "aa:bb:cc:dd:ee:ff".
String formatMac(List<int> mac) => mac.map((b) => b.toRadixString(16).padLeft(2, '0')).join(':');

/// Outcome of reading or setting one device function that is not part of
/// the state image (identify, device info, customer name, network setup).
class DeviceValueResult<T extends Object> {
  DeviceValueResult({
    required this.operation,
    this.value,
    this.verified = false,
    this.attempts = 0,
    this.error,
    this.problem,
  });

  final String operation;

  /// The value read from the device (after a write: the read-back).
  final T? value;

  /// A write: the read-back equals what was asked for.
  final bool verified;

  /// Write commands sent (0 for a read).
  final int attempts;
  final String? error;

  /// Why it failed, with a code (see [ProblemCode]); null when it worked.
  final AppProblem? problem;

  bool get ok => value != null && error == null;

  @override
  String toString() =>
      'DeviceValueResult($operation value=$value verified=$verified attempts=$attempts'
      '${error == null ? '' : ' error=$error'})';
}
