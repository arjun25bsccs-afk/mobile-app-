/// Shared option lists used by forms and filters.
abstract final class SalaryOptions {
  static const List<String> roles = [
    'Software Engineer',
    'Senior Software Engineer',
    'Engineering Manager',
    'Product Manager',
    'Data Analyst',
    'Data Scientist',
    'UX Designer',
    'QA Engineer',
    'DevOps Engineer',
    'Business Analyst',
    'HR Business Partner',
    'Finance Analyst',
  ];

  static const List<String> cities = [
    'Bengaluru',
    'Hyderabad',
    'Mumbai',
    'Delhi NCR',
    'Pune',
    'Chennai',
    'Kolkata',
    'Ahmedabad',
  ];

  static const List<String> experienceLevels = [
    '0-2 years',
    '3-5 years',
    '6-9 years',
    '10+ years',
  ];

  static const List<String> companySizes = [
    'Startup (1-50)',
    'Small (51-200)',
    'Mid-size (201-1000)',
    'Large (1001-5000)',
    'Enterprise (5000+)',
  ];

  static const List<String> currencies = ['INR', 'USD', 'EUR', 'GBP'];

  static const List<String> employmentTypes = [
    'Full-time',
    'Contract',
    'Part-time',
    'Internship',
  ];

  static String levelForYears(double years) {
    if (years <= 2) return experienceLevels[0];
    if (years <= 5) return experienceLevels[1];
    if (years <= 9) return experienceLevels[2];
    return experienceLevels[3];
  }
}

class SalarySubmission {
  const SalarySubmission({
    required this.role,
    required this.city,
    required this.experienceYears,
    required this.companySize,
    required this.annualBase,
    required this.bonus,
    required this.equity,
    required this.currency,
    required this.employmentType,
  });

  final String role;
  final String city;
  final double experienceYears;
  final String companySize;
  final double annualBase;
  final double bonus;
  final double equity;
  final String currency;
  final String employmentType;

  factory SalarySubmission.fromJson(Map<String, dynamic> json) => SalarySubmission(
        role: json['role'] as String,
        city: json['city'] as String,
        experienceYears: (json['experience_years'] as num).toDouble(),
        companySize: json['company_size'] as String,
        annualBase: (json['annual_base'] as num).toDouble(),
        bonus: (json['bonus'] as num).toDouble(),
        equity: (json['equity'] as num).toDouble(),
        currency: json['currency'] as String,
        employmentType: json['employment_type'] as String,
      );

  double get totalCompensation => annualBase + bonus + equity;
  String get experienceLevel => SalaryOptions.levelForYears(experienceYears);

  Map<String, dynamic> toJson() => {
        'role': role,
        'city': city,
        'experience_years': experienceYears,
        'company_size': companySize,
        'annual_base': annualBase,
        'bonus': bonus,
        'equity': equity,
        'currency': currency,
        'employment_type': employmentType,
      };
}

class CompensationStats {
  const CompensationStats({
    required this.min,
    required this.max,
    required this.mean,
    required this.median,
    required this.p25,
    required this.p75,
    required this.count,
    this.syntheticCount = 0,
    this.userSubmittedCount = 0,
    this.percentile,
  });

  factory CompensationStats.fromJson(Map<String, dynamic> json) => CompensationStats(
        min: (json['min'] as num?)?.toDouble() ?? 0,
        max: (json['max'] as num?)?.toDouble() ?? 0,
        mean: (json['mean'] as num?)?.toDouble() ?? 0,
        median: (json['median'] as num?)?.toDouble() ?? 0,
        p25: (json['p25'] as num?)?.toDouble() ?? 0,
        p75: (json['p75'] as num?)?.toDouble() ?? 0,
        count: (json['count'] as num?)?.toInt() ?? 0,
        syntheticCount: (json['synthetic_count'] as num?)?.toInt() ??
            (json['syntheticCount'] as num?)?.toInt() ??
            0,
        userSubmittedCount: (json['user_submitted_count'] as num?)?.toInt() ??
            (json['userSubmittedCount'] as num?)?.toInt() ??
            0,
        percentile: (json['percentile'] as num?)?.toDouble(),
      );

  final double min;
  final double max;
  final double mean;
  final double median;
  final double p25;
  final double p75;
  final int count;
  final int syntheticCount;
  final int userSubmittedCount;
  final double? percentile;

  bool get hasSynthetic => syntheticCount > 0;
  bool get hasUserSubmitted => userSubmittedCount > 0;
}

class TrendPoint {
  const TrendPoint({
    required this.period,
    required this.median,
    required this.count,
    this.syntheticCount = 0,
    this.userSubmittedCount = 0,
  });

  factory TrendPoint.fromJson(Map<String, dynamic> json) => TrendPoint(
        period: json['period'] as String,
        median: (json['median'] as num).toDouble(),
        count: (json['count'] as num).toInt(),
        syntheticCount: (json['synthetic_count'] as num?)?.toInt() ?? 0,
        userSubmittedCount: (json['user_submitted_count'] as num?)?.toInt() ?? 0,
      );

  final String period;
  final double median;
  final int count;
  final int syntheticCount;
  final int userSubmittedCount;
}

class DashboardData {
  const DashboardData({
    required this.stats,
    required this.trend,
    required this.byRole,
    required this.currency,
    this.minSampleSize = 5,
    this.insufficientData = false,
  });

  final CompensationStats stats;
  final List<TrendPoint> trend;
  final List<TrendPoint> byRole;
  final String currency;
  final int minSampleSize;
  final bool insufficientData;
}

class ComparisonGroup {
  const ComparisonGroup({
    required this.label,
    required this.median,
    required this.p25,
    required this.p75,
    required this.count,
  });

  factory ComparisonGroup.fromJson(Map<String, dynamic> json) => ComparisonGroup(
        label: json['label'] as String,
        median: (json['median'] as num).toDouble(),
        p25: (json['p25'] as num).toDouble(),
        p75: (json['p75'] as num).toDouble(),
        count: (json['count'] as num).toInt(),
      );

  final String label;
  final double median;
  final double p25;
  final double p75;
  final int count;
}

class ComparisonData {
  const ComparisonData({
    required this.groupA,
    required this.groupB,
    required this.medianDifference,
    required this.medianDifferencePercent,
    required this.currency,
    this.suppressed = false,
    this.message,
  });

  final ComparisonGroup groupA;
  final ComparisonGroup groupB;
  final double medianDifference;
  final double medianDifferencePercent;
  final String currency;
  final bool suppressed;
  final String? message;
}

/// Filters shared by benchmark, trends and dashboard requests.
class SalaryFilters {
  const SalaryFilters({
    this.role,
    this.city,
    this.experienceLevel,
    this.companySize,
    this.currency = 'INR',
  });

  final String? role;
  final String? city;
  final String? experienceLevel;
  final String? companySize;
  final String currency;

  Map<String, String> toQuery() => {
        if (role != null && role!.isNotEmpty) 'role': role!,
        if (city != null && city!.isNotEmpty) 'city': city!,
        if (experienceLevel != null && experienceLevel!.isNotEmpty)
          'experience_level': experienceLevel!,
        if (companySize != null && companySize!.isNotEmpty) 'company_size': companySize!,
        'currency': currency,
      };

  SalaryFilters copyWith({
    String? role,
    String? city,
    String? experienceLevel,
    String? companySize,
    String? currency,
    bool clearRole = false,
    bool clearCity = false,
    bool clearExperienceLevel = false,
    bool clearCompanySize = false,
  }) =>
      SalaryFilters(
        role: clearRole ? null : (role ?? this.role),
        city: clearCity ? null : (city ?? this.city),
        experienceLevel: clearExperienceLevel ? null : (experienceLevel ?? this.experienceLevel),
        companySize: clearCompanySize ? null : (companySize ?? this.companySize),
        currency: currency ?? this.currency,
      );
}
