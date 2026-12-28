import 'package:material_ui/material_ui.dart';
import '../components/charts.dart';
import '../components/filters.dart';
import '../models/salary_models.dart';
import '../services/app_scopes.dart';
import '../services/local_salary_engine.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/spacing.dart';
import '../utils/formatters.dart';

/// Instant median salary trends across months or quarters.
class TrendsPage extends StatefulWidget {
  const TrendsPage({super.key});

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  SalaryFilters _filters = const SalaryFilters(currency: 'INR');
  String _period = 'month';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = EngineScope.of(context).trends(_filters, period: _period);
    final change = points.length >= 2 && points.first.median > 0
        ? ((points.last.median - points.first.median) / points.first.median) * 100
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
              isSynthetic: points.any((p) => p.syntheticCount > 0),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilterPanel(
            filters: _filters,
            onChanged: (next) => setState(() => _filters = next),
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
                onSelectionChanged: (value) => setState(() => _period = value.first),
              ),
              const PillBadge(label: 'Min 5 records per period', icon: Icons.privacy_tip_outlined),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (points.isEmpty)
            InfoCallout(
              icon: Icons.privacy_tip_outlined,
              tone: InfoTone.warning,
              message: 'Not enough trend data for ${_filters.currency} with these filters. '
                  'Each period needs at least ${LocalSalaryEngine.minSampleSize} records. '
                  'Broaden filters or switch currency.',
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
                    value: Formatters.currency(points.last.median,
                        currency: _filters.currency, compact: true),
                    caption: points.last.period,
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
                    value: '${points.length}',
                    caption: '${points.fold<int>(0, (sum, p) => sum + p.count)} total records',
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
                  InteractiveTrendChart(points: points, currency: _filters.currency),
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
                        for (final point in points.reversed)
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
                  'your anonymous on-device inputs. Periods with fewer than '
                  '${LocalSalaryEngine.minSampleSize} matching records are omitted.',
            ),
          ],
        ],
      ),
    );
  }
}
