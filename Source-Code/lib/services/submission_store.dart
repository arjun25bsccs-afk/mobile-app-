import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/salary_models.dart';

/// Persists anonymous submissions on this device only.
/// No names, emails, employers or other identifiers are ever stored.
class SubmissionStore {
  SubmissionStore({Future<SharedPreferences>? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance();

  final Future<SharedPreferences> _preferences;
  static const String _key = 'paylens_local_submissions_v1';

  Future<List<SalarySubmission>> load() async {
    try {
      final prefs = await _preferences;
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(SalarySubmission.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(List<SalarySubmission> submissions) async {
    try {
      final prefs = await _preferences;
      await prefs.setString(
        _key,
        jsonEncode(submissions.map((s) => s.toJson()).toList()),
      );
    } catch (_) {
      // Local persistence is best-effort; the in-memory engine still works.
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await _preferences;
      await prefs.remove(_key);
    } catch (_) {}
  }
}
