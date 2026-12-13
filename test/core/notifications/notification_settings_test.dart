import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/notifications/notification_repository.dart';

/// Pins the settings the repository hands to the plugin.
///
/// `flutter_local_notifications` validates them per platform, so a missing
/// entry is a hard crash on that platform (see
/// `notification_initialize_test.dart`).
void main() {
  group('NotificationRepository.buildInitializationSettings', () {
    test('provides an Android icon', () {
      final settings = NotificationRepository.buildInitializationSettings();

      expect(settings.android, isNotNull);
      expect(settings.android!.defaultIcon, '@mipmap/ic_launcher');
      expect(
        NotificationRepository.androidDefaultIcon,
        settings.android!.defaultIcon,
      );
    });

    test('provides iOS settings that do not prompt on startup', () {
      final settings = NotificationRepository.buildInitializationSettings();

      expect(settings.iOS, isNotNull);
      // Permission is requested contextually when scheduling the reminder.
      expect(settings.iOS!.requestAlertPermission, isFalse);
      expect(settings.iOS!.requestBadgePermission, isFalse);
      expect(settings.iOS!.requestSoundPermission, isFalse);
      // IOSInitializationSettings is kept because it is the type the plugin
      // documents for iOS; in 23.0.4 it maps the same as Darwin settings.
      expect(settings.iOS, isA<IOSInitializationSettings>());
    });

    test('provides macOS settings that do not prompt on startup', () {
      final settings = NotificationRepository.buildInitializationSettings();

      expect(settings.macOS, isNotNull);
      expect(settings.macOS!.requestAlertPermission, isFalse);
      expect(settings.macOS!.requestBadgePermission, isFalse);
      expect(settings.macOS!.requestSoundPermission, isFalse);
    });
  });
}
