import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/features/preferences/hourly_rate_flow/hourly_rate_flow_screen.dart';
import 'package:worktrack/l10n/app_localizations.dart';

const _earningsIndex = 0;
const _hoursIndex = 1;

/// Root route that pushes [HourlyRateFlowScreen] and records the popped value.
class _Harness extends StatelessWidget {
  const _Harness();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push<double>(
            MaterialPageRoute<double>(
              builder: (_) => const HourlyRateFlowScreen(),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );
  }
}

Future<void> _pumpHarness(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const _Harness(),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, int index, String text) async {
  await tester.enterText(find.byType(TextField).at(index), text);
  await tester.pump();
}

/// Whether the [index]th text field has focus. A field that is not built yet
/// (the calculator page is lazy in the PageView) cannot have focus.
bool _hasFocus(WidgetTester tester, int index) {
  final fields = find.byType(EditableText);
  if (fields.evaluate().length <= index) return false;
  return tester.widget<EditableText>(fields.at(index)).focusNode.hasFocus;
}

String _fieldText(WidgetTester tester, int index) => tester
    .widget<EditableText>(find.byType(EditableText).at(index))
    .controller
    .text;

void main() {
  late AppLocalizations en;

  setUp(() {
    en = lookupAppLocalizations(const Locale('en'));
  });

  testWidgets(
    'values typed on page 2 survive going back to page 1 and returning',
    (tester) async {
      await _pumpHarness(tester);
      await tester.tap(find.text(en.hourlyRateFlowNext));
      await tester.pumpAndSettle();

      await _enter(tester, _earningsIndex, '1000');
      await _enter(tester, _hoursIndex, '160');
      await tester.pump();

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(en.hourlyRateFlowNext), findsOneWidget);

      await tester.tap(find.text(en.hourlyRateFlowNext));
      await tester.pumpAndSettle();

      expect(_fieldText(tester, _earningsIndex), '1000');
      expect(_fieldText(tester, _hoursIndex), '160');
      expect(find.textContaining('${en.computedRateLabel}: '), findsOneWidget);
    },
  );

  testWidgets('earnings field has no focus on page 1 and gets it on page 2', (
    tester,
  ) async {
    await _pumpHarness(tester);
    tester.testTextInput.register();

    // Page 1 is the explanation: nothing in the flow may request the keyboard.
    expect(_hasFocus(tester, _earningsIndex), isFalse);

    await tester.tap(find.text(en.hourlyRateFlowNext));
    await tester.pumpAndSettle();

    expect(_hasFocus(tester, _earningsIndex), isTrue);
  });

  testWidgets('going back to page 1 releases the earnings focus', (
    tester,
  ) async {
    await _pumpHarness(tester);
    tester.testTextInput.register();
    await tester.tap(find.text(en.hourlyRateFlowNext));
    await tester.pumpAndSettle();
    expect(_hasFocus(tester, _earningsIndex), isTrue);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(_hasFocus(tester, _earningsIndex), isFalse);
  });

  testWidgets('the flow has a single title-less AppBar with a back arrow', (
    tester,
  ) async {
    await _pumpHarness(tester);

    expect(find.byType(AppBar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(BackButton),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text(en.hourlyRateFlowTitle),
      ),
      findsNothing,
    );
    expect(find.text(en.hourlyRateFlowExplanationTitle), findsOneWidget);

    await tester.tap(find.text(en.hourlyRateFlowNext));
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text(en.hourlyRateFlowTitle),
      ),
      findsNothing,
    );
    expect(find.text(en.hourlyRateFlowTitle), findsNothing);
  });

  // The old version of this test also asserted that page 1 has no route name
  // before navigating and after coming back. Both halves were vacuous: the
  // PageView disposes page 2 as soon as page 1 is shown again, so "no node
  // with the route name" only proved that the subtree was not built, not that
  // its `namesRoute` flag was off. The meaningful half is kept.
  testWidgets('page 2 names the route for screen readers', (tester) async {
    final handle = tester.ensureSemantics();

    await _pumpHarness(tester);

    await tester.tap(find.text(en.hourlyRateFlowNext));
    await tester.pumpAndSettle();

    final routeTitle = find.bySemanticsLabel(en.hourlyRateFlowTitle);
    expect(routeTitle, findsOneWidget);
    final node = tester.getSemantics(routeTitle);
    expect(node.label, en.hourlyRateFlowTitle);
    expect(node.getSemanticsData().flagsCollection.namesRoute, isTrue);
    handle.dispose();
  });
}
