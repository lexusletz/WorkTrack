import 'dart:async';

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
import 'package:worktrack/features/updater/updater_host.dart';
import 'package:worktrack/l10n/app_localizations.dart';

/// Holds the check open so both hosts are mounted while it is in flight.
class _ControllableUpdaterRepository extends UpdaterRepository {
  _ControllableUpdaterRepository(super.packageInfo);

  final Completer<Updater> pending = Completer<Updater>();
  int checkCalls = 0;

  @override
  Future<Updater> checkForUpdates() {
    checkCalls++;
    return pending.future;
  }
}

PackageInfo _packageInfo() => PackageInfo(
  appName: 'WorkTrack',
  packageName: 'com.example.worktrack',
  version: '1.1.0',
  buildNumber: '19',
);

/// Mounts the production nesting ([UpdaterHost] above [ChangelogHost]) and
/// resolves the shared update check with [hasNew].
Future<_ControllableUpdaterRepository> _pumpHosts(
  WidgetTester tester, {
  required SharedPreferences prefs,
  required bool hasNew,
}) async {
  final packageInfo = _packageInfo();
  final repository = _ControllableUpdaterRepository(packageInfo);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        packageInfoProvider.overrideWithValue(packageInfo),
        updaterRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const UpdaterHost(
          child: ChangelogHost(child: Scaffold(body: Text('home'))),
        ),
      ),
    ),
  );

  // Both post-frame callbacks have run and are waiting on the same request.
  expect(
    repository.checkCalls,
    1,
    reason: 'the changelog must reuse the updater check instead of requesting',
  );

  repository.pending.complete(
    Updater(
      isNewerVersionAvailable: hasNew,
      currentVersion: '1.1.0',
      newVersion: hasNew ? '2.0.0' : '',
      downloadUrl: hasNew ? 'https://example.com/app.apk' : null,
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('the updater dialog wins when both hosts want a dialog', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      lastSeenVersionKey: '1.0.17',
    });
    final prefs = await SharedPreferences.getInstance();

    final repository = await _pumpHosts(tester, prefs: prefs, hasNew: true);

    // Exactly one AlertDialog: the updater dialog, never the changelog on top.
    expect(find.byType(AlertDialog), findsOneWidget);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ChangelogHost)),
    )!;
    expect(find.text(l10n.updateNowLabel), findsOneWidget);
    expect(find.text(l10n.changelogTitle), findsNothing);

    // The changelog is not marked as seen while an update is pending.
    expect(prefs.getString(lastSeenVersionKey), '1.0.17');
    expect(repository.checkCalls, 1);
  });

  testWidgets('the changelog shows and is marked seen when up to date', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      lastSeenVersionKey: '1.0.17',
    });
    final prefs = await SharedPreferences.getInstance();

    final repository = await _pumpHosts(tester, prefs: prefs, hasNew: false);

    expect(find.byType(AlertDialog), findsOneWidget);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ChangelogHost)),
    )!;
    expect(find.text(l10n.changelogTitle), findsOneWidget);
    expect(find.text(l10n.updateNowLabel), findsNothing);

    await tester.tap(find.text(l10n.changelogDismiss));
    await tester.pumpAndSettle();

    expect(prefs.getString(lastSeenVersionKey), '1.1.0');
    expect(repository.checkCalls, 1);
  });
}
