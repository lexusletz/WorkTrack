/// Shared regular expressions used across the app.
abstract class RegexConstants {
  RegexConstants._();

  /// Matches a decimal number with up to two fractional digits.
  /// Accepts either `.` or `,` as the decimal separator.
  static final RegExp decimalNumber = RegExp(r'^\d+[\.,]?\d{0,2}');
}
