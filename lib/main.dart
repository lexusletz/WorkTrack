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

  final results = await Future.wait([
    _initTimeZones(),
    NotificationRepository.initialize(),
    SharedPreferences.getInstance(),
    _initHive(),
    PackageInfo.fromPlatform(),
  ]);

  final prefs = results[2] as SharedPreferences;
  final worklogBox = results[3] as Box<WorkLog>;
  final packageInfo = results[4] as PackageInfo;

  Logger.root.level = Level.ALL;
  Logger.root.onRecord.listen((record) {
    debugPrint('${record.level.name}: ${record.time}: ${record.message}');
  });

  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final logicalShortestSide =
      view.physicalSize.shortestSide / view.devicePixelRatio;

  if (logicalShortestSide < 600) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  } else {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  await GoogleFonts.pendingFonts([
    GoogleFonts.geologica(fontWeight: FontWeight.w400),
    GoogleFonts.geologica(fontWeight: FontWeight.w500),
    GoogleFonts.geologica(fontWeight: FontWeight.w600),
    GoogleFonts.geologica(fontWeight: FontWeight.w700),
  ]);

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
    final theme = AppTheme.build(ref);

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
