import 'package:material_ui/material_ui.dart';
import '../services/app_scopes.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/routes.dart';
import '../styles/spacing.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key, required this.routeName, this.onNavigate});

  final String routeName;
  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final navigate = onNavigate ?? NavigationScope.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: SectionCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.explore_off_outlined,
                    size: 36, color: AppColors.tealDark),
              ),
              const SizedBox(height: 18),
              Text('Page not found', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text('No screen matches "$routeName". Choose one of the tools below.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  PrimaryButton(
                      label: 'Go home', icon: Icons.home_outlined,
                      onPressed: () => navigate(AppRoutes.home)),
                  SecondaryButton(
                      label: 'View dashboard', icon: Icons.dashboard_outlined,
                      onPressed: () => navigate(AppRoutes.dashboard)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
