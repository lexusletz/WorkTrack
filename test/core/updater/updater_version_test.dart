import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/updater/updater_repository.dart';

void main() {
  group('VersionInfo', () {
    test('parses "1.0.17+18" to 1.0.17', () {
      final v = VersionInfo.fromString('1.0.17+18');
      expect(v.major, 1);
      expect(v.minor, 0);
      expect(v.patch, 17);
    });

    test('parses "v1.0.17" to 1.0.17', () {
      final v = VersionInfo.fromString('v1.0.17');
      expect(v, VersionInfo(1, 0, 17));
    });

    test('parses "1.0.17" to 1.0.17', () {
      expect(VersionInfo.fromString('1.0.17'), VersionInfo(1, 0, 17));
    });

    test('malformed "abc" → 0.0.0 (no throw)', () {
      expect(VersionInfo.fromString('abc'), VersionInfo(0, 0, 0));
    });

    test('empty "" → 0.0.0', () {
      expect(VersionInfo.fromString(''), VersionInfo(0, 0, 0));
    });

    test('"2.0.0" isNewerThan "1.9.9" → true', () {
      expect(VersionInfo.fromString('2.0.0').isNewerThan(VersionInfo.fromString('1.9.9')), isTrue);
    });

    test('"1.0.5" isNewerThan "2.0.0" → false', () {
      expect(VersionInfo.fromString('1.0.5').isNewerThan(VersionInfo.fromString('2.0.0')), isFalse);
    });

    test('"1.0.17+18" == "1.0.17"', () {
      expect(VersionInfo.fromString('1.0.17+18'), equals(VersionInfo.fromString('1.0.17')));
    });

    test('build metadata ignored: "1.0.17+18" isNewerThan "1.0.17" → false', () {
      expect(VersionInfo.fromString('1.0.17+18').isNewerThan(VersionInfo.fromString('1.0.17')), isFalse);
    });
  });
}
