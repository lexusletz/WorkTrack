import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:worktrack/core/changelog/changelog_provider.dart';
import 'package:worktrack/core/preferences/domain/preferences_model.dart';
import 'package:worktrack/core/preferences/domain/preferences_repository_interface.dart';
import 'package:worktrack/core/preferences/domain/preferences_save_status.dart';
import 'package:worktrack/core/preferences/providers/preferences_providers.dart';
import 'package:worktrack/core/updater/updater_model.dart';
import 'package:worktrack/core/updater/updater_providers.dart';
import 'package:worktrack/core/updater/updater_repository.dart';
import 'package:worktrack/core/utils/result.dart';
import 'package:worktrack/core/worklog/worklog_model.dart';
import 'package:worktrack/core/worklog/worklog_providers.dart';
import 'package:worktrack/features/dashboard/dashboard_screen.dart';
import 'package:worktrack/main.dart';

/// Hand-written fakes. The project has no mocking package (see AGENTS.md).
class _FakePreferencesRepository implements PreferencesRepositoryInterface {
  @override
  Future<Result<Preferences>> load() async => const Ok(Preferences.defaults);

  @override
  Future<Result<PreferencesSaveStatus>> save(Preferences prefs) async =>
      const Ok(PreferencesSaveStatus.synced);
}

/// Avoids a real HTTP call from [UpdaterHost]'s post-frame update check.
class _FakeUpdaterRepository extends UpdaterRepository {
  _FakeUpdaterRepository(super.packageInfo);

  @override
  Future<Updater> checkForUpdates() async => const Updater(
    isNewerVersionAvailable: false,
    currentVersion: '1.0.0',
    newVersion: '',
    downloadUrl: null,
  );
}

Future<Box<WorkLog>> _openWorklogBox() async {
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(WorkLogAdapter());
  }
  // In-memory backend: no filesystem I/O, which would deadlock inside the
  // fake-async zone that `testWidgets` uses.
  return Hive.openBox<WorkLog>('worklogs', bytes: Uint8List(0));
}

void main() {
  testWidgets(
    'WorkTrackApp clamps the system text scale to 1.3 across the real tree',
    (tester) async {
      // Hive-backed dashboard, isolated in memory so the suite touches no files.
      final box = await _openWorklogBox();
      addTearDown(box.close);

      // Seed the changelog baseline so ChangelogHost does not open a dialog.
      SharedPreferences.setMockInitialValues(<String, Object>{
        lastSeenVersionKey: '1.0.0',
      });
      final prefs = await SharedPreferences.getInstance();
      final packageInfo = PackageInfo(
        appName: 'WorkTrack',
        packageName: 'com.example.worktrack',
        version: '1.0.0',
        buildNumber: '1',
      );

      // Wide/tall surface: at 1.3x the dashboard must fit, because this test is
      // about the scaler wiring, not about small-screen overflow.
      tester.view
        ..physicalSize = const Size(1400, 1000)
        ..devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // The user asked for 200% text; the app must honour it up to its 1.3 cap.
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            worklogBoxProvider.overrideWithValue(box),
            packageInfoProvider.overrideWithValue(packageInfo),
            preferencesRepositoryProvider.overrideWithValue(
              _FakePreferencesRepository(),
            ),
            updaterRepositoryProvider.overrideWithValue(
              _FakeUpdaterRepository(packageInfo),
            ),
          ],
          child: const WorkTrackApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);

      // 1. The MediaQuery the real screens read is clamped: uncapped would be
      // 20.0, and the broken `linear(1.0).clamp(...)` snippet would be 10.0.
      final dashboardContext = tester.element(find.byType(DashboardScreen));
      expect(MediaQuery.textScalerOf(dashboardContext).scale(10), 13.0);

      // 2. Text widgets in the tree really inherit that scaler, so the builder
      // override reaches the rendering pipeline and not just a local variable.
      // Icons and glyphs legitimately use noScaling, so assert on content text.
      final richTexts = tester
          .widgetList<RichText>(find.byType(RichText))
          .where((richText) => richText.text.toPlainText().isNotEmpty)
          .toList();
      expect(richTexts, isNotEmpty);
      expect(
        richTexts.where((richText) => richText.textScaler.scale(10) == 13.0),
        isNotEmpty,
        reason: 'content text should use the clamped 1.3 scaler',
      );
      expect(
        richTexts.where((richText) => richText.textScaler.scale(10) == 20.0),
        isEmpty,
        reason: 'no text may keep the uncapped 2.0 system scaler',
      );

      // Dispose the tree so NowRefresher's periodic timer is cancelled.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
