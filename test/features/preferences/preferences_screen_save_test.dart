import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:worktrack/core/preferences/domain/preferences_model.dart';
import 'package:worktrack/core/preferences/domain/preferences_repository_interface.dart';
import 'package:worktrack/core/preferences/domain/preferences_save_status.dart';
import 'package:worktrack/core/preferences/providers/preferences_providers.dart';
import 'package:worktrack/core/updater/updater_providers.dart';
import 'package:worktrack/core/utils/globals.dart';
import 'package:worktrack/core/utils/result.dart';
import 'package:worktrack/features/preferences/preferences_screen.dart';
import 'package:worktrack/features/preferences/widgets/preferences_listener.dart';
import 'package:worktrack/l10n/app_localizations.dart';
import 'package:worktrack/l10n/app_localizations_en.dart';

typedef _PendingSave =
    Future<Result<PreferencesSaveStatus>> Function(Preferences prefs);

/// Hand-written fake repository. No mocking package is available.
class _FakePreferencesRepository implements PreferencesRepositoryInterface {
  _FakePreferencesRepository({Result<PreferencesSaveStatus>? saveResult})
    : saveResult = saveResult ?? const Ok(PreferencesSaveStatus.synced);

  Result<Preferences> loadResult = const Ok(Preferences.defaults);
  Result<PreferencesSaveStatus> saveResult;

  /// When set, [save] returns this future instead of [saveResult]. Used to keep
  /// a save in flight so the double-tap guard can be exercised.
  _PendingSave? pendingSave;

  final List<Preferences> saveCalls = <Preferences>[];

  @override
  Future<Result<Preferences>> load() async => loadResult;

  @override
  Future<Result<PreferencesSaveStatus>> save(Preferences prefs) {
    saveCalls.add(prefs);

    final pending = pendingSave;
    if (pending != null) return pending(prefs);

    return Future<Result<PreferencesSaveStatus>>.value(saveResult);
  }
}

/// Root route with a button that pushes the real [PreferencesScreen].
class _OpenPreferencesHarness extends StatelessWidget {
  const _OpenPreferencesHarness();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PreferencesScreen(),
              ),
            );
          },
          child: const Text('open preferences'),
        ),
      ),
    );
  }
}

/// Mounts the app with the production wiring: global scaffold messenger key,
/// localization delegates and the global [PreferencesListener] in `builder`.
Future<ProviderContainer> _pumpApp(
  WidgetTester tester,
  _FakePreferencesRepository fake,
) async {
  scaffoldMessengerKey.currentState?.clearSnackBars();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(fake),
        // AppFooter watches this provider; it throws UnimplementedError unless
        // overridden.
        packageInfoProvider.overrideWithValue(
          PackageInfo(
            appName: 'WorkTrack',
            packageName: 'com.example.worktrack',
            version: '1.0.0',
            buildNumber: '1',
          ),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        scaffoldMessengerKey: scaffoldMessengerKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: const _OpenPreferencesHarness(),
        builder: (context, child) =>
            PreferencesListener(child: child ?? SizedBox.shrink()),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final container = ProviderScope.containerOf(
    tester.element(find.byType(_OpenPreferencesHarness)),
    listen: false,
  );

  // PreferencesScreen.initState reads preferencesProvider synchronously, so the
  // load must be resolved before the screen is pushed.
  await container.read(preferencesProvider.future);
  await tester.pumpAndSettle();

  return container;
}

Future<void> _openScreen(WidgetTester tester) async {
  await tester.tap(find.text('open preferences'));
  await tester.pumpAndSettle();
  expect(find.byType(PreferencesScreen), findsOneWidget);
}

/// Defaults come from [Preferences.defaults] (hourly rate 8.5); entering 10
/// makes the draft dirty so OptionsSection's save button becomes active.
Future<void> _makeDraftDirty(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), '10');
  await tester.pumpAndSettle();
}

void main() {
  final l10n = AppLocalizationsEn();

  testWidgets(
    'remoteFailed save pops the screen (local save succeeded) and shows the failure SnackBar',
    (tester) async {
      final fake = _FakePreferencesRepository(
        saveResult: const Ok(PreferencesSaveStatus.remoteFailed),
      );
      await _pumpApp(tester, fake);
      await _openScreen(tester);
      await _makeDraftDirty(tester);

      await tester.tap(find.text(l10n.settingsSaveLabel));
      await tester.pumpAndSettle();

      // A remote failure must not keep the user on the screen: data is local.
      expect(find.byType(PreferencesScreen), findsNothing);
      expect(find.text(l10n.preferencesSaveRemoteFailed), findsOneWidget);

      // The repository received the edited draft, not the loaded defaults.
      expect(fake.saveCalls, hasLength(1));
      expect(
        fake.saveCalls.single,
        Preferences.defaults.copyWith(hourlyRate: 10.0),
      );
    },
  );

  testWidgets(
    'localFailed save keeps the screen open, shows the failure SnackBar and leaves state unchanged',
    (tester) async {
      final fake = _FakePreferencesRepository(
        saveResult: Error<PreferencesSaveStatus>(Exception('disk')),
      );
      final container = await _pumpApp(tester, fake);
      await _openScreen(tester);
      await _makeDraftDirty(tester);

      await tester.tap(find.text(l10n.settingsSaveLabel));
      await tester.pumpAndSettle();

      expect(find.byType(PreferencesScreen), findsOneWidget);
      expect(find.text(l10n.preferencesSaveLocalFailed), findsOneWidget);

      final state = container.read(preferencesProvider);
      expect(state, isNot(isA<AsyncError<Preferences>>()));
      expect(state.value, Preferences.defaults);
      expect(fake.saveCalls, hasLength(1));
    },
  );

  testWidgets('synced save pops the screen and shows the success SnackBar', (
    tester,
  ) async {
    final fake = _FakePreferencesRepository(
      saveResult: const Ok(PreferencesSaveStatus.synced),
    );
    await _pumpApp(tester, fake);
    await _openScreen(tester);
    await _makeDraftDirty(tester);

    await tester.tap(find.text(l10n.settingsSaveLabel));
    await tester.pumpAndSettle();

    expect(find.byType(PreferencesScreen), findsNothing);
    expect(find.text(l10n.preferencesSaveSynced), findsOneWidget);
    expect(fake.saveCalls, hasLength(1));
  });

  testWidgets(
    'double tap while a save is in flight triggers exactly one repository save',
    (tester) async {
      final completer = Completer<Result<PreferencesSaveStatus>>();
      final fake = _FakePreferencesRepository();
      fake.pendingSave = (_) => completer.future;

      await _pumpApp(tester, fake);
      await _openScreen(tester);
      await _makeDraftDirty(tester);

      final saveButton = find.text(l10n.settingsSaveLabel);

      await tester.tap(saveButton);
      // Let the first _save() reach its await without completing the future.
      await tester.pump();
      await tester.tap(saveButton);
      await tester.pump();

      // The _saving guard must swallow the second tap synchronously.
      expect(fake.saveCalls, hasLength(1));

      completer.complete(const Ok(PreferencesSaveStatus.synced));
      await tester.pumpAndSettle();

      expect(fake.saveCalls, hasLength(1));
      expect(find.byType(PreferencesScreen), findsNothing);
    },
  );
}
