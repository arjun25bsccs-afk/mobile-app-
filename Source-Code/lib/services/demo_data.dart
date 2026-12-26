import '../models/salary_models.dart';

/// Offline synthetic fallback used only when the backend cannot be reached
/// and the user opts into "View offline demo data". Never represents real pay.
abstract final class DemoData {
  static DashboardData dashboard(SalaryFilters filters, {double? salary}) {
    final roleFactor = _roleFactor(filters.role);
    final cityFactor = _cityFactor(filters.city);
    final expFactor = _experienceFactor(filters.experienceLevel);
    final sizeFactor = 1.0;
    final base = 950000.0 * roleFactor * cityFactor * expFactor * sizeFactor;
    final stats = CompensationStats(
      min: base * 0.68,
      p25: base * 0.84,
      median: base,
      mean: base * 1.04,
      p75: base * 1.24,
      max: base * 1.55,
      count: 128,
      syntheticCount: 128,
      percentile: salary == null || salary <= 0
          ? null
          : (salary / base * 50).clamp(1.0, 99.0).roundToDouble(),
    );
    return DashboardData(
      stats: stats,
      trend: _trend(base, 'month'),
      byRole: _roleBreakdown(filters.currency),
      currency: filters.currency,
      insufficientData: false,
      offlineDemo: true,
    );
  }

  static CompensationStats benchmarks(SalaryFilters filters, {double? salary}) {
    final base = 950000.0 *
        _roleFactor(filters.role) *
        _cityFactor(filters.city) *
        _experienceFactor(filters.experienceLevel) *
        _sizeFactor(filters.companySize);
    return CompensationStats(
      min: base * 0.68,
      p25: base * 0.84,
      median: base,
      mean: base * 1.04,
      p75: base * 1.24,
      max: base * 1.55,
      count: 84,
      syntheticCount: 84,
      percentile: salary == null || salary <= 0
          ? null
          : (salary / base * 50).clamp(1.0, 99.0).roundToDouble(),
    );
  }

  static List<TrendPoint> trends(SalaryFilters filters, String period) {
    final base = 950000.0 *
        _roleFactor(filters.role) *
        _cityFactor(filters.city) *
        _experienceFactor(filters.experienceLevel);
    return _trend(base, period);
  }

  static ComparisonData comparison({
    required String metric,
    required String valueA,
    required String valueB,
    required String currency,
  }) {
    final a = _factorForMetric(metric, valueA);
    final b = _factorForMetric(metric, valueB);
    final medianA = 950000.0 * a;
    final medianB = 950000.0 * b;
    final diff = medianB - medianA;
    return ComparisonData(
      groupA: ComparisonGroup(
          label: valueA, median: medianA, p25: medianA * 0.84, p75: medianA * 1.24, count: 72),
      groupB: ComparisonGroup(
          label: valueB, median: medianB, p25: medianB * 0.84, p75: medianB * 1.24, count: 64),
      medianDifference: diff,
      medianDifferencePercent: medianA == 0 ? 0 : (diff / medianA) * 100,
      currency: currency,
      offlineDemo: true,
    );
  }

  static List<TrendPoint> _trend(double base, String period) {
    if (period == 'quarter') {
      return List.generate(6, (i) {
        final factor = 0.92 + (i * 0.028);
        return TrendPoint(
            period: 'Q${(i % 4) + 1} ${2025 + (i ~/ 4)}',
            median: base * factor,
            count: 34 + i * 4,
            syntheticCount: 34 + i * 4);
      });
    }
    return List.generate(8, (i) {
      const months = ['Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct'];
      final factor = 0.91 + (i * 0.016);
      return TrendPoint(
          period: '${months[i]} 2026',
          median: base * factor,
          count: 26 + i * 3,
          syntheticCount: 26 + i * 3);
    });
  }

  static List<TrendPoint> _roleBreakdown(String currency) {
    final roles = ['Software Engineer', 'Product Manager', 'Data Scientist', 'UX Designer'];
    return roles.map((role) {
      final median = 950000.0 * _roleFactor(role) * 1.35;
      return TrendPoint(period: role, median: median, count: 48, syntheticCount: 48);
    }).toList();
  }

  static double _factorForMetric(String metric, String value) => switch (metric) {
        'role' => _roleFactor(value),
        'city' => _cityFactor(value),
        _ => _experienceFactor(value),
      };

  static double _roleFactor(String? role) => switch (role) {
        'Engineering Manager' => 1.55,
        'Product Manager' => 1.32,
        'Data Scientist' => 1.35,
        'DevOps Engineer' => 1.18,
        'Senior Software Engineer' => 1.28,
        'UX Designer' => 0.98,
        'Data Analyst' => 0.86,
        'QA Engineer' => 0.82,
        'HR Business Partner' => 0.78,
        'Finance Analyst' => 0.84,
        'Business Analyst' => 0.92,
        _ => 1.0,
      };

  static double _cityFactor(String? city) => switch (city) {
        'Bengaluru' => 1.18,
        'Mumbai' => 1.12,
        'Delhi NCR' => 1.06,
        'Hyderabad' => 1.04,
        'Pune' => 0.96,
        'Chennai' => 0.95,
        'Kolkata' => 0.84,
        'Ahmedabad' => 0.82,
        _ => 1.0,
      };

  static double _experienceFactor(String? level) => switch (level) {
        '0-2 years' => 0.62,
        '3-5 years' => 1.0,
        '6-9 years' => 1.48,
        '10+ years' => 2.05,
        _ => 1.0,
      };

  static double _sizeFactor(String? size) => switch (size) {
        'Startup (1-50)' => 0.88,
        'Small (51-200)' => 0.95,
        'Mid-size (201-1000)' => 1.02,
        'Large (1001-5000)' => 1.12,
        'Enterprise (5000+)' => 1.2,
        _ => 1.0,
      };
}
