import 'package:intl/intl.dart';

/// Formatting helpers for currency, Indian phone numbers, dates, and initials.
class Formatters {
  const Formatters._();

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimalFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// Formats an amount in INR (e.g., `₹1,250` or `₹1,250.50` when fractional).
  static String currency(num? amount) {
    final value = amount ?? 0;
    if (value % 1 == 0) {
      return _inrFormat.format(value);
    }
    return _inrDecimalFormat.format(value);
  }

  /// Formats a 10-digit Indian mobile number with `+91` spacing when possible.
  static String indianPhone(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
    }
    if (digits.length == 12 && digits.startsWith('91')) {
      final local = digits.substring(2);
      return '+91 ${local.substring(0, 5)} ${local.substring(5)}';
    }
    return raw.trim();
  }

  /// Extracts up to two uppercase monogram initials from a person's name.
  static String initials(String? name) {
    if (name == null || name.trim().isEmpty) return 'MC';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Formats a [DateTime] as `yyyy-MM-dd` for backend query/body payloads.
  static String isoDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  /// Formats a [DateTime] as `dd MMM yyyy` for UI display.
  static String displayDate(DateTime date) => DateFormat('dd MMM yyyy').format(date);
}
