import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:worktrack/core/notifications/notification_repository.dart';
import 'package:worktrack/l10n/app_localizations_en.dart';

/// Guards the scheduling path (#41 follow-up).
///
/// `zonedSchedule` rejects the request with
/// `PlatformException(exact_alarms_not_permitted)` when Android withholds the
/// exact-alarm permission. The caller is a post-frame callback, so an escaping
/// error becomes an unhandled exception with no UI, and writing
/// `expiration_timestamp` would suppress the retry.
///
/// Dates are always computed from `DateTime.now()`: `zonedSchedule` validates
/// that the date is in the future, so a hardcoded constant would start failing
/// the suite on the day it expires.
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

  /// Every call the plugin received, in order.
  final pluginCalls = <MethodCall>[];

  /// When set, `zonedSchedule` fails the way Android rejects exact alarms.
  PlatformException? scheduleRejection;

  List<MethodCall> callsTo(String method) =>
      pluginCalls.where((call) => call.method == method).toList();

  Map<String, Object?> argumentsOf(MethodCall call) =>
      (call.arguments as Map).cast<String, Object?>();

  Map<String, Object?> platformSpecificsOf(MethodCall call) =>
      (argumentsOf(call)['platformSpecifics'] as Map).cast<String, Object?>();

  /// The scheduler works with whole-day offsets, so a second of slack absorbs
  /// the ISO-8601 round trip without hiding an off-by-a-day error.
  void expectSameInstant(Object? isoString, DateTime expected) {
    expect(isoString, isA<String>());
    final actual = DateTime.parse(isoString! as String);
    expect(
      actual.difference(expected).inSeconds.abs(),
      lessThanOrEqualTo(1),
      reason: 'expected ~$expected but the plugin was given $actual',
    );
  }

  setUp(() {
    printed.clear();
    pluginCalls.clear();
    scheduleRejection = null;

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
      pluginCalls.add(call);
      if (call.method == 'zonedSchedule' && scheduleRejection != null) {
        throw scheduleRejection!;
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
      final expiration = DateTime.now().add(const Duration(days: 30));
      scheduleRejection = PlatformException(code: 'exact_alarms_not_permitted');

      await expectLater(
        NotificationRepository.scheduleReinstallReminder(
          expirationDate: expiration,
          l10n: AppLocalizationsEn(),
        ),
        completes,
      );

      // Not writing the timestamp is what makes a later call retry.
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getInt(NotificationRepository.expirationTimestampKey),
        isNull,
      );

      final output = printed.join('\n');
      expect(
        output,
        contains('Reinstall reminder scheduling failed (non-fatal)'),
      );
      // The swallowed error is the platform rejection, not a setup failure.
      expect(output, contains('exact_alarms_not_permitted'));

      // Retry once the platform stops rejecting: nothing pre-wrote the key, so
      // the guard lets the schedule through. Only the first attempt reached the
      // plugin (it threw on id 1), hence the explicit reset.
      scheduleRejection = null;
      pluginCalls.clear();
      await NotificationRepository.scheduleReinstallReminder(
        expirationDate: expiration,
        l10n: AppLocalizationsEn(),
      );

      expect(callsTo('zonedSchedule'), hasLength(2));
      expect(
        prefs.getInt(NotificationRepository.expirationTimestampKey),
        expiration.millisecondsSinceEpoch,
      );
    },
  );

  test(
    'schedules both reminders and persists the expiration timestamp',
    () async {
      await NotificationRepository.initialize();
      final l10n = AppLocalizationsEn();
      final expiration = DateTime.now().add(const Duration(days: 30));
      final dayBefore = expiration.subtract(const Duration(days: 1));

      await NotificationRepository.scheduleReinstallReminder(
        expirationDate: expiration,
        l10n: l10n,
      );

      // Nothing failed, so the non-fatal path never logged.
      expect(printed, isEmpty);

      final scheduled = callsTo('zonedSchedule');
      expect(scheduled, hasLength(2));
      expect(scheduled.map((call) => argumentsOf(call)['id']).toList(), [
        1,
        2,
      ], reason: 'id 1 is "expiring soon", id 2 is "expired"');

      final expiringSoon = argumentsOf(scheduled[0]);
      final expired = argumentsOf(scheduled[1]);

      // Dates: one day before the expiration, and the expiration itself.
      expectSameInstant(expiringSoon['scheduledDateTimeISO8601'], dayBefore);
      expectSameInstant(expired['scheduledDateTimeISO8601'], expiration);

      // Copy comes from l10n, so a missing translation is caught here.
      expect(expiringSoon['title'], l10n.sideloadExpiringSoonTitle);
      expect(expiringSoon['body'], l10n.sideloadExpiringSoonBody);
      expect(expired['title'], l10n.sideloadExpiredTitle);
      expect(expired['body'], l10n.sideloadExpiredBody);

      // Android details make it to the plugin: the reinstall channel and an
      // exact alarm, which is what requires the Android manifest setup.
      for (final call in scheduled) {
        final specifics = platformSpecificsOf(call);
        expect(
          specifics['channelId'],
          NotificationRepository.reinstallChannelId,
        );
        expect(specifics['channelName'], 'Reinstall reminder');
        expect(specifics['scheduleMode'], 'exactAllowWhileIdle');
      }

      // The timestamp is what marks the schedule as done for this expiration.
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getInt(NotificationRepository.expirationTimestampKey),
        expiration.millisecondsSinceEpoch,
      );

      // Idempotent: the caller runs on every installation-timestamp emission, so
      // a second call with the same expiration must not reschedule (nor cancel).
      await NotificationRepository.scheduleReinstallReminder(
        expirationDate: expiration,
        l10n: l10n,
      );

      expect(callsTo('zonedSchedule'), hasLength(2));
      expect(callsTo('cancel'), hasLength(2));
    },
  );

  test('schedules Darwin details when the repository is called directly', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
    await NotificationRepository.initialize();
    final expiration = DateTime.now().add(const Duration(days: 30));

    await NotificationRepository.scheduleReinstallReminder(
      expirationDate: expiration,
      l10n: AppLocalizationsEn(),
    );

    final scheduled = callsTo('zonedSchedule');
    expect(scheduled, hasLength(2));

    // iOS has no channel concept: the details are the presentation options.
    for (final call in scheduled) {
      final specifics = platformSpecificsOf(call);
      expect(specifics['presentAlert'], isTrue);
      expect(specifics['presentBadge'], isTrue);
      expect(specifics['presentSound'], isTrue);
    }
  });

  test('skips scheduling when the timestamp was pre-written', () async {
    // `installationTimestampProvider` writes this value on every iOS launch, so
    // the reminder is a no-op there today (see `TODOS.md`). This pins the real
    // behaviour instead of the retry-only reading of the guard.
    final expiration = DateTime.now().add(const Duration(days: 30));
    SharedPreferences.setMockInitialValues({
      NotificationRepository.expirationTimestampKey:
          expiration.millisecondsSinceEpoch,
    });
    await NotificationRepository.initialize();

    await NotificationRepository.scheduleReinstallReminder(
      expirationDate: expiration,
      l10n: AppLocalizationsEn(),
    );

    expect(callsTo('zonedSchedule'), isEmpty);
    expect(callsTo('cancel'), isEmpty);
    expect(printed, isEmpty);
  });
}
