import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:worktrack/core/changelog/changelog_provider.dart';
import 'package:worktrack/core/preferences/providers/preferences_providers.dart';
import 'package:worktrack/core/updater/updater_model.dart';
import 'package:worktrack/core/updater/updater_providers.dart';
import 'package:worktrack/core/updater/updater_repository.dart';
import 'package:worktrack/l10n/app_localizations.dart';

/// Avoids a real HTTP call when [ChangelogHost] waits for the updater check.
class _FakeUpdaterRepository extends UpdaterRepository {
  _FakeUpdaterRepository(super.packageInfo);

  @override
  Future<Updater> checkForUpdates() async => const Updater(
    isNewerVersionAvailable: false,
    currentVersion: '1.1.0',
    newVersion: '',
    downloadUrl: null,
  );
}

void main() {
  testWidgets(
    'changelog dialog scrolls at 1.3 text scale without overflowing',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        lastSeenVersionKey: '1.0.17',
      });
      final prefs = await SharedPreferences.getInstance();
      final packageInfo = PackageInfo(
        appName: 'WorkTrack',
        packageName: 'com.example.worktrack',
        version: '1.1.0',
        buildNumber: '19',
      );

      tester.view
        ..physicalSize = const Size(320, 480)
        ..devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            packageInfoProvider.overrideWithValue(packageInfo),
            updaterRepositoryProvider.overrideWithValue(
              _FakeUpdaterRepository(packageInfo),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ChangelogHost(child: Scaffold(body: Text('home'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(ChangelogHost)),
      )!;
      expect(find.text(l10n.changelogTitle), findsOneWidget);
      expect(find.textContaining('signing key'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The version is only marked as seen after the dialog is dismissed: a
      // user who reads and closes the app without dismissing it must see the
      // changelog again on the next launch.
      expect(prefs.getString(lastSeenVersionKey), '1.0.17');

      await tester.tap(find.text(l10n.changelogDismiss));
      await tester.pumpAndSettle();
      expect(prefs.getString(lastSeenVersionKey), '1.1.0');
    },
  );
}
