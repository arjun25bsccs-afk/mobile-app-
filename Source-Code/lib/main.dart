import 'package:material_ui/material_ui.dart';
import 'components/app_shell.dart';
import 'pages/benchmark_page.dart';
import 'pages/comparison_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/landing_page.dart';
import 'pages/negotiation_page.dart';
import 'pages/not_found_page.dart';
import 'pages/share_salary_page.dart';
import 'pages/trends_page.dart';
import 'services/api_service.dart';
import 'services/app_scopes.dart';
import 'styles/routes.dart';
import 'styles/theme.dart';

void main() {
  runApp(const CareerSpecificApp());
}

class CareerSpecificApp extends StatefulWidget {
  const CareerSpecificApp({super.key, this.api});

  final ApiService? api;

  @override
  State<CareerSpecificApp> createState() => _CareerSpecificAppState();
}

class _CareerSpecificAppState extends State<CareerSpecificApp> {
  late final ApiService _api = widget.api ?? ApiService();
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier(ThemeMode.light);

  @override
  void dispose() {
    _themeMode.dispose();
    _api.dispose();
    super.dispose();
  }

  void _toggleTheme() {
    _themeMode.value =
        _themeMode.value == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
  }

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    final route = settings.name ?? AppRoutes.home;
    return MaterialPageRoute<void>(
      settings: RouteSettings(name: route),
      builder: (context) {
        final themeMode = ThemeScope.of(context).notifier?.value ?? ThemeMode.light;
        final isDark = themeMode == ThemeMode.dark ||
            (themeMode == ThemeMode.system &&
                MediaQuery.platformBrightnessOf(context) == Brightness.dark);
        void navigate(String target) {
          if (ModalRoute.of(context)?.settings.name == target) return;
          Navigator.of(context).pushNamed(target);
        }

        return AppShell(
          currentRoute: route,
          onNavigate: navigate,
          onToggleTheme: _toggleTheme,
          isDark: isDark,
          child: NavigationScope(
            navigate: navigate,
            child: _pageForRoute(route),
          ),
        );
      },
    );
  }

  Widget _pageForRoute(String route) => switch (route) {
        AppRoutes.home => const LandingPage(),
        AppRoutes.dashboard => const DashboardPage(),
        AppRoutes.benchmark => const BenchmarkPage(),
        AppRoutes.share => const ShareSalaryPage(),
        AppRoutes.trends => const TrendsPage(),
        AppRoutes.comparison => const ComparisonPage(),
        AppRoutes.negotiation => const NegotiationPage(),
        _ => NotFoundPage(routeName: route),
      };

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      themeMode: _themeMode,
      child: ApiScope(
        api: _api,
        child: ListenableBuilder(
          listenable: _themeMode,
          builder: (context, _) => MaterialApp(
            title: 'Career Specific Applications — PayLens',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: _themeMode.value,
            onGenerateRoute: _onGenerateRoute,
          ),
        ),
      ),
    );
  }
}
