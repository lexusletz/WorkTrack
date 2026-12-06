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
import 'package:worktrack/features/preferences/widgets/currency_symbol_section.dart';
import 'package:worktrack/features/preferences/widgets/options_section.dart';
import 'package:worktrack/features/preferences/widgets/preferences_form.dart';
import 'package:worktrack/features/preferences/widgets/preferences_listener.dart';
import 'package:worktrack/features/preferences/widgets/working_days_section.dart';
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

  /// When set, [load] returns this future instead of [loadResult]. Used to keep
  /// a load in flight so the loading gate can be exercised.
  Completer<Result<Preferences>>? pendingLoad;
  int loadCalls = 0;

  /// When true, the next [load] throws instead of returning a `Result`. A
  /// thrown exception (unlike an `Error` result) reaches `AsyncError`, because
  /// `PreferencesNotifier.build` turns `Error` results into defaults.
  bool failNextLoad = false;

  /// When set, [save] returns this future instead of [saveResult]. Used to keep
  /// a save in flight so the double-tap guard can be exercised.
  _PendingSave? pendingSave;

  final List<Preferences> saveCalls = <Preferences>[];

  @override
  Future<Result<Preferences>> load() {
    loadCalls++;
    if (failNextLoad) {
      failNextLoad = false;
      return Future<Result<Preferences>>.error(Exception('load failed'));
    }
    final pending = pendingLoad;
    if (pending != null) return pending.future;
    return Future<Result<Preferences>>.value(loadResult);
  }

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
  _FakePreferencesRepository fake, {
  bool awaitLoad = true,
  bool disableRetry = false,
}) async {
  scaffoldMessengerKey.currentState?.clearSnackBars();

  await tester.pumpWidget(
    ProviderScope(
      // Riverpod retries failed providers automatically (200ms+). Disable it
      // when a test asserts the AsyncError panel so the retry is deterministic.
      retry: disableRetry ? (_, _) => null : null,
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

  if (awaitLoad) {
    // PreferencesScreen now gates on the async load. Awaiting the provider
    // keeps existing tests deterministic without relying on pump timing.
    await container.read(preferencesProvider.future);
    await tester.pumpAndSettle();
  }

  return container;
}

Future<void> _openScreen(WidgetTester tester, {bool settle = true}) async {
  await tester.tap(find.text('open preferences'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // Route transition; do not settle while an indeterminate spinner may be
    // animating on the destination screen.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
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

  testWidgets(
    'while load is pending shows loading indicator and does not render editable form',
    (tester) async {
      final fake = _FakePreferencesRepository();
      fake.pendingLoad = Completer<Result<Preferences>>();

      await _pumpApp(tester, fake, awaitLoad: false);
      await _openScreen(tester, settle: false);

      expect(
        find.byKey(const Key('preferencesLoadingIndicator')),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
      expect(find.text(l10n.settingsSaveLabel), findsNothing);
      expect(fake.saveCalls, isEmpty);
    },
  );

  testWidgets(
    'screen mounted before the load resolves renders the loaded values once it completes',
    (tester) async {
      const loaded = Preferences(
        hourlyRate: 12.34,
        dailyTargetHours: 6,
        currency: '€',
        workingDays: [1, 3, 5],
      );
      final fake = _FakePreferencesRepository()..loadResult = Ok(loaded);
      fake.pendingLoad = Completer<Result<Preferences>>();

      // Issue #13: mount the screen while the load is still pending. The old
      // implementation read `preferencesProvider.value ?? defaults` in
      // initState, so it rendered an editable form with defaults and never
      // applied the values that arrived afterwards.
      await _pumpApp(tester, fake, awaitLoad: false);
      await _openScreen(tester, settle: false);

      expect(
        find.byKey(const Key('preferencesLoadingIndicator')),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);

      fake.pendingLoad!.complete(const Ok(loaded));
      await tester.pumpAndSettle();

      expect(find.byType(PreferencesForm), findsOneWidget);
      expect(
        find.byKey(const Key('preferencesLoadingIndicator')),
        findsNothing,
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, '12.34');

      final workingDays = tester.widget<WorkingDaysSection>(
        find.byType(WorkingDaysSection),
      );
      expect(workingDays.selectedWorkingDays, [1, 3, 5]);

      final currency = tester.widget<CurrencySymbolSection>(
        find.byType(CurrencySymbolSection),
      );
      expect(currency.selectedSymbol, '€');

      final options = tester.widget<OptionsSection>(
        find.byType(OptionsSection),
      );
      expect(options.isActive, isFalse);
      expect(fake.saveCalls, isEmpty);
    },
  );

  testWidgets(
    'resolved non-default preferences are shown and form starts clean',
    (tester) async {
      final loaded = const Preferences(
        hourlyRate: 12.34,
        dailyTargetHours: 6,
        currency: '€',
        workingDays: [1, 3, 5],
      );
      final fake = _FakePreferencesRepository()..loadResult = Ok(loaded);

      await _pumpApp(tester, fake);
      await _openScreen(tester);

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, '12.34');

      final workingDays = tester.widget<WorkingDaysSection>(
        find.byType(WorkingDaysSection),
      );
      expect(workingDays.selectedWorkingDays, [1, 3, 5]);

      final currency = tester.widget<CurrencySymbolSection>(
        find.byType(CurrencySymbolSection),
      );
      expect(currency.selectedSymbol, '€');

      final options = tester.widget<OptionsSection>(
        find.byType(OptionsSection),
      );
      expect(options.isActive, isFalse);
      expect(fake.saveCalls, isEmpty);
    },
  );

  testWidgets('save after resolution uses loaded values, not defaults', (
    tester,
  ) async {
    final loaded = const Preferences(
      hourlyRate: 12.34,
      dailyTargetHours: 6,
      currency: '€',
      workingDays: [1, 3, 5],
    );
    final fake = _FakePreferencesRepository(
      saveResult: const Ok(PreferencesSaveStatus.synced),
    )..loadResult = Ok(loaded);

    await _pumpApp(tester, fake);
    await _openScreen(tester);

    await tester.enterText(find.byType(TextField), '15');
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.settingsSaveLabel));
    await tester.pumpAndSettle();

    expect(fake.saveCalls, hasLength(1));
    expect(fake.saveCalls.single, loaded.copyWith(hourlyRate: 15.0));
    expect(find.byType(PreferencesScreen), findsNothing);
  });

  testWidgets(
    'in-progress draft survives a provider invalidation while the screen is open',
    (tester) async {
      final loaded = const Preferences(
        hourlyRate: 12.34,
        dailyTargetHours: 6,
        currency: '€',
        workingDays: [1, 3, 5],
      );
      final fake = _FakePreferencesRepository()..loadResult = Ok(loaded);

      final container = await _pumpApp(tester, fake);
      await _openScreen(tester);

      await tester.enterText(find.byType(TextField), '15');
      await tester.pumpAndSettle();

      // Start a new load that stays in flight, then invalidate the provider.
      // Riverpod keeps the previous AsyncData while refreshing, so the gate must
      // keep the form mounted instead of flashing the loading spinner.
      fake.pendingLoad = Completer<Result<Preferences>>();
      container.invalidate(preferencesProvider);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(PreferencesForm), findsOneWidget);
      expect(
        find.byKey(const Key('preferencesLoadingIndicator')),
        findsNothing,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '15',
      );

      // Resolving with different data must not clobber the user's draft
      // (PreferencesForm has no didUpdateWidget hydration by design).
      fake.pendingLoad!.complete(
        const Ok(
          Preferences(
            hourlyRate: 20,
            dailyTargetHours: 4,
            currency: r'$',
            workingDays: [2],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PreferencesForm), findsOneWidget);
      expect(
        find.byKey(const Key('preferencesLoadingIndicator')),
        findsNothing,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '15',
      );
      expect(fake.saveCalls, isEmpty);
    },
  );

  testWidgets('disposing the screen during a pending load does not throw', (
    tester,
  ) async {
    final fake = _FakePreferencesRepository();
    fake.pendingLoad = Completer<Result<Preferences>>();

    await _pumpApp(tester, fake, awaitLoad: false);
    await _openScreen(tester, settle: false);

    expect(
      find.byKey(const Key('preferencesLoadingIndicator')),
      findsOneWidget,
    );

    // Pop the route while the load future is still pending.
    Navigator.of(tester.element(find.byType(PreferencesScreen))).pop();
    // Do not pumpAndSettle here: the spinner is still on screen during the
    // reverse transition. Pump fixed frames until the route is disposed.
    for (
      var i = 0;
      i < 20 && find.byType(PreferencesScreen).evaluate().isNotEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(PreferencesScreen), findsNothing);

    // Completing after disposal must not call setState on a disposed widget.
    fake.pendingLoad!.complete(const Ok(Preferences.defaults));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(fake.loadCalls, 1);
  });

  testWidgets('load error shows a non-editable panel and Retry reloads', (
    tester,
  ) async {
    final loaded = const Preferences(
      hourlyRate: 12.34,
      dailyTargetHours: 6,
      currency: '€',
      workingDays: [1, 3, 5],
    );
    final fake = _FakePreferencesRepository()
      ..loadResult = Ok(loaded)
      ..failNextLoad = true;

    // Do not await the provider future here: the first load must fail when the
    // screen mounts, so the gate renders the AsyncError panel.
    await _pumpApp(tester, fake, awaitLoad: false, disableRetry: true);
    await _openScreen(tester);

    expect(find.text(l10n.preferencesLoadFailed), findsOneWidget);
    expect(find.text(l10n.settingsRetryLabel), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(OptionsSection), findsNothing);
    expect(fake.loadCalls, 1);

    await tester.tap(find.text(l10n.settingsRetryLabel));
    await tester.pumpAndSettle();

    expect(find.text(l10n.preferencesLoadFailed), findsNothing);
    expect(find.byType(PreferencesForm), findsOneWidget);
    expect(fake.loadCalls, 2);

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.controller?.text, '12.34');

    final workingDays = tester.widget<WorkingDaysSection>(
      find.byType(WorkingDaysSection),
    );
    expect(workingDays.selectedWorkingDays, [1, 3, 5]);

    final currency = tester.widget<CurrencySymbolSection>(
      find.byType(CurrencySymbolSection),
    );
    expect(currency.selectedSymbol, '€');
  });
}
