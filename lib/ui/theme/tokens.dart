import 'package:material_ui/material_ui.dart';

/// Colour tokens v4 (design v4, `design-v4/DECISIONS.md` global rules and
/// design system sheet ds1). Neutral greys carry the surface; colour only
/// carries meaning: one steel-blue accent (selection, focus, switches on,
/// the main curve), status colours always together with a glyph and text.
/// Widgets read colours only from here, never from literals.
///
/// Layers: [bgCanvas] (work area) → [bgBase] (sidebar, inspector) /
/// [bgToolbar] (top and status bar) → [bgSurface] (panels, amp headers) →
/// [bgElevated] (dialogs, menus, popovers). [bgControl] fills buttons and
/// segments, [bgSelected] marks the selected navigation entry, [bgWell] sits
/// behind fields, graphs and meters.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.bgCanvas,
    required this.bgBase,
    required this.bgToolbar,
    required this.bgSurface,
    required this.bgSurfaceTop,
    required this.bgElevated,
    required this.bgControl,
    required this.bgSelected,
    required this.bgWell,
    required this.borderHairline,
    required this.borderStrong,
    required this.edge,
    required this.highlight,
    required this.shadow,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.onAccent,
    required this.group,
    required this.crossover,
    required this.ok,
    required this.deviating,
    required this.error,
    required this.mute,
    required this.unverified,
    required this.hint,
    required this.demoFrame,
    required this.offlineFrame,
  });

  /// Work area background (`canvas`).
  final Color bgCanvas;

  /// Sidebar and inspector (`sidebar`).
  final Color bgBase;

  /// Top bar and status bar (`toolbar`).
  final Color bgToolbar;

  /// Panels, amp headers, groups (`surface`).
  final Color bgSurface;

  /// Top of the old card gradient. v4 has no gradients: equal to
  /// [bgSurface] (the field goes away with the flat panels of R2).
  final Color bgSurfaceTop;

  /// Dialogs, menus, popovers.
  final Color bgElevated;

  /// Buttons and segments (`control`).
  final Color bgControl;

  /// Selected navigation entry (`selection`); neutral, not the accent.
  final Color bgSelected;

  /// Behind input fields, graphs and meters (`well`).
  final Color bgWell;

  /// Separators: white (dark) or black (light) at 9–10 %.
  final Color borderHairline;

  /// Input outlines and strong borders.
  final Color borderStrong;

  /// Edge between sidebar, centre and inspector.
  final Color edge;

  /// Light edge on top of cards. v4: none (transparent).
  final Color highlight;

  /// Card shadow. v4: no card shadows (transparent); dialogs and menus keep
  /// their own elevation.
  final Color shadow;

  /// Text levels (`text1` / `text2` / `text3`), each at least 4.5:1 on
  /// canvas, sidebar, toolbar, surface and dialogs.
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  final Color accent;

  /// Text and icons on an [accent] fill (at least 4.5:1).
  final Color onAccent;

  /// Groups have no colour of their own in v4 (neutral label): text2.
  final Color group;
  final Color crossover;
  final Color ok;

  /// `warn`: deviating, warning, limiter acting.
  final Color deviating;
  final Color error;

  /// Filled M of an active mute: the only red area in normal operation.
  final Color mute;
  final Color unverified;

  /// Hints carry no hue in v4 (info glyph + text2).
  final Color hint;

  /// Frame colour of the demo show (until the DEMO tag of R4 replaces it).
  final Color demoFrame;

  /// Frame colour of an offline show: neutral.
  final Color offlineFrame;

  /// Stale or offline values: [textSecondary] at 60 % (plus a hatch).
  Color get offline => textSecondary.withValues(alpha: 0.6);

  /// Fill of a selected row or block: the accent at 20 % (dark) / 15 %
  /// (light).
  Color get selectedFill =>
      accent.withValues(alpha: bgCanvas.computeLuminance() < 0.5 ? 0.20 : 0.15);

  static const AppTokens dark = AppTokens(
    bgCanvas: Color(0xFF1C1C1E),
    bgBase: Color(0xFF232325),
    bgToolbar: Color(0xFF28282B),
    bgSurface: Color(0xFF242426),
    bgSurfaceTop: Color(0xFF242426),
    bgElevated: Color(0xFF2C2C2F),
    bgControl: Color(0xFF353538),
    bgSelected: Color(0xFF3A3A3E),
    bgWell: Color(0xFF161618),
    borderHairline: Color(0x17FFFFFF),
    borderStrong: Color(0xFF5C5C61),
    edge: Color(0xFF0E0E10),
    highlight: Color(0x00FFFFFF),
    shadow: Color(0x00000000),
    textPrimary: Color(0xFFE8E8EA),
    textSecondary: Color(0xFFA3A3A9),
    // Sheet value #8E8E94 (and the older #828C9B) stay under 4.5:1 on the
    // toolbar and dialog layers; lightened to keep the rule on every layer.
    textTertiary: Color(0xFF949499),
    accent: Color(0xFF5A93E0),
    // White on the dark-mode accent reaches only 3.1:1; dark text 5.4:1.
    onAccent: Color(0xFF1C1C1E),
    group: Color(0xFFA3A3A9),
    crossover: Color(0xFFC7C7CC),
    ok: Color(0xFF41B36A),
    deviating: Color(0xFFE2A23B),
    error: Color(0xFFE5554D),
    mute: Color(0xFFC9463F),
    unverified: Color(0xFF9F92DA),
    hint: Color(0xFFA3A3A9),
    demoFrame: Color(0xFFE2A23B),
    offlineFrame: Color(0xFFA3A3A9),
  );

  static const AppTokens light = AppTokens(
    bgCanvas: Color(0xFFF6F6F7),
    bgBase: Color(0xFFECECEE),
    bgToolbar: Color(0xFFF1F1F3),
    bgSurface: Color(0xFFFFFFFF),
    bgSurfaceTop: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFFFFFFF),
    bgControl: Color(0xFFE3E3E6),
    bgSelected: Color(0xFFDCDCE0),
    bgWell: Color(0xFFFBFBFC),
    borderHairline: Color(0x1A000000),
    borderStrong: Color(0xFF8E8E93),
    edge: Color(0xFFD2D2D6),
    highlight: Color(0x00FFFFFF),
    shadow: Color(0x00000000),
    textPrimary: Color(0xFF1D1D1F),
    textSecondary: Color(0xFF5B5B61),
    // Sheet value #6C6C72 reaches only 4.4:1 on the sidebar; darkened.
    textTertiary: Color(0xFF6A6A70),
    accent: Color(0xFF2E6BC6),
    onAccent: Color(0xFFFFFFFF),
    group: Color(0xFF5B5B61),
    crossover: Color(0xFF48484D),
    ok: Color(0xFF248A47),
    deviating: Color(0xFFB86A0B),
    error: Color(0xFFC8322B),
    mute: Color(0xFFC8322B),
    unverified: Color(0xFF6B5BC0),
    hint: Color(0xFF5B5B61),
    demoFrame: Color(0xFFB86A0B),
    offlineFrame: Color(0xFF5B5B61),
  );

  static AppTokens of(BuildContext context) => Theme.of(context).extension<AppTokens>()!;

  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(AppTokens? other, double t) => t < 0.5 || other == null ? this : other;
}

/// Spacing grid (4 pt raster): 4 / 8 / 12 / 16 / 20 / 24 pt.
abstract final class AppSpace {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 20;
  static const double xxl = 24;

  /// Table row height on desktop and on touch screens (iPad: 44 pt touch
  /// targets).
  static const double rowDesktop = 28;
  static const double rowTouch = 44;
}

/// Corner radii (design v4): fields and buttons 5, popovers and groups 6,
/// panels 8, dialogs 10.
abstract final class AppRadii {
  static const double control = 5;
  static const double tile = 6;
  static const double card = 8;
  static const double dialog = 10;
}

/// Motion (addendum 9): spring-like curve, 200–300 ms; none when the
/// platform asks to reduce motion. Meters are never animated.
abstract final class AppMotion {
  static const Duration short = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 260);
  static const Curve curve = Curves.easeOutCubic;

  static Duration of(BuildContext context, [Duration d = medium]) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;
}
