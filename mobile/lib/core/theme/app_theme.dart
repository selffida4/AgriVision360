import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Stage 1 theme using platform fonts and more line spacing for Urdu.
ThemeData buildAppTheme(Locale locale) {
  final bool isUrdu = locale.languageCode == 'ur';

  TextStyle style(double size, FontWeight weight, Color color) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: isUrdu ? 1.9 : null,
  );

  final TextTheme textTheme = TextTheme(
    // Screen title: 20 semibold.
    titleLarge: style(20, FontWeight.w600, AppColors.ink),
    // Section heading: 16 semibold.
    titleMedium: style(16, FontWeight.w600, AppColors.ink),
    // Body emphasis: 14 semibold.
    bodyLarge: style(14, FontWeight.w600, AppColors.ink),
    // Body: 14 regular.
    bodyMedium: style(14, FontWeight.w400, AppColors.ink),
    // Caption: 12 regular in muted.
    bodySmall: style(12, FontWeight.w400, AppColors.muted),
    labelLarge: style(14, FontWeight.w600, AppColors.white),
  );

  final OutlineInputBorder inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: AppColors.faint),
  );

  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      secondary: AppColors.primaryLight,
      onSecondary: AppColors.white,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      error: AppColors.error,
      onError: AppColors.white,
    ),
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
      titleTextStyle: textTheme.titleLarge,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: style(14, FontWeight.w600, AppColors.white),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: style(14, FontWeight.w600, AppColors.primary),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.error),
      ),
      errorStyle: style(12, FontWeight.w400, AppColors.error),
      hintStyle: style(14, FontWeight.w400, AppColors.muted),
    ),
    cardTheme: CardThemeData(
      color: AppColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.faint,
      thickness: 0.5,
    ),
  );
}

/// Shared text styles that are not part of the Material text theme.
abstract final class AppTextStyles {
  /// Monetary figures on cards and summaries: 16–18 semibold in ink
  /// (docs/10_UI_DESIGN_SYSTEM.md §2). Money is never shown in muted or
  /// faint.
  static const TextStyle money = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
}

/// Spacing scale of docs/10_UI_DESIGN_SYSTEM.md §3.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  /// Screen padding.
  static const EdgeInsets screenPadding = EdgeInsets.all(lg);
}
