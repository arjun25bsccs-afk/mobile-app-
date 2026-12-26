import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/salary_models.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// HTTP client for the anonymous salary benchmarking backend.
class ApiService {
  ApiService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ??
            const String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8081');

  final http.Client _client;
  final String baseUrl;
  static const Duration timeout = Duration(seconds: 8);

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query);

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300 && body['ok'] == true) {
        return body;
      }
      final error = body['error'] as Map<String, dynamic>?;
      throw ApiException(
        error?['message']?.toString() ?? 'Request failed (${response.statusCode})',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Unexpected server response (${response.statusCode})',
          statusCode: response.statusCode);
    }
  }

  Future<Map<String, dynamic>> _get(String path, [Map<String, String>? query]) async {
    try {
      final response = await _client.get(_uri(path, query)).timeout(timeout);
      return _decode(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Server timed out. Check that the backend is running.');
    } catch (_) {
      throw ApiException('Cannot reach the salary API at $baseUrl');
    }
  }

  Future<Map<String, dynamic>> health() => _get('/api/health');

  Future<DashboardData> dashboard(SalaryFilters filters, {double? salary}) async {
    final query = {...filters.toQuery(), if (salary != null && salary > 0) 'salary': salary.toString()};
    final body = await _get('/api/dashboard', query);
    final data = body['data'] as Map<String, dynamic>;
    return DashboardData(
      stats: CompensationStats.fromJson(data['stats'] as Map<String, dynamic>),
      trend: ((data['trend'] as List?) ?? const [])
          .map((e) => TrendPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      byRole: ((data['by_role'] as List?) ?? const [])
          .map((e) => TrendPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      currency: data['currency'] as String? ?? filters.currency,
      minSampleSize: (data['min_sample_size'] as num?)?.toInt() ?? 5,
      insufficientData: data['insufficient_data'] == true,
    );
  }

  Future<CompensationStats> benchmarks(SalaryFilters filters, {double? salary}) async {
    final query = {...filters.toQuery(), if (salary != null && salary > 0) 'salary': salary.toString()};
    final body = await _get('/api/benchmarks', query);
    final data = body['data'] as Map<String, dynamic>;
    return CompensationStats.fromJson(data['stats'] as Map<String, dynamic>);
  }

  Future<List<TrendPoint>> trends(
    SalaryFilters filters, {
    required String period,
  }) async {
    final query = {...filters.toQuery(), 'period': period};
    final body = await _get('/api/trends', query);
    final data = body['data'] as Map<String, dynamic>;
    return ((data['points'] as List?) ?? const [])
        .map((e) => TrendPoint.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ComparisonData> comparison({
    required String metric,
    required String valueA,
    required String valueB,
    required String currency,
  }) async {
    final body = await _get('/api/comparison', {
      'metric': metric,
      'a': valueA,
      'b': valueB,
      'currency': currency,
    });
    final data = body['data'] as Map<String, dynamic>;
    return ComparisonData(
      groupA: ComparisonGroup.fromJson(data['group_a'] as Map<String, dynamic>),
      groupB: ComparisonGroup.fromJson(data['group_b'] as Map<String, dynamic>),
      medianDifference: (data['median_difference'] as num?)?.toDouble() ?? 0,
      medianDifferencePercent: (data['median_difference_percent'] as num?)?.toDouble() ?? 0,
      currency: data['currency'] as String? ?? currency,
      suppressed: data['suppressed'] == true,
      message: data['message'] as String?,
    );
  }

  Future<Map<String, dynamic>> submitSalary(SalarySubmission submission) async {
    try {
      final response = await _client
          .post(
            _uri('/api/submissions'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(submission.toJson()),
          )
          .timeout(timeout);
      return _decode(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Submission timed out. Please try again.');
    } catch (_) {
      throw const ApiException('Cannot reach the salary API. Please try again.');
    }
  }

  void dispose() => _client.close();
}
