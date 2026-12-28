import Cocoa
import FlutterMacOS
import SystemConfiguration

class MainFlutterWindow: NSWindow {
  /// Smallest window the desktop pages are laid out for (design v4: the
  /// overview, chain and group pages need at least this much room).
  static let minContentSize = NSSize(width: 1024, height: 700)

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.contentMinSize = MainFlutterWindow.minContentSize
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)
    NativeFiles.register(with: flutterViewController)
    NativeSystem.register(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}

/// Channel "open_dsp/files" (lib/app/show_files.dart, design v4 R5a):
/// "reveal" shows a file in Finder; show files dragged onto the window are
/// read here (the sandbox grants read access to a dropped file) and sent
/// to Dart as "dropped" with name + bytes. "dropEntered" / "dropExited"
/// let the start screen highlight the window.
enum NativeFiles {
  /// Show files are JSON of a few megabytes; larger files are not read.
  static let maxBytes = 32 << 20

  static func register(with controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "open_dsp/files", binaryMessenger: controller.engine.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "reveal":
        guard let path = call.arguments as? String else {
          result(false)
          return
        }
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: url.path) else {
          result(false)
          return
        }
        NSWorkspace.shared.activateFileViewerSelecting([url])
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    let drop = ShowFileDropView(frame: controller.view.bounds, channel: channel)
    drop.autoresizingMask = [.width, .height]
    controller.view.addSubview(drop)
  }
}

/// A transparent view over the Flutter view that only takes file drags.
/// Mouse and scroll events are not handled here and travel up the responder
/// chain to the Flutter view below.
final class ShowFileDropView: NSView {
  private let channel: FlutterMethodChannel

  init(frame: NSRect, channel: FlutterMethodChannel) {
    self.channel = channel
    super.init(frame: frame)
    registerForDraggedTypes([.fileURL])
  }

  required init?(coder: NSCoder) {
    return nil
  }

  private func fileURLs(_ info: NSDraggingInfo) -> [URL] {
    let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
    return info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: options)
      as? [URL] ?? []
  }

  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    if fileURLs(sender).isEmpty { return [] }
    channel.invokeMethod("dropEntered", arguments: nil)
    return .copy
  }

  override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
    return fileURLs(sender).isEmpty ? [] : .copy
  }

  override func draggingExited(_ sender: NSDraggingInfo?) {
    channel.invokeMethod("dropExited", arguments: nil)
  }

  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    var files: [[String: Any]] = []
    for url in fileURLs(sender) {
      let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
      if size > NativeFiles.maxBytes {
        files.append(["name": url.lastPathComponent, "tooLarge": true])
        continue
      }
      guard let data = try? Data(contentsOf: url) else { continue }
      files.append([
        "name": url.lastPathComponent,
        "bytes": FlutterStandardTypedData(bytes: data),
      ])
    }
    channel.invokeMethod("dropped", arguments: files)
    return !files.isEmpty
  }
}

/// Channel "open_dsp/system" (lib/app/host_system.dart, design v4 R11b):
/// "interfaces" lists the IPv4 connections that are up (system name,
/// name shown in System Settings, address, prefix length, kind), so the
/// app can broadcast on the network the user picked for the amps.
enum NativeSystem {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "open_dsp/system", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "interfaces":
        result(interfaces())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Display names and kinds by BSD name (en0 -> "Ethernet"/"WLAN").
  private static func displayNames() -> [String: (String, String)] {
    var out: [String: (String, String)] = [:]
    guard let all = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface] else { return out }
    for i in all {
      guard let bsd = SCNetworkInterfaceGetBSDName(i) as String? else { continue }
      let name = (SCNetworkInterfaceGetLocalizedDisplayName(i) as String?) ?? ""
      let type = (SCNetworkInterfaceGetInterfaceType(i) as String?) ?? ""
      let kind: String
      if type == (kSCNetworkInterfaceTypeIEEE80211 as String) {
        kind = "wifi"
      } else if type == (kSCNetworkInterfaceTypeEthernet as String) {
        kind = "ethernet"
      } else {
        kind = "other"
      }
      out[bsd] = (name, kind)
    }
    return out
  }

  static func interfaces() -> [[String: Any]] {
    let names = displayNames()
    return NativeInterfaces.list().map { i in
      let shown = names[i.id]
      return [
        "id": i.id,
        "name": shown?.0 ?? "",
        "address": i.address,
        "prefix": i.prefix,
        "kind": shown?.1 ?? "other",
      ]
    }
  }
}

/// IPv4 addresses and prefix lengths from getifaddrs (macOS and iPadOS).
enum NativeInterfaces {
  struct Entry {
    let id: String
    let address: String
    let prefix: Int
  }

  static func list() -> [Entry] {
    var out: [Entry] = []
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
      out.append(
        Entry(
          id: String(cString: p.pointee.ifa_name), address: String(cString: buf),
          prefix: m.nonzeroBitCount))
    }
    return out
  }
}
