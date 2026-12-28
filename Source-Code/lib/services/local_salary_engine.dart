import 'dart:math';

import '../models/salary_models.dart';

/// A single anonymous compensation record used only to compute aggregates.
/// Synthetic records are deterministic demonstration data; user-submitted
/// records stay on this device. Neither is ever exposed individually.
class _SalaryRecord {
  const _SalaryRecord({
    required this.role,
    required this.city,
    required this.experienceLevel,
    required this.companySize,
    required this.totalCompensation,
    required this.currency,
    required this.date,
    required this.synthetic,
  });

  final String role;
  final String city;
  final String experienceLevel;
  final String companySize;
  final double totalCompensation;
  final String currency;
  final String date; // ISO date, e.g. 2026-03-14
  final bool synthetic;
}

/// Computes every PayLens result locally and synchronously from built-in
/// synthetic demonstration records plus on-device anonymous submissions.
/// No network calls, no server, no waiting, no raw records displayed.
class LocalSalaryEngine {
  LocalSalaryEngine({Iterable<SalarySubmission>? initialSubmissions}) {
    _syntheticRecords = _SyntheticCatalog.records;
    restore(initialSubmissions ?? const []);
  }

  static const int minSampleSize = 5;
  static const int seed = 20261226;
  static const List<String> _monthLabels = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  late final List<_SalaryRecord> _syntheticRecords;
  final List<_SalaryRecord> _userRecords = [];
  List<_SalaryRecord> _allRecords = const [];

  final List<SalarySubmission> _savedSubmissions = [];

  int get syntheticCount => _syntheticRecords.length;
  int get userSubmissionCount => _savedSubmissions.length;
  int get totalRecordCount => _allRecords.length;
  List<SalarySubmission> get userSubmissions => List.unmodifiable(_savedSubmissions);

  /// Replaces on-device anonymous submissions (used when restoring preferences).
  void restore(Iterable<SalarySubmission> submissions) {
    _savedSubmissions
      ..clear()
      ..addAll(submissions);
    _userRecords
      ..clear()
      ..addAll(_savedSubmissions.map(_userRecord));
    _rebuild();
  }

  void _rebuild() => _allRecords = [..._syntheticRecords, ..._userRecords];

  _SalaryRecord _userRecord(SalarySubmission submission) => _SalaryRecord(
        role: submission.role,
        city: submission.city,
        experienceLevel: submission.experienceLevel,
        companySize: submission.companySize,
        totalCompensation: submission.totalCompensation,
        currency: submission.currency,
        date: DateTime.now().toIso8601String().substring(0, 10),
        synthetic: false,
      );

  List<_SalaryRecord> _matching(SalaryFilters filters) => _allRecords.where((row) {
        if (row.currency != filters.currency) return false;
        if (filters.role != null && row.role != filters.role) return false;
        if (filters.city != null && row.city != filters.city) return false;
        if (filters.experienceLevel != null &&
            row.experienceLevel != filters.experienceLevel) {
          return false;
        }
        if (filters.companySize != null && row.companySize != filters.companySize) {
          return false;
        }
        return true;
      }).toList();

  DashboardData dashboard(SalaryFilters filters, {double? salary}) {
    final rows = _matching(filters);
    final stats = _summarize(rows, salary: salary);
    final monthly = _series(rows, 'month');
    final trend = monthly.length > 8 ? monthly.sublist(monthly.length - 8) : monthly;

    final byRole = <String, List<double>>{};
    for (final row in rows) {
      byRole.putIfAbsent(row.role, () => []).add(row.totalCompensation);
    }
    final rolePoints = byRole.entries
        .where((entry) => entry.value.length >= minSampleSize)
        .map((entry) {
          final values = List<double>.from(entry.value)..sort();
          return TrendPoint(
            period: entry.key,
            median: _percentile(values, 50),
            count: values.length,
            syntheticCount: values.length,
          );
        })
        .toList()
      ..sort((a, b) => b.median.compareTo(a.median));

    return DashboardData(
      stats: stats,
      trend: trend,
      byRole: rolePoints,
      currency: filters.currency,
      minSampleSize: minSampleSize,
      insufficientData: stats.count < minSampleSize,
    );
  }

  CompensationStats benchmarks(SalaryFilters filters, {double? salary}) =>
      _summarize(_matching(filters), salary: salary);

  List<TrendPoint> trends(SalaryFilters filters, {required String period}) =>
      _series(_matching(filters), period == 'quarter' ? 'quarter' : 'month');

  ComparisonData comparison({
    required String metric,
    required String valueA,
    required String valueB,
    required String currency,
  }) {
    final byValue = <String, List<_SalaryRecord>>{
      valueA: _matching(SalaryFilters(currency: currency)).where((row) => _groupValue(row, metric) == valueA).toList(),
      valueB: _matching(SalaryFilters(currency: currency)).where((row) => _groupValue(row, metric) == valueB).toList(),
    };
    final statsA = _summarize(byValue[valueA] ?? const []);
    final statsB = _summarize(byValue[valueB] ?? const []);
    final suppressed = statsA.count < minSampleSize || statsB.count < minSampleSize;
    final difference = statsB.median - statsA.median;
    final percent = statsA.median > 0 && !suppressed
        ? (difference / statsA.median) * 100
        : 0.0;
    return ComparisonData(
      groupA: ComparisonGroup(
        label: valueA,
        median: statsA.median,
        p25: statsA.p25,
        p75: statsA.p75,
        count: statsA.count,
      ),
      groupB: ComparisonGroup(
        label: valueB,
        median: statsB.median,
        p25: statsB.p25,
        p75: statsB.p75,
        count: statsB.count,
      ),
      medianDifference: suppressed ? 0.0 : difference,
      medianDifferencePercent: percent,
      currency: currency,
      suppressed: suppressed,
      message: suppressed
          ? 'Each group needs at least $minSampleSize records in $currency. '
              'Try broader groups or another currency.'
          : valueA == valueB
              ? 'Choose two different groups to compare.'
              : null,
    );
  }

  /// Immediately adds the anonymous submission to local records and returns
  /// the computed result so the UI can show output without any waiting.
  Map<String, dynamic> submitSalary(SalarySubmission submission) {
    final record = _userRecord(submission);
    _savedSubmissions.add(submission);
    _userRecords.add(record);
    _rebuild();

    // Try the exact filter set first, then broaden one dimension at a time
    // (never across currencies) so every valid input yields an instant result
    // while still respecting the minimum-5 anonymity rule.
    final candidates = <SalaryFilters>[
      SalaryFilters(
        role: submission.role,
        city: submission.city,
        experienceLevel: submission.experienceLevel,
        companySize: submission.companySize,
        currency: submission.currency,
      ),
      SalaryFilters(
        role: submission.role,
        city: submission.city,
        experienceLevel: submission.experienceLevel,
        currency: submission.currency,
      ),
      SalaryFilters(
        role: submission.role,
        city: submission.city,
        currency: submission.currency,
      ),
      SalaryFilters(role: submission.role, currency: submission.currency),
      SalaryFilters(currency: submission.currency),
    ];
    CompensationStats? stats;
    SalaryFilters? resolved;
    for (final candidate in candidates) {
      final result = benchmarks(candidate, salary: submission.totalCompensation);
      if (result.count >= minSampleSize) {
        stats = result;
        resolved = candidate;
        break;
      }
    }
    stats ??= benchmarks(candidates.first, salary: submission.totalCompensation);
    resolved ??= candidates.first;
    final suppressed = stats.count < minSampleSize;
    return {
      'total_compensation': submission.totalCompensation,
      'experience_level': submission.experienceLevel,
      'currency': submission.currency,
      'scope': _describeScope(resolved),
      'data_source': 'user_submitted',
      'percentile': stats.percentile,
      'median': stats.median,
      'p25': stats.p25,
      'p75': stats.p75,
      'count': stats.count,
      'suppressed': suppressed,
      'gap_to_median':
          suppressed ? null : submission.totalCompensation - stats.median,
    };
  }

  String _describeScope(SalaryFilters filters) => [
        if (filters.role != null) filters.role,
        if (filters.city != null) filters.city,
        if (filters.experienceLevel != null) filters.experienceLevel,
        if (filters.companySize != null) filters.companySize,
        filters.currency,
      ].join(' · ');

  String _groupValue(_SalaryRecord row, String metric) => switch (metric) {
        'city' => row.city,
        'experience' => row.experienceLevel,
        _ => row.role,
      };

  CompensationStats _summarize(List<_SalaryRecord> rows, {double? salary}) {
    final values = rows.map((r) => r.totalCompensation).toList()..sort();
    final count = values.length;
    final synthetic = rows.where((r) => r.synthetic).length;
    if (count < minSampleSize) {
      return CompensationStats(
        min: 0, max: 0, mean: 0, median: 0, p25: 0, p75: 0,
        count: count,
        syntheticCount: synthetic,
        userSubmittedCount: count - synthetic,
      );
    }
    return CompensationStats(
      min: values.first,
      max: values.last,
      mean: values.fold<double>(0, (sum, v) => sum + v) / count,
      median: _percentile(values, 50),
      p25: _percentile(values, 25),
      p75: _percentile(values, 75),
      count: count,
      syntheticCount: synthetic,
      userSubmittedCount: count - synthetic,
      percentile: salary == null || salary <= 0 ? null : _percentileRank(values, salary),
    );
  }

  List<TrendPoint> _series(List<_SalaryRecord> rows, String period) {
    final buckets = <String, _Bucket>{};
    for (final row in rows) {
      final year = row.date.substring(0, 4);
      final month = int.tryParse(row.date.substring(5, 7)) ?? 1;
      final key = period == 'quarter'
          ? '$year-Q${(month + 2) ~/ 3}'
          : row.date.substring(0, 7);
      final label = period == 'quarter' ? key : '${_monthLabels[month - 1]} $year';
      final bucket = buckets.putIfAbsent(key, () => _Bucket(label: label));
      bucket.values.add(row.totalCompensation);
      if (row.synthetic) bucket.syntheticCount++;
    }
    final keys = buckets.keys.toList()..sort();
    final points = <TrendPoint>[];
    for (final key in keys) {
      final bucket = buckets[key]!;
      if (bucket.values.length < minSampleSize) continue;
      final values = List<double>.from(bucket.values)..sort();
      points.add(TrendPoint(
        period: bucket.label,
        median: _percentile(values, 50),
        count: values.length,
        syntheticCount: bucket.syntheticCount,
        userSubmittedCount: values.length - bucket.syntheticCount,
      ));
    }
    return points;
  }

  static double _percentile(List<double> sorted, double q) {
    if (sorted.isEmpty) return 0;
    if (sorted.length == 1) return sorted.first;
    final position = (q / 100) * (sorted.length - 1);
    final lower = position.floor();
    final upper = position.ceil();
    if (lower == upper) return sorted[lower];
    final weight = position - lower;
    return sorted[lower] * (1 - weight) + sorted[upper] * weight;
  }

  static double _percentileRank(List<double> sorted, double salary) {
    if (sorted.isEmpty) return 0;
    final below = sorted.where((value) => value <= salary).length;
    return (below / sorted.length) * 100;
  }
}

class _Bucket {
  _Bucket({required this.label});

  final String label;
  final List<double> values = [];
  int syntheticCount = 0;
}

/// Deterministic, clearly labelled SYNTHETIC demonstration catalogue.
/// Mirrors the former offline seed logic so figures remain repeatable and
/// currencies are kept strictly separate.
abstract final class _SyntheticCatalog {
  static final List<_SalaryRecord> records = generate();

  static const List<String> months = [
    '2026-03', '2026-04', '2026-05', '2026-06',
    '2026-07', '2026-08', '2026-09', '2026-10',
  ];

  static const Map<String, double> roleFactor = {
    'Software Engineer': 1.0,
    'Senior Software Engineer': 1.28,
    'Engineering Manager': 1.56,
    'Product Manager': 1.34,
    'Data Analyst': 0.84,
    'Data Scientist': 1.36,
    'UX Designer': 0.96,
    'QA Engineer': 0.80,
    'DevOps Engineer': 1.18,
    'Business Analyst': 0.90,
    'HR Business Partner': 0.76,
    'Finance Analyst': 0.82,
  };

  static const Map<String, double> cityFactor = {
    'Bengaluru': 1.18,
    'Hyderabad': 1.04,
    'Mumbai': 1.12,
    'Delhi NCR': 1.06,
    'Pune': 0.96,
    'Chennai': 0.94,
    'Kolkata': 0.84,
    'Ahmedabad': 0.82,
  };

  static const Map<String, double> levelFactor = {
    '0-2 years': 0.62,
    '3-5 years': 1.0,
    '6-9 years': 1.48,
    '10+ years': 2.04,
  };

  static const Map<String, double> sizeFactor = {
    'Startup (1-50)': 0.88,
    'Small (51-200)': 0.95,
    'Mid-size (201-1000)': 1.02,
    'Large (1001-5000)': 1.12,
    'Enterprise (5000+)': 1.2,
  };

  static List<_SalaryRecord> generate() {
    final rng = Random(LocalSalaryEngine.seed);
    final records = <_SalaryRecord>[];

    for (final role in SalaryOptions.roles) {
      for (final city in SalaryOptions.cities) {
        for (final level in SalaryOptions.experienceLevels) {
          for (final size in SalaryOptions.companySizes) {
            for (int variant = 0; variant < 5; variant++) {
              final monthIndex = (SalaryOptions.roles.indexOf(role) * 3 +
                      SalaryOptions.cities.indexOf(city) +
                      SalaryOptions.experienceLevels.indexOf(level) +
                      SalaryOptions.companySizes.indexOf(size) +
                      variant) %
                  months.length;
              records.add(_makeRow(
                rng, role, city, level, size, 'INR',
                '${months[monthIndex]}-${_day(rng)}', 1.0,
              ));
            }
          }
        }
      }
    }

    // Smaller USD / EUR / GBP sets demonstrate strict currency separation
    // while giving every currency enough records for an instant benchmark.
    const foreignCurrencies = {'USD': 1 / 85, 'EUR': 1 / 92, 'GBP': 1 / 108};
    for (final entry in foreignCurrencies.entries) {
      for (final role in SalaryOptions.roles.take(4)) {
        for (final city in const ['Bengaluru', 'Mumbai']) {
          for (final level in SalaryOptions.experienceLevels) {
            for (final size in SalaryOptions.companySizes.take(3)) {
              for (int variant = 0; variant < 5; variant++) {
                final monthIndex = (SalaryOptions.roles.indexOf(role) * 3 +
                        SalaryOptions.cities.indexOf(city) +
                        SalaryOptions.experienceLevels.indexOf(level) +
                        SalaryOptions.companySizes.indexOf(size) +
                        variant) %
                    months.length;
                records.add(_makeRow(
                  rng, role, city, level, size, entry.key,
                  '${months[monthIndex]}-${_day(rng)}', entry.value,
                ));
              }
            }
          }
        }
      }
    }
    return records;
  }

  static int _day(Random rng) => 4 + rng.nextInt(22);

  static _SalaryRecord _makeRow(
    Random rng,
    String role,
    String city,
    String level,
    String size,
    String currency,
    String date,
    double scale,
  ) {
    final base = 880000 *
        roleFactor[role]! *
        cityFactor[city]! *
        levelFactor[level]! *
        sizeFactor[size]! *
        scale *
        (0.84 + rng.nextDouble() * 0.34);
    final annualBase = (base / 1000).round() * 1000.0;
    final bonus = (annualBase * (0.04 + rng.nextDouble() * 0.14) / 1000).round() * 1000.0;
    double equityShare = 0.02 + rng.nextDouble() * 0.08;
    if (size == 'Startup (1-50)' || size == 'Enterprise (5000+)') {
      equityShare = 0.05 + rng.nextDouble() * 0.19;
    }
    final equity = (annualBase * equityShare / 1000).round() * 1000.0;
    return _SalaryRecord(
      role: role,
      city: city,
      experienceLevel: level,
      companySize: size,
      totalCompensation: annualBase + bonus + equity,
      currency: currency,
      date: date,
      synthetic: true,
    );
  }
}
