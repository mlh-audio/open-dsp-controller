import 'package:material_ui/material_ui.dart';

/// Colour tokens v2 (design addendum section 9; meanings of UI spec 11.1
/// unchanged). Each hue has one meaning; widgets read colours only from
/// here, never from literals.
///
/// Layers: [bgCanvas] (work area) → [bgBase] (sidebar, inspector) →
/// [bgSurface] (cards, with a gradient from [bgSurfaceTop]) → [bgElevated]
/// (selected elements, fader cap, floating).
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.bgCanvas,
    required this.bgBase,
    required this.bgSurface,
    required this.bgSurfaceTop,
    required this.bgElevated,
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
    required this.unverified,
    required this.hint,
    required this.demoFrame,
    required this.offlineFrame,
  });

  /// Work area background (`canvas`).
  final Color bgCanvas;

  /// Sidebar and inspector (`base`).
  final Color bgBase;

  /// Cards (`surface`), bottom of their gradient.
  final Color bgSurface;

  /// Top of the card gradient.
  final Color bgSurfaceTop;

  /// Selected elements, fader cap, menus (`raised`).
  final Color bgElevated;

  /// Hairlines: white (dark) or black (light) at 5–8 % instead of grey
  /// borders.
  final Color borderHairline;

  /// Focus ring and input outlines.
  final Color borderStrong;

  /// Dark edge between sidebar, centre and inspector.
  final Color edge;

  /// 1 pt highlight on the top edge of cards.
  final Color highlight;

  /// Soft card shadow.
  final Color shadow;

  /// Text levels (`text` / `text2` / `text3`).
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  final Color accent;

  /// Text and icons on an [accent] fill.
  final Color onAccent;
  final Color group;
  final Color crossover;
  final Color ok;

  /// `warn` in the addendum: deviating, warning, clip.
  final Color deviating;
  final Color error;
  final Color unverified;
  final Color hint;

  /// Frame colour of the demo show (section 3.1).
  final Color demoFrame;

  /// Frame colour of an offline show: neutral.
  final Color offlineFrame;

  /// Stale or offline values: [textSecondary] at 60 % (plus a hatch).
  Color get offline => textSecondary.withValues(alpha: 0.6);

  /// Fill of a selected row or block: the accent, very light.
  Color get selectedFill => accent.withValues(alpha: 0.10);

  static const AppTokens dark = AppTokens(
    bgCanvas: Color(0xFF0A0C0F),
    bgBase: Color(0xFF101318),
    bgSurface: Color(0xFF151920),
    bgSurfaceTop: Color(0xFF181D24),
    bgElevated: Color(0xFF1B2028),
    borderHairline: Color(0x14FFFFFF),
    borderStrong: Color(0xFF4A5462),
    edge: Color(0xFF050608),
    highlight: Color(0x0DFFFFFF),
    shadow: Color(0x73000000),
    textPrimary: Color(0xFFEEF1F5),
    textSecondary: Color(0xFF9BA4B1),
    // Addendum start value #677180 reaches only 3.3–4.0:1; lightened to
    // keep the 4.5:1 rule of spec 11.1 on every layer.
    textTertiary: Color(0xFF828C9B),
    accent: Color(0xFF34D3BF),
    onAccent: Color(0xFF0A0C0F),
    group: Color(0xFF6AA8FF),
    crossover: Color(0xFFC4CCD6),
    ok: Color(0xFF34C77B),
    deviating: Color(0xFFFF9F43),
    error: Color(0xFFFF6B6B),
    unverified: Color(0xFFA78BFA),
    hint: Color(0xFF38C9E8),
    demoFrame: Color(0xFFFACC15),
    offlineFrame: Color(0xFF9BA4B1),
  );

  static const AppTokens light = AppTokens(
    bgCanvas: Color(0xFFF4F5F7),
    bgBase: Color(0xFFECEEF1),
    bgSurface: Color(0xFFFFFFFF),
    bgSurfaceTop: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFF0F2F5),
    borderHairline: Color(0x17000000),
    borderStrong: Color(0xFF8A93A0),
    edge: Color(0xFFD5DAE1),
    highlight: Color(0xB3FFFFFF),
    shadow: Color(0x101B2330),
    textPrimary: Color(0xFF111418),
    textSecondary: Color(0xFF4A5361),
    textTertiary: Color(0xFF5F6876),
    accent: Color(0xFF0F766E),
    onAccent: Color(0xFFFFFFFF),
    group: Color(0xFF1D4ED8),
    crossover: Color(0xFF475569),
    ok: Color(0xFF15803D),
    deviating: Color(0xFFC2410C),
    error: Color(0xFFB91C1C),
    unverified: Color(0xFF6D28D9),
    hint: Color(0xFF0E7490),
    demoFrame: Color(0xFFA16207),
    offlineFrame: Color(0xFF4A5361),
  );

  static AppTokens of(BuildContext context) => Theme.of(context).extension<AppTokens>()!;

  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(AppTokens? other, double t) => t < 0.5 || other == null ? this : other;
}

/// Spacing grid (addendum 9): 4 / 8 / 12 / 16 / 20 / 24 pt.
abstract final class AppSpace {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 20;
  static const double xxl = 24;

  /// Table row height on desktop and on touch screens.
  static const double rowDesktop = 34;
  static const double rowTouch = 44;
}

/// Corner radii (addendum 9).
abstract final class AppRadii {
  static const double control = 7;
  static const double tile = 10;
  static const double card = 12;
  static const double dialog = 14;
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
