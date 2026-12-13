import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/changelog/changelog.dart';

void main() {
  group('unseenChanges', () {
    test('first install returns empty', () {
      expect(
        unseenChanges(
          lastSeen: null,
          current: '1.0.17+18',
          language: ChangelogLanguage.en,
        ),
        isEmpty,
      );
    });

    test('no new version returns empty', () {
      expect(
        unseenChanges(
          lastSeen: '1.0.17',
          current: '1.0.17',
          language: ChangelogLanguage.en,
        ),
        isEmpty,
      );
    });

    test('returns changes for versions newer than lastSeen', () {
      final changes = unseenChanges(
        lastSeen: '1.0.16',
        current: '1.0.17',
        language: ChangelogLanguage.en,
      );
      expect(changes, isNotEmpty);
      expect(changes.first, "What's new in 1.0.17.");
    });

    test('1.1.0 returns eight changes with the migration notice first', () {
      final changes = unseenChanges(
        lastSeen: '1.0.17',
        current: '1.1.0+19',
        language: ChangelogLanguage.en,
      );
      expect(changes, hasLength(8));
      expect(changes.first.toLowerCase(), contains('signing key'));
    });

    test('downgrade returns empty', () {
      expect(
        unseenChanges(
          lastSeen: '1.0.17',
          current: '1.0.16',
          language: ChangelogLanguage.en,
        ),
        isEmpty,
      );
    });
  });
}
