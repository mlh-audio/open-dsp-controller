import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Font families bundled with the app (SIL OFL 1.1). Inter for text and
/// numbers (tabular figures), Inter Display for large values and titles
/// from 20 pt.
const String uiFont = 'Inter';
const String displayFont = 'InterDisplay';

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// Type scale (design v4): like a system tool. Inter regular, medium for
/// values, semibold only for titles and names; no upper-case labels. Three
/// text levels come from the colour tokens (text1, text2, text3).
abstract final class AppText {
  /// Large values (inspector level, faders).
  static const TextStyle displayValue = TextStyle(
    fontFamily: displayFont,
    fontSize: 24,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.3,
    height: 1.1,
    fontFeatures: _tabular,
  );

  /// Start screen and large page titles.
  static const TextStyle displayTitle = TextStyle(
    fontFamily: displayFont,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );

  /// Window and screen titles.
  static const TextStyle screenTitle = TextStyle(
    fontFamily: uiFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  /// Section titles.
  static const TextStyle cardHeader = TextStyle(
    fontFamily: uiFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  /// Numbers: Inter medium with tabular figures, so live values do not
  /// jitter. Units next to them in text2.
  static const TextStyle value = TextStyle(
    fontFamily: uiFont,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );

  /// Meta text, column headers, axes.
  static const TextStyle label = TextStyle(fontFamily: uiFont, fontSize: 12);

  /// Body text, tables, controls.
  static const TextStyle body = TextStyle(fontFamily: uiFont, fontSize: 13);

  /// Section labels: semibold in normal case (no letter spacing). The only
  /// text under 12.
  static const TextStyle sectionLabel = TextStyle(
    fontFamily: uiFont,
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
  );
}

const WidgetStatePropertyAll<OutlinedBorder> _controlShape = WidgetStatePropertyAll(
  RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadii.control))),
);

/// Controls are 32 pt high (dense, like a desktop tool); the tap target
/// stays at least 44 pt (materialTapTargetSize.padded).
const WidgetStatePropertyAll<Size> _controlSize = WidgetStatePropertyAll(Size(0, 32));
const WidgetStatePropertyAll<EdgeInsetsGeometry> _controlPadding = WidgetStatePropertyAll(
  EdgeInsets.symmetric(horizontal: AppSpace.m),
);

const TextStyle _buttonText = TextStyle(
  fontFamily: uiFont,
  fontSize: 13,
  fontWeight: FontWeight.w500,
);

/// Accent outline on keyboard focus, none otherwise.
WidgetStateProperty<BorderSide?> _focusSide(AppTokens t) => WidgetStateProperty.resolveWith(
  (s) =>
      s.contains(WidgetState.focused) ? BorderSide(color: t.accent, width: 1.5) : BorderSide.none,
);

/// Builds the Material theme from the colour tokens. Dark is the default.
ThemeData buildAppTheme(Brightness brightness) {
  final t = brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.accent,
    onPrimary: t.onAccent,
    secondary: t.group,
    onSecondary: t.bgCanvas,
    // Selected chips and segments: selection is the accent's job; without
    // this Material falls back to the group colour.
    secondaryContainer: t.accent,
    onSecondaryContainer: t.onAccent,
    error: t.error,
    onError: t.bgCanvas,
    surface: t.bgSurface,
    onSurface: t.textPrimary,
    onSurfaceVariant: t.textSecondary,
    surfaceContainerHighest: t.bgControl,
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
      titleTextStyle: AppText.screenTitle.copyWith(fontSize: 15, color: t.textPrimary),
      contentTextStyle: AppText.body.copyWith(color: t.textSecondary, height: 1.4),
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
      selectedColor: t.bgSelected,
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
          (s) => s.contains(WidgetState.selected) ? t.bgSelected : t.bgControl,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.textPrimary : t.textSecondary,
        ),
        textStyle: const WidgetStatePropertyAll(AppText.label),
      ),
    ),
    // Buttons (design v4 sheet ds2): one filled accent button per view for
    // the main action, neutral control buttons for the rest, text links in
    // the accent. Focus shows an accent outline.
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: _controlShape,
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? t.bgControl : t.accent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? t.textTertiary : t.onAccent,
        ),
        side: _focusSide(t),
        textStyle: const WidgetStatePropertyAll(_buttonText),
        minimumSize: _controlSize,
        padding: _controlPadding,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: _controlShape,
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? t.bgControl.withValues(alpha: 0.5)
              : s.contains(WidgetState.hovered) || s.contains(WidgetState.pressed)
              ? t.bgSelected
              : t.bgControl,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? t.textTertiary : t.textPrimary,
        ),
        side: _focusSide(t),
        textStyle: const WidgetStatePropertyAll(_buttonText),
        minimumSize: _controlSize,
        padding: _controlPadding,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        shape: _controlShape,
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? t.textTertiary : t.accent,
        ),
        side: _focusSide(t),
        textStyle: const WidgetStatePropertyAll(_buttonText),
        minimumSize: _controlSize,
        padding: _controlPadding,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.accent : t.bgControl,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.accent : t.borderHairline,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.accent : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(t.onAccent),
      side: BorderSide(color: t.borderStrong),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
    ),
    // Faders and sliders: neutral fill, white knob (sheet ds2); the accent
    // stays for selection.
    sliderTheme: SliderThemeData(
      activeTrackColor: t.textSecondary,
      inactiveTrackColor: t.bgControl,
      thumbColor: Colors.white,
      overlayColor: t.accent.withValues(alpha: 0.12),
      trackHeight: 4,
    ),
    dividerTheme: DividerThemeData(color: t.borderHairline, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: t.bgToolbar,
      foregroundColor: t.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: AppText.screenTitle.copyWith(color: t.textPrimary),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.bgBase,
      indicatorColor: t.bgSelected,
      selectedIconTheme: IconThemeData(color: t.textPrimary),
      unselectedIconTheme: IconThemeData(color: t.textSecondary),
      selectedLabelTextStyle: AppText.label.copyWith(color: t.textPrimary),
      unselectedLabelTextStyle: AppText.label.copyWith(color: t.textSecondary),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.bgToolbar,
      indicatorColor: t.bgSelected,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: t.bgWell,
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
    // Focus is the accent's job.
    focusColor: t.accent.withValues(alpha: 0.24),
  );
}
