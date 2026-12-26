/// Shared form validation rules for anonymous salary submissions.
abstract final class Validators {
  static String? required(String? value, String field) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? selected<T>(T? value, String field) {
    if (value == null) return 'Select a $field';
    return null;
  }

  static String? positiveNumber(String? value, String field, {double max = 100000000}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    final parsed = double.tryParse(value.trim().replaceAll(',', ''));
    if (parsed == null) return 'Enter a valid number for $field';
    if (parsed <= 0) return '$field must be greater than zero';
    if (parsed > max) return '$field seems too high (max ${max.round()})';
    return null;
  }

  static String? nonNegativeNumber(String? value, String field, {double max = 100000000}) {
    if (value == null || value.trim().isEmpty) return 'Enter $field (0 if none)';
    final parsed = double.tryParse(value.trim().replaceAll(',', ''));
    if (parsed == null) return 'Enter a valid number for $field';
    if (parsed < 0) return '$field cannot be negative';
    if (parsed > max) return '$field seems too high';
    return null;
  }

  static String? experience(String? value) {
    if (value == null || value.trim().isEmpty) return 'Experience is required';
    final parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Enter years of experience as a number';
    if (parsed < 0 || parsed > 50) return 'Experience must be between 0 and 50 years';
    return null;
  }

  static String? currencyAmount(String? value, String field, String currency) {
    final base = positiveNumber(value, field);
    if (base != null) return base;
    final parsed = double.parse(value!.trim().replaceAll(',', ''));
    final ceiling = currency == 'INR' ? 200000000 : 5000000;
    if (parsed > ceiling) return 'Enter a realistic $currency amount';
    return null;
  }
}
