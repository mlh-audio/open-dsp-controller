import 'package:material_ui/material_ui.dart';

/// Colour tokens of the UI spec (section 11.1). Each hue has one meaning;
/// widgets read colours only from here, never from literals.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgElevated,
    required this.borderHairline,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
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

  final Color bgCanvas;
  final Color bgSurface;
  final Color bgElevated;
  final Color borderHairline;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color group;
  final Color crossover;
  final Color ok;
  final Color deviating;
  final Color error;
  final Color unverified;
  final Color hint;

  /// Frame colour of the demo mode (section 3.1). Same hue as [unverified]
  /// would be confusing, so it uses the group blue's neighbour.
  final Color demoFrame;

  /// Frame colour of the offline (show file) mode: neutral.
  final Color offlineFrame;

  /// Stale or offline values: [textSecondary] at 60 % (plus a hatch).
  Color get offline => textSecondary.withValues(alpha: 0.6);

  static const AppTokens dark = AppTokens(
    bgCanvas: Color(0xFF0F1217),
    bgSurface: Color(0xFF171C24),
    bgElevated: Color(0xFF202733),
    borderHairline: Color(0xFF2B3444),
    borderStrong: Color(0xFF5B6B82),
    textPrimary: Color(0xFFE6EDF5),
    textSecondary: Color(0xFF93A1B5),
    accent: Color(0xFF2DD4BF),
    group: Color(0xFF60A5FA),
    crossover: Color(0xFFCBD5E1),
    ok: Color(0xFF22C55E),
    deviating: Color(0xFFFB923C),
    error: Color(0xFFF87171),
    unverified: Color(0xFFA78BFA),
    hint: Color(0xFF22D3EE),
    demoFrame: Color(0xFFFACC15),
    offlineFrame: Color(0xFF93A1B5),
  );

  static const AppTokens light = AppTokens(
    bgCanvas: Color(0xFFF3F5F8),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFE6ECF2),
    borderHairline: Color(0xFFCBD5E1),
    borderStrong: Color(0xFF64748B),
    textPrimary: Color(0xFF111827),
    textSecondary: Color(0xFF4B5563),
    accent: Color(0xFF0F766E),
    group: Color(0xFF1D4ED8),
    crossover: Color(0xFF475569),
    ok: Color(0xFF15803D),
    deviating: Color(0xFFC2410C),
    error: Color(0xFFB91C1C),
    unverified: Color(0xFF6D28D9),
    hint: Color(0xFF0E7490),
    demoFrame: Color(0xFFA16207),
    offlineFrame: Color(0xFF4B5563),
  );

  static AppTokens of(BuildContext context) => Theme.of(context).extension<AppTokens>()!;

  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(AppTokens? other, double t) => t < 0.5 || other == null ? this : other;
}
