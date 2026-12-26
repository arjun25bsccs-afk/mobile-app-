import 'package:material_ui/material_ui.dart';
import '../models/salary_models.dart';
import '../services/api_service.dart';
import '../services/app_scopes.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/routes.dart';
import '../styles/spacing.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Anonymous salary submission form. No identity or employer fields exist.
class ShareSalaryPage extends StatefulWidget {
  const ShareSalaryPage({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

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
  bool _submitting = false;
  String? _error;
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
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
    try {
      final response = await ApiScope.of(context).submitSalary(submission);
      if (!mounted) return;
      setState(() {
        _receipt = response['data'] as Map<String, dynamic>?;
        _submitting = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    }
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
      _error = null;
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
            subtitle: 'Contribute one aggregated data point to help peers negotiate fairly.',
            trailing: const PillBadge(
              label: 'No account required',
              icon: Icons.lock_outline,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoCallout(
            icon: Icons.privacy_tip_outlined,
            tone: InfoTone.info,
            message: 'We never ask for your name, email, phone number, employer name, '
                'or employee ID. Only role, city, experience band, company size and pay '
                'figures are stored, and only aggregates are ever displayed.',
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_receipt != null)
            SectionCard(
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
                  const SizedBox(height: 10),
                  Text(
                    'Recorded total compensation: ${Formatters.currency(
                      (_receipt!['total_compensation'] as num?)?.toDouble() ?? _total,
                      currency: _currency,
                    )}. Your experience band is ${_receipt!['experience_level'] ?? 'recorded'} '
                    'and it is included only in aggregate statistics (minimum 5 records).',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    children: [
                      PrimaryButton(label: 'Share another', onPressed: _reset),
                      SecondaryButton(
                          label: 'View benchmark',
                          onPressed: () => (widget.onNavigate ?? NavigationScope.of(context))(
                              AppRoutes.benchmark)),
                    ],
                  ),
                ],
              ),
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
                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: Column(children: left)),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: Column(children: right)),
                          ],
                        ),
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
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            InfoCallout(
              icon: Icons.error_outline,
              tone: InfoTone.error,
              message: _error!,
            ),
          ],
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
                  label: 'Submit anonymously',
                  icon: Icons.lock_outline,
                  isLoading: _submitting,
                  onPressed: _submitting ? null : _submit,
                ),
                TextButton(
                  onPressed: _submitting ? null : _reset,
                  child: const Text('Clear form'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Submissions require a running backend. Nothing is sent if the API is offline.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
