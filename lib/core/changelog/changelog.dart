import 'package:pub_semver/pub_semver.dart';

enum ChangelogLanguage { en, es }

const Map<String, Map<ChangelogLanguage, List<String>>> _changelog = {
  '1.0.17': {
    ChangelogLanguage.en: [
      'What\'s new in 1.0.17.',
    ],
    ChangelogLanguage.es: [
      'Novedades de la 1.0.17.',
    ],
  },
};

List<String> unseenChanges({
  required String? lastSeen,
  required String current,
  required ChangelogLanguage language,
}) {
  if (lastSeen == null) {
    // First install: don't show changelog.
    return const [];
  }
  final currentVersion = Version.parse(current.split('+').first);
  final lastSeenVersion = Version.parse(lastSeen.split('+').first);
  if (currentVersion <= lastSeenVersion) {
    return const [];
  }
  final result = <String>[];
  for (final entry in _changelog.entries) {
    final v = Version.parse(entry.key);
    if (v > lastSeenVersion && v <= currentVersion) {
      result.addAll(entry.value[language] ?? const []);
    }
  }
  return result;
}