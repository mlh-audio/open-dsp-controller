import 'dart:async';

import 'package:flutter/foundation.dart';

import 'app_controller.dart';

/// Catches every error nothing else caught (F1b): framework errors (build,
/// layout, paint) and uncaught async errors. Each one is logged with
/// [ProblemCode.appUnexpected] and listed until the user clears it; the
/// app keeps running and the amps keep their settings.
///
/// The report runs in a microtask, so an error during a frame does not
/// change widget state while that frame is still being built.
void installErrorHandlers(AppController controller) {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    // Keeps the console output in debug runs.
    previous?.call(details);
    scheduleMicrotask(() => controller.reportUnexpected(details.exception, details.stack));
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    scheduleMicrotask(() => controller.reportUnexpected(error, stack));
    return true;
  };
}
