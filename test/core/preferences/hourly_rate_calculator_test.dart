import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/preferences/domain/hourly_rate_calculator.dart';

void main() {
  test('compute valid', () {
    final r = HourlyRateCalculator.compute(earnings: 1000, hoursWorked: 100, socialSecurityPercent: 20);
    expect(r, closeTo(8.0, 1e-9));
  });
  test('invalid returns null', () {
    expect(HourlyRateCalculator.compute(earnings: 0, hoursWorked: 10, socialSecurityPercent: 0), isNull);
    expect(HourlyRateCalculator.compute(earnings: 10, hoursWorked: 0, socialSecurityPercent: 0), isNull);
    expect(HourlyRateCalculator.compute(earnings: 10, hoursWorked: 10, socialSecurityPercent: 100), isNull);
  });
}