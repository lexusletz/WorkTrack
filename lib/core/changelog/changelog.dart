import 'package:pub_semver/pub_semver.dart';

enum ChangelogLanguage { en, es }

const Map<String, Map<ChangelogLanguage, List<String>>> _changelog = {
  '1.1.0': {
    ChangelogLanguage.en: [
      'Heads-up: this release uses a new signing key. Uninstall the previous '
          'version before installing it; uninstalling deletes your local data '
          '(worklogs and settings).',
      'New dark theme and Geologica typography.',
      'Redesigned dashboard with a month calendar and clearer sections.',
      'Redesigned preferences, including an hourly rate flow with an explanation '
          'and a calculator.',
      'In-app changelog and a refreshed update dialog.',
      'Friendlier error messages and support for larger text.',
      'Full English and Spanish localization.',
      'Android build and startup fixes: internet permission, notification setup '
          'and font loading.',
    ],
    ChangelogLanguage.es: [
      'Aviso: esta versión usa una firma nueva. Desinstala la versión anterior '
          'antes de instalarla; al desinstalar se borran tus datos locales '
          '(registros y ajustes).',
      'Nuevo tema oscuro y tipografía Geologica.',
      'Dashboard rediseñado con calendario mensual y secciones más claras.',
      'Preferencias rediseñadas, con un flujo de tarifa por hora que explica el '
          'cálculo e incluye una calculadora.',
      'Changelog dentro de la app y diálogo de actualización renovado.',
      'Mensajes de error más claros y compatibilidad con texto ampliado.',
      'Localización completa en inglés y español.',
      'Correcciones de compilación y arranque en Android: permiso de internet, '
          'notificaciones y carga de fuentes.',
    ],
  },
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