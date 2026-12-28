#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <memory>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // Channel "open_dsp/files": "reveal" (show a file in Explorer) and
  // "dropped" (show files dragged onto the window), see
  // lib/app/show_files.dart.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> files_channel_;

  // Channel "open_dsp/system": "interfaces" (IPv4 connections with prefix
  // length) and "toggleFullScreen", see lib/app/host_system.dart.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> system_channel_;

  // Full screen on and off (F11): borderless over the whole monitor, back
  // to the window as it was before.
  void ToggleFullScreen();
  bool full_screen_ = false;
  LONG_PTR windowed_style_ = 0;
  WINDOWPLACEMENT windowed_placement_ = {sizeof(WINDOWPLACEMENT)};

  // Sends the paths of files dropped onto the window to Dart.
  void OnDropFiles(HDROP drop);
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
