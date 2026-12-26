import 'package:material_ui/material_ui.dart';
import '../components/async_state.dart';
import '../components/charts.dart';
import '../components/filters.dart';
import '../models/salary_models.dart';
import '../services/api_service.dart';
import '../services/app_scopes.dart';
import '../services/demo_data.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/routes.dart';
import '../styles/spacing.dart';
import '../utils/formatters.dart';

/// Role/city/experience salary benchmark with market range and percentile lookup.
class BenchmarkPage extends StatefulWidget {
  const BenchmarkPage({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  State<BenchmarkPage> createState() => _BenchmarkPageState();
}

class _BenchmarkPageState extends State<BenchmarkPage> {
  SalaryFilters _filters = const SalaryFilters(currency: 'INR');
  final TextEditingController _salaryController = TextEditingController();
  CompensationStats? _stats;
  bool _loading = true;
  bool _offlineDemo = false;
  String? _error;

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _load();
    }
  }

  @override
  void dispose() {
    _salaryController.dispose();
    super.dispose();
  }

  ValueChanged<String> get _navigate => widget.onNavigate ?? NavigationScope.of(context);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final salary = double.tryParse(_salaryController.text.trim().replaceAll(',', ''));
    try {
      final stats = await ApiScope.of(context).benchmarks(_filters,
          salary: salary != null && salary > 0 ? salary : null);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _offlineDemo = false;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _useDemo() {
    final salary = double.tryParse(_salaryController.text.trim().replaceAll(',', ''));
    setState(() {
      _stats = DemoData.benchmarks(_filters,
          salary: salary != null && salary > 0 ? salary : null);
      _offlineDemo = true;
      _error = null;
      _loading = false;
    });
  }

  void _updateFilters(SalaryFilters next) {
    setState(() => _filters = next);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scope = _filters.role == null
        ? 'all roles'
        : '${_filters.role} in ${_filters.city ?? 'all cities'}';
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.responsivePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            title: 'Salary Benchmark',
            subtitle: 'Compare a role and city against aggregated market ranges.',
            trailing: DataOriginBadge(
                isSynthetic: _stats?.hasSynthetic ?? true, offline: _offlineDemo),
          ),
          const SizedBox(height: AppSpacing.md),
          FilterPanel(filters: _filters, onChanged: _updateFilters),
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
                      labelText: 'Your annual total pay ($_filters.currency, optional)',
                      hintText: 'Find your percentile',
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onSubmitted: (_) => _load(),
                  ),
                ),
                PrimaryButton(label: 'Compare', onPressed: _load, compact: true),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_offlineDemo) ...[
            OfflineDemoBanner(onReconnect: _load),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_error != null) ...[
            ApiErrorBanner(message: _error!, onRetry: _load, onUseDemo: _useDemo),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_loading)
            const LoadingPanel()
          else if (_stats == null)
            EmptyStateCard(
              title: 'No benchmark available',
              message: 'Connect to the backend or opt into offline synthetic demo figures.',
              action: SecondaryButton(label: 'Use offline demo', onPressed: _useDemo),
            )
          else
            _BenchmarkContent(
              stats: _stats!,
              currency: _filters.currency,
              scope: scope,
              theme: theme,
              navigate: _navigate,
            ),
        ],
      ),
    );
  }
}

class _BenchmarkContent extends StatelessWidget {
  const _BenchmarkContent({
    required this.stats,
    required this.currency,
    required this.scope,
    required this.theme,
    required this.navigate,
  });

  final CompensationStats stats;
  final String currency;
  final String scope;
  final ThemeData theme;
  final ValueChanged<String> navigate;

  @override
  Widget build(BuildContext context) {
    final suppressed = stats.count < 5;
    final cards = [
      StatTile(
        label: '25th percentile',
        value: Formatters.currency(stats.p25, currency: currency, compact: true),
        caption: 'Lower market quartile',
        icon: Icons.vertical_align_bottom_outlined,
      ),
      StatTile(
        label: 'Median (50th)',
        value: Formatters.currency(stats.median, currency: currency, compact: true),
        caption: 'Midpoint for $scope',
        icon: Icons.align_vertical_center_outlined,
        accent: AppColors.navy,
      ),
      StatTile(
        label: '75th percentile',
        value: Formatters.currency(stats.p75, currency: currency, compact: true),
        caption: 'Upper market quartile',
        icon: Icons.vertical_align_top_outlined,
      ),
      StatTile(
        label: 'Your percentile',
        value: stats.percentile != null
            ? Formatters.ordinal(stats.percentile!.round())
            : '—',
        caption: stats.percentile != null
            ? 'Among matching ${Formatters.count(stats.count)} records'
            : 'Enter your pay above',
        icon: Icons.military_tech_outlined,
        accent: AppColors.warning,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (suppressed) ...[
          InfoCallout(
            icon: Icons.privacy_tip_outlined,
            tone: InfoTone.warning,
            message: 'Only ${stats.count} matching records found. Results are suppressed '
                'until at least 5 records exist in this exact currency and filter set. '
                'Try broadening your filters.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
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
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Market compensation range · $currency', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Minimum to maximum with the middle 50% (p25–p75) shaded and the median marked.',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 18),
              if (!suppressed) ...[
                CompensationRangeBar(stats: stats, currency: currency),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    PillBadge(label: 'Min ${Formatters.currency(stats.min, currency: currency, compact: true)}'),
                    PillBadge(label: 'Mean ${Formatters.currency(stats.mean, currency: currency, compact: true)}'),
                    PillBadge(label: 'Max ${Formatters.currency(stats.max, currency: currency, compact: true)}'),
                    PillBadge(
                      label: '${Formatters.count(stats.count)} records',
                      icon: Icons.people_outline,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('How to use this benchmark', style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              _bullet('Target the p50–p75 band when you have strong evidence of impact.'),
              _bullet('Use p25 as a floor check for the same role, city and experience level.'),
              _bullet('Never compare INR figures with USD, EUR or GBP figures — currencies stay separated.'),
              _bullet('Demonstration records are synthetic; anonymous submissions only appear in aggregates.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            PrimaryButton(
                label: 'Share my salary', icon: Icons.add_circle_outline,
                onPressed: () => navigate(AppRoutes.share)),
            SecondaryButton(
                label: 'Explore trends', icon: Icons.show_chart_outlined,
                onPressed: () => navigate(AppRoutes.trends)),
            SecondaryButton(
                label: 'Negotiation planner', icon: Icons.handshake_outlined,
                onPressed: () => navigate(AppRoutes.negotiation)),
          ],
        ),
      ],
    );
  }

  Widget _bullet(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_circle_outline, size: 17, color: AppColors.tealDark),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          ],
        ),
      );
}
