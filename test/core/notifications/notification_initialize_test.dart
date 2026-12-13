import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/notifications/notification_repository.dart';
import 'package:worktrack/l10n/app_localizations_en.dart';

/// Regression guards for the Android startup crash (#41).
///
/// `flutter_local_notifications` validates `InitializationSettings` against the
/// current platform *before* touching the platform channel and throws
/// `Invalid argument(s): Android settings must be set when targeting Android
/// platform` when `settings.android` is null. Shipping iOS-only settings made
/// every Android launch die during `main()`.
void main() {
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  group('initialize', () {
    test('accepts the settings on Android', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      // The plugin resolves its platform implementation before invoking the
      // method channel. In `flutter test` no implementation is registered (the
      // generated registrant only runs on a device), so resolution fails with a
      // `LateInitializationError` instead of the `MissingPluginException` a
      // stubbed channel would produce. The settings validation runs first, so
      // an `ArgumentError` means the Android settings went missing again.
      try {
        await NotificationRepository.initialize();
      } on ArgumentError catch (error) {
        fail('initialize() rejected the platform settings: $error');
      } catch (_) {
        // No platform implementation in the test environment; not the concern
        // of this test.
      }
    });
  });

  group('scheduleReinstallReminder', () {
    test('is a no-op when initialize() never succeeded', () async {
      // Pins the early return: without it the call falls through to
      // `permission_handler` and the scheduling APIs, which fail outside a
      // device instead of degrading quietly.
      await expectLater(
        NotificationRepository.scheduleReinstallReminder(
          expirationDate: DateTime(2030, 1, 1),
          l10n: AppLocalizationsEn(),
        ),
        completes,
      );
    });
  });
}
