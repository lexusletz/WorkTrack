import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/features/preferences/hourly_rate_flow/calculator_input_parser.dart';

void main() {
  group('parseDecimal', () {
    test('accepts dot and comma as the single decimal separator', () {
      expect(parseDecimal('1000.50').value, 1000.5);
      expect(parseDecimal('1000,50').value, 1000.5);
      expect(parseDecimal(' 42 ').value, 42);
    });

    test('empty or whitespace-only input is empty', () {
      expect(parseDecimal('').error, CalcInputError.empty);
      expect(parseDecimal('   ').error, CalcInputError.empty);
    });

    test('more than one separator is invalid', () {
      expect(parseDecimal('1.2.3').error, CalcInputError.invalidNumber);
      expect(parseDecimal('1,2,3').error, CalcInputError.invalidNumber);
      expect(parseDecimal('1.2,3').error, CalcInputError.invalidNumber);
    });

    // Rule: a non-zero integer part, one separator and exactly three digits
    // is a thousands group and is rejected. A leading 0 is never a thousands
    // group, so 0.125 is a valid decimal.
    test('thousands-group shapes with a non-zero integer part are rejected', () {
      expect(parseDecimal('1.000').error, CalcInputError.thousandsSeparator);
      expect(parseDecimal('1,000').error, CalcInputError.thousandsSeparator);
      expect(parseDecimal('12.345').error, CalcInputError.thousandsSeparator);
      expect(parseDecimal('-1.000').error, CalcInputError.thousandsSeparator);
    });

    test('a leading zero integer part with three decimals is accepted', () {
      expect(parseDecimal('0.125').value, 0.125);
      expect(parseDecimal('0,125').value, 0.125);
    });

    test(
      'decimals with one or two digits after the separator are accepted',
      () {
        expect(parseDecimal('1.5').value, 1.5);
        expect(parseDecimal('1,50').value, 1.5);
        expect(parseDecimal('0.12').value, 0.12);
        expect(parseDecimal('1000').value, 1000);
      },
    );

    test('non-numeric text is invalid', () {
      expect(parseDecimal('.').error, CalcInputError.invalidNumber);
      expect(parseDecimal('abc').error, CalcInputError.invalidNumber);
      expect(parseDecimal('1e5').error, CalcInputError.invalidNumber);
    });
  });

  group('parsePositiveAmount', () {
    test('zero and negatives are not positive', () {
      expect(parsePositiveAmount('0').error, CalcInputError.notPositive);
      expect(parsePositiveAmount('-5').error, CalcInputError.notPositive);
    });

    test('positive values are accepted', () {
      expect(parsePositiveAmount('0.01').value, 0.01);
    });
  });

  group('parseSocialSecurityPercent', () {
    test('range is [0, 100)', () {
      expect(parseSocialSecurityPercent('0').value, 0);
      expect(parseSocialSecurityPercent('99.99').value, 99.99);
      expect(
        parseSocialSecurityPercent('100').error,
        CalcInputError.outOfRange,
      );
      expect(parseSocialSecurityPercent('-1').error, CalcInputError.outOfRange);
    });
  });
}
