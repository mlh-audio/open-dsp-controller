import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Font families bundled with the app (SIL OFL 1.1). Inter for text and
/// numbers (tabular figures), Inter Display from 20 pt (addendum 9).
const String uiFont = 'Inter';
const String displayFont = 'InterDisplay';

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Text styles of the type scale (spec 11.3, addendum 9). Three text levels
/// come from the colour tokens (primary, secondary, tertiary).
abstract final class AppText {
  /// Large values (inspector level).
  static const TextStyle displayValue = TextStyle(
    fontFamily: displayFont,
    fontSize: 34,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
    height: 1.1,
    fontFeatures: _tabular,
  );

  /// Inspector and page titles.
  static const TextStyle displayTitle = TextStyle(
    fontFamily: displayFont,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
  );

  static const TextStyle screenTitle = TextStyle(
    fontFamily: uiFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );
  static const TextStyle cardHeader = TextStyle(
    fontFamily: uiFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  /// Numbers: Inter with tabular figures, so live values do not jitter.
  static const TextStyle value = TextStyle(
    fontFamily: uiFont,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );
  static const TextStyle label = TextStyle(fontFamily: uiFont, fontSize: 12);
  static const TextStyle body = TextStyle(fontFamily: uiFont, fontSize: 13);

  /// Section labels and column headers: small capitals with letter spacing
  /// (callers pass upper-case text). The only text under 12.
  static const TextStyle sectionLabel = TextStyle(
    fontFamily: uiFont,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
  );
}

/// Builds the Material theme from the colour tokens. Dark is the default.
ThemeData buildAppTheme(Brightness brightness) {
  final t = brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.accent,
    onPrimary: t.onAccent,
    secondary: t.group,
    onSecondary: t.bgCanvas,
    // Selected chips and segments: selection is the accent's job (11.1);
    // without this Material falls back to the group colour.
    secondaryContainer: t.accent,
    onSecondaryContainer: t.onAccent,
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
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: t.borderHairline),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.bgElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.dialog),
        side: BorderSide(color: t.borderHairline),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.bgElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.tile),
        side: BorderSide(color: t.borderHairline),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: t.bgElevated,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: t.borderHairline),
      ),
      textStyle: AppText.label.copyWith(color: t.textPrimary),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.bgElevated,
      contentTextStyle: AppText.body.copyWith(color: t.textPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.tile),
        side: BorderSide(color: t.borderHairline),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.bgSurface,
      selectedColor: t.bgElevated,
      side: BorderSide(color: t.borderHairline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
      labelStyle: AppText.body.copyWith(color: t.textPrimary),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        side: WidgetStatePropertyAll(BorderSide(color: t.borderHairline)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.bgElevated : t.bgSurface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.textPrimary : t.textSecondary,
        ),
        textStyle: const WidgetStatePropertyAll(AppText.label),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: t.accent,
      inactiveTrackColor: t.borderHairline,
      thumbColor: t.textPrimary,
      overlayColor: t.accent.withValues(alpha: 0.12),
      trackHeight: 4,
    ),
    dividerTheme: DividerThemeData(color: t.borderHairline, thickness: 1, space: 1),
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
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: BorderSide(color: t.borderStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: BorderSide(color: t.borderHairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: BorderSide(color: t.accent, width: 1.5),
      ),
    ),
    focusColor: t.borderStrong.withValues(alpha: 0.3),
  );
}
