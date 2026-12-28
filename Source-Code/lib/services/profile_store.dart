import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

/// Persists the local profile on-device only. Nothing is uploaded.
class ProfileStore {
  ProfileStore({Future<SharedPreferences>? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance();

  final Future<SharedPreferences> _preferences;
  static const String _key = 'paylens_local_profile_v1';

  Future<UserProfile> load() async {
    final prefs = await _preferences;
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return UserProfile.defaults;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(json);
    } catch (_) {
      return UserProfile.defaults;
    }
  }

  Future<void> save(UserProfile profile) async {
    final prefs = await _preferences;
    await prefs.setString(_key, jsonEncode(profile.toJson()));
  }

  Future<void> clear() async {
    final prefs = await _preferences;
    await prefs.remove(_key);
  }
}
