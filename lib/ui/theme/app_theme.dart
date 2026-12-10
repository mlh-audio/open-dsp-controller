import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Font families bundled with the app (section 11.3, both SIL OFL 1.1).
const String uiFont = 'Inter';
const String monoFont = 'JetBrainsMono';

/// Text styles of the type scale (section 11.3).
abstract final class AppText {
  static const TextStyle screenTitle = TextStyle(
    fontFamily: uiFont,
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle cardHeader = TextStyle(
    fontFamily: uiFont,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle value = TextStyle(
    fontFamily: monoFont,
    fontSize: 13,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const TextStyle label = TextStyle(fontFamily: uiFont, fontSize: 12);
  static const TextStyle body = TextStyle(fontFamily: uiFont, fontSize: 13);

  /// The only text under 12 (section 11.3).
  static const TextStyle sectionLabel = TextStyle(
    fontFamily: uiFont,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );
}

/// Builds the Material theme from the colour tokens. Dark is the default.
ThemeData buildAppTheme(Brightness brightness) {
  final t = brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.accent,
    onPrimary: t.bgCanvas,
    secondary: t.group,
    onSecondary: t.bgCanvas,
    // Selected chips and segments: selection is the accent's job (11.1);
    // without this Material falls back to the group colour.
    secondaryContainer: t.accent,
    onSecondaryContainer: t.bgCanvas,
    error: t.error,
    onError: t.bgCanvas,
    surface: t.bgSurface,
    onSurface: t.textPrimary,
    onSurfaceVariant: t.textSecondary,
    surfaceContainerHighest: t.bgElevated,
    surfaceContainerHigh: t.bgElevated,
    surfaceContainer: t.bgSurface,
    surfaceContainerLow: t.bgSurface,
    surfaceContainerLowest: t.bgCanvas,
    outline: t.borderStrong,
    outlineVariant: t.borderHairline,
  );
  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: uiFont,
    scaffoldBackgroundColor: t.bgCanvas,
    canvasColor: t.bgCanvas,
    dividerColor: t.borderHairline,
    extensions: [t],
    visualDensity: VisualDensity.standard,
    // Touch targets of at least 44 pt everywhere (section 12).
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: uiFont,
      bodyColor: t.textPrimary,
      displayColor: t.textPrimary,
    ),
    cardTheme: CardThemeData(
      color: t.bgSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: t.borderHairline),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: t.bgSurface,
      foregroundColor: t.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: AppText.screenTitle.copyWith(color: t.textPrimary),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.bgSurface,
      indicatorColor: t.bgElevated,
      selectedIconTheme: IconThemeData(color: t.accent),
      unselectedIconTheme: IconThemeData(color: t.textSecondary),
      selectedLabelTextStyle: AppText.label.copyWith(color: t.textPrimary),
      unselectedLabelTextStyle: AppText.label.copyWith(color: t.textSecondary),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.bgSurface,
      indicatorColor: t.bgElevated,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      border: OutlineInputBorder(borderSide: BorderSide(color: t.borderStrong)),
      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: t.borderHairline)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: t.borderStrong, width: 2)),
    ),
    focusColor: t.borderStrong.withValues(alpha: 0.3),
  );
}
