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
import '../styles/spacing.dart';
import '../utils/formatters.dart';

/// Median salary trends across months or quarters.
class TrendsPage extends StatefulWidget {
  const TrendsPage({super.key});

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  SalaryFilters _filters = const SalaryFilters(currency: 'INR');
  String _period = 'month';
  List<TrendPoint> _points = const [];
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final points = await ApiScope.of(context).trends(_filters, period: _period);
      if (!mounted) return;
      setState(() {
        _points = points;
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
    setState(() {
      _points = DemoData.trends(_filters, _period);
      _offlineDemo = true;
      _error = null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final change = _points.length >= 2 && _points.first.median > 0
        ? ((_points.last.median - _points.first.median) / _points.first.median) * 100
        : null;
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.responsivePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            title: 'Salary Trends',
            subtitle: 'Track median annual compensation over time for matching filters.',
            trailing: DataOriginBadge(
              isSynthetic: _points.any((p) => p.syntheticCount > 0),
              offline: _offlineDemo,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilterPanel(
            filters: _filters,
            onChanged: (next) {
              setState(() => _filters = next);
              _load();
            },
            showCompanySize: false,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'month', label: Text('Monthly'), icon: Icon(Icons.calendar_month_outlined)),
                  ButtonSegment(value: 'quarter', label: Text('Quarterly'), icon: Icon(Icons.date_range_outlined)),
                ],
                selected: {_period},
                onSelectionChanged: (value) {
                  setState(() => _period = value.first);
                  _load();
                },
              ),
              const PillBadge(label: 'Min 5 records per period', icon: Icons.privacy_tip_outlined),
            ],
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
          else if (_points.isEmpty)
            EmptyStateCard(
              title: 'Not enough trend data',
              message: 'Each period needs at least 5 records in $_filters.currency. '
                  'Broaden filters or switch granularity.',
              action: SecondaryButton(label: 'Use offline demo', onPressed: _useDemo),
            )
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth < 600 ? 1 : 3;
                final gap = AppSpacing.md;
                final width = (constraints.maxWidth - gap * (count - 1)) / count;
                final cards = [
                  StatTile(
                    label: 'Latest median',
                    value: Formatters.currency(_points.last.median,
                        currency: _filters.currency, compact: true),
                    caption: _points.last.period,
                    accent: AppColors.tealDark,
                  ),
                  StatTile(
                    label: 'Period change',
                    value: change == null ? '—' : Formatters.percent(change, signed: true),
                    caption: 'First to latest visible period',
                    icon: Icons.trending_up_outlined,
                    accent: change != null && change < 0 ? AppColors.danger : AppColors.navy,
                  ),
                  StatTile(
                    label: 'Visible periods',
                    value: '${_points.length}',
                    caption: '${_points.fold<int>(0, (sum, p) => sum + p.count)} total records',
                    icon: Icons.show_chart_outlined,
                  ),
                ];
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
                  Text('Median compensation by $_period', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text('Tap a point or period label to inspect its median and sample size.',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  InteractiveTrendChart(points: _points, currency: _filters.currency),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Period detail', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Period')),
                        DataColumn(label: Text('Median')),
                        DataColumn(label: Text('Records')),
                        DataColumn(label: Text('Source')),
                      ],
                      rows: [
                        for (final point in _points.reversed)
                          DataRow(cells: [
                            DataCell(Text(point.period)),
                            DataCell(Text(Formatters.currency(point.median,
                                currency: _filters.currency, compact: true))),
                            DataCell(Text(Formatters.count(point.count))),
                            DataCell(Text(point.userSubmittedCount > 0
                                ? 'Synthetic + anonymous'
                                : 'Synthetic')),
                          ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InfoCallout(
              icon: Icons.science_outlined,
              message: 'Trend lines reflect aggregated synthetic demonstration data plus '
                  'anonymous submissions. Periods with fewer than 5 matching records are omitted.',
            ),
          ],
        ],
      ),
    );
  }
}
