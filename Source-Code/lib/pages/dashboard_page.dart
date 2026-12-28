import 'package:material_ui/material_ui.dart';
import '../components/charts.dart';
import '../components/filters.dart';
import '../models/salary_models.dart';
import '../services/app_scopes.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/routes.dart';
import '../styles/spacing.dart';
import '../utils/formatters.dart';

/// Instant, on-device aggregated analytics dashboard.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  SalaryFilters _filters = const SalaryFilters(currency: 'INR');
  final TextEditingController _salaryController = TextEditingController();

  @override
  void dispose() {
    _salaryController.dispose();
    super.dispose();
  }

  ValueChanged<String> get _navigate => widget.onNavigate ?? NavigationScope.of(context);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final engine = EngineScope.of(context);
    final salary = double.tryParse(_salaryController.text.trim().replaceAll(',', ''));
    final data = engine.dashboard(_filters,
        salary: salary != null && salary > 0 ? salary : null);

    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.responsivePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            title: 'Dashboard',
            subtitle: 'Instant aggregated market snapshot by role, city and experience.',
            trailing: Wrap(
              spacing: 8,
              children: [
                DataOriginBadge(isSynthetic: data.stats.hasSynthetic),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilterPanel(filters: _filters, onChanged: (next) => setState(() => _filters = next)),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.percent_outlined, color: AppColors.tealDark, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _salaryController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Your annual total compensation (optional, on device only)',
                      hintText: 'e.g. 1800000',
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => setState(() {}),
                  ),
                ),
                PrimaryButton(
                    label: 'Check percentile',
                    onPressed: () => setState(() {}),
                    compact: true),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _DashboardContent(data: data, navigate: _navigate, theme: theme),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.data,
    required this.navigate,
    required this.theme,
  });

  final DashboardData data;
  final ValueChanged<String> navigate;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;
    final cards = [
      StatTile(
        label: 'Average total pay',
        value: Formatters.currency(stats.mean, currency: data.currency, compact: true),
        caption: 'Mean annual compensation',
        icon: Icons.show_chart_outlined,
        accent: AppColors.tealDark,
      ),
      StatTile(
        label: 'Median total pay',
        value: Formatters.currency(stats.median, currency: data.currency, compact: true),
        caption: '50th percentile (midpoint)',
        icon: Icons.align_vertical_center_outlined,
        accent: AppColors.navy,
      ),
      StatTile(
        label: 'Submission count',
        value: Formatters.count(stats.count),
        caption: '${stats.syntheticCount} synthetic · ${stats.userSubmittedCount} anonymous',
        icon: Icons.people_outline,
        accent: AppColors.navySoft,
      ),
      StatTile(
        label: 'Salary percentile',
        value: stats.percentile != null
            ? Formatters.ordinal(stats.percentile!.round())
            : '50th',
        caption: stats.percentile != null
            ? 'Your pay vs matching market data'
            : 'Enter your salary above to locate yourself',
        icon: Icons.military_tech_outlined,
        accent: AppColors.warning,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth < 600 ? 1 : constraints.maxWidth < 1100 ? 2 : 4;
            final gap = AppSpacing.md;
            final width = (constraints.maxWidth - gap * (count - 1)) / count;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [for (final card in cards) SizedBox(width: width, child: card)],
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        if (data.insufficientData || stats.count < data.minSampleSize) ...[
          InfoCallout(
            icon: Icons.privacy_tip_outlined,
            tone: InfoTone.warning,
            message: 'Fewer than ${data.minSampleSize} matching records in ${data.currency}. '
                'Aggregates are suppressed to protect anonymity — broaden your filters or '
                'switch currency.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        SectionHeading(title: 'Quick actions'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            PrimaryButton(
                label: 'Share my salary', icon: Icons.add_circle_outline,
                onPressed: () => navigate(AppRoutes.share)),
            SecondaryButton(
                label: 'Run a benchmark', icon: Icons.analytics_outlined,
                onPressed: () => navigate(AppRoutes.benchmark)),
            SecondaryButton(
                label: 'Negotiation planner', icon: Icons.handshake_outlined,
                onPressed: () => navigate(AppRoutes.negotiation)),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 960;
            final trendCard = SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Median compensation trend', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text('Monthly medians · ${data.currency} · tap a period for details',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  InteractiveTrendChart(
                      points: data.trend, currency: data.currency, height: 210),
                ],
              ),
            );
            final roleCard = SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Median by job role', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text('Groups with at least ${data.minSampleSize} records',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 12),
                  HorizontalBarChart(items: data.byRole, currency: data.currency),
                ],
              ),
            );
            return twoCol
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: trendCard),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: roleCard),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      trendCard,
                      const SizedBox(height: AppSpacing.md),
                      roleCard,
                    ],
                  );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        InfoCallout(
          icon: Icons.verified_user_outlined,
          message: 'All figures are calculated instantly on your device from synthetic '
              'demonstration data plus your anonymous inputs. Currencies never mix, '
              'individual salary rows are never shown, and a minimum of 5 records is required.',
        ),
      ],
    );
  }
}
