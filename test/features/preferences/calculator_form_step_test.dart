import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/core/theme/app_colors.dart';
import 'package:worktrack/core/utils/currency_symbol_provider.dart';
import 'package:worktrack/core/widgets/app_text_field.dart';
import 'package:worktrack/features/preferences/hourly_rate_flow/calculator_form_step.dart';
import 'package:worktrack/l10n/app_localizations.dart';

const _earningsIndex = 0;
const _hoursIndex = 1;
const _ssIndex = 2;

Future<void> _pumpStep(
  WidgetTester tester, {
  required ValueChanged<double> onApply,
  Locale locale = const Locale('en'),
  String? currencySymbol,
  bool isActive = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (currencySymbol != null)
          currencySymbolProvider.overrideWithValue(currencySymbol),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CalculatorFormStep(onApply: onApply, isActive: isActive),
        ),
      ),
    ),
  );
}

Future<void> _enter(WidgetTester tester, int index, String text) async {
  await tester.enterText(find.byType(TextField).at(index), text);
  await tester.pump();
}

bool _hasFocus(WidgetTester tester, int index) => tester
    .widget<EditableText>(find.byType(EditableText).at(index))
    .focusNode
    .hasFocus;

Finder _button(AppLocalizations l10n) => find.ancestor(
  of: find.text(l10n.applyRateButton),
  matching: find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.button == true,
  ),
);

/// The errorText currently set on the [index]th field, or null.
String? _errorTextOf(WidgetTester tester, int index) =>
    tester.widget<AppTextField>(find.byType(AppTextField).at(index)).errorText;

/// The summary's live region: the Semantics that wraps the summary box.
/// Scoped to the summary so that field error live regions are not counted.
Finder _summaryLiveRegion() => find.ancestor(
  of: find.byType(AnimatedSwitcher),
  matching: find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.liveRegion == true,
  ),
);

bool _applyEnabled(WidgetTester tester, AppLocalizations l10n) =>
    tester.widget<Semantics>(_button(l10n).first).properties.enabled == true;

void main() {
  late AppLocalizations en;

  setUp(() {
    en = lookupAppLocalizations(const Locale('en'));
  });

  group('validation', () {
    testWidgets(
      'empty earnings after editing shows no error, summary hint and disables apply',
      (tester) async {
        final applied = <double>[];
        await _pumpStep(tester, onApply: applied.add);

        await _enter(tester, _earningsIndex, '1');
        await _enter(tester, _earningsIndex, '');
        await tester.pumpAndSettle();

        // Empty earnings is not an error by design; the summary hint explains the state.
        expect(find.text(en.calcSummaryIncomplete), findsOneWidget);
        await tester.tap(find.text(en.applyRateButton));
        await tester.pump();
        expect(applied, isEmpty);
      },
    );

    testWidgets('no field errors are shown before the user edits anything', (
      tester,
    ) async {
      await _pumpStep(tester, onApply: (_) {});

      expect(find.text(en.calcMustBePositive), findsNothing);
      expect(find.text(en.calcInvalidNumber), findsNothing);
    });

    testWidgets('hours of 0 shows must-be-positive error', (tester) async {
      await _pumpStep(tester, onApply: (_) {});

      await _enter(tester, _hoursIndex, '0');

      expect(find.text(en.calcMustBePositive), findsOneWidget);
    });

    testWidgets('social security 100 shows range error, 99.99 does not', (
      tester,
    ) async {
      await _pumpStep(tester, onApply: (_) {});

      await _enter(tester, _ssIndex, '100');
      expect(find.text(en.calcSocialSecurityRange), findsOneWidget);

      await _enter(tester, _ssIndex, '99.99');
      expect(find.text(en.calcSocialSecurityRange), findsNothing);
    });

    testWidgets('malformed number such as 1.2.3 shows invalid-number error', (
      tester,
    ) async {
      await _pumpStep(tester, onApply: (_) {});

      await _enter(tester, _hoursIndex, '1.2.3');

      expect(find.text(en.calcInvalidNumber), findsOneWidget);
    });

    testWidgets(
      'incomplete form shows summary hint, valid form shows rate and hides hint',
      (tester) async {
        await _pumpStep(tester, onApply: (_) {});

        expect(find.text(en.calcSummaryIncomplete), findsOneWidget);

        await _enter(tester, _earningsIndex, '1000,50');
        await _enter(tester, _hoursIndex, '160');
        await _enter(tester, _ssIndex, '0');
        // AnimatedSwitcher keeps the outgoing child until its transition
        // completes and the removal frame runs, so settle instead of a fixed pump.
        await tester.pumpAndSettle();

        expect(find.text(en.calcSummaryIncomplete), findsNothing);
        expect(find.text('${en.computedRateLabel}: €6.25'), findsOneWidget);
      },
    );

    testWidgets('valid input computes 6.25 and apply passes the exact rate', (
      tester,
    ) async {
      final applied = <double>[];
      await _pumpStep(tester, onApply: applied.add);

      await _enter(tester, _earningsIndex, '1000,50');
      await _enter(tester, _hoursIndex, '160');
      await _enter(tester, _ssIndex, '0');

      expect(find.text('${en.computedRateLabel}: €6.25'), findsOneWidget);

      await tester.tap(find.text(en.applyRateButton));
      await tester.pump();

      expect(applied, hasLength(1));
      expect(applied.single, closeTo(6.253125, 1e-12));
    });
    testWidgets(
      'clearing social security shows required message and disables apply',
      (tester) async {
        await _pumpStep(tester, onApply: (_) {});
        await _enter(tester, _earningsIndex, '1000');
        await _enter(tester, _hoursIndex, '100');
        expect(_applyEnabled(tester, en), isTrue);

        await _enter(tester, _ssIndex, '');
        await tester.pumpAndSettle();

        expect(find.text(en.calcSocialSecurityRequired), findsOneWidget);
        expect(_applyEnabled(tester, en), isFalse);
      },
    );

    testWidgets('thousands separator in earnings shows explicit message', (
      tester,
    ) async {
      await _pumpStep(tester, onApply: (_) {});
      await _enter(tester, _earningsIndex, '1.000');
      await _enter(tester, _hoursIndex, '100');
      await tester.pumpAndSettle();

      expect(find.text(en.calcNoThousandsSeparator), findsOneWidget);
      expect(_applyEnabled(tester, en), isFalse);
    });

    testWidgets('rate that rounds to 0.00 disables apply and explains why', (
      tester,
    ) async {
      final applied = <double>[];
      await _pumpStep(tester, onApply: applied.add);

      // 0.01 / 1000 h = 0.00001 per hour, displayed as 0.00.
      await _enter(tester, _earningsIndex, '0,01');
      await _enter(tester, _hoursIndex, '1000');
      await tester.pumpAndSettle();

      expect(find.text(en.calcRateTooSmall), findsOneWidget);
      expect(find.textContaining('${en.computedRateLabel}: '), findsNothing);
      expect(_applyEnabled(tester, en), isFalse);
      expect(applied, isEmpty);
    });

    testWidgets('non-finite rate shows an error on the hours field', (
      tester,
    ) async {
      final applied = <double>[];
      await _pumpStep(tester, onApply: applied.add);

      // 1e300 / 1e-301 overflows to infinity, so no rate can be produced.
      await _enter(tester, _earningsIndex, '1${'0' * 300}');
      await _enter(tester, _hoursIndex, '0.${'0' * 300}1');
      await tester.pumpAndSettle();

      expect(find.text(en.calcRateNotComputable), findsOneWidget);
      expect(_errorTextOf(tester, _hoursIndex), en.calcRateNotComputable);
      expect(_errorTextOf(tester, _earningsIndex), isNull);
      expect(find.text(en.calcSummaryIncomplete), findsOneWidget);
      expect(_applyEnabled(tester, en), isFalse);
    });

    testWidgets(
      'thousands separator in hours and social security is rejected',
      (tester) async {
        await _pumpStep(tester, onApply: (_) {});
        await _enter(tester, _earningsIndex, '1000');

        await _enter(tester, _hoursIndex, '1.000');
        await tester.pumpAndSettle();
        expect(_errorTextOf(tester, _hoursIndex), en.calcNoThousandsSeparator);
        expect(_applyEnabled(tester, en), isFalse);

        await _enter(tester, _hoursIndex, '160');
        await _enter(tester, _ssIndex, '12.345');
        await tester.pumpAndSettle();
        expect(_errorTextOf(tester, _ssIndex), en.calcNoThousandsSeparator);
        expect(_applyEnabled(tester, en), isFalse);
      },
    );

    testWidgets('leading zero decimal 0.125 hours is accepted', (tester) async {
      await _pumpStep(tester, onApply: (_) {});
      await _enter(tester, _earningsIndex, '1000');
      await _enter(tester, _hoursIndex, '0.125');
      await tester.pumpAndSettle();

      expect(_errorTextOf(tester, _hoursIndex), isNull);
      expect(_applyEnabled(tester, en), isTrue);
    });

    testWidgets(
      'summary live region is present in the initial and empty states',
      (tester) async {
        await _pumpStep(tester, onApply: (_) {});

        expect(_summaryLiveRegion(), findsOneWidget);
        expect(
          find.descendant(
            of: _summaryLiveRegion(),
            matching: find.text(en.calcSummaryIncomplete),
          ),
          findsOneWidget,
        );

        await _enter(tester, _earningsIndex, '1000');
        await _enter(tester, _earningsIndex, '');
        await tester.pumpAndSettle();

        expect(_summaryLiveRegion(), findsOneWidget);
        expect(
          find.descendant(
            of: _summaryLiveRegion(),
            matching: find.text(en.calcSummaryIncomplete),
          ),
          findsOneWidget,
        );
      },
    );
  });

  testWidgets(
    'inactive page does not take focus or open the keyboard on mount',
    (tester) async {
      tester.testTextInput.register();
      await _pumpStep(tester, onApply: (_) {}, isActive: false);
      await tester.pumpAndSettle();

      expect(_hasFocus(tester, _earningsIndex), isFalse);
      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<EditableText>(),
        isNull,
      );
      expect(tester.testTextInput.isVisible, isFalse);
    },
  );

  group('keyboard flow', () {
    testWidgets(
      'next action moves focus earnings -> hours -> social security',
      (tester) async {
        tester.testTextInput.register();
        await _pumpStep(tester, onApply: (_) {});
        await tester.pump();

        expect(_hasFocus(tester, _earningsIndex), isTrue);

        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();
        expect(_hasFocus(tester, _hoursIndex), isTrue);

        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();
        expect(_hasFocus(tester, _ssIndex), isTrue);
      },
    );

    testWidgets(
      'submitting social security closes the keyboard but does not apply; Apply tap applies',
      (tester) async {
        final applied = <double>[];
        await _pumpStep(tester, onApply: applied.add);

        await _enter(tester, _earningsIndex, '1000');
        await _enter(tester, _hoursIndex, '100');
        await tester.enterText(find.byType(TextField).at(_ssIndex), '10');
        await tester.pump();
        expect(_hasFocus(tester, _ssIndex), isTrue);

        // Done is handled by the framework (unfocus). By design it does not apply.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        expect(_hasFocus(tester, _ssIndex), isFalse);
        expect(applied, isEmpty);

        await tester.tap(find.text(en.applyRateButton));
        await tester.pump();

        expect(applied, hasLength(1));
        expect(applied.single, closeTo(9.0, 1e-12));
      },
    );

    testWidgets(
      'submitting social security with an invalid form does not apply',
      (tester) async {
        final applied = <double>[];
        await _pumpStep(tester, onApply: applied.add);

        await tester.enterText(find.byType(TextField).at(_ssIndex), '10');
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        expect(applied, isEmpty);
      },
    );
  });

  testWidgets(
    'currency symbol from provider is used as prefix and in the result',
    (tester) async {
      await _pumpStep(tester, onApply: (_) {}, currencySymbol: 'US\$');

      expect(find.text('US\$ '), findsOneWidget);

      await _enter(tester, _earningsIndex, '1000');
      await _enter(tester, _hoursIndex, '100');

      expect(find.textContaining('US\$10.00'), findsOneWidget);
    },
  );

  testWidgets(
    'small viewport with large keyboard inset does not overflow and apply stays reachable',
    (tester) async {
      tester.view.physicalSize = const Size(400, 500);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.view.resetDevicePixelRatio);

      final applied = <double>[];
      await _pumpStep(tester, onApply: applied.add);

      expect(tester.takeException(), isNull);

      await _enter(tester, _earningsIndex, '1000');
      await _enter(tester, _hoursIndex, '100');
      await tester.pump();

      await tester.ensureVisible(find.text(en.applyRateButton));
      await tester.tap(find.text(en.applyRateButton));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(applied, hasLength(1));
    },
  );

  testWidgets(
    'result is a live region and disabled apply button exposes enabled: false',
    (tester) async {
      await _pumpStep(tester, onApply: (_) {});

      final disabled = tester.widget<Semantics>(_button(en).first);
      expect(disabled.properties.enabled, isFalse);

      await _enter(tester, _earningsIndex, '1000');
      await _enter(tester, _hoursIndex, '100');

      expect(_summaryLiveRegion(), findsOneWidget);
      expect(
        find.descendant(
          of: _summaryLiveRegion(),
          matching: find.textContaining('${en.computedRateLabel}: '),
        ),
        findsOneWidget,
      );

      final enabled = tester.widget<Semantics>(_button(en).first);
      expect(enabled.properties.enabled, isTrue);
    },
  );

  testWidgets('es locale formats the rate with a decimal comma', (
    tester,
  ) async {
    final es = lookupAppLocalizations(const Locale('es'));
    await _pumpStep(tester, onApply: (_) {}, locale: const Locale('es'));

    await _enter(tester, _earningsIndex, '1000,50');
    await _enter(tester, _hoursIndex, '160');

    expect(find.textContaining('${es.computedRateLabel}: '), findsOneWidget);
    expect(find.textContaining('6,25'), findsOneWidget);
    expect(find.textContaining('6.25'), findsNothing);
  });

  group('boundaries agree with HourlyRateCalculator', () {
    testWidgets('social security 0 and 99.99 enable apply, 100 disables it', (
      tester,
    ) async {
      await _pumpStep(tester, onApply: (_) {});
      // Earnings are high enough that 99.99% still yields a rate above the
      // half-cent display floor (1000 would give 0.001/h and be rejected).
      await _enter(tester, _earningsIndex, '100000');
      await _enter(tester, _hoursIndex, '100');

      await _enter(tester, _ssIndex, '0');
      await tester.pumpAndSettle();
      expect(_applyEnabled(tester, en), isTrue);

      await _enter(tester, _ssIndex, '99.99');
      await tester.pumpAndSettle();
      expect(_applyEnabled(tester, en), isTrue);

      await _enter(tester, _ssIndex, '100');
      await tester.pumpAndSettle();
      expect(find.text(en.calcSocialSecurityRange), findsOneWidget);
      expect(_applyEnabled(tester, en), isFalse);
    });

    testWidgets('hours of 0 disables apply, any positive hours enables it', (
      tester,
    ) async {
      await _pumpStep(tester, onApply: (_) {});
      await _enter(tester, _earningsIndex, '1000');

      await _enter(tester, _hoursIndex, '0');
      await tester.pumpAndSettle();
      expect(_applyEnabled(tester, en), isFalse);

      await _enter(tester, _hoursIndex, '0.01');
      await tester.pumpAndSettle();
      expect(_applyEnabled(tester, en), isTrue);
    });
  });
  group('layout and labels', () {
    testWidgets('each field shows its label above the box (en)', (tester) async {
      await _pumpStep(tester, onApply: (_) {});

      expect(find.text(en.earningsLabel), findsOneWidget);
      expect(find.text(en.hourlyRateFlowHoursLabel), findsOneWidget);
      expect(find.text(en.socialSecurityLabel), findsOneWidget);
    });

    testWidgets('visible labels are localized (es)', (tester) async {
      final es = lookupAppLocalizations(const Locale('es'));
      await _pumpStep(tester, onApply: (_) {}, locale: const Locale('es'));

      expect(find.text(es.earningsLabel), findsOneWidget);
      expect(find.text(es.hourlyRateFlowHoursLabel), findsOneWidget);
      expect(find.text(es.socialSecurityLabel), findsOneWidget);
    });

    testWidgets('earnings placeholder is 0.00 in en', (tester) async {
      await _pumpStep(tester, onApply: (_) {});

      expect(find.text('0.00'), findsOneWidget);
    });

    testWidgets('earnings placeholder is 0,00 in es', (tester) async {
      await _pumpStep(tester, onApply: (_) {}, locale: const Locale('es'));

      expect(find.text('0,00'), findsOneWidget);
      expect(find.text('0.00'), findsNothing);
    });

    testWidgets('% suffix is hidden when social security is empty', (
      tester,
    ) async {
      await _pumpStep(tester, onApply: (_) {});
      // Starts at "0", so the suffix is visible.
      expect(find.text('%'), findsOneWidget);

      await _enter(tester, _ssIndex, '');
      expect(find.text('%'), findsNothing);

      await _enter(tester, _ssIndex, '5');
      expect(find.text('%'), findsOneWidget);
    });

    testWidgets('incomplete summary uses the accessible text color', (
      tester,
    ) async {
      await _pumpStep(tester, onApply: (_) {});

      final Text summary = tester.widget<Text>(
        find.text(en.calcSummaryIncomplete),
      );
      expect(summary.style?.color, kAppTextAccessible);
    });
  });
}
