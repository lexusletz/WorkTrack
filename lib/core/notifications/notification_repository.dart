import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';

class NotificationRepository {
  /// Android notification icon; the mipmap launcher exists on every flavor.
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
  /// ship needs an entry. iOS uses [IOSInitializationSettings] on purpose —
  /// the plugin maps it differently than [DarwinInitializationSettings] to keep
  /// the CarPlay permission field.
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

    await plugin.cancel(id: 1);
    await plugin.cancel(id: 2);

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

    await prefs.setInt(
      'expiration_timestamp',
      expirationDate.millisecondsSinceEpoch,
    );
  }
}
