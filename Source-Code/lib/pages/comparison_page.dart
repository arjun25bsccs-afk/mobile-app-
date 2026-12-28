import 'package:material_ui/material_ui.dart';
import '../components/charts.dart';
import '../models/salary_models.dart';
import '../services/app_scopes.dart';
import '../services/local_salary_engine.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/spacing.dart';
import '../utils/formatters.dart';

/// Instant side-by-side compensation comparison for two groups.
class ComparisonPage extends StatefulWidget {
  const ComparisonPage({super.key});

  @override
  State<ComparisonPage> createState() => _ComparisonPageState();
}

class _ComparisonPageState extends State<ComparisonPage> {
  String _metric = 'role';
  String _currency = 'INR';
  String _a = 'Software Engineer';
  String _b = 'Product Manager';

  List<String> get _choices => switch (_metric) {
        'city' => SalaryOptions.cities,
        'experience' => SalaryOptions.experienceLevels,
        _ => SalaryOptions.roles,
      };

  void _setMetric(String metric) {
    final choices = switch (metric) {
      'city' => SalaryOptions.cities,
      'experience' => SalaryOptions.experienceLevels,
      _ => SalaryOptions.roles,
    };
    setState(() {
      _metric = metric;
      _a = choices[0];
      _b = choices[1];
    });
  }

  void _swap() => setState(() {
        final temp = _a;
        _a = _b;
        _b = temp;
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final choices = _choices;
    final data = EngineScope.of(context).comparison(
      metric: _metric,
      valueA: _a,
      valueB: _b,
      currency: _currency,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.responsivePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            title: 'Salary Comparison',
            subtitle: 'Compare medians and interquartile ranges between two groups instantly.',
            trailing: const DataOriginBadge(isSynthetic: true),
          ),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final twoCol = constraints.maxWidth >= 720;
                final fields = <Widget>[
                  AppDropdown<String>(
                    label: 'Compare by',
                    value: _metric,
                    prefixIcon: Icons.category_outlined,
                    items: const [
                      DropdownMenuItem(value: 'role', child: Text('Job role')),
                      DropdownMenuItem(value: 'city', child: Text('City')),
                      DropdownMenuItem(value: 'experience', child: Text('Experience level')),
                    ],
                    onChanged: (v) => _setMetric(v ?? 'role'),
                  ),
                  AppDropdown<String>(
                    label: 'Currency',
                    value: _currency,
                    prefixIcon: Icons.payments_outlined,
                    items: [
                      for (final code in SalaryOptions.currencies)
                        DropdownMenuItem<String>(value: code, child: Text(code)),
                    ],
                    onChanged: (v) => setState(() => _currency = v ?? 'INR'),
                  ),
                  AppDropdown<String>(
                    label: 'Group A',
                    value: _a,
                    prefixIcon: Icons.groups_outlined,
                    items: [
                      for (final choice in choices)
                        DropdownMenuItem<String>(value: choice, child: Text(choice)),
                    ],
                    onChanged: (v) => setState(() => _a = v ?? _a),
                  ),
                  AppDropdown<String>(
                    label: 'Group B',
                    value: _b,
                    prefixIcon: Icons.groups_2_outlined,
                    items: [
                      for (final choice in choices)
                        DropdownMenuItem<String>(value: choice, child: Text(choice)),
                    ],
                    onChanged: (v) => setState(() => _b = v ?? _b),
                  ),
                ];
                return Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: 12,
                  children: [
                    for (final field in fields)
                      SizedBox(
                        width: twoCol
                            ? (constraints.maxWidth - AppSpacing.md) / 2
                            : constraints.maxWidth,
                        child: field,
                      ),
                    TextButton.icon(
                      onPressed: _swap,
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Swap A / B'),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _ComparisonContent(data: data, theme: theme),
        ],
      ),
    );
  }
}

class _ComparisonContent extends StatelessWidget {
  const _ComparisonContent({required this.data, required this.theme});

  final ComparisonData data;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final a = data.groupA;
    final b = data.groupB;
    final suppressed = data.suppressed;
    final higher = data.medianDifference >= 0 ? b.label : a.label;
    final direction = data.medianDifference >= 0 ? 'higher' : 'lower';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (suppressed || data.message != null) ...[
          InfoCallout(
            icon: Icons.privacy_tip_outlined,
            tone: suppressed ? InfoTone.warning : InfoTone.info,
            message: data.message ??
                'Each group needs at least ${LocalSalaryEngine.minSampleSize} '
                    'records in ${data.currency}.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 680;
            final cardA = _groupCard(a, isA: true);
            final cardB = _groupCard(b, isA: false);
            return twoCol
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cardA),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: cardB),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [cardA, const SizedBox(height: AppSpacing.md), cardB],
                  );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        SectionCard(
          color: AppColors.navy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Median difference',
                  style: TextStyle(color: Color(0xFF9FC0DA), fontSize: 13,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                suppressed
                    ? 'Suppressed (insufficient records)'
                    : '${Formatters.currency(data.medianDifference.abs(), currency: data.currency, compact: true)} '
                        '(${Formatters.percent(data.medianDifferencePercent, signed: true)})',
                style: const TextStyle(color: Colors.white, fontSize: 28,
                    fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                suppressed
                    ? 'Broaden the groups or switch currency to see a comparison.'
                    : '$higher has the $direction median in ${data.currency}. '
                        'Compare total compensation, not base alone.',
                style: const TextStyle(color: Color(0xFFD5E6F5), fontSize: 13.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Median distribution', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Group A is navy; Group B is teal. Values are in ${data.currency}.',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              HorizontalBarChart(
                items: [
                  TrendPoint(period: 'A · ${a.label}', median: a.median, count: a.count),
                  TrendPoint(period: 'B · ${b.label}', median: b.median, count: b.count),
                ],
                currency: data.currency,
                highlightLabel: 'A · ${a.label}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _groupCard(ComparisonGroup group, {required bool isA}) {
    final accent = isA ? AppColors.navy : AppColors.tealDark;
    return SectionCard(
      borderColor: isA ? AppColors.navySoft : AppColors.teal.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PillBadge(label: isA ? 'Group A' : 'Group B',
              background: accent.withValues(alpha: 0.12), foreground: accent),
          const SizedBox(height: 10),
          Text(group.label, style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Text(Formatters.currency(group.median, currency: data.currency, compact: true),
              style: theme.textTheme.displaySmall?.copyWith(color: accent)),
          Text('Median total compensation', style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          _row('25th percentile', group.p25),
          _row('75th percentile', group.p75),
          _row('Matching records', null, count: group.count),
        ],
      ),
    );
  }

  Widget _row(String label, double? value, {int? count}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            Text(count != null
                ? Formatters.count(count)
                : Formatters.currency(value ?? 0, currency: data.currency, compact: true),
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
