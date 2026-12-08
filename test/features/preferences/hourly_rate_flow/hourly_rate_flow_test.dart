import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/core/widgets/app_button.dart';
import 'package:worktrack/features/preferences/hourly_rate_flow/hourly_rate_flow_screen.dart';
import 'package:worktrack/l10n/app_localizations.dart';

const _earningsIndex = 0;
const _hoursIndex = 1;
const _ssIndex = 2;

/// Root route that pushes [HourlyRateFlowScreen] with `push<double>` and
/// reports the popped value (null when the route is left without a result).
class _Harness extends StatelessWidget {
  const _Harness({required this.onResult});
  final void Function(double? result) onResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async {
            final result = await Navigator.of(context).push<double>(
              MaterialPageRoute<double>(
                builder: (_) => const HourlyRateFlowScreen(),
              ),
            );
            onResult(result);
          },
          child: const Text('open'),
        ),
      ),
    );
  }
}

class _Captured {
  bool completed = false;
  double? result;
}

Future<_Captured> _pumpHarness(
  WidgetTester tester, {
  double textScale = 1,
}) async {
  final captured = _Captured();
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: _Harness(
          onResult: (r) {
            captured
              ..completed = true
              ..result = r;
          },
        ),
      ),
    ),
  );
  return captured;
}

Future<void> _openFlow(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _goToCalculator(WidgetTester tester, AppLocalizations en) async {
  await tester.tap(find.text(en.hourlyRateFlowNext));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, int index, String text) async {
  await tester.enterText(find.byType(TextField).at(index), text);
  await tester.pump();
}

void main() {
  late AppLocalizations en;

  setUp(() {
    en = lookupAppLocalizations(const Locale('en'));
  });

  testWidgets('Next on page 1 shows the calculator page', (tester) async {
    await _pumpHarness(tester);
    await _openFlow(tester);

    expect(find.text(en.hourlyRateFlowNext), findsOneWidget);
    await _goToCalculator(tester, en);

    expect(find.text(en.earningsLabel), findsOneWidget);
    expect(find.text(en.hourlyRateFlowNext), findsNothing);
  });

  testWidgets(
    'AppBar back on page 2 returns to page 1 without leaving the route',
    (tester) async {
      final captured = await _pumpHarness(tester);
      await _openFlow(tester);
      await _goToCalculator(tester, en);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text(en.hourlyRateFlowNext), findsOneWidget);
      expect(captured.completed, isFalse);
    },
  );

  testWidgets(
    'system back on page 2 returns to page 1 without leaving the route',
    (tester) async {
      final captured = await _pumpHarness(tester);
      await _openFlow(tester);
      await _goToCalculator(tester, en);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(en.hourlyRateFlowNext), findsOneWidget);
      expect(captured.completed, isFalse);
    },
  );

  testWidgets('system back on page 1 leaves the route with a null result', (
    tester,
  ) async {
    final captured = await _pumpHarness(tester);
    await _openFlow(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text(en.hourlyRateFlowNext), findsNothing);
    expect(captured.completed, isTrue);
    expect(captured.result, isNull);
  });

  testWidgets('valid input enables Apply and pops the exact rate', (
    tester,
  ) async {
    final captured = await _pumpHarness(tester);
    await _openFlow(tester);
    await _goToCalculator(tester, en);

    await _enter(tester, _earningsIndex, '1000');
    await _enter(tester, _hoursIndex, '160');
    await _enter(tester, _ssIndex, '0');
    expect(find.text('${en.computedRateLabel}: €6.25'), findsOneWidget);

    await tester.tap(find.text(en.applyRateButton));
    await tester.pumpAndSettle();

    expect(captured.completed, isTrue);
    expect(captured.result, 6.25);
  });

  testWidgets('zero hours shows must-be-positive error, keeps Apply disabled', (
    tester,
  ) async {
    final captured = await _pumpHarness(tester);
    await _openFlow(tester);
    await _goToCalculator(tester, en);

    await _enter(tester, _earningsIndex, '1000');
    await _enter(tester, _hoursIndex, '0');

    expect(find.text(en.calcMustBePositive), findsOneWidget);
    expect(find.text(en.calcSummaryIncomplete), findsOneWidget);

    await tester.tap(find.text(en.applyRateButton));
    await tester.pumpAndSettle();
    expect(captured.completed, isFalse);
  });

  testWidgets('malformed hours shows invalid-number error', (tester) async {
    await _pumpHarness(tester);
    await _openFlow(tester);
    await _goToCalculator(tester, en);

    await _enter(tester, _hoursIndex, '1.2.3');

    expect(find.text(en.calcInvalidNumber), findsOneWidget);
    expect(find.text(en.calcSummaryIncomplete), findsOneWidget);
  });

  testWidgets('out-of-range social security shows range error', (tester) async {
    await _pumpHarness(tester);
    await _openFlow(tester);
    await _goToCalculator(tester, en);

    await _enter(tester, _ssIndex, '100');

    expect(find.text(en.calcSocialSecurityRange), findsOneWidget);
    expect(find.text(en.calcSummaryIncomplete), findsOneWidget);
  });

  testWidgets('empty social security shows required error', (tester) async {
    await _pumpHarness(tester);
    await _openFlow(tester);
    await _goToCalculator(tester, en);

    await _enter(tester, _ssIndex, '');

    expect(find.text(en.calcSocialSecurityRequired), findsOneWidget);
  });

  testWidgets(
    'text scale 1.3 on a 320x568 viewport lays out both steps without overflow',
    (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _pumpHarness(tester, textScale: 1.3);
      await _openFlow(tester);

      const viewport = Rect.fromLTWH(0, 0, 320, 568);

      expect(tester.takeException(), isNull);
      expect(find.text(en.hourlyRateFlowNext), findsOneWidget);
      final nextRect = tester.getRect(find.byType(AppButton));
      expect(viewport.contains(nextRect.topLeft), isTrue);
      expect(viewport.contains(nextRect.bottomRight), isTrue);

      // The body overflows at this size: it must scroll while the CTA stays
      // pinned to the bottom of the viewport.
      final explanationScrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(explanationScrollable.position.maxScrollExtent, greaterThan(0));
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(explanationScrollable.position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(AppButton)), nextRect);

      await _goToCalculator(tester, en);

      expect(tester.takeException(), isNull);
      expect(find.text(en.applyRateButton), findsOneWidget);
      final applyRect = tester.getRect(find.byType(AppButton));
      expect(viewport.contains(applyRect.topLeft), isTrue);
      expect(viewport.contains(applyRect.bottomRight), isTrue);

      // Same contract on the calculator step. `.first` is the page body: the
      // text fields add their own inner Scrollables below it.
      final calculatorScrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(calculatorScrollable.position.maxScrollExtent, greaterThan(0));
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(calculatorScrollable.position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(AppButton)), applyRect);
    },
  );
}
