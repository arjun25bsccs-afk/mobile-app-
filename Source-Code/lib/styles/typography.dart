import 'package:material_ui/material_ui.dart';
import 'colors.dart';

/// Shared typography scale for light and dark Material 3 themes.
abstract final class AppTypography {
  static TextTheme textTheme({required bool dark}) {
    final ink = dark ? AppColors.darkInk : AppColors.ink;
    final muted = dark ? AppColors.darkInkMuted : AppColors.inkMuted;
    final base = Typography.material2021().black;
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        color: ink, fontSize: 44, fontWeight: FontWeight.w800, height: 1.12, letterSpacing: -0.8),
      displayMedium: base.displayMedium?.copyWith(
        color: ink, fontSize: 34, fontWeight: FontWeight.w800, height: 1.16, letterSpacing: -0.5),
      headlineLarge: base.headlineLarge?.copyWith(
        color: ink, fontSize: 28, fontWeight: FontWeight.w700, height: 1.22),
      headlineMedium: base.headlineMedium?.copyWith(
        color: ink, fontSize: 22, fontWeight: FontWeight.w700, height: 1.28),
      headlineSmall: base.headlineSmall?.copyWith(
        color: ink, fontSize: 18, fontWeight: FontWeight.w700, height: 1.32),
      titleLarge: base.titleLarge?.copyWith(
        color: ink, fontSize: 17, fontWeight: FontWeight.w700, height: 1.35),
      titleMedium: base.titleMedium?.copyWith(
        color: ink, fontSize: 15, fontWeight: FontWeight.w600, height: 1.4),
      titleSmall: base.titleSmall?.copyWith(
        color: muted, fontSize: 13, fontWeight: FontWeight.w600, height: 1.4),
      bodyLarge: base.bodyLarge?.copyWith(
        color: ink, fontSize: 15, height: 1.55),
      bodyMedium: base.bodyMedium?.copyWith(
        color: muted, fontSize: 13.5, height: 1.5),
      bodySmall: base.bodySmall?.copyWith(
        color: muted, fontSize: 12, height: 1.45),
      labelLarge: base.labelLarge?.copyWith(
        color: ink, fontSize: 14, fontWeight: FontWeight.w700),
      labelMedium: base.labelMedium?.copyWith(
        color: muted, fontSize: 12, fontWeight: FontWeight.w600),
    );
  }
}
