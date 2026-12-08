import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/core/theme/app_colors.dart';
import 'package:worktrack/core/theme/app_theme.dart';
import 'package:worktrack/core/widgets/app_button.dart';
import 'package:worktrack/features/preferences/hourly_rate_flow/explanation_step.dart';
import 'package:worktrack/l10n/app_localizations.dart';
import 'package:worktrack/main.dart' show clampAppTextScaler;

const _viewport = Rect.fromLTWH(0, 0, 360, 800);

Future<void> _pump(
  WidgetTester tester, {
  required Locale locale,
  VoidCallback? onNext,
  double textScale = 1,
  String? fontFamily,
  Size viewSize = const Size(360, 800),
  TextTheme? textTheme,
}) async {
  tester.view
    ..physicalSize = viewSize
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: AppTheme.colorScheme,
        useMaterial3: true,
        fontFamily: fontFamily,
        textTheme: textTheme,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: clampAppTextScaler(TextScaler.linear(textScale)),
        ),
        child: child!,
      ),
      home: Scaffold(body: ExplanationStep(onNext: onNext ?? () {})),
    ),
  );
}

TextStyle? _styleOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style;

void main() {
  testWidgets('renders the copy from AppLocalizations in en and es', (
    tester,
  ) async {
    for (final locale in const <Locale>[Locale('en'), Locale('es')]) {
      final l10n = lookupAppLocalizations(locale);
      await _pump(tester, locale: locale);

      expect(
        find.text(l10n.hourlyRateFlowExplanationTitle),
        findsOneWidget,
        reason: 'title ($locale)',
      );
      expect(
        find.text(l10n.hourlyRateFlowExplanationParagraph1),
        findsOneWidget,
        reason: 'paragraph 1 ($locale)',
      );
      expect(
        find.text(l10n.hourlyRateFlowExplanationParagraph2),
        findsOneWidget,
        reason: 'paragraph 2 ($locale)',
      );
      expect(
        find.text(l10n.hourlyRateFlowFormulaEarnings),
        findsOneWidget,
        reason: 'formula earnings ($locale)',
      );
      expect(
        find.text(l10n.hourlyRateFlowFormulaSocialSecurity),
        findsOneWidget,
        reason: 'formula social security ($locale)',
      );
      expect(
        find.text(l10n.hourlyRateFlowFormulaHours),
        findsOneWidget,
        reason: 'formula hours ($locale)',
      );
      expect(
        find.text(l10n.hourlyRateFlowNext),
        findsOneWidget,
        reason: 'next button ($locale)',
      );
    }
  });

  testWidgets('title and paragraphs match the approved text styles', (
    tester,
  ) async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _pump(tester, locale: const Locale('en'));

    final title = _styleOf(tester, l10n.hourlyRateFlowExplanationTitle);
    expect(title?.fontSize, 28);
    expect(title?.height, 34 / 28);
    expect(title?.fontWeight, FontWeight.w700);
    expect(title?.color, kAppTextWhite);

    final p1 = _styleOf(tester, l10n.hourlyRateFlowExplanationParagraph1);
    expect(p1?.fontSize, 16);
    expect(p1?.height, 24 / 16);
    expect(p1?.fontWeight, FontWeight.w500);
    expect(p1?.color, kAppTextAccessible);

    final p2 = _styleOf(tester, l10n.hourlyRateFlowExplanationParagraph2);
    expect(p2?.fontSize, 14);
    expect(p2?.height, 20 / 14);
    expect(p2?.fontWeight, FontWeight.w400);
    expect(p2?.color, kAppTextAccessible);
  });

  testWidgets('paragraph sizes are fixed, not inherited from body styles', (
    tester,
  ) async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _pump(
      tester,
      locale: const Locale('en'),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        bodyMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w300),
      ),
    );

    final p1 = _styleOf(tester, l10n.hourlyRateFlowExplanationParagraph1);
    expect(p1?.fontSize, 16);
    expect(p1?.fontWeight, FontWeight.w500);

    final p2 = _styleOf(tester, l10n.hourlyRateFlowExplanationParagraph2);
    expect(p2?.fontSize, 14);
    expect(p2?.fontWeight, FontWeight.w400);
  });

  testWidgets('title is exposed as a header to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _pump(tester, locale: const Locale('en'));

    final node = tester.getSemantics(
      find.text(l10n.hourlyRateFlowExplanationTitle),
    );
    expect(
      node.getSemanticsData().flagsCollection.isHeader,
      isTrue,
      reason: 'the title must announce itself as a heading',
    );
    expect(node.label, l10n.hourlyRateFlowExplanationTitle);
    handle.dispose();
  });

  testWidgets('formula card shows the three terms and the operator', (
    tester,
  ) async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _pump(tester, locale: const Locale('en'));

    final cardFinder = find.byKey(const Key('hourly_rate_formula_card'));
    expect(cardFinder, findsOneWidget);

    final card = tester.widget<Container>(cardFinder);
    expect(card.padding, const EdgeInsets.all(16));
    final decoration = card.decoration! as BoxDecoration;
    expect(decoration.color, AppTheme.colorScheme.surfaceContainerLowest);
    expect(decoration.borderRadius, BorderRadius.circular(12));

    expect(find.text(l10n.hourlyRateFlowFormulaEarnings), findsOneWidget);
    expect(find.text(l10n.hourlyRateFlowFormulaSocialSecurity), findsOneWidget);
    expect(find.text(l10n.hourlyRateFlowFormulaHours), findsOneWidget);

    final minus = _styleOf(tester, '−');
    expect(minus?.color, AppTheme.colorScheme.primary);

    final divider = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.constraints?.maxHeight == 1 &&
          w.color == AppTheme.colorScheme.onSurfaceVariant,
      description: '1 px onSurfaceVariant divider',
    );
    expect(divider, findsOneWidget);
    expect(tester.getSize(divider).height, 1);
  });

  testWidgets(
    'formula card is announced as a full formula, not a subtraction',
    (tester) async {
      final handle = tester.ensureSemantics();
      final l10n = lookupAppLocalizations(const Locale('en'));
      await _pump(tester, locale: const Locale('en'));

      final card = find.byKey(const Key('hourly_rate_formula_card'));
      final node = tester.getSemantics(card);
      expect(node.label, l10n.hourlyRateFlowFormulaSemantics);

      // Exactly one node carries the formula, so it is not announced twice.
      expect(
        find.bySemanticsLabel(l10n.hourlyRateFlowFormulaSemantics),
        findsOneWidget,
      );

      // The loose terms are not announced on their own: read alone they sound
      // like "earnings minus social security" with no division.
      expect(
        find.bySemanticsLabel(l10n.hourlyRateFlowFormulaEarnings),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel(l10n.hourlyRateFlowFormulaSocialSecurity),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel(l10n.hourlyRateFlowFormulaHours),
        findsNothing,
      );
      handle.dispose();
    },
  );

  testWidgets('renders the three numbered steps', (tester) async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _pump(tester, locale: const Locale('en'));

    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text(l10n.hourlyRateFlowExplanationBullet1), findsOneWidget);
    expect(find.text(l10n.hourlyRateFlowExplanationBullet2), findsOneWidget);
    expect(find.text(l10n.hourlyRateFlowExplanationBullet3), findsOneWidget);
  });

  testWidgets('tapping Next calls onNext once', (tester) async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    var calls = 0;
    await _pump(tester, locale: const Locale('en'), onNext: () => calls++);

    await tester.tap(find.text(l10n.hourlyRateFlowNext));
    await tester.pump();

    expect(calls, 1);
  });

  testWidgets('at text scale 1.3 the body scrolls and the button stays fixed', (
    tester,
  ) async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _pump(tester, locale: const Locale('en'), textScale: 1.3);

    expect(tester.takeException(), isNull);

    final buttonBefore = tester.getRect(find.byType(AppButton));
    expect(_viewport.contains(buttonBefore.topLeft), isTrue);
    expect(_viewport.contains(buttonBefore.bottomRight), isTrue);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    expect(position.pixels, greaterThan(0));
    expect(tester.getRect(find.byType(AppButton)), buttonBefore);
    expect(tester.takeException(), isNull);
    expect(find.text(l10n.hourlyRateFlowNext), findsOneWidget);
  });

  testWidgets(
    'at 320x568 and text scale 1.3 the body scrolls and the button stays fixed (en, es)',
    (tester) async {
      const small = Rect.fromLTWH(0, 0, 320, 568);
      for (final locale in const <Locale>[Locale('en'), Locale('es')]) {
        await _pump(
          tester,
          locale: locale,
          textScale: 1.3,
          viewSize: small.size,
        );

        expect(tester.takeException(), isNull, reason: 'pump ($locale)');

        final scrollable = tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          ),
        );
        expect(
          scrollable.position.maxScrollExtent,
          greaterThan(0),
          reason:
              'the body must overflow on a small viewport so it can scroll '
              '($locale)',
        );

        final buttonBefore = tester.getRect(find.byType(AppButton));
        expect(small.contains(buttonBefore.topLeft), isTrue, reason: '$locale');
        expect(
          small.contains(buttonBefore.bottomRight),
          isTrue,
          reason: '$locale',
        );

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();

        expect(
          scrollable.position.pixels,
          greaterThan(0),
          reason: 'body scrolled ($locale)',
        );
        expect(tester.takeException(), isNull, reason: 'drag ($locale)');
        expect(
          tester.getRect(find.byType(AppButton)),
          buttonBefore,
          reason: 'the CTA stays fixed while the body scrolls ($locale)',
        );
        expect(
          find.text(lookupAppLocalizations(locale).hourlyRateFlowNext),
          findsOneWidget,
          reason: 'localized CTA ($locale)',
        );
      }
    },
  );

  testWidgets('text families are inherited from the theme', (tester) async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _pump(tester, locale: const Locale('en'), fontFamily: 'Probe');

    expect(
      _styleOf(tester, l10n.hourlyRateFlowExplanationTitle)?.fontFamily,
      'Probe',
    );
    expect(
      _styleOf(tester, l10n.hourlyRateFlowExplanationParagraph1)?.fontFamily,
      'Probe',
    );
    expect(
      _styleOf(tester, l10n.hourlyRateFlowFormulaHours)?.fontFamily,
      'Probe',
    );
  });
}
