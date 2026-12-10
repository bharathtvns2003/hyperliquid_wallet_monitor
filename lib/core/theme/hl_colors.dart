import 'package:material_ui/material_ui.dart';

/// Hyperliquid-style palette. Measured from app.hyperliquid.xyz.
class HlColors extends ThemeExtension<HlColors> {
  const HlColors({
    required this.bgBase,
    required this.bgCard,
    required this.bgElevated,
    required this.bgElevatedHigh,
    required this.borderDefault,
    required this.borderMuted,
    required this.borderEmphasis,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.accent,
    required this.accentHover,
    required this.accentMuted,
    required this.accentSubtle,
    required this.onAccent,
    required this.green,
    required this.greenMuted,
    required this.red,
    required this.redMuted,
    required this.redSubtle,
    required this.yellow,
    required this.scrim,
  });

  final Color bgBase;
  final Color bgCard;
  final Color bgElevated;
  final Color bgElevatedHigh;
  final Color borderDefault;
  final Color borderMuted;
  final Color borderEmphasis;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;
  final Color accent;
  final Color accentHover;
  final Color accentMuted;
  final Color accentSubtle;
  final Color onAccent;
  final Color green;
  final Color greenMuted;
  final Color red;
  final Color redMuted;
  final Color redSubtle;
  final Color yellow;
  final Color scrim;

  static HlColors of(BuildContext context) =>
      Theme.of(context).extension<HlColors>() ?? dark;

  /// data-theme=dark
  static const dark = HlColors(
    bgBase: Color(0xFF0D171C),
    bgCard: Color(0xFF131D21),
    bgElevated: Color(0xFF192327),
    bgElevatedHigh: Color(0xFF262F33),
    borderDefault: Color(0xFF313B40),
    borderMuted: Color(0xFF232D31),
    borderEmphasis: Color(0xFF657072),
    textPrimary: Color(0xFFF6FEFD),
    textSecondary: Color(0xFFD1D9DB),
    textTertiary: Color(0xFF949E9C),
    textDisabled: Color(0xFF657072),
    accent: Color(0xFF50D2C1),
    accentHover: Color(0xFF6DF1DF),
    accentMuted: Color(0xFF17453F),
    accentSubtle: Color(0xFF0E3530),
    onAccent: Color(0xFF04060C),
    green: Color(0xFF20A97F),
    greenMuted: Color(0xFF1E5C49),
    red: Color(0xFFED7088),
    redMuted: Color(0xFF702937),
    redSubtle: Color(0xFF361C21),
    yellow: Color(0xFFFFB648),
    scrim: Color(0xFF04060C),
  );

  @override
  HlColors copyWith({
    Color? bgBase,
    Color? bgCard,
    Color? bgElevated,
    Color? bgElevatedHigh,
    Color? borderDefault,
    Color? borderMuted,
    Color? borderEmphasis,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textDisabled,
    Color? accent,
    Color? accentHover,
    Color? accentMuted,
    Color? accentSubtle,
    Color? onAccent,
    Color? green,
    Color? greenMuted,
    Color? red,
    Color? redMuted,
    Color? redSubtle,
    Color? yellow,
    Color? scrim,
  }) => HlColors(
    bgBase: bgBase ?? this.bgBase,
    bgCard: bgCard ?? this.bgCard,
    bgElevated: bgElevated ?? this.bgElevated,
    bgElevatedHigh: bgElevatedHigh ?? this.bgElevatedHigh,
    borderDefault: borderDefault ?? this.borderDefault,
    borderMuted: borderMuted ?? this.borderMuted,
    borderEmphasis: borderEmphasis ?? this.borderEmphasis,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textTertiary: textTertiary ?? this.textTertiary,
    textDisabled: textDisabled ?? this.textDisabled,
    accent: accent ?? this.accent,
    accentHover: accentHover ?? this.accentHover,
    accentMuted: accentMuted ?? this.accentMuted,
    accentSubtle: accentSubtle ?? this.accentSubtle,
    onAccent: onAccent ?? this.onAccent,
    green: green ?? this.green,
    greenMuted: greenMuted ?? this.greenMuted,
    red: red ?? this.red,
    redMuted: redMuted ?? this.redMuted,
    redSubtle: redSubtle ?? this.redSubtle,
    yellow: yellow ?? this.yellow,
    scrim: scrim ?? this.scrim,
  );

  @override
  HlColors lerp(ThemeExtension<HlColors>? other, double t) {
    if (other is! HlColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return HlColors(
      bgBase: mix(bgBase, other.bgBase),
      bgCard: mix(bgCard, other.bgCard),
      bgElevated: mix(bgElevated, other.bgElevated),
      bgElevatedHigh: mix(bgElevatedHigh, other.bgElevatedHigh),
      borderDefault: mix(borderDefault, other.borderDefault),
      borderMuted: mix(borderMuted, other.borderMuted),
      borderEmphasis: mix(borderEmphasis, other.borderEmphasis),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textTertiary: mix(textTertiary, other.textTertiary),
      textDisabled: mix(textDisabled, other.textDisabled),
      accent: mix(accent, other.accent),
      accentHover: mix(accentHover, other.accentHover),
      accentMuted: mix(accentMuted, other.accentMuted),
      accentSubtle: mix(accentSubtle, other.accentSubtle),
      onAccent: mix(onAccent, other.onAccent),
      green: mix(green, other.green),
      greenMuted: mix(greenMuted, other.greenMuted),
      red: mix(red, other.red),
      redMuted: mix(redMuted, other.redMuted),
      redSubtle: mix(redSubtle, other.redSubtle),
      yellow: mix(yellow, other.yellow),
      scrim: mix(scrim, other.scrim),
    );
  }
}
