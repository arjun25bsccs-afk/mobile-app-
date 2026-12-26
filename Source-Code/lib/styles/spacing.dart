import 'package:material_ui/material_ui.dart';

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double radiusSm = 10;
  static const double radiusMd = 16;
  static const double radiusLg = 24;
  static const double maxContentWidth = 1200;
  static const double sidebarWidth = 248;

  static const EdgeInsets pagePadding = EdgeInsets.all(md);
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);

  static double responsivePadding(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 600 ? md : lg;

  static int responsiveColumns(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 620) return 1;
    if (width < 1040) return 2;
    return 4;
  }
}
