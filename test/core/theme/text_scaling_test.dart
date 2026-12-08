import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/main.dart' show clampAppTextScaler;

/// The app-wide text scale policy: the system scale is honored and only
/// clamped into 1.0–1.3 so layouts stay readable at both ends.
void main() {
  group('clampAppTextScaler', () {
    test('caps a scale above the maximum at 1.3', () {
      expect(clampAppTextScaler(const TextScaler.linear(2.0)).scale(10), 13.0);
      expect(clampAppTextScaler(const TextScaler.linear(1.5)).scale(10), 13.0);
    });

    test('leaves 1.0 untouched', () {
      expect(clampAppTextScaler(const TextScaler.linear(1.0)).scale(10), 10.0);
    });

    test('raises a scale below the minimum to 1.0', () {
      expect(clampAppTextScaler(const TextScaler.linear(0.8)).scale(10), 10.0);
    });

    test('keeps the system scaler instead of replacing it with 1.0', () {
      // Regression guard: clamping a fresh linear(1.0) returns exactly 1.0,
      // which disabled text scaling app-wide.
      final TextScaler system = const TextScaler.linear(1.3);
      expect(clampAppTextScaler(system).scale(100), 130.0);
    });
  });
}
