/// Local-only profile preferences (stored on device, never sent to the API).
class UserProfile {
  const UserProfile({
    required this.alias,
    required this.role,
    required this.city,
    required this.currency,
  });

  final String alias;
  final String role;
  final String city;
  final String currency;

  static const UserProfile defaults = UserProfile(
    alias: '',
    role: 'Software Engineer',
    city: 'Bengaluru',
    currency: 'INR',
  );

  String get displayName => alias.trim().isEmpty ? 'Guest' : alias.trim();
  String get initials {
    final parts = displayName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'G';
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  UserProfile copyWith({
    String? alias,
    String? role,
    String? city,
    String? currency,
  }) {
    return UserProfile(
      alias: alias ?? this.alias,
      role: role ?? this.role,
      city: city ?? this.city,
      currency: currency ?? this.currency,
    );
  }

  Map<String, dynamic> toJson() => {
        'alias': alias,
        'role': role,
        'city': city,
        'currency': currency,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      alias: (json['alias'] as String?) ?? '',
      role: (json['role'] as String?) ?? defaults.role,
      city: (json['city'] as String?) ?? defaults.city,
      currency: (json['currency'] as String?) ?? defaults.currency,
    );
  }
}
