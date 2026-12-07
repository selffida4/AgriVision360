import 'package:material_ui/material_ui.dart';

/// Colour tokens of the AgriVision360 design system.
///
/// Source: docs/10_UI_DESIGN_SYSTEM.md §1. Screens reference these token
/// names only — a raw hex value in a screen is a defect.
abstract final class AppColors {
  static const Color primary = Color(0xFF2E7D32);
  static const Color primaryDark = Color(0xFF1B5E20);
  static const Color primaryLight = Color(0xFF43A047);
  static const Color surfaceGreen = Color(0xFFE8F5E9);
  static const Color background = Color(0xFFEFF3EE);
  static const Color ink = Color(0xFF1B3A1D);
  static const Color inkSecondary = Color(0xFF44543F);
  static const Color muted = Color(0xFF6B7A68);
  static const Color faint = Color(0xFF8A9A87);
  static const Color warning = Color(0xFFF9A825);
  static const Color warningSurface = Color(0xFFFFF8E1);
  static const Color warningText = Color(0xFFB07D10);
  static const Color infoSurface = Color(0xFFE3F2FD);
  static const Color error = Color(0xFFC62828);
  static const Color white = Color(0xFFFFFFFF);
}

/// The four fixed status families of docs/10_UI_DESIGN_SYSTEM.md §1.
/// A status chip always carries its status word as text as well as the
/// colour (§8: no information by colour alone).
enum StatusTone { success, neutral, warning, error }

extension StatusToneColors on StatusTone {
  Color get foreground => switch (this) {
    StatusTone.success => AppColors.primaryDark,
    StatusTone.neutral => AppColors.inkSecondary,
    StatusTone.warning => AppColors.warningText,
    StatusTone.error => AppColors.error,
  };

  Color get background => switch (this) {
    StatusTone.success => AppColors.surfaceGreen,
    StatusTone.neutral => AppColors.background,
    StatusTone.warning => AppColors.warningSurface,
    StatusTone.error => const Color(0xFFFDECEA),
  };
}
