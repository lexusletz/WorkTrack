class HourlyRateCalculator {
  static double? compute({
    required double earnings,
    required double hoursWorked,
    required double socialSecurityPercent,
  }) {
    if (!earnings.isFinite || !hoursWorked.isFinite || !socialSecurityPercent.isFinite) {
      return null;
    }
    if (earnings <= 0 || hoursWorked <= 0) {
      return null;
    }
    if (socialSecurityPercent < 0 || socialSecurityPercent >= 100) {
      return null;
    }
    final net = earnings * (1 - socialSecurityPercent / 100);
    final rate = net / hoursWorked;
    if (!rate.isFinite || rate <= 0) {
      return null;
    }
    return rate;
  }
}