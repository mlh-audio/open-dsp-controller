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
