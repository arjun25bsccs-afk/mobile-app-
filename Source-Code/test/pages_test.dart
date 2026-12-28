import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:career_specific_applications/main.dart';
import 'package:career_specific_applications/models/salary_models.dart';
import 'package:career_specific_applications/models/user_profile.dart';
import 'package:career_specific_applications/services/local_salary_engine.dart';
import 'package:career_specific_applications/services/app_scopes.dart';
import 'package:career_specific_applications/styles/routes.dart';

const UserProfile _testProfile = UserProfile(
  alias: 'Test User',
  role: 'Software Engineer',
  city: 'Bengaluru',
  currency: 'INR',
);

Future<void> _pumpAt(WidgetTester tester, Size size, Widget widget) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(widget);
  await tester.pumpAndSettle();
}

void main() {
  group('LocalSalaryEngine', () {
    test('generates deterministic synthetic records with strict currency separation', () {
      final first = LocalSalaryEngine();
      final second = LocalSalaryEngine();
      expect(first.syntheticCount, 11040);
      expect(first.dashboard(const SalaryFilters(currency: 'INR')).stats.count,
          second.dashboard(const SalaryFilters(currency: 'INR')).stats.count);
      expect(first.dashboard(const SalaryFilters(currency: 'INR')).stats.median,
          second.dashboard(const SalaryFilters(currency: 'INR')).stats.median);
      expect(first.dashboard(const SalaryFilters(currency: 'EUR')).stats.count,
          lessThan(first.dashboard(const SalaryFilters(currency: 'INR')).stats.count));
      expect(first.dashboard(const SalaryFilters(currency: 'INR')).stats.median,
          greaterThan(first.dashboard(const SalaryFilters(currency: 'USD')).stats.median * 50));
      expect(first.dashboard(const SalaryFilters(currency: 'INR')).stats.median,
          greaterThan(first.dashboard(const SalaryFilters(currency: 'EUR')).stats.median * 50));
    });

    test('suppresses aggregates below five matching records and computes percentiles', () {
      final engine = LocalSalaryEngine();
      final narrow = engine.benchmarks(
        const SalaryFilters(
          role: 'Finance Analyst',
          city: 'Ahmedabad',
          experienceLevel: '0-2 years',
          companySize: 'Enterprise (5000+)',
          currency: 'EUR',
        ),
        salary: 1600000,
      );
      expect(narrow.count, lessThan(LocalSalaryEngine.minSampleSize));
      expect(narrow.median, 0);
      expect(narrow.percentile, isNull);

      final exact = SalaryFilters(
        role: 'Software Engineer',
        city: 'Bengaluru',
        experienceLevel: '3-5 years',
        companySize: 'Startup (1-50)',
        currency: 'INR',
      );
      final stats = engine.benchmarks(exact, salary: 1600000);
      expect(stats.count, greaterThanOrEqualTo(LocalSalaryEngine.minSampleSize));
      expect(stats.median, greaterThan(0));
      expect(stats.percentile, greaterThan(0));
      expect(stats.percentile, lessThanOrEqualTo(100));
    });

    test('submission returns immediate output and feeds later aggregates', () {
      final engine = LocalSalaryEngine();
      final submission = SalarySubmission(
        role: 'Software Engineer',
        city: 'Bengaluru',
        experienceYears: 4,
        companySize: 'Mid-size (201-1000)',
        annualBase: 1800000,
        bonus: 200000,
        equity: 0,
        currency: 'INR',
        employmentType: 'Full-time',
      );
      final receipt = engine.submitSalary(submission);
      expect(engine.userSubmissionCount, 1);
      expect(receipt['total_compensation'], 2000000);
      expect(receipt['experience_level'], '3-5 years');
      expect(receipt['currency'], 'INR');
      expect(receipt['data_source'], 'user_submitted');
      expect(receipt['scope'], contains('INR'));
      expect(receipt['percentile'], isA<double>());
      expect(receipt['median'], isA<double>());
      expect(receipt['suppressed'], isFalse);
      expect(engine.dashboard(const SalaryFilters(currency: 'INR')).stats.userSubmittedCount, 1);

      // Every supported currency and even an uncommon filter combo yields
      // immediate output via scope broadening within the same currency.
      for (final currency in SalaryOptions.currencies) {
        final receipt = engine.submitSalary(SalarySubmission(
          role: 'Finance Analyst',
          city: 'Ahmedabad',
          experienceYears: 11,
          companySize: 'Enterprise (5000+)',
          annualBase: 90000,
          bonus: 10000,
          equity: 0,
          currency: currency,
          employmentType: 'Full-time',
        ));
        expect(receipt['currency'], currency);
        expect(receipt['suppressed'], isFalse);
        expect(receipt['percentile'], isA<double>());
        expect(receipt['median'], greaterThan(0));
        expect(receipt['scope'], contains(currency));
      }
    });

    test('comparison and trends compute locally from matching groups', () {
      final engine = LocalSalaryEngine();
      final comparison = engine.comparison(
        metric: 'role',
        valueA: 'Software Engineer',
        valueB: 'Product Manager',
        currency: 'INR',
      );
      expect(comparison.suppressed, isFalse);
      expect(comparison.groupA.count, greaterThanOrEqualTo(5));
      expect(comparison.groupB.count, greaterThanOrEqualTo(5));
      expect(comparison.medianDifference, greaterThan(0));
      final gbpComparison = engine.comparison(
        metric: 'role',
        valueA: 'Software Engineer',
        valueB: 'Product Manager',
        currency: 'GBP',
      );
      expect(gbpComparison.currency, 'GBP');
      expect(gbpComparison.groupA.median, lessThan(comparison.groupA.median ~/ 50));
      expect(
        engine.comparison(
          metric: 'role',
          valueA: 'Software Engineer',
          valueB: 'Product Manager',
          currency: 'EUR',
        ).currency,
        'EUR',
      );

      final monthly = engine.trends(const SalaryFilters(currency: 'INR'), period: 'month');
      final quarterly = engine.trends(const SalaryFilters(currency: 'INR'), period: 'quarter');
      expect(monthly.length, greaterThanOrEqualTo(2));
      expect(quarterly.length, greaterThanOrEqualTo(2));
      expect(monthly.every((p) => p.count >= 5), isTrue);
    });
  });

  for (final route in AppRoutes.all.skip(1)) {
    testWidgets('$route renders without errors at mobile and desktop widths', (tester) async {
      for (final size in [const Size(390, 844), const Size(1280, 800)]) {
        await _pumpAt(
          tester,
          size,
          CareerSpecificApp(
            engine: LocalSalaryEngine(),
            initialProfile: _testProfile,
          ),
        );
        final navigator = Navigator.of(tester.element(find.byType(Navigator)));
        navigator.pushNamed(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (route == AppRoutes.dashboard) {
          expect(find.text('Dashboard'), findsWidgets);
          expect(find.text('Median total pay'), findsOneWidget);
        } else if (route == AppRoutes.benchmark) {
          expect(find.text('Salary Benchmark'), findsOneWidget);
          expect(find.text('Market compensation range · INR'), findsOneWidget);
        } else if (route == AppRoutes.share) {
          expect(find.text('Share your salary anonymously'), findsOneWidget);
        } else if (route == AppRoutes.trends) {
          expect(find.text('Salary Trends'), findsOneWidget);
          expect(find.text('Median compensation by month'), findsOneWidget);
        } else if (route == AppRoutes.comparison) {
          expect(find.text('Salary Comparison'), findsOneWidget);
          expect(find.text('Median difference'), findsOneWidget);
        } else if (route == AppRoutes.negotiation) {
          expect(find.text('Negotiation Tips & Planner'), findsOneWidget);
          expect(find.text('Preparation checklist (0/6)'), findsOneWidget);
        } else if (route == AppRoutes.profile) {
          expect(find.text('Your profile'), findsOneWidget);
        }
        navigator.pop();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('share form rejects missing fields then shows instant benchmark output',
      (tester) async {
    final engine = LocalSalaryEngine();
    await _pumpAt(
      tester,
      const Size(1280, 900),
      CareerSpecificApp(engine: engine, initialProfile: _testProfile),
    );
    Navigator.of(tester.element(find.byType(Navigator))).pushNamed(AppRoutes.share);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calculate my benchmark'));
    await tester.pumpAndSettle();
    expect(find.text('Select a job role'), findsOneWidget);
    expect(engine.userSubmissionCount, 0);

    Future<void> select(String label, String value) async {
      final field = tester.widget<DropdownButtonFormField<String>>(
        find.byWidgetPredicate((w) =>
            w is DropdownButtonFormField<String> && w.decoration.labelText == label),
      );
      field.onChanged!(value);
      await tester.pumpAndSettle();
    }

    await select('Job role', 'Software Engineer');
    await select('City', 'Bengaluru');
    await select('Company size', 'Mid-size (201-1000)');

    final baseField = find.widgetWithText(TextFormField, 'Annual base (INR)');
    await tester.ensureVisible(baseField);
    await tester.enterText(baseField, '2100000');
    await tester.pumpAndSettle();
    final submit = find.text('Calculate my benchmark');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(engine.userSubmissionCount, 1);
    expect(find.text('Thank you for contributing anonymously'), findsOneWidget);
    expect(find.text('Market median'), findsOneWidget);
    expect(find.text('Your percentile'), findsWidgets);
    expect(find.text('Share another'), findsOneWidget);
  });

  testWidgets('dashboard percentile updates immediately from typed input', (tester) async {
    await _pumpAt(
      tester,
      const Size(1280, 900),
      CareerSpecificApp(engine: LocalSalaryEngine(), initialProfile: _testProfile),
    );
    Navigator.of(tester.element(find.byType(Navigator))).pushNamed(AppRoutes.dashboard);
    await tester.pumpAndSettle();
    expect(find.text('Enter your salary above to locate yourself'), findsOneWidget);

    final amount = find.widgetWithText(TextField, 'Your annual total compensation (optional, on device only)');
    await tester.enterText(amount, '3000000');
    await tester.pumpAndSettle();
    expect(find.text('Your pay vs matching market data'), findsOneWidget);
  });

  testWidgets('negotiation planner computes gap and suggested ask locally', (tester) async {
    await _pumpAt(
      tester,
      const Size(1280, 900),
      CareerSpecificApp(engine: LocalSalaryEngine(), initialProfile: _testProfile),
    );
    Navigator.of(tester.element(find.byType(Navigator))).pushNamed(AppRoutes.negotiation);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1500000');
    await tester.enterText(fields.at(1), '1900000');
    await tester.enterText(fields.at(2), '1800000');
    await tester.pumpAndSettle();

    expect(find.text('₹3.0L'), findsWidgets);
    expect(find.textContaining('Suggested phrasing'), findsOneWidget);
    final checklistItem = find.text(
        'Research the median and p75 for your exact role, city and experience band.');
    await tester.ensureVisible(checklistItem);
    await tester.pumpAndSettle();
    await tester.tap(checklistItem);
    await tester.pumpAndSettle();
    expect(find.text('Preparation checklist (1/6)'), findsOneWidget);
  });

  testWidgets('NavigationScope works without an ancestor scope', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(),
    ));
    final ctx = tester.element(find.byType(SizedBox));
    expect(NavigationScope.of(ctx), isA<ValueChanged<String>>());
  });
}
