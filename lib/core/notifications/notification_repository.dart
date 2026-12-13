import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';

class NotificationRepository {
  /// Android notification icon.
  ///
  /// The resource lives in `android/app/src/main/res`; there are no product
  /// flavors, and the plugin's own manifest is merged on top of `src/main`, so
  /// the launcher mipmap is always available in the built APK.
  static const String androidDefaultIcon = '@mipmap/ic_launcher';

  /// Channel used for both the "expiring soon" and "expired" reminders.
  static const String reinstallChannelId = 'reinstall_reminder';

  static FlutterLocalNotificationsPlugin? _plugin;
  static bool _initialized = false;

  /// Builds the per-platform initialization settings.
  ///
  /// [InitializationSettings] is platform-gated by the plugin: initializing on
  /// Android without `android` settings throws
  /// `ArgumentError: Android settings must be set...`, so every platform we
  /// ship needs an entry.
  ///
  /// iOS keeps [IOSInitializationSettings] (a [DarwinInitializationSettings]
  /// subclass) because it is the type the plugin documents for iOS; in 23.0.4
  /// both are mapped identically, the only difference being the CarPlay field.
  @visibleForTesting
  static InitializationSettings buildInitializationSettings() {
    const iosSettings = IOSInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const macOSSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    return const InitializationSettings(
      android: AndroidInitializationSettings(androidDefaultIcon),
      iOS: iosSettings,
      macOS: macOSSettings,
    );
  }

  static Future<void> initialize() async {
    if (_initialized) return;

    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(settings: buildInitializationSettings());

    _plugin = plugin;
    _initialized = true;
  }

  static Future<void> scheduleReinstallReminder({
    required DateTime expirationDate,
    required AppLocalizations l10n,
  }) async {
    final plugin = _plugin;
    if (!_initialized || plugin == null) return;

    final status = await Permission.notification.status;
    if (!status.isGranted) {
      final requested = await Permission.notification.request();
      if (!requested.isGranted) {
        debugPrint(
          'Notification permission denied; skipping reinstall reminder.',
        );
        return;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final savedExpiration = prefs.getInt('expiration_timestamp');

    if (savedExpiration != null &&
        savedExpiration == expirationDate.millisecondsSinceEpoch) {
      return;
    }

    final now = DateTime.now();
    final dayBefore = expirationDate.subtract(const Duration(days: 1));

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const androidDetails = AndroidNotificationDetails(
      reinstallChannelId,
      'Reinstall reminder',
      channelDescription:
          'Reminders to reinstall WorkTrack before the sideloaded build expires.',
      importance: Importance.high,
      priority: Priority.high,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
    );

    try {
      await plugin.cancel(id: 1);
      await plugin.cancel(id: 2);

      if (dayBefore.isAfter(now)) {
        await plugin.zonedSchedule(
          id: 1,
          title: l10n.sideloadExpiringSoonTitle,
          body: l10n.sideloadExpiringSoonBody,
          scheduledDate: tz.TZDateTime.from(dayBefore, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }

      if (expirationDate.isAfter(now)) {
        await plugin.zonedSchedule(
          id: 2,
          title: l10n.sideloadExpiredTitle,
          body: l10n.sideloadExpiredBody,
          scheduledDate: tz.TZDateTime.from(expirationDate, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }
    } catch (error, stackTrace) {
      // The caller is a post-frame callback, so an escaping error would surface
      // as an unhandled exception with no UI. Android rejects exact alarms when
      // the permission is withheld (`exact_alarms_not_permitted`) and any other
      // platform call can fail on a device. The timestamp is deliberately not
      // written: the next launch retries the schedule.
      debugPrint(
        'Reinstall reminder scheduling failed (non-fatal): '
        '$error\n$stackTrace',
      );
      return;
    }

    await prefs.setInt(
      'expiration_timestamp',
      expirationDate.millisecondsSinceEpoch,
    );
  }
}
