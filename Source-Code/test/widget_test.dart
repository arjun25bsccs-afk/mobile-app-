import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:career_specific_applications/main.dart';
import 'package:career_specific_applications/models/user_profile.dart';
import 'package:career_specific_applications/pages/not_found_page.dart';
import 'package:career_specific_applications/styles/routes.dart';
import 'package:career_specific_applications/utils/formatters.dart';
import 'package:career_specific_applications/utils/validators.dart';
import 'package:career_specific_applications/models/salary_models.dart';

void main() {
  test('INR currency uses Indian digit grouping', () {
    expect(Formatters.currency(1850000), '₹18,50,000');
    expect(Formatters.currency(950000, compact: true), '₹9.5L');
    expect(Formatters.currency(12500000, compact: true), '₹1.25Cr');
  });

  test('validators reject invalid compensation and experience', () {
    expect(Validators.required('', 'Role'), 'Role is required');
    expect(Validators.positiveNumber('-1', 'Base'), contains('greater than zero'));
    expect(Validators.experience('60'), contains('between 0 and 50'));
    expect(Validators.experience('7'), isNull);
    expect(Validators.selected<String>(null, 'city'), 'Select a city');
  });

  test('experience level and total compensation are derived consistently', () {
    final submission = SalarySubmission(
      role: 'Software Engineer',
      city: 'Bengaluru',
      experienceYears: 6,
      companySize: 'Mid-size (201-1000)',
      annualBase: 1800000,
      bonus: 200000,
      equity: 300000,
      currency: 'INR',
      employmentType: 'Full-time',
    );
    expect(submission.totalCompensation, 2300000);
    expect(submission.experienceLevel, '6-9 years');
  });

  testWidgets('landing page renders hero and navigation landmarks', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(const CareerSpecificApp(
      initialProfile: UserProfile(
        alias: 'Test User',
        role: 'Software Engineer',
        city: 'Bengaluru',
        currency: 'INR',
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Know what you should earn.'), findsOneWidget);
    expect(find.text('Explore benchmark'), findsOneWidget);
    expect(find.textContaining('Share anonymously'), findsWidgets);
    expect(find.text('PayLens'), findsWidgets);
    expect(AppRoutes.all, contains(AppRoutes.negotiation));
    expect(AppRoutes.all, contains(AppRoutes.profile));
  });

  testWidgets('not-found page explains the missing route', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: NotFoundPage(routeName: '/does-not-exist'),
      ),
    );
    expect(find.text('Page not found'), findsOneWidget);
    expect(find.textContaining('/does-not-exist'), findsOneWidget);
    expect(find.text('Go home'), findsOneWidget);
  });
}
