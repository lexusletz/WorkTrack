/// Reasons a calculator input can be rejected.
enum CalcInputError {
  empty,
  invalidNumber,
  thousandsSeparator,
  notPositive,
  outOfRange,
}

/// Result of parsing a calculator input: either a [value] or an [error].
class ParsedDecimal {
  const ParsedDecimal.ok(double this.value) : error = null;
  const ParsedDecimal.fail(CalcInputError this.error) : value = null;

  final double? value;
  final CalcInputError? error;

  bool get isValid => error == null;
}

final _allowedChars = RegExp(r'^-?[0-9.,]+$');

/// Matches an integer part of one or more digits, starting with 1-9, followed
/// by a single separator and exactly three digits, and nothing else
/// (`1.000`, `1,000`, `12.345`, `-1.000`). A leading `0` integer part is never
/// a thousands group, so `0.125` is a decimal and is not matched here.
final _thousandsLike = RegExp(r'^-?[1-9][0-9]*[.,][0-9]{3}$');

/// Parses a user-typed decimal. Accepts `.` or `,` as the decimal separator
/// (at most one). Input shaped like a thousands separator (see
/// [_thousandsLike]) is rejected with [CalcInputError.thousandsSeparator].
ParsedDecimal parseDecimal(String raw) {
  final text = raw.trim();
  if (text.isEmpty) {
    return const ParsedDecimal.fail(CalcInputError.empty);
  }
  if (!_allowedChars.hasMatch(text)) {
    return const ParsedDecimal.fail(CalcInputError.invalidNumber);
  }
  final separators = RegExp(r'[.,]').allMatches(text).length;
  if (separators > 1) {
    return const ParsedDecimal.fail(CalcInputError.invalidNumber);
  }
  if (_thousandsLike.hasMatch(text)) {
    return const ParsedDecimal.fail(CalcInputError.thousandsSeparator);
  }
  final value = double.tryParse(text.replaceAll(',', '.'));
  if (value == null || !value.isFinite) {
    return const ParsedDecimal.fail(CalcInputError.invalidNumber);
  }
  return ParsedDecimal.ok(value);
}

/// Parses an amount or hours value that must be strictly greater than 0.
ParsedDecimal parsePositiveAmount(String raw) {
  final parsed = parseDecimal(raw);
  if (!parsed.isValid) return parsed;
  return parsed.value! > 0
      ? parsed
      : const ParsedDecimal.fail(CalcInputError.notPositive);
}

/// Parses a social security percentage in the range [0, 100).
ParsedDecimal parseSocialSecurityPercent(String raw) {
  final parsed = parseDecimal(raw);
  if (!parsed.isValid) return parsed;
  final value = parsed.value!;
  return (value >= 0 && value < 100)
      ? parsed
      : const ParsedDecimal.fail(CalcInputError.outOfRange);
}
