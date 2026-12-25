// winsock2 must come before windows.h (pulled in by flutter_window.h);
// iphlpapi gives the adapter list for "open_dsp/system".
#include <winsock2.h>
#include <ws2tcpip.h>
#include <iphlpapi.h>

#include "flutter_window.h"

#include <flutter/standard_method_codec.h>
#include <shellapi.h>
#include <shlobj.h>

#include <optional>
#include <string>
#include <vector>

#include "flutter/generated_plugin_registrant.h"
#include "utils.h"

namespace {

// UTF-8 (Dart strings) to UTF-16 (Win32 paths).
std::wstring Utf16FromUtf8(const std::string& utf8) {
  if (utf8.empty()) {
    return std::wstring();
  }
  int length = ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, utf8.data(),
                                     static_cast<int>(utf8.size()), nullptr, 0);
  if (length <= 0) {
    return std::wstring();
  }
  std::wstring utf16(length, L'\0');
  ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, utf8.data(),
                        static_cast<int>(utf8.size()), utf16.data(), length);
  return utf16;
}

// Opens an Explorer window on the folder of |path| with the file selected.
bool RevealInExplorer(const std::string& path) {
  std::wstring wide = Utf16FromUtf8(path);
  if (wide.empty() || ::GetFileAttributesW(wide.c_str()) == INVALID_FILE_ATTRIBUTES) {
    return false;
  }
  PIDLIST_ABSOLUTE item = ::ILCreateFromPathW(wide.c_str());
  if (item == nullptr) {
    return false;
  }
  HRESULT result = ::SHOpenFolderAndSelectItems(item, 0, nullptr, 0);
  ::ILFree(item);
  return SUCCEEDED(result);
}

// The IPv4 connections that are up (channel "open_dsp/system",
// "interfaces"; lib/app/host_system.dart): adapter name, the name shown in
// Windows ("Ethernet", "WLAN"), address, prefix length, kind.
flutter::EncodableList NetworkInterfaces() {
  flutter::EncodableList out;
  ULONG size = 16 * 1024;
  std::vector<unsigned char> buffer;
  ULONG status = ERROR_BUFFER_OVERFLOW;
  for (int attempt = 0; attempt < 3 && status == ERROR_BUFFER_OVERFLOW; attempt++) {
    buffer.resize(size);
    status = ::GetAdaptersAddresses(
        AF_INET, GAA_FLAG_SKIP_ANYCAST | GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER,
        nullptr, reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data()), &size);
  }
  if (status != NO_ERROR) {
    return out;
  }
  for (auto* a = reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data()); a != nullptr;
       a = a->Next) {
    if (a->OperStatus != IfOperStatusUp || a->IfType == IF_TYPE_SOFTWARE_LOOPBACK) {
      continue;
    }
    const char* kind = a->IfType == IF_TYPE_IEEE80211      ? "wifi"
                       : a->IfType == IF_TYPE_ETHERNET_CSMACD ? "ethernet"
                                                              : "other";
    const std::string name = a->FriendlyName ? Utf8FromUtf16(a->FriendlyName) : std::string();
    for (auto* u = a->FirstUnicastAddress; u != nullptr; u = u->Next) {
      if (u->Address.lpSockaddr == nullptr || u->Address.lpSockaddr->sa_family != AF_INET) {
        continue;
      }
      char text[INET_ADDRSTRLEN] = {0};
      auto* in = reinterpret_cast<sockaddr_in*>(u->Address.lpSockaddr);
      if (::inet_ntop(AF_INET, &in->sin_addr, text, sizeof(text)) == nullptr) {
        continue;
      }
      out.push_back(flutter::EncodableValue(flutter::EncodableMap{
          {flutter::EncodableValue("id"), flutter::EncodableValue(std::string(a->AdapterName))},
          {flutter::EncodableValue("name"), flutter::EncodableValue(name)},
          {flutter::EncodableValue("address"), flutter::EncodableValue(std::string(text))},
          {flutter::EncodableValue("prefix"),
           flutter::EncodableValue(static_cast<int32_t>(u->OnLinkPrefixLength))},
          {flutter::EncodableValue("kind"), flutter::EncodableValue(std::string(kind))},
      }));
    }
  }
  return out;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  files_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "open_dsp/files",
      &flutter::StandardMethodCodec::GetInstance());
  files_channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "reveal") {
          const auto* path = std::get_if<std::string>(call.arguments());
          result->Success(flutter::EncodableValue(path != nullptr && RevealInExplorer(*path)));
          return;
        }
        result->NotImplemented();
      });
  system_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "open_dsp/system",
      &flutter::StandardMethodCodec::GetInstance());
  system_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "interfaces") {
          result->Success(flutter::EncodableValue(NetworkInterfaces()));
          return;
        }
        if (call.method_name() == "toggleFullScreen") {
          ToggleFullScreen();
          result->Success();
          return;
        }
        result->NotImplemented();
      });
  // Files dropped anywhere on the window (also over the Flutter view, a
  // child window) arrive as WM_DROPFILES here.
  ::DragAcceptFiles(GetHandle(), TRUE);

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::ToggleFullScreen() {
  HWND window = GetHandle();
  if (window == nullptr) {
    return;
  }
  if (full_screen_) {
    full_screen_ = false;
    ::SetWindowLongPtr(window, GWL_STYLE, windowed_style_);
    ::SetWindowPlacement(window, &windowed_placement_);
    ::SetWindowPos(window, nullptr, 0, 0, 0, 0,
                   SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_FRAMECHANGED);
    return;
  }
  MONITORINFO monitor = {sizeof(MONITORINFO)};
  if (!::GetWindowPlacement(window, &windowed_placement_) ||
      !::GetMonitorInfo(::MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &monitor)) {
    return;
  }
  full_screen_ = true;
  windowed_style_ = ::GetWindowLongPtr(window, GWL_STYLE);
  ::SetWindowLongPtr(window, GWL_STYLE, windowed_style_ & ~WS_OVERLAPPEDWINDOW);
  ::SetWindowPos(window, HWND_TOP, monitor.rcMonitor.left, monitor.rcMonitor.top,
                 monitor.rcMonitor.right - monitor.rcMonitor.left,
                 monitor.rcMonitor.bottom - monitor.rcMonitor.top,
                 SWP_NOOWNERZORDER | SWP_FRAMECHANGED);
}

void FlutterWindow::OnDropFiles(HDROP drop) {
  flutter::EncodableList files;
  const UINT count = ::DragQueryFileW(drop, 0xFFFFFFFF, nullptr, 0);
  for (UINT i = 0; i < count; i++) {
    const UINT length = ::DragQueryFileW(drop, i, nullptr, 0);
    std::wstring path(length + 1, L'\0');
    ::DragQueryFileW(drop, i, path.data(), length + 1);
    path.resize(length);
    const std::string utf8 = Utf8FromUtf16(path.c_str());
    if (utf8.empty()) {
      continue;
    }
    const size_t slash = utf8.find_last_of("\\/");
    const std::string name = slash == std::string::npos ? utf8 : utf8.substr(slash + 1);
    files.push_back(flutter::EncodableValue(flutter::EncodableMap{
        {flutter::EncodableValue("name"), flutter::EncodableValue(name)},
        {flutter::EncodableValue("path"), flutter::EncodableValue(utf8)},
    }));
  }
  ::DragFinish(drop);
  if (files_channel_ && !files.empty()) {
    files_channel_->InvokeMethod(
        "dropped", std::make_unique<flutter::EncodableValue>(std::move(files)));
  }
}

void FlutterWindow::OnDestroy() {
  files_channel_ = nullptr;
  system_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
    case WM_DROPFILES:
      OnDropFiles(reinterpret_cast<HDROP>(wparam));
      return 0;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
