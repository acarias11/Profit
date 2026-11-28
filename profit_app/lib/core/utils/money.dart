import 'package:intl/intl.dart';

/// Formateador de dinero en centavos enteros.
/// Convención: L 250.00 = 25000 centavos. Nunca double.
class Money {
  Money._();

  static String format(int cents, String currency) {
    final amount = cents / 100.0;
    final symbol = currency == 'HNL' ? 'L' : '\$';
    final formatted = NumberFormat('#,##0.00', 'en_US').format(amount);
    return '$symbol $formatted';
  }

  static String formatCompact(int cents, String currency) {
    final amount = cents / 100.0;
    final symbol = currency == 'HNL' ? 'L' : '\$';
    if (amount >= 1000000) {
      return '$symbol ${(amount / 1000000).toStringAsFixed(1)}M';
    }
    if (amount >= 1000) {
      return '$symbol ${(amount / 1000).toStringAsFixed(1)}k';
    }
    return format(cents, currency);
  }

  /// Parsea una cadena a centavos. Acepta "250", "250.00", "2,500.50".
  static int? parse(String input) {
    final clean = input.replaceAll(',', '').trim();
    final value = double.tryParse(clean);
    if (value == null) return null;
    return (value * 100).round();
  }
}
