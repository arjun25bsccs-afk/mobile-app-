import 'package:material_ui/material_ui.dart';

/// Named routes for the application.
abstract final class AppRoutes {
  static const String home = '/';
  static const String dashboard = '/dashboard';
  static const String benchmark = '/benchmark';
  static const String share = '/share';
  static const String trends = '/trends';
  static const String comparison = '/compare';
  static const String negotiation = '/negotiation';
  static const String profile = '/profile';

  static const List<String> all = [
    home,
    dashboard,
    benchmark,
    share,
    trends,
    comparison,
    negotiation,
    profile,
  ];
}

class AppNavItem {
  const AppNavItem({required this.route, required this.label, required this.icon});

  final String route;
  final String label;
  final IconData icon;
}

abstract final class AppNavigation {
  static const List<AppNavItem> items = [
    AppNavItem(route: AppRoutes.home, label: 'Home', icon: Icons.home_outlined),
    AppNavItem(route: AppRoutes.dashboard, label: 'Dashboard', icon: Icons.dashboard_outlined),
    AppNavItem(route: AppRoutes.benchmark, label: 'Benchmark', icon: Icons.analytics_outlined),
    AppNavItem(route: AppRoutes.share, label: 'Share Salary', icon: Icons.add_circle_outline),
    AppNavItem(route: AppRoutes.trends, label: 'Trends', icon: Icons.show_chart_outlined),
    AppNavItem(route: AppRoutes.comparison, label: 'Compare', icon: Icons.compare_arrows_outlined),
    AppNavItem(route: AppRoutes.negotiation, label: 'Negotiation', icon: Icons.handshake_outlined),
    AppNavItem(route: AppRoutes.profile, label: 'Profile', icon: Icons.person_outline),
  ];
}
