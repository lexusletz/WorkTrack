import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/forecast/forecast_providers.dart';
import 'package:worktrack/features/dashboard/state/dashboard_providers.dart';
import 'package:worktrack/features/dashboard/widgets/month_navigator.dart';
import 'package:worktrack/l10n/app_localizations.dart';

void main() {
  testWidgets('initial label shows current month/year', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [nowProvider.overrideWith((ref) => DateTime(2026, 6, 15))],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: MonthNavigator()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('June 2026'), findsOneWidget);
  });

  testWidgets('tapping next advances browsed month', (tester) async {
    final container = ProviderContainer(
      overrides: [nowProvider.overrideWith((ref) => DateTime(2026, 6, 15))],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: MonthNavigator()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(container.read(browsedMonthProvider), DateTime(2026, 7));
    expect(find.text('July 2026'), findsOneWidget);
  });

  testWidgets('tapping prev moves to previous month', (tester) async {
    final container = ProviderContainer(
      overrides: [nowProvider.overrideWith((ref) => DateTime(2026, 6, 15))],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: MonthNavigator()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(container.read(browsedMonthProvider), DateTime(2026, 5));
    expect(find.text('May 2026'), findsOneWidget);
  });

  testWidgets('month change resets selectedDay to null', (tester) async {
    final container = ProviderContainer(
      overrides: [nowProvider.overrideWith((ref) => DateTime(2026, 6, 15))],
    );
    addTearDown(container.dispose);
    container.read(selectedDayProvider.notifier).state = DateTime(2026, 6, 10);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: MonthNavigator()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(container.read(selectedDayProvider), isNull);
  });
}