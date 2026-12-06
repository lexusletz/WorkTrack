import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/preferences/domain/preferences_save_status.dart';
import 'package:worktrack/core/preferences/providers/preferences_providers.dart';
import 'package:worktrack/core/utils/globals.dart';
import 'package:worktrack/features/preferences/widgets/preferences_listener.dart';
import 'package:worktrack/l10n/app_localizations.dart';
import 'package:worktrack/l10n/app_localizations_en.dart';

Future<void> _pumpListener(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        scaffoldMessengerKey: scaffoldMessengerKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: PreferencesListener(child: SizedBox.expand()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

ProviderContainer _container(WidgetTester tester) {
  return ProviderScope.containerOf(
    tester.element(find.byType(PreferencesListener)),
    listen: false,
  );
}

void _setStatus(WidgetTester tester, PreferencesSaveStatus? status) {
  final notifier = _container(
    tester,
  ).read(preferencesSaveStatusProvider.notifier);
  if (status == null) {
    notifier.clear();
  } else {
    notifier.set(status);
  }
}

Future<void> _clearSnackBars(WidgetTester tester) async {
  scaffoldMessengerKey.currentState?.clearSnackBars();
  await tester.pumpAndSettle();
}

void main() {
  final l10n = AppLocalizationsEn();

  testWidgets('remoteFailed shows the localized remote-failure SnackBar', (
    tester,
  ) async {
    await _pumpListener(tester);

    _setStatus(tester, PreferencesSaveStatus.remoteFailed);
    await tester.pumpAndSettle();

    expect(find.text(l10n.preferencesSaveRemoteFailed), findsOneWidget);
  });

  testWidgets('localFailed shows the localized local-failure SnackBar', (
    tester,
  ) async {
    await _pumpListener(tester);

    _setStatus(tester, PreferencesSaveStatus.localFailed);
    await tester.pumpAndSettle();

    expect(find.text(l10n.preferencesSaveLocalFailed), findsOneWidget);
  });

  testWidgets('synced shows the localized success SnackBar', (tester) async {
    await _pumpListener(tester);

    _setStatus(tester, PreferencesSaveStatus.synced);
    await tester.pumpAndSettle();

    expect(find.text(l10n.preferencesSaveSynced), findsOneWidget);
  });

  testWidgets('null status does not show any SnackBar', (tester) async {
    await _pumpListener(tester);

    // First prove the listener works, then clear the snackbar and show that a
    // null status adds nothing.
    _setStatus(tester, PreferencesSaveStatus.remoteFailed);
    await tester.pumpAndSettle();
    expect(find.text(l10n.preferencesSaveRemoteFailed), findsOneWidget);

    await _clearSnackBars(tester);

    _setStatus(tester, null);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'repeated identical failure after clear() shows the SnackBar again',
    (tester) async {
      await _pumpListener(tester);

      _setStatus(tester, PreferencesSaveStatus.remoteFailed);
      await tester.pumpAndSettle();
      expect(find.text(l10n.preferencesSaveRemoteFailed), findsOneWidget);

      await _clearSnackBars(tester);
      expect(find.byType(SnackBar), findsNothing);

      // savePreferences() calls clear() before every save, so a second save
      // producing the same failure must re-trigger the listener.
      _setStatus(tester, null);
      await tester.pumpAndSettle();

      _setStatus(tester, PreferencesSaveStatus.remoteFailed);
      await tester.pumpAndSettle();

      expect(find.text(l10n.preferencesSaveRemoteFailed), findsOneWidget);
    },
  );
}
