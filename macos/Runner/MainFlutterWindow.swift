import Cocoa
import FlutterMacOS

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
