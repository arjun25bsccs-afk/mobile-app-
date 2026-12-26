/// Currency, percentage and compact-number formatting helpers.
abstract final class Formatters {
  /// Formats an amount with Indian digit grouping for INR and standard grouping otherwise.
  static String currency(double amount, {String currency = 'INR', bool compact = false}) {
    final symbol = switch (currency) {
      'INR' => '₹',
      'USD' => '\$',
      'EUR' => '€',
      'GBP' => '£',
      _ => '$currency ',
    };
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (compact && abs >= 10000000) {
      return '$sign$symbol${(abs / 10000000).toStringAsFixed(2)}Cr';
    }
    if (compact && abs >= 100000) {
      return '$sign$symbol${(abs / 100000).toStringAsFixed(1)}L';
    }
    if (compact && abs >= 1000) {
      return '$sign$symbol${(abs / 1000).toStringAsFixed(abs >= 10000 ? 0 : 1)}k';
    }
    final rounded = abs.round();
    final grouped = currency == 'INR' ? _indianGroup(rounded) : _thousandsGroup(rounded);
    return '$sign$symbol$grouped';
  }

  static String _indianGroup(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    final lastThree = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final buffer = StringBuffer();
    int count = 0;
    for (int i = rest.length - 1; i >= 0; i--) {
      if (count == 2) {
        buffer.write(',');
        count = 0;
      }
      buffer.write(rest[i]);
      count++;
    }
    final first = buffer.toString().split('').reversed.join();
    return '$first,$lastThree';
  }

  static String _thousandsGroup(int value) {
    final s = value.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      if (count == 3) {
        buffer.write(',');
        count = 0;
      }
      buffer.write(s[i]);
      count++;
    }
    return buffer.toString().split('').reversed.join();
  }

  static String percent(double value, {bool signed = false}) {
    final prefix = signed && value > 0 ? '+' : '';
    return '$prefix${value.toStringAsFixed(1)}%';
  }

  static String count(int value) => _thousandsGroup(value);

  static String ordinal(int percentile) {
    const suffix = ['th', 'st', 'nd', 'rd'];
    final mod100 = percentile % 100;
    final suffixIndex = (mod100 >= 11 && mod100 <= 13) ? 0 : (percentile % 10).clamp(0, 3);
    return '$percentile${suffix[suffixIndex]}';
  }
}
