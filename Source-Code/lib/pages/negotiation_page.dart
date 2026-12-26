import 'package:material_ui/material_ui.dart';
import '../models/salary_models.dart';
import '../services/api_service.dart';
import '../services/app_scopes.dart';
import '../services/demo_data.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/spacing.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Interactive negotiation planner with market anchors and checklists.
class NegotiationPage extends StatefulWidget {
  const NegotiationPage({super.key});

  @override
  State<NegotiationPage> createState() => _NegotiationPageState();
}

class _NegotiationPageState extends State<NegotiationPage> {
  final _formKey = GlobalKey<FormState>();
  final _offerController = TextEditingController();
  final _targetController = TextEditingController();
  final _marketController = TextEditingController();

  String _currency = 'INR';
  String? _role = SalaryOptions.roles[0];
  String? _city = SalaryOptions.cities[0];
  String _scenario = 'Job offer';
  CompensationStats? _anchor;
  bool _loadingAnchor = false;
  bool _offlineDemo = false;
  String? _anchorError;
  final Set<int> _checked = {};

  @override
  void dispose() {
    _offerController.dispose();
    _targetController.dispose();
    _marketController.dispose();
    super.dispose();
  }

  double? get _offer => double.tryParse(_offerController.text.replaceAll(',', ''));
  double? get _target => double.tryParse(_targetController.text.replaceAll(',', ''));
  double? get _market => double.tryParse(_marketController.text.replaceAll(',', ''));

  Future<void> _loadMarketAnchor() async {
    setState(() {
      _loadingAnchor = true;
      _anchorError = null;
    });
    try {
      final stats = await ApiScope.of(context).benchmarks(SalaryFilters(
        role: _role,
        city: _city,
        currency: _currency,
      ));
      if (!mounted) return;
      setState(() {
        _anchor = stats;
        _marketController.text = stats.median.toStringAsFixed(0);
        _offlineDemo = false;
        _loadingAnchor = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _anchorError = e.message;
        _loadingAnchor = false;
      });
    }
  }

  void _useDemoAnchor() {
    final stats = DemoData.benchmarks(SalaryFilters(
      role: _role,
      city: _city,
      currency: _currency,
    ));
    setState(() {
      _anchor = stats;
      _marketController.text = stats.median.toStringAsFixed(0);
      _offlineDemo = true;
      _anchorError = null;
    });
  }

  void _toggleChecklist(int index) {
    setState(() {
      if (_checked.contains(index)) {
        _checked.remove(index);
      } else {
        _checked.add(index);
      }
    });
  }

  static const List<String> _checklist = [
    'Research the median and p75 for your exact role, city and experience band.',
    'List quantifiable outcomes you delivered in the last 12 months.',
    'Decide your walk-away number (BATNA) before the conversation.',
    'Ask for the full compensation picture: base, bonus, equity and review cycle.',
    'Practice your opening range aloud and pause after stating it.',
    'Get the final offer and timeline in writing before accepting.',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final market = _market;
    final offer = _offer;
    final target = _target;
    final gap = (market != null && offer != null) ? market - offer : null;
    final gapPercent =
        (gap != null && offer != null && offer > 0) ? (gap / offer) * 100 : null;
    final targetPercent =
        (target != null && offer != null && offer > 0) ? ((target - offer) / offer) * 100 : null;
    final suggestedAsk = market != null && offer != null && market > offer
        ? (offer + (market - offer) * 0.75).roundToDouble()
        : null;

    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.responsivePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            title: 'Negotiation Tips & Planner',
            subtitle: 'Prepare an evidence-based ask for a job offer or performance appraisal.',
            trailing: const PillBadge(label: 'Private · on-device', icon: Icons.lock_outline),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoCallout(
            icon: Icons.info_outline,
            message: 'Guidance is illustrative, not financial or legal advice. '
                'Figures you enter stay in this session and are never uploaded.',
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('1. Set your scenario and currency', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'Job offer', label: Text('Job offer')),
                          ButtonSegment(value: 'Appraisal', label: Text('Appraisal')),
                          ButtonSegment(value: 'Counter-offer', label: Text('Counter-offer')),
                        ],
                        selected: {_scenario},
                        onSelectionChanged: (v) => setState(() => _scenario = v.first),
                      ),
                      SizedBox(
                        width: 130,
                        child: AppDropdown<String>(
                          label: 'Currency',
                          value: _currency,
                          items: [
                            for (final code in SalaryOptions.currencies)
                              DropdownMenuItem<String>(value: code, child: Text(code)),
                          ],
                          onChanged: (v) => setState(() => _currency = v ?? 'INR'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('2. Pull a market anchor (optional)', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCol = constraints.maxWidth >= 680;
                      final roleField = AppDropdown<String>(
                        label: 'Role',
                        value: _role,
                        items: [
                          for (final role in SalaryOptions.roles)
                            DropdownMenuItem<String>(value: role, child: Text(role)),
                        ],
                        onChanged: (v) => setState(() => _role = v),
                      );
                      final cityField = AppDropdown<String>(
                        label: 'City',
                        value: _city,
                        items: [
                          for (final city in SalaryOptions.cities)
                            DropdownMenuItem<String>(value: city, child: Text(city)),
                        ],
                        onChanged: (v) => setState(() => _city = v),
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          twoCol
                              ? Row(
                                  children: [
                                    Expanded(child: roleField),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(child: cityField),
                                  ],
                                )
                              : Column(
                                  children: [
                                    roleField,
                                    const SizedBox(height: 12),
                                    cityField,
                                  ],
                                ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              PrimaryButton(
                                label: 'Fetch market median',
                                icon: Icons.analytics_outlined,
                                isLoading: _loadingAnchor,
                                compact: true,
                                onPressed: _loadingAnchor ? null : _loadMarketAnchor,
                              ),
                              SecondaryButton(
                                label: 'Offline demo anchor',
                                onPressed: _useDemoAnchor,
                              ),
                            ],
                          ),
                          if (_anchorError != null) ...[
                            const SizedBox(height: 10),
                            InfoCallout(
                                icon: Icons.cloud_off_outlined,
                                tone: InfoTone.error,
                                message: _anchorError!,
                                action: TextButton(
                                    onPressed: _useDemoAnchor,
                                    child: const Text('Use demo'))),
                          ],
                          if (_anchor != null) ...[
                            const SizedBox(height: 10),
                            InfoCallout(
                              icon: Icons.science_outlined,
                              tone: _offlineDemo ? InfoTone.warning : InfoTone.info,
                              message: '${_offlineDemo ? 'Offline synthetic demo' : 'Market'} '
                                  'anchor for $_role in $_city ($_currency): median '
                                  '${Formatters.currency(_anchor!.median, currency: _currency, compact: true)}, '
                                  'p75 ${Formatters.currency(_anchor!.p75, currency: _currency, compact: true)} '
                                  '(n=${_anchor!.count}).',
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('3. Model your numbers', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCol = constraints.maxWidth >= 680;
                      final fields = <Widget>[
                        AppTextField(
                          controller: _offerController,
                          label: 'Current offer / salary ($_currency)',
                          hint: 'e.g. 1600000',
                          keyboardType: TextInputType.numberWithOptions(decimal: true),
                          validator: (v) => Validators.positiveNumber(v, 'current pay'),
                          onChanged: (_) => setState(() {}),
                        ),
                        AppTextField(
                          controller: _targetController,
                          label: 'Your target ($_currency, optional)',
                          hint: 'e.g. 2000000',
                          keyboardType: TextInputType.numberWithOptions(decimal: true),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? null
                              : Validators.positiveNumber(v, 'target'),
                          onChanged: (_) => setState(() {}),
                        ),
                        AppTextField(
                          controller: _marketController,
                          label: 'Market median ($_currency, optional)',
                          hint: 'Fetch above or enter manually',
                          keyboardType: TextInputType.numberWithOptions(decimal: true),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? null
                              : Validators.positiveNumber(v, 'market median'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ];
                      return twoCol
                          ? Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: fields[0]),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(child: fields[1]),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                fields[2],
                              ],
                            )
                          : Column(
                              children: [
                                for (final field in fields) ...[
                                  field,
                                  const SizedBox(height: 12),
                                ],
                              ],
                            );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth < 600 ? 1 : 3;
              final spacing = AppSpacing.md;
              final width = (constraints.maxWidth - spacing * (count - 1)) / count;
              final cards = [
                StatTile(
                  label: 'Gap to market median',
                  value: gap == null ? '—' : Formatters.currency(gap, currency: _currency, compact: true),
                  caption: gapPercent == null
                      ? 'Enter your offer and market median'
                      : '${Formatters.percent(gapPercent, signed: true)} vs median',
                  icon: Icons.compare_arrows_outlined,
                  accent: gap != null && gap < 0 ? AppColors.warning : AppColors.tealDark,
                ),
                StatTile(
                  label: 'Suggested opening ask',
                  value: suggestedAsk == null
                      ? '—'
                      : Formatters.currency(suggestedAsk, currency: _currency, compact: true),
                  caption: '75% of the way to median, rounded',
                  icon: Icons.flag_outlined,
                  accent: AppColors.navy,
                ),
                StatTile(
                  label: 'Your target uplift',
                  value: targetPercent == null
                      ? '—'
                      : Formatters.percent(targetPercent, signed: true),
                  caption: target == null ? 'Enter a target above' : 'Over current pay',
                  icon: Icons.trending_up_outlined,
                  accent: AppColors.navySoft,
                ),
              ];
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [for (final card in cards) SizedBox(width: width, child: card)],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Suggested phrasing · $_scenario', style: theme.textTheme.titleLarge),
                const SizedBox(height: 10),
                SelectableText(
                  _script(scenario: _scenario, suggestedAsk: suggestedAsk, currency: _currency),
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Preparation checklist (${_checked.length}/${_checklist.length})',
                    style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                for (int i = 0; i < _checklist.length; i++)
                  CheckboxListTile(
                    value: _checked.contains(i),
                    onChanged: (_) => _toggleChecklist(i),
                    title: Text(_checklist[i]),
                    activeColor: AppColors.tealDark,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoCallout(
            icon: Icons.gavel_outlined,
            message: 'Keep the conversation factual and collaborative: anchor on market '
                'ranges and measurable impact, ask about total compensation, and avoid '
                'sharing personal identifiers or another employer’s confidential data.',
          ),
        ],
      ),
    );
  }

  String _script({
    required String scenario,
    required double? suggestedAsk,
    required String currency,
  }) {
    final anchor = suggestedAsk == null
        ? 'a figure aligned with the market median for this role'
        : Formatters.currency(suggestedAsk, currency: currency);
    return switch (scenario) {
      'Appraisal' =>
        '“Over the past year I delivered [2–3 measurable outcomes]. Based on the '
            'current market median for my role and the scope I now own, I’d like to '
            'discuss adjusting my total compensation toward $anchor. Could we review '
            'the band and the criteria for getting there?”',
      'Counter-offer' =>
        '“I’m excited about the role and the team. I’m currently evaluating another '
            'option, so I’d like to make sure the total package is competitive. Based '
            'on market data for this role and city, I was hoping for something around '
            '$anchor in total annual compensation. Is there flexibility on base or equity?”',
      _ =>
        '“Thank you for the offer — I’m genuinely interested in the team and the '
            'impact of this role. Based on the market range for $_role in $_city and '
            'the experience I bring, I was hoping for a total package closer to '
            '$anchor. What flexibility is there on base, bonus or equity?”',
    };
  }
}
