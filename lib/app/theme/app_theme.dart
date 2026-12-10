import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/theme/hl_colors.dart';

abstract final class AppTheme {
  static ThemeData get dark {
    const c = HlColors.dark;
    final scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accentMuted,
      onPrimaryContainer: c.accentHover,
      secondary: c.bgElevatedHigh,
      onSecondary: c.textPrimary,
      secondaryContainer: c.bgElevated,
      onSecondaryContainer: c.textSecondary,
      tertiary: c.green,
      onTertiary: c.onAccent,
      error: c.red,
      onError: c.onAccent,
      surface: c.bgBase,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textTertiary,
      outline: c.borderDefault,
      outlineVariant: c.borderMuted,
      shadow: const Color(0xFF000000),
      scrim: c.scrim,
      inverseSurface: c.textPrimary,
      onInverseSurface: c.bgBase,
      inversePrimary: c.accentMuted,
      surfaceTint: const Color(0x00000000),
    );

    final baseText = Typography.material2021().white.apply(
      bodyColor: c.textPrimary,
      displayColor: c.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      extensions: const [c],
      scaffoldBackgroundColor: c.bgBase,
      canvasColor: c.bgBase,
      cardColor: c.bgCard,
      dividerColor: c.borderMuted,
      textTheme: baseText.copyWith(
        titleLarge: baseText.titleLarge?.copyWith(
          color: c.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: c.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: baseText.titleSmall?.copyWith(
          color: c.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(color: c.textPrimary),
        bodyMedium: baseText.bodyMedium?.copyWith(color: c.textSecondary),
        bodySmall: baseText.bodySmall?.copyWith(color: c.textTertiary),
        labelLarge: baseText.labelLarge?.copyWith(color: c.textPrimary),
        labelMedium: baseText.labelMedium?.copyWith(color: c.textSecondary),
        labelSmall: baseText.labelSmall?.copyWith(color: c.textTertiary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgBase,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: const Color(0x00000000),
        centerTitle: false,
        // Material's standard inset. 0 pulled the title toward the back
        // arrow but left it touching the screen edge on top-level pages
        // (watchlist), which have no back arrow.
        titleSpacing: NavigationToolbar.kMiddleSpacing,
        // Keep the last action icon off the right edge.
        actionsPadding: const EdgeInsets.only(right: 8),
      ),
      cardTheme: CardThemeData(
        color: c.bgCard,
        elevation: 0,
        surfaceTintColor: const Color(0x00000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.borderMuted),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.borderMuted,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
      ),
      iconTheme: IconThemeData(color: c.textSecondary),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.bgElevated,
        hintStyle: TextStyle(color: c.textTertiary),
        labelStyle: TextStyle(color: c.textTertiary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.borderDefault),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.borderDefault),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.accent),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.borderMuted),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.red),
        ),
      ),
      visualDensity: VisualDensity.standard,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.accentMuted,
          disabledForegroundColor: c.textDisabled,
          minimumSize: const Size(64, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          minimumSize: const Size(48, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 12),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return c.accentMuted;
            return c.bgElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return c.accentHover;
            return c.textSecondary;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: c.borderDefault)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.bgElevatedHigh,
        contentTextStyle: TextStyle(color: c.textPrimary),
        actionTextColor: c.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.accentMuted,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.accent;
          return c.textTertiary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.accentMuted;
          return c.bgElevatedHigh;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0x00000000);
          }
          return c.borderEmphasis;
        }),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.bgElevated,
        surfaceTintColor: const Color(0x00000000),
        textStyle: TextStyle(color: c.textPrimary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.bgCard,
        surfaceTintColor: const Color(0x00000000),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
