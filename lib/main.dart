import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'core/forecast/now_refresher.dart';
import 'core/notifications/notification_repository.dart';
import 'core/notifications/notification_scheduler.dart';
import 'core/preferences/providers/preferences_providers.dart';
import 'core/theme/app_theme.dart';
import 'core/updater/updater_providers.dart';
import 'core/utils/globals.dart';
import 'core/utils/startup_guard.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/preferences/widgets/preferences_listener.dart';
import 'features/updater/updater_host.dart';
import 'core/changelog/changelog_provider.dart';
import 'core/widgets/friendly_error_view.dart';
import 'core/worklog/worklog_model.dart';
import 'core/worklog/worklog_providers.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  _configureLogging();

  // Fatal on purpose: the widget tree cannot be built without these, and a
  // half-initialized app would fail later with a much worse error. They are
  // independent, so load them concurrently.
  final (prefs, worklogBox, packageInfo) = await (
    SharedPreferences.getInstance(),
    _initHive(),
    PackageInfo.fromPlatform(),
  ).wait;

  // None of this is fatal: each task is guarded so a failure cannot abort
  // `main()` and leave the user with a blank window.
  //
  // The font preload is awaited *on purpose*, i.e. it is not fire-and-forget.
  // Starting the google_fonts download concurrently with the engine brought up
  // a native SIGSEGV in `libflutter.so` on debug + Impeller builds: 16/30 cold
  // launches crashed on Pixel_10/API 37, versus 0/15 when the download was
  // awaited (#41). Release was unaffected. The 5 s timeout caps the worst case,
  // and text still renders with the fallback family when fonts never land.
  //
  // TODO: investigate the engine race (or start the preload from a post-frame
  // callback) in a separate issue before making it concurrent again.
  await Future.wait([
    runNonFatal('google_fonts', _preloadGoogleFonts),
    runNonFatal('timezones', _initTimeZones),
    runNonFatal('notifications', NotificationRepository.initialize),
  ]);

  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final logicalShortestSide =
      view.physicalSize.shortestSide / view.devicePixelRatio;

  // Non-fatal: a platform failure here must not stop the app from starting.
  await runNonFatal(
    'orientation',
    () => applyPreferredOrientationPolicy(logicalShortestSide),
  );

  ErrorWidget.builder = (details) => FriendlyErrorView(details: details);

  runApp(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        worklogBoxProvider.overrideWithValue(worklogBox),
        packageInfoProvider.overrideWithValue(packageInfo),
      ],
      child: const WorkTrackApp(),
    ),
  );
}

/// The app's orientation policy.
///
/// Phones (logical `shortestSide < 600`) stay locked to portrait: the compact
/// layouts are designed for it. From 600 dp up the policy is `null`, i.e. "do
/// not call `SystemChrome.setPreferredOrientations`": tablets and desktop
/// windows then follow the physical device orientation instead of being forced
/// into landscape, which used to hide the portrait layout entirely (#49).
List<DeviceOrientation>? preferredOrientationsFor(double shortestSide) {
  if (shortestSide < 600) {
    return const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ];
  }
  return null;
}

/// Applies [preferredOrientationsFor] on the running device.
///
/// A `null` policy is a deliberate no-op: the platform keeps its default and
/// the user can rotate freely, so no call is made at all (#49).
Future<void> applyPreferredOrientationPolicy(double shortestSide) async {
  final orientations = preferredOrientationsFor(shortestSide);
  if (orientations == null) return;
  await SystemChrome.setPreferredOrientations(orientations);
}

void _configureLogging() {
  Logger.root.level = Level.ALL;
  Logger.root.onRecord.listen((record) {
    debugPrint('${record.level.name}: ${record.time}: ${record.message}');
  });
}

/// Warms the Geologica glyphs used by the theme.
///
/// Downloads on a cold cache, so it is best-effort: offline the call throws and
/// text renders with the fallback family instead. The timeout keeps a
/// non-responding network from leaving the future pending forever.
Future<void> _preloadGoogleFonts() => GoogleFonts.pendingFonts([
  GoogleFonts.geologica(fontWeight: FontWeight.w400),
  GoogleFonts.geologica(fontWeight: FontWeight.w500),
  GoogleFonts.geologica(fontWeight: FontWeight.w600),
  GoogleFonts.geologica(fontWeight: FontWeight.w700),
]).timeout(const Duration(seconds: 5));

Future<void> _initTimeZones() async {
  tzdata.initializeTimeZones();
  // Best-effort local location: tz.local defaults to UTC unless we set it.
  // Without a platform timezone name (flutter_timezone not available), we
  // fall back to UTC, which keeps scheduling functional.
  try {
    tz.setLocalLocation(tz.getLocation(DateTime.now().timeZoneName));
  } catch (_) {
    // leave tz.local as UTC
  }
}

Future<Box<WorkLog>> _initHive() async {
  await Hive.initFlutter();
  Hive.registerAdapter(WorkLogAdapter());
  return Hive.openBox<WorkLog>('worklogs');
}

/// Clamps the system text scale to 1.0–1.3 so layouts stay readable.
///
/// The clamp is applied to the scaler the system provides (via
/// `MediaQuery.textScalerOf`), never to a fresh `TextScaler.linear(1.0)`:
/// clamping a fixed 1.0 scaler returns 1.0 and silently disables the user's
/// text-size preference.
TextScaler clampAppTextScaler(TextScaler systemScaler) =>
    systemScaler.clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3);

class WorkTrackApp extends ConsumerWidget {
  const WorkTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = AppTheme.build();

    return MaterialApp(
      scaffoldMessengerKey: scaffoldMessengerKey,
      title: 'WorkTrack',
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme,
      home: const NotificationScheduler(
        child: NowRefresher(
          child: UpdaterHost(child: ChangelogHost(child: DashboardScreen())),
        ),
      ),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: clampAppTextScaler(MediaQuery.textScalerOf(context)),
          ),
          child: PreferencesListener(child: child ?? SizedBox.shrink()),
        );
      },
    );
  }
}
