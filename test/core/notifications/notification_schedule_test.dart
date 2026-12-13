import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:worktrack/core/notifications/notification_repository.dart';
import 'package:worktrack/l10n/app_localizations_en.dart';

/// Guard for the scheduling path (#41 follow-up).
///
/// `zonedSchedule` rejects the request with
/// `PlatformException(exact_alarms_not_permitted)` when Android withholds the
/// exact-alarm permission. The caller is a post-frame callback, so an escaping
/// error becomes an unhandled exception with no UI, and writing
/// `expiration_timestamp` would suppress the retry on the next launch.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Method channels of the notification plugin and of `permission_handler`;
  // both are plain channels, so the whole scheduling path can run in `flutter
  // test` without a fake plugin instance (the plugin itself is a singleton).
  const notificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  const permissionsChannel = MethodChannel(
    'flutter.baseflow.com/permissions/methods',
  );
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  final originalDebugPrint = debugPrint;
  final printed = <String>[];

  setUp(() {
    printed.clear();
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) printed.add(message);
    };

    // Dispatch the plugin calls to the Android implementation.
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();

    SharedPreferences.setMockInitialValues({});
    // `zonedSchedule` resolves the scheduled dates through `tz.local`, which is
    // normally initialized by `main()`'s in-memory timezone bootstrap.
    tzdata.initializeTimeZones();

    // `Permission.notification.status` reports "granted" (index 1).
    messenger.setMockMethodCallHandler(permissionsChannel, (call) async => 1);
    messenger.setMockMethodCallHandler(notificationsChannel, (call) async {
      if (call.method == 'zonedSchedule') {
        throw PlatformException(code: 'exact_alarms_not_permitted');
      }
      return true;
    });
  });

  tearDown(() {
    debugPrint = originalDebugPrint;
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(permissionsChannel, null);
    messenger.setMockMethodCallHandler(notificationsChannel, null);
  });

  test(
    'a rejected schedule neither propagates nor stores the timestamp',
    () async {
      await NotificationRepository.initialize();

      await expectLater(
        NotificationRepository.scheduleReinstallReminder(
          expirationDate: DateTime(2030, 1, 1),
          l10n: AppLocalizationsEn(),
        ),
        completes,
      );

      // Not writing the timestamp is what makes the next launch retry.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('expiration_timestamp'), isNull);

      final output = printed.join('\n');
      expect(
        output,
        contains('Reinstall reminder scheduling failed (non-fatal)'),
      );
      // The swallowed error is the platform rejection, not a setup failure.
      expect(output, contains('exact_alarms_not_permitted'));
    },
  );
}
