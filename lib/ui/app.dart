import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../app/settings.dart';
import 'app_shell.dart';
import 'l10n_ext.dart';
import 'screens/about_screen.dart';
import 'theme/app_theme.dart';
import 'theme/layout.dart';

/// Root widget. Everything it shows comes from [controller] (injected, so
/// tests drive the app through the demo fleet or fakes).
class OpenDspApp extends StatelessWidget {
  OpenDspApp({super.key, required this.controller, bool? nativeMenu, this.touch})
    : nativeMenu = nativeMenu ?? (!kIsWeb && Platform.isMacOS);

  final AppController controller;

  /// macOS menu bar with About and Settings (section 13).
  final bool nativeMenu;

  /// Forces the touch layout on or off (goldens of the iPad size); null
  /// decides from the platform ([TouchLayout]).
  final bool? touch;

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  static final GlobalKey<AppShellState> shellKey = GlobalKey<AppShellState>();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.settings;
        return MaterialApp(
          navigatorKey: navigatorKey,
          onGenerateTitle: (context) => context.l10n.appTitle,
          debugShowCheckedModeBanner: false,
          theme: _lightTheme,
          darkTheme: _darkTheme,
          themeMode: switch (s.theme) {
            AppThemeChoice.dark => ThemeMode.dark,
            AppThemeChoice.light => ThemeMode.light,
            AppThemeChoice.system => ThemeMode.system,
          },
          locale: switch (s.language) {
            AppLanguage.system => null,
            AppLanguage.english => const Locale('en'),
            AppLanguage.german => const Locale('de'),
          },
          // App strings plus Material, Cupertino and widget localisations.
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) {
            var c = child!;
            if (touch != null) c = TouchLayout(touch: touch!, child: c);
            return nativeMenu ? _MacMenu(child: c) : c;
          },
          home: AppShell(key: shellKey, controller: controller),
        );
      },
    );
  }
}

/// Built once: a theme that is not identical on every rebuild would make
/// MaterialApp animate between two equal themes after each notification.
final ThemeData _lightTheme = buildAppTheme(Brightness.light);
final ThemeData _darkTheme = buildAppTheme(Brightness.dark);

class _MacMenu extends StatelessWidget {
  const _MacMenu({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: l10n.appTitle,
          menus: [
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: l10n.about,
                  onSelected: () {
                    final ctx = OpenDspApp.navigatorKey.currentContext;
                    if (ctx != null) AboutScreen.open(ctx);
                  },
                ),
                PlatformMenuItem(
                  label: l10n.navSettings,
                  shortcut: const SingleActivator(LogicalKeyboardKey.comma, meta: true),
                  onSelected: () => OpenDspApp.shellKey.currentState?.go(ShellDestination.settings),
                ),
              ],
            ),
            if (PlatformProvidedMenuItem.hasMenu(PlatformProvidedMenuItemType.quit))
              const PlatformProvidedMenuItem(type: PlatformProvidedMenuItemType.quit),
          ],
        ),
      ],
      child: child,
    );
  }
}
