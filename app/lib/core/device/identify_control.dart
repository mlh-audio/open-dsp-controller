import 'dart:async';

import '../platform/device_info.dart';
import '../platform/platform_adapter.dart';

/// Identify ("wink") with an app-side time limit.
///
/// The newer-platform emulator showed no timeout in the firmware (a front
/// panel action ends it), so the app turns identify off again after
/// [autoOff]. Every change is verified by reading the state back (see
/// [PlatformAdapter.setIdentify]).
class IdentifyControl {
  IdentifyControl(this.adapter, {this.autoOff = const Duration(seconds: 30), this.onAutoOff});

  final PlatformAdapter adapter;

  /// Called with the result of the automatic turn-off.
  final void Function(DeviceValueResult<bool> result)? onAutoOff;

  /// Placeholder chosen by this project.
  final Duration autoOff;

  Timer? _timer;

  /// True while this control has identify on and the timer runs.
  bool get active => _timer != null;

  /// Turns identify on and starts the auto-off timer (restarts it if it was
  /// running).
  Future<DeviceValueResult<bool>> start() async {
    final r = await adapter.setIdentify(true);
    _timer?.cancel();
    _timer = r.verified
        ? Timer(autoOff, () async {
            final off = await stop();
            onAutoOff?.call(off);
          })
        : null;
    return r;
  }

  /// Turns identify off.
  Future<DeviceValueResult<bool>> stop() {
    _timer?.cancel();
    _timer = null;
    return adapter.setIdentify(false);
  }

  /// Stops the timer without sending anything.
  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
