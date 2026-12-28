import 'package:material_ui/material_ui.dart';
import '../models/salary_models.dart';
import '../services/app_scopes.dart';
import '../services/local_salary_engine.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/routes.dart';
import '../styles/spacing.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Anonymous salary input form with instant on-device benchmark output.
/// No identity or employer fields exist and no backend is required.
class ShareSalaryPage extends StatefulWidget {
  const ShareSalaryPage({super.key, this.onNavigate, this.onPersist});

  final ValueChanged<String>? onNavigate;
  final Future<void> Function()? onPersist;

  @override
  State<ShareSalaryPage> createState() => _ShareSalaryPageState();
}

class _ShareSalaryPageState extends State<ShareSalaryPage> {
  final _formKey = GlobalKey<FormState>();
  final _yearsController = TextEditingController(text: '4');
  final _baseController = TextEditingController();
  final _bonusController = TextEditingController(text: '0');
  final _equityController = TextEditingController(text: '0');

  String? _role;
  String? _city;
  String? _companySize;
  String _currency = 'INR';
  String _employmentType = 'Full-time';
  Map<String, dynamic>? _receipt;

  @override
  void dispose() {
    _yearsController.dispose();
    _baseController.dispose();
    _bonusController.dispose();
    _equityController.dispose();
    super.dispose();
  }

  double get _base => double.tryParse(_baseController.text.replaceAll(',', '')) ?? 0;
  double get _bonus => double.tryParse(_bonusController.text.replaceAll(',', '')) ?? 0;
  double get _equity => double.tryParse(_equityController.text.replaceAll(',', '')) ?? 0;
  double get _total => _base + _bonus + _equity;

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final submission = SalarySubmission(
      role: _role!,
      city: _city!,
      experienceYears: double.parse(_yearsController.text.trim()),
      companySize: _companySize!,
      annualBase: _base,
      bonus: _bonus,
      equity: _equity,
      currency: _currency,
      employmentType: _employmentType,
    );
    final receipt = EngineScope.of(context).submitSalary(submission);
    widget.onPersist?.call();
    setState(() => _receipt = receipt);
  }

  void _reset() {
    _formKey.currentState?.reset();
    _yearsController.text = '4';
    _baseController.clear();
    _bonusController.text = '0';
    _equityController.text = '0';
    setState(() {
      _role = null;
      _city = null;
      _companySize = null;
      _currency = 'INR';
      _employmentType = 'Full-time';
      _receipt = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.responsivePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            title: 'Share your salary anonymously',
            subtitle: 'Enter your details and get an instant local benchmark — no server needed.',
            trailing: const PillBadge(
              label: 'Instant result',
              icon: Icons.bolt_outlined,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoCallout(
            icon: Icons.privacy_tip_outlined,
            tone: InfoTone.info,
            message: 'We never ask for your name, email, phone number, employer name, '
                'or employee ID. Your input stays on this device and is combined with '
                'clearly labelled synthetic demonstration records into aggregates only '
                '(minimum 5 records).',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_receipt != null)
            _ResultCard(
              receipt: _receipt!,
              submissionLabel: '$_role · $_city · $_currency',
              onReset: _reset,
              onViewBenchmark: () => (widget.onNavigate ?? NavigationScope.of(context))(
                  AppRoutes.benchmark),
            )
          else
            Form(
              key: _formKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final twoCol = constraints.maxWidth >= 760;
                  List<Widget> fields = [
                    AppDropdown<String>(
                      label: 'Job role',
                      value: _role,
                      prefixIcon: Icons.work_outline,
                      items: [
                        for (final role in SalaryOptions.roles)
                          DropdownMenuItem<String>(value: role, child: Text(role)),
                      ],
                      validator: (v) => Validators.selected(v, 'job role'),
                      onChanged: (v) => setState(() => _role = v),
                    ),
                    AppDropdown<String>(
                      label: 'City',
                      value: _city,
                      prefixIcon: Icons.location_city_outlined,
                      items: [
                        for (final city in SalaryOptions.cities)
                          DropdownMenuItem<String>(value: city, child: Text(city)),
                      ],
                      validator: (v) => Validators.selected(v, 'city'),
                      onChanged: (v) => setState(() => _city = v),
                    ),
                    AppTextField(
                      controller: _yearsController,
                      label: 'Total years of experience',
                      hint: 'e.g. 4.5',
                      prefixIcon: Icons.timeline_outlined,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: Validators.experience,
                      onChanged: (_) => setState(() {}),
                    ),
                    AppDropdown<String>(
                      label: 'Company size',
                      value: _companySize,
                      prefixIcon: Icons.business_outlined,
                      items: [
                        for (final size in SalaryOptions.companySizes)
                          DropdownMenuItem<String>(value: size, child: Text(size)),
                      ],
                      validator: (v) => Validators.selected(v, 'company size'),
                      onChanged: (v) => setState(() => _companySize = v),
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
                      label: 'Employment type',
                      value: _employmentType,
                      prefixIcon: Icons.badge_outlined,
                      items: [
                        for (final type in SalaryOptions.employmentTypes)
                          DropdownMenuItem<String>(value: type, child: Text(type)),
                      ],
                      onChanged: (v) => setState(() => _employmentType = v ?? 'Full-time'),
                    ),
                    AppTextField(
                      controller: _baseController,
                      label: 'Annual base ($_currency)',
                      hint: 'e.g. 1800000',
                      prefixIcon: Icons.account_balance_wallet_outlined,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => Validators.currencyAmount(v, 'annual base', _currency),
                      onChanged: (_) => setState(() {}),
                    ),
                    AppTextField(
                      controller: _bonusController,
                      label: 'Annual bonus ($_currency, 0 if none)',
                      hint: '0',
                      prefixIcon: Icons.card_giftcard_outlined,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => Validators.nonNegativeNumber(v, 'bonus'),
                      onChanged: (_) => setState(() {}),
                    ),
                    AppTextField(
                      controller: _equityController,
                      label: 'Annual equity value ($_currency, 0 if none)',
                      hint: '0',
                      prefixIcon: Icons.pie_chart_outline,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => Validators.nonNegativeNumber(v, 'equity'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ];
                  if (twoCol) {
                    final left = <Widget>[];
                    final right = <Widget>[];
                    for (int i = 0; i < fields.length; i++) {
                      (i.isEven ? left : right).add(fields[i]);
                      (i.isEven ? left : right).add(const SizedBox(height: AppSpacing.md));
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Column(children: left)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: Column(children: right)),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      for (final field in fields) ...[
                        field,
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  );
                },
              ),
            ),
          if (_receipt == null) ...[
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  const Icon(Icons.calculate_outlined, color: AppColors.tealDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Estimated annual total compensation',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      Formatters.currency(_total, currency: _currency),
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.tealDark),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PrimaryButton(
                  label: 'Calculate my benchmark',
                  icon: Icons.bolt_outlined,
                  onPressed: _submit,
                ),
                TextButton(
                  onPressed: _reset,
                  child: const Text('Clear form'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Results are computed instantly on your device — no backend or login required.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.receipt,
    required this.submissionLabel,
    required this.onReset,
    required this.onViewBenchmark,
  });

  final Map<String, dynamic> receipt;
  final String submissionLabel;
  final VoidCallback onReset;
  final VoidCallback onViewBenchmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = receipt['currency'] as String;
    final total = (receipt['total_compensation'] as num).toDouble();
    final median = (receipt['median'] as num).toDouble();
    final p25 = (receipt['p25'] as num).toDouble();
    final p75 = (receipt['p75'] as num).toDouble();
    final count = (receipt['count'] as num).toInt();
    final percentile = (receipt['percentile'] as num?)?.toDouble();
    final gap = (receipt['gap_to_median'] as num?)?.toDouble();
    final suppressed = receipt['suppressed'] == true;
    final suggestedAsk = gap != null && gap < 0 ? (median + (p75 - median) * 0.5) : null;

    return SectionCard(
      borderColor: AppColors.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_outlined,
                  color: AppColors.success, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Thank you for contributing anonymously',
                    style: theme.textTheme.titleLarge),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Instant local result for $submissionLabel · experience band '
              '${receipt['experience_level']}',
              style: theme.textTheme.bodySmall),
          if (receipt['scope'] != null)
            Text('Peer scope: ${receipt['scope']} · $count records',
                style: theme.textTheme.bodySmall?.copyWith(color: AppColors.tealDark)),
          const SizedBox(height: 14),
          if (suppressed) ...[
            StatTile(
              label: 'Your total pay',
              value: Formatters.currency(total, currency: currency, compact: true),
              caption: 'Annual base + bonus + equity',
              accent: AppColors.tealDark,
            ),
            const SizedBox(height: 12),
            InfoCallout(
              icon: Icons.privacy_tip_outlined,
              tone: InfoTone.warning,
              message: 'Only $count matching records in $currency. Aggregates are '
                  'suppressed until at least ${LocalSalaryEngine.minSampleSize} records exist '
                  'in this exact currency and filter set.',
            ),
          ] else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final countCols = constraints.maxWidth < 600 ? 2 : 4;
                final gapSize = AppSpacing.md;
                final width = (constraints.maxWidth - gapSize * (countCols - 1)) / countCols;
                final tiles = [
                  StatTile(
                    label: 'Your total pay',
                    value: Formatters.currency(total, currency: currency, compact: true),
                    caption: 'Annual base + bonus + equity',
                    accent: AppColors.tealDark,
                  ),
                  StatTile(
                    label: 'Your percentile',
                    value: percentile == null
                        ? '—'
                        : Formatters.ordinal(percentile.round()),
                    caption: 'Among $count matching records',
                    accent: AppColors.warning,
                  ),
                  StatTile(
                    label: 'Market median',
                    value: Formatters.currency(median, currency: currency, compact: true),
                    caption: '50th percentile in $currency',
                    accent: AppColors.navy,
                  ),
                  StatTile(
                    label: 'Gap to median',
                    value: gap == null
                        ? '—'
                        : '${gap >= 0 ? '+' : ''}${Formatters.currency(gap, currency: currency, compact: true)}',
                    caption: gap == null
                        ? 'No comparison available'
                        : gap >= 0
                            ? 'Above the market midpoint'
                            : 'Below the market midpoint',
                    accent: gap != null && gap < 0 ? AppColors.danger : AppColors.success,
                  ),
                ];
                return Wrap(
                  spacing: gapSize,
                  runSpacing: gapSize,
                  children: [for (final tile in tiles) SizedBox(width: width, child: tile)],
                );
              },
            ),
            const SizedBox(height: 12),
            InfoCallout(
              icon: Icons.insights_outlined,
              tone: InfoTone.info,
              message: 'Market range in $currency: p25 '
                  '${Formatters.currency(p25, currency: currency, compact: true)} · p75 '
                  '${Formatters.currency(p75, currency: currency, compact: true)} '
                  '(n=$count). ${suggestedAsk != null
                      ? 'A reasonable negotiation anchor is around '
                          '${Formatters.currency(suggestedAsk, currency: currency, compact: true)}.'
                      : 'Your pay is at or above the market median for these filters.'}',
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              PrimaryButton(label: 'Share another', onPressed: onReset),
              SecondaryButton(label: 'View benchmark', onPressed: onViewBenchmark),
            ],
          ),
        ],
      ),
    );
  }
}
