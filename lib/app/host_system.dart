import 'dart:io' show InternetAddress, InternetAddressType, NetworkInterface;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart'
    show MethodChannel, MissingPluginException, PlatformException;

/// Kind of a network connection of this computer, for its label.
enum HostInterfaceKind { ethernet, wifi, other }

/// One IPv4 network connection of this computer or iPad (design v4
/// DECISIONS 10, "Netzwerk für die Amps").
@immutable
class HostInterface {
  const HostInterface({
    required this.id,
    required this.address,
    this.name = '',
    this.prefix,
    this.kind = HostInterfaceKind.other,
  });

  /// System name (`en0`, a Windows adapter name); stored in the settings.
  final String id;

  /// Name the system shows ("Ethernet", "WLAN"); empty when it has none.
  final String name;
  final String address;

  /// Subnet prefix length (24 for 255.255.255.0); null when the system
  /// did not tell (then no directed broadcast is derived).
  final int? prefix;
  final HostInterfaceKind kind;

  /// The directed broadcast address of the subnet (`192.168.1.255` for
  /// 192.168.1.10/24). The system sends it out of this connection only,
  /// where the limited broadcast 255.255.255.255 leaves through one
  /// connection the system picks. Null without a prefix, or for /31 and /32.
  String? get broadcast {
    final p = prefix;
    if (p == null || p < 1 || p > 30) return null;
    final parts = address.split('.').map(int.tryParse).toList();
    if (parts.length != 4 || parts.any((x) => x == null || x < 0 || x > 255)) return null;
    final ip = parts.fold<int>(0, (a, b) => (a << 8) | b!);
    final host = (1 << (32 - p)) - 1;
    final b = ip | host;
    return [for (var s = 24; s >= 0; s -= 8) (b >> s) & 0xff].join('.');
  }

  /// Whether [ip] lies in this connection's subnet.
  bool contains(String ip) {
    final p = prefix;
    if (p == null) return false;
    int? v(String s) {
      final parts = s.split('.').map(int.tryParse).toList();
      if (parts.length != 4 || parts.any((x) => x == null)) return null;
      return parts.fold<int>(0, (a, b) => (a << 8) | b!);
    }

    final a = v(address), b = v(ip);
    if (a == null || b == null) return false;
    final mask = p == 0 ? 0 : (0xffffffff << (32 - p)) & 0xffffffff;
    return a & mask == b & mask;
  }

  @override
  bool operator ==(Object other) =>
      other is HostInterface &&
      other.id == id &&
      other.name == name &&
      other.address == address &&
      other.prefix == prefix &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(id, name, address, prefix, kind);

  @override
  String toString() => 'HostInterface($id $address/${prefix ?? '?'})';
}

/// What the app asks of the system it runs on besides files: the network
/// connections and, on iPad, keeping the screen on. The app uses
/// [NativeHostSystem]; tests inject [FakeHostSystem].
abstract interface class HostSystem {
  /// The IPv4 connections that are up, without loopback.
  Future<List<HostInterface>> interfaces();

  /// Whether this device can keep its screen on for the app (iPad).
  bool get canKeepScreenOn;

  /// Keeps the screen on (no sleep) while [on].
  Future<void> keepScreenOn(bool on);
}

/// The native side (`macos/Runner/MainFlutterWindow.swift`,
/// `ios/Runner/AppDelegate.swift`, `windows/runner/flutter_window.cpp`):
/// "interfaces" gives name, address, prefix and kind of each connection;
/// "keepScreenOn" (iPad) turns the idle timer off.
const MethodChannel nativeSystemChannel = MethodChannel('open_dsp/system');

/// Full screen on and off (Windows, F11; macOS has its own menu entry).
Future<void> toggleFullScreen() async {
  try {
    await nativeSystemChannel.invokeMethod<void>('toggleFullScreen');
  } on MissingPluginException {
    // No native side here (tests).
  }
}

class NativeHostSystem implements HostSystem {
  const NativeHostSystem();

  @override
  Future<List<HostInterface>> interfaces() async {
    try {
      final list = await nativeSystemChannel.invokeListMethod<Object?>('interfaces');
      if (list != null) return parse(list);
    } on MissingPluginException {
      // No native side (Linux, tests): addresses without prefix below.
    } on PlatformException {
      // Same.
    }
    try {
      final list = await NetworkInterface.list(type: InternetAddressType.IPv4);
      return [
        for (final i in list)
          for (final InternetAddress a in i.addresses)
            if (!a.isLoopback) HostInterface(id: i.name, address: a.address),
      ];
    } on Object {
      return const [];
    }
  }

  /// The native answer: a list of maps (public for tests).
  static List<HostInterface> parse(List<Object?> list) => [
    for (final e in list)
      if (e is Map && e['id'] is String && e['address'] is String)
        HostInterface(
          id: e['id'] as String,
          name: e['name'] is String ? e['name'] as String : '',
          address: e['address'] as String,
          prefix: e['prefix'] is int ? e['prefix'] as int : null,
          kind: switch (e['kind']) {
            'ethernet' => HostInterfaceKind.ethernet,
            'wifi' => HostInterfaceKind.wifi,
            _ => HostInterfaceKind.other,
          },
        ),
  ];

  @override
  bool get canKeepScreenOn => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<void> keepScreenOn(bool on) async {
    if (!canKeepScreenOn) return;
    try {
      await nativeSystemChannel.invokeMethod<void>('keepScreenOn', on);
    } on MissingPluginException {
      // Older native side: nothing to do.
    } on PlatformException {
      // Same.
    }
  }
}

/// Tests and goldens: connections set by hand, screen state recorded.
class FakeHostSystem implements HostSystem {
  FakeHostSystem({List<HostInterface>? interfaces, this.canKeepScreenOn = false})
    : list = [...?interfaces];

  List<HostInterface> list;

  @override
  final bool canKeepScreenOn;

  /// Last value passed to [keepScreenOn]; null when never asked.
  bool? screenOn;

  @override
  Future<List<HostInterface>> interfaces() async => [...list];

  @override
  Future<void> keepScreenOn(bool on) async => screenOn = on;
}
