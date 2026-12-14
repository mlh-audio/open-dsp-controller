import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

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

/// Gives the buttons below 44 pt height on touch (iPad); on the desktop it
/// changes nothing. Used by screens that already follow the touch layout
/// (start screen, empty overview) until all screens do.
class TouchButtons extends StatelessWidget {
  const TouchButtons({super.key, required this.child});

  final Widget child;

  static const _style = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(44, 44)),
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16)),
  );

  @override
  Widget build(BuildContext context) {
    if (!TouchLayout.of(context)) return child;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: _style.merge(theme.filledButtonTheme.style),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: _style.merge(theme.outlinedButtonTheme.style),
        ),
        textButtonTheme: TextButtonThemeData(style: _style.merge(theme.textButtonTheme.style)),
      ),
      child: child,
    );
  }
}
