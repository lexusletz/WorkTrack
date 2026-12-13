import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:worktrack/core/updater/updater_model.dart';
import 'package:worktrack/core/updater/updater_providers.dart';
import 'package:worktrack/core/updater/updater_repository.dart';
import 'package:worktrack/features/updater/updater_host.dart';
import 'package:worktrack/l10n/app_localizations.dart';

class _FakeUpdaterRepository extends UpdaterRepository {
  _FakeUpdaterRepository(super.info, this.result);

  Updater result;
  int checkCalls = 0;

  @override
  Future<Updater> checkForUpdates() async {
    checkCalls++;
    return result;
  }
}

PackageInfo _pkg({String version = '1.0.17'}) => PackageInfo(
  appName: 'WorkTrack',
  packageName: 'com.example.worktrack',
  version: version,
  buildNumber: '17',
);

Updater _updater({
  required bool hasNew,
  String currentVersion = '1.0.17',
  String newVersion = '1.1.0',
}) => Updater(
  isNewerVersionAvailable: hasNew,
  currentVersion: currentVersion,
  newVersion: hasNew ? newVersion : '',
  downloadUrl: hasNew ? 'https://example.com/WorkTrack.apk' : null,
);

Future<ProviderContainer> _pumpHost(
  WidgetTester tester, {
  required PackageInfo packageInfo,
  required UpdaterRepository repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        packageInfoProvider.overrideWithValue(packageInfo),
        updaterRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const UpdaterHost(child: Scaffold(body: Text('home'))),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(UpdaterHost)));
}

void main() {
  testWidgets('shows the dialog when 1.1.0 is available from 1.0.17', (
    tester,
  ) async {
    final packageInfo = _pkg();
    final fake = _FakeUpdaterRepository(packageInfo, _updater(hasNew: true));

    await _pumpHost(tester, packageInfo: packageInfo, repository: fake);

    expect(find.text('Update now'), findsOneWidget);
    expect(find.text('Update Available - 1.1.0'), findsOneWidget);
    expect(fake.checkCalls, 1);
  });

  testWidgets('no dialog when the app is up to date', (tester) async {
    final packageInfo = _pkg(version: '1.1.0');
    final fake = _FakeUpdaterRepository(
      packageInfo,
      _updater(hasNew: false, currentVersion: '1.1.0'),
    );

    await _pumpHost(tester, packageInfo: packageInfo, repository: fake);

    expect(find.text('Update now'), findsNothing);
  });

  testWidgets('dialog is shown only once for the same new version', (
    tester,
  ) async {
    final packageInfo = _pkg();
    final fake = _FakeUpdaterRepository(packageInfo, _updater(hasNew: true));
    final container = await _pumpHost(
      tester,
      packageInfo: packageInfo,
      repository: fake,
    );

    expect(find.text('Update now'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Update now'), findsNothing);

    // A repeated check for the same version must not stack another dialog.
    await container.read(updaterProvider.notifier).ensureChecked();
    await tester.pumpAndSettle();

    expect(fake.checkCalls, 2);
    expect(find.text('Update now'), findsNothing);
  });
}
