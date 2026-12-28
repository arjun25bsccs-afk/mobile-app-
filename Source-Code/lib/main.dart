import 'package:material_ui/material_ui.dart';

import 'components/app_shell.dart';
import 'models/user_profile.dart';
import 'pages/benchmark_page.dart';
import 'pages/comparison_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/landing_page.dart';
import 'pages/negotiation_page.dart';
import 'pages/not_found_page.dart';
import 'pages/profile_page.dart';
import 'pages/share_salary_page.dart';
import 'pages/trends_page.dart';
import 'services/app_scopes.dart';
import 'services/local_salary_engine.dart';
import 'services/profile_store.dart';
import 'services/submission_store.dart';
import 'styles/routes.dart';
import 'styles/theme.dart';

void main() {
  runApp(const CareerSpecificApp());
}

class CareerSpecificApp extends StatefulWidget {
  const CareerSpecificApp({
    super.key,
    this.engine,
    this.profileStore,
    this.submissionStore,
    this.initialProfile,
  });

  final LocalSalaryEngine? engine;
  final ProfileStore? profileStore;
  final SubmissionStore? submissionStore;
  final UserProfile? initialProfile;

  @override
  State<CareerSpecificApp> createState() => _CareerSpecificAppState();
}

class _CareerSpecificAppState extends State<CareerSpecificApp> {
  late final LocalSalaryEngine _engine = widget.engine ?? LocalSalaryEngine();
  late final ProfileStore _profileStore = widget.profileStore ?? ProfileStore();
  late final SubmissionStore _submissionStore =
      widget.submissionStore ?? SubmissionStore();
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier(ThemeMode.light);
  late UserProfile _profile = UserProfile.defaults;
  int _engineRevision = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialProfile != null) {
      _profile = widget.initialProfile!;
    } else {
      _loadProfile();
    }
    if (widget.engine == null) {
      _loadSubmissions();
    }
  }

  Future<void> _loadProfile() async {
    final loaded = await _profileStore.load();
    if (!mounted) return;
    setState(() => _profile = loaded);
  }

  Future<void> _loadSubmissions() async {
    final loaded = await _submissionStore.load();
    if (!mounted || loaded.isEmpty) return;
    _engine.restore(loaded);
    setState(() => _engineRevision++);
  }

  Future<void> _saveProfile(UserProfile profile) async {
    setState(() => _profile = profile);
    await _profileStore.save(profile);
  }

  /// Called when a new anonymous submission has been added to the engine.
  Future<void> persistSubmissions() async {
    setState(() => _engineRevision++);
    await _submissionStore.save(_engine.userSubmissions);
  }

  @override
  void dispose() {
    _themeMode.dispose();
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
        AppRoutes.share => ShareSalaryPage(onPersist: persistSubmissions),
        AppRoutes.trends => const TrendsPage(),
        AppRoutes.comparison => const ComparisonPage(),
        AppRoutes.negotiation => const NegotiationPage(),
        AppRoutes.profile => ProfilePage(profile: _profile, onSave: _saveProfile),
        _ => NotFoundPage(routeName: route),
      };

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      themeMode: _themeMode,
      child: EngineScope(
        engine: _engine,
        revision: _engineRevision,
        child: ProfileScope(
          profile: _profile,
          child: ListenableBuilder(
            listenable: _themeMode,
            builder: (context, _) => MaterialApp(
              title: 'Career Specific Applications — PayLens',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: _themeMode.value,
              initialRoute: AppRoutes.home,
              onGenerateRoute: _onGenerateRoute,
            ),
          ),
        ),
      ),
    );
  }
}
