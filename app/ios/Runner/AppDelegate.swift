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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "OpenDspMenu") {
      NativeMenu.register(messenger: registrar.messenger())
    }
  }

  // The app delegate is the last responder: the system asks it to build the
  // menus and sends it the chosen entry.

  override func buildMenu(with builder: UIMenuBuilder) {
    super.buildMenu(with: builder)
    if builder.system == .main {
      NativeMenu.build(with: builder, action: #selector(runMenuEntry(_:)))
    }
  }

  @objc func runMenuEntry(_ sender: UICommand) {
    if let id = sender.propertyList as? String {
      NativeMenu.run(id)
    }
  }
}

/// Channel "open_dsp/menu" (lib/ui/app_menus.dart, DECISIONS 13): the menus
/// of the app in the menu bar of iPadOS and in the overview that a held ⌘
/// shows. Dart sends them with "set" whenever they change; a chosen entry
/// goes back as "run" with its id. The system keeps its own entries for
/// cut, copy and paste.
enum NativeMenu {
  private static var channel: FlutterMethodChannel?
  private static var menus: [[String: Any]] = []

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "open_dsp/menu", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "set" else {
        result(FlutterMethodNotImplemented)
        return
      }
      menus = call.arguments as? [[String: Any]] ?? []
      UIMenuSystem.main.setNeedsRebuild()
      result(nil)
    }
    self.channel = channel
  }

  static func run(_ id: String) {
    channel?.invokeMethod("run", arguments: id)
  }

  static func build(with builder: UIMenuBuilder, action: Selector) {
    if menus.isEmpty { return }
    // The app's own entries take their places (and shortcuts).
    for id: UIMenu.Identifier in [.file, .format, .view, .undoRedo, .preferences] {
      builder.remove(menu: id)
    }
    var last = UIMenu.Identifier.application
    for menu in menus {
      guard let id = menu["id"] as? String, let title = menu["title"] as? String else { continue }
      let groups = (menu["groups"] as? [[[String: Any]]] ?? []).enumerated().map { index, group in
        UIMenu(
          title: "", identifier: UIMenu.Identifier("open_dsp.\(id).\(index)"),
          options: .displayInline, children: group.map { element($0, action: action) })
      }
      switch id {
      case "edit":
        for group in groups.reversed() { builder.insertChild(group, atStartOfMenu: .edit) }
        last = .edit
      case "help":
        for group in groups.reversed() { builder.insertChild(group, atStartOfMenu: .help) }
      default:
        let own = UIMenu.Identifier("open_dsp.\(id)")
        builder.insertSibling(
          UIMenu(title: title, identifier: own, children: groups), afterMenu: last)
        last = own
      }
    }
  }

  private static func element(_ item: [String: Any], action: Selector) -> UIMenuElement {
    let title = item["title"] as? String ?? ""
    let id = item["id"] as? String ?? ""
    if let children = item["children"] as? [[String: Any]], !children.isEmpty {
      return UIMenu(title: title, children: children.map { element($0, action: action) })
    }
    let attributes: UIMenuElement.Attributes = item["enabled"] as? Bool == true ? [] : .disabled
    let state: UIMenuElement.State = item["checked"] as? Bool == true ? .on : .off
    guard let key = item["key"] as? String else {
      return UICommand(
        title: title, action: action, propertyList: id, attributes: attributes, state: state)
    }
    var modifiers: UIKeyModifierFlags = .command
    if item["shift"] as? Bool == true { modifiers.insert(.shift) }
    if item["alt"] as? Bool == true { modifiers.insert(.alternate) }
    if item["control"] as? Bool == true { modifiers.insert(.control) }
    return UIKeyCommand(
      title: title, action: action, input: key, modifierFlags: modifiers, propertyList: id,
      attributes: attributes, state: state)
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
