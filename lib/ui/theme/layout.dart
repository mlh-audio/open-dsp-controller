import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Touch layout (iPad, design v4 F13): controls the finger uses get 44 pt
/// targets, for example the problem counter in the top bar. Desktop keeps
/// the denser pointer layout.
///
/// The app decides from the platform; tests and goldens can force it with
/// [TouchLayout] above the app.
class TouchLayout extends InheritedWidget {
  const TouchLayout({super.key, required this.touch, required super.child});

  final bool touch;

  /// True on iPad or when a [TouchLayout] above says so. (Android is not a
  /// target, and widget tests run as Android: they stay desktop.)
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TouchLayout>()?.touch ?? platformIsTouch;

  static bool get platformIsTouch => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  bool updateShouldNotify(TouchLayout old) => old.touch != touch;
}
