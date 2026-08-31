import 'package:intl/intl.dart';

/// Souq Live Money & Number Formatting Utilities
///
/// ALL monetary values are stored as integers representing **piastres**.
/// 1 EGP = 100 piastres.
///
/// Formatting uses the standard `intl` package for locale-aware numbers/currency.
class Money {
  Money._();

  /// Converts EGP amount to piastres.
  static int toPiastres(String egpString) {
    final cleaned = egpString.replaceAll(RegExp(r'[^\d.]'), '');
    if (cleaned.isEmpty) return 0;
    final parts = cleaned.split('.');
    final whole = int.tryParse(parts[0]) ?? 0;
    int fraction = 0;
    if (parts.length > 1) {
      final fracStr = parts[1].padRight(2, '0').substring(0, 2);
      fraction = int.tryParse(fracStr) ?? 0;
    }
    return whole * 100 + fraction;
  }

  /// Formats piastres using `intl` currency formatting.
  static String formatEGP(int piastres, {String locale = 'en'}) {
    final isNegative = piastres < 0;
    final abs = piastres.abs();
    final double amount = abs / 100.0;
    final sign = isNegative ? '-' : '';

    final numberFormatter = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: 2,
    );
    final formattedNumber = numberFormatter.format(amount);
    final symbol = locale == 'ar' ? 'ج.م' : 'EGP';

    return '$sign$formattedNumber $symbol';
  }

  /// Formats piastres as compact number without currency symbol.
  static String formatCompact(int piastres, {String locale = 'en'}) {
    final isNegative = piastres < 0;
    final abs = piastres.abs();
    final double amount = abs / 100.0;
    final sign = isNegative ? '-' : '';

    final numberFormatter = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: 2,
    );
    return '$sign${numberFormatter.format(amount)}';
  }

  /// Formats integers or decimal quantities using `intl` locale-aware decimal formatting.
  static String formatQuantity(num quantity, {String locale = 'en'}) {
    final numberFormatter = NumberFormat.decimalPattern(locale);
    return numberFormatter.format(quantity);
  }

  /// Calculates total from a list of (unitPrice, qty) pairs.
  static int calculateTotal(List<({int unitPrice, int qty})> items) {
    return items.fold(0, (sum, item) => sum + item.unitPrice * item.qty);
  }

  /// Calculates profit: revenue - cost.
  static int calculateProfit(int revenue, int cost) {
    return revenue - cost;
  }

  /// Applies an absolute discount in piastres, clamped to [0, total].
  static int applyDiscount(int total, int discountPiastres) {
    if (discountPiastres < 0) return total;
    return (total - discountPiastres).clamp(0, total);
  }

  /// Applies a percentage discount (0-100). Uses integer-safe rounding.
  static int applyPercentDiscount(int total, int percent) {
    if (percent <= 0) return total;
    if (percent >= 100) return 0;
    final discount = (total * percent + 50) ~/ 100;
    return total - discount;
  }

  /// Validates that piastres value is non-negative.
  static bool isValid(int piastres) => piastres >= 0;
}
