import 'package:material_ui/material_ui.dart';
import '../models/salary_models.dart';
import '../styles/components.dart';
import '../styles/spacing.dart';

/// Shared responsive filter controls for dashboard, benchmark and trends.
class FilterPanel extends StatelessWidget {
  const FilterPanel({
    super.key,
    required this.filters,
    required this.onChanged,
    this.showCompanySize = true,
    this.showReset = true,
  });

  final SalaryFilters filters;
  final ValueChanged<SalaryFilters> onChanged;
  final bool showCompanySize;
  final bool showReset;

  @override
  Widget build(BuildContext context) {
    final hasExtra = filters.role != null ||
        filters.city != null ||
        filters.experienceLevel != null ||
        filters.companySize != null;
    return SectionCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth < 560
              ? 1
              : constraints.maxWidth < 940
                  ? 2
                  : showCompanySize ? 5 : 4;
          final gap = AppSpacing.md;
          final itemWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
          List<Widget> fields = [
            _dropdown<String>(
              label: 'Job role',
              value: filters.role,
              items: SalaryOptions.roles,
              icon: Icons.work_outline,
              onChanged: (v) => onChanged(filters.copyWith(role: v, clearRole: v == null)),
            ),
            _dropdown<String>(
              label: 'City',
              value: filters.city,
              items: SalaryOptions.cities,
              icon: Icons.location_city_outlined,
              onChanged: (v) => onChanged(filters.copyWith(city: v, clearCity: v == null)),
            ),
            _dropdown<String>(
              label: 'Experience',
              value: filters.experienceLevel,
              items: SalaryOptions.experienceLevels,
              icon: Icons.timeline_outlined,
              onChanged: (v) => onChanged(
                  filters.copyWith(experienceLevel: v, clearExperienceLevel: v == null)),
            ),
            if (showCompanySize)
              _dropdown<String>(
                label: 'Company size',
                value: filters.companySize,
                items: SalaryOptions.companySizes,
                icon: Icons.business_outlined,
                onChanged: (v) =>
                    onChanged(filters.copyWith(companySize: v, clearCompanySize: v == null)),
              ),
            _dropdown<String>(
              label: 'Currency',
              value: filters.currency,
              items: SalaryOptions.currencies,
              icon: Icons.payments_outlined,
              onChanged: (v) => onChanged(filters.copyWith(currency: v)),
            ),
          ];
          if (showReset && hasExtra) {
            fields = [...fields, TextButton.icon(
              onPressed: () => onChanged(SalaryFilters(currency: filters.currency)),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Reset filters'),
            )];
          }
          return Wrap(
            spacing: gap,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [for (final field in fields) SizedBox(width: itemWidth, child: field)],
          );
        },
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<T> items,
    required IconData icon,
    required ValueChanged<T?> onChanged,
  }) =>
      AppDropdown<T>(
        label: label,
        value: value,
        prefixIcon: icon,
        items: [
          DropdownMenuItem<T>(
            value: null as T?,
            child: Text('All ${label.toLowerCase()}'),
          ),
          for (final item in items)
            DropdownMenuItem<T>(value: item, child: Text('$item')),
        ],
        onChanged: onChanged,
      );
}
