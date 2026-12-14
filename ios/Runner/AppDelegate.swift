import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "OpenDspFiles") {
      NativeFiles.register(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "OpenDspSystem") {
      NativeSystem.register(messenger: registrar.messenger())
    }
  }
}

/// Channel "open_dsp/files" (lib/app/show_files.dart, design v4 R5a):
/// "reveal" opens the Files app on the folder of a file in the app's
/// documents ("On my iPad"; the show files live in Documents/Shows).
enum NativeFiles {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "open_dsp/files", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "reveal" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let path = call.arguments as? String else {
        result(false)
        return
      }
      let folder = (path as NSString).deletingLastPathComponent
      guard
        let encoded = folder.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
        let url = URL(string: "shareddocuments://" + encoded)
      else {
        result(false)
        return
      }
      UIApplication.shared.open(url, options: [:]) { ok in result(ok) }
    }
  }
}

/// Channel "open_dsp/system" (lib/app/host_system.dart, design v4 R11b):
/// "interfaces" lists the IPv4 connections that are up (address, prefix
/// length; en0 is the WLAN on iPad), "keepScreenOn" turns the idle timer
/// off while a show is open.
enum NativeSystem {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "open_dsp/system", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "interfaces":
        result(interfaces())
      case "keepScreenOn":
        UIApplication.shared.isIdleTimerDisabled = (call.arguments as? Bool) ?? false
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  static func interfaces() -> [[String: Any]] {
    var out: [[String: Any]] = []
    var head: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&head) == 0, let first = head else { return out }
    defer { freeifaddrs(head) }
    var cursor: UnsafeMutablePointer<ifaddrs>? = first
    while let p = cursor {
      defer { cursor = p.pointee.ifa_next }
      let flags = Int32(p.pointee.ifa_flags)
      guard (flags & IFF_UP) != 0, (flags & IFF_RUNNING) != 0, (flags & IFF_LOOPBACK) == 0,
        let addr = p.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET),
        let mask = p.pointee.ifa_netmask
      else { continue }
      let ip = addr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee.sin_addr }
      let m = mask.withMemoryRebound(to: sockaddr_in.self, capacity: 1) {
        UInt32(bigEndian: $0.pointee.sin_addr.s_addr)
      }
      var buf = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
      var a = ip
      guard inet_ntop(AF_INET, &a, &buf, socklen_t(INET_ADDRSTRLEN)) != nil else { continue }
      let id = String(cString: p.pointee.ifa_name)
      // en0 is the WLAN on iPad; a USB-C Ethernet adapter shows as en1+.
      out.append([
        "id": id,
        "name": "",
        "address": String(cString: buf),
        "prefix": m.nonzeroBitCount,
        "kind": id == "en0" ? "wifi" : (id.hasPrefix("en") ? "ethernet" : "other"),
      ])
    }
    return out
  }
}
