import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:career_specific_applications/main.dart';
import 'package:career_specific_applications/services/api_service.dart';
import 'package:career_specific_applications/services/app_scopes.dart';
import 'package:career_specific_applications/styles/routes.dart';

const Map<String, dynamic> _stats = {
  'min': 700000.0,
  'p25': 1100000.0,
  'median': 1550000.0,
  'mean': 1620000.0,
  'p75': 2100000.0,
  'max': 3200000.0,
  'count': 240,
  'synthetic_count': 240,
  'user_submitted_count': 0,
  'percentile': null,
};

const List<Map<String, dynamic>> _trend = [
  {'period': 'Mar 2026', 'median': 1400000.0, 'count': 120, 'synthetic_count': 120, 'user_submitted_count': 0},
  {'period': 'Apr 2026', 'median': 1450000.0, 'count': 130, 'synthetic_count': 130, 'user_submitted_count': 0},
  {'period': 'May 2026', 'median': 1550000.0, 'count': 140, 'synthetic_count': 140, 'user_submitted_count': 0},
];

ApiService _mockApi({List<String>? calls}) {
  return ApiService(
    client: MockClient((request) async {
      calls?.add('${request.method} ${request.url.path}');
      final path = request.url.path;
      if (path == '/api/health') {
        return http.Response(jsonEncode({'ok': true, 'data': {'status': 'ok'}}), 200);
      }
      if (path == '/api/dashboard') {
        return http.Response(jsonEncode({
          'ok': true,
          'data': {
            'currency': 'INR', 'stats': _stats, 'trend': _trend,
            'by_role': [
              {'period': 'Software Engineer', 'median': 1550000.0, 'count': 80},
              {'period': 'Product Manager', 'median': 1900000.0, 'count': 60},
            ],
            'min_sample_size': 5, 'insufficient_data': false,
          },
        }), 200);
      }
      if (path == '/api/benchmarks') {
        return http.Response(jsonEncode({
          'ok': true,
          'data': {'currency': 'INR', 'stats': _stats, 'suppressed': false, 'min_sample_size': 5},
        }), 200);
      }
      if (path == '/api/trends') {
        return http.Response(jsonEncode({
          'ok': true,
          'data': {'currency': 'INR', 'period': 'month', 'points': _trend,
              'suppressed_buckets': 0, 'insufficient_data': false},
        }), 200);
      }
      if (path == '/api/comparison') {
        return http.Response(jsonEncode({
          'ok': true,
          'data': {
            'currency': 'INR', 'metric': 'role',
            'group_a': {'label': 'Software Engineer', 'median': 1550000.0, 'p25': 1100000.0, 'p75': 2100000.0, 'count': 80},
            'group_b': {'label': 'Product Manager', 'median': 1900000.0, 'p25': 1400000.0, 'p75': 2400000.0, 'count': 60},
            'median_difference': 350000.0, 'median_difference_percent': 22.6,
            'suppressed': false,
          },
        }), 200);
      }
      if (path == '/api/submissions') {
        return http.Response(jsonEncode({
          'ok': true,
          'data': {
            'message': 'Thank you for sharing anonymously.',
            'total_compensation': 2450000.0,
            'experience_level': '3-5 years',
            'currency': 'INR',
            'data_source': 'user_submitted',
          },
        }), 201);
      }
      return http.Response(jsonEncode({'ok': false, 'error': {'code': 'not_found', 'message': 'Not found'}}), 404);
    }),
  );
}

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
  for (final route in AppRoutes.all.skip(1)) {
    testWidgets('$route renders without errors at mobile and desktop widths', (tester) async {
      final calls = <String>[];
      for (final size in [const Size(390, 844), const Size(1280, 800)]) {
        await _pumpAt(tester, size, CareerSpecificApp(api: _mockApi(calls: calls)));
        // Navigate directly through the app's route generator for full shell integration.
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
        }
        // Pop back to home before the next size iteration.
        navigator.pop();
        await tester.pumpAndSettle();
      }
      // Negotiation planner is local-only; Share Salary only calls the API on submit.
      if (route != AppRoutes.negotiation && route != AppRoutes.share) {
        expect(calls, isNotEmpty);
      }
    });
  }

  testWidgets('share form rejects submission without required fields and shows receipt on success',
      (tester) async {
    final calls = <String>[];
    await _pumpAt(tester, const Size(1280, 900), CareerSpecificApp(api: _mockApi(calls: calls)));
    Navigator.of(tester.element(find.byType(Navigator))).pushNamed(AppRoutes.share);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit anonymously'));
    await tester.pumpAndSettle();
    expect(find.text('Select a job role'), findsOneWidget);
    expect(calls.where((c) => c.contains('/api/submissions')), isEmpty);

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
    final submit = find.text('Submit anonymously');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(calls.any((c) => c == 'POST /api/submissions'), isTrue);
    expect(find.text('Thank you for contributing anonymously'), findsOneWidget);
  });

  testWidgets('negotiation planner computes gap and suggested ask locally', (tester) async {
    await _pumpAt(tester, const Size(1280, 900), CareerSpecificApp(api: _mockApi()));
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

  testWidgets('offline demo is opt-in and clearly labelled when API fails', (tester) async {
    final failingApi = ApiService(
      client: MockClient((_) async => http.Response('Server unavailable', 503)),
    );
    await _pumpAt(tester, const Size(1280, 900), CareerSpecificApp(api: failingApi));
    Navigator.of(tester.element(find.byType(Navigator))).pushNamed(AppRoutes.dashboard);
    await tester.pumpAndSettle();

    expect(find.textContaining('Unexpected server response (503)'), findsOneWidget);
    expect(find.text('Offline demo'), findsOneWidget);
    await tester.tap(find.text('Offline demo').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('offline synthetic demonstration'), findsWidgets);
  });

  testWidgets('NavigationScope works without an ancestor scope', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(),
    ));
    // Call through a context outside NavigationScope should not throw.
    final ctx = tester.element(find.byType(SizedBox));
    expect(NavigationScope.of(ctx), isA<ValueChanged<String>>());
  });
}
