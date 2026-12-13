import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/core/theme/app_theme.dart';
import 'package:worktrack/core/widgets/spring_bottom_sheet.dart';
import 'package:worktrack/features/dashboard/widgets/custom_divider.dart';

/// The real app palette, so the assertions track AppTheme, not a copy of it.
final ColorScheme _cs = AppTheme.colorScheme;

/// WCAG 2.x relative luminance of an opaque color.
double _relativeLuminance(Color color) {
  double channel(double value) => value <= 0.03928
      ? value / 12.92
      : math.pow((value + 0.055) / 1.055, 2.4).toDouble();

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

/// Flattens a translucent [foreground] over an opaque [background], as the
/// compositor does, so the ratio is computed on the color the eye sees.
Color _over(Color foreground, Color background) {
  if (foreground.a >= 1) return foreground;

  final double a = foreground.a;
  return Color.from(
    alpha: 1,
    red: foreground.r * a + background.r * (1 - a),
    green: foreground.g * a + background.g * (1 - a),
    blue: foreground.b * a + background.b * (1 - a),
  );
}

/// WCAG contrast ratio between two colors, [foreground] over [background].
double _contrast(Color foreground, Color background) {
  final Color solid = _over(foreground, background);
  final double a = _relativeLuminance(solid);
  final double b = _relativeLuminance(background);
  final double lighter = math.max(a, b);
  final double darker = math.min(a, b);

  return (lighter + 0.05) / (darker + 0.05);
}

/// The colors a dark elevation scale can legitimately use for a sheet.
/// The painter picks any of them; the test cares about the family and the
/// contrast, not one exact hex.
List<Color> _surfaceFamily(ColorScheme cs) => <Color>[
  cs.surface,
  cs.surfaceDim,
  cs.surfaceBright,
  cs.surfaceContainerLowest,
  cs.surfaceContainerLow,
  cs.surfaceContainer,
  cs.surfaceContainerHigh,
  cs.surfaceContainerHighest,
];

Future<void> _pumpSheet(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(colorScheme: _cs, useMaterial3: true),
      home: Scaffold(body: SheetContainer(child: child)),
    ),
  );
}

/// Opens [showSpringBottomSheet] on a [size]-sized view, with a drag handle
/// and a small body so the sheet has a realistic height.
Future<void> _openSheet(WidgetTester tester, {required Size size}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(colorScheme: _cs, useMaterial3: true),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showSpringBottomSheet<void>(
                context: context,
                builder: (_) => const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SheetDragHandle(),
                    SizedBox(height: 120),
                  ],
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// The color the sheet actually paints.
Color _sheetColor(WidgetTester tester) {
  final Finder surface = find.descendant(
    of: find.byType(SheetContainer),
    matching: find.byType(ColoredBox),
  );
  expect(surface, findsOneWidget);

  return tester.widget<ColoredBox>(surface).color;
}

/// The fill painted by the first [Container] inside [of].
Color _paintedColor(WidgetTester tester, Finder of) {
  final Finder box = find
      .descendant(of: of, matching: find.byType(Container))
      .first;
  final BoxDecoration decoration =
      tester.widget<Container>(box).decoration! as BoxDecoration;

  return decoration.color!;
}

void main() {
  testWidgets('SheetContainer paints a surface-family color, not white', (
    tester,
  ) async {
    await _pumpSheet(tester, const SizedBox(height: 120));

    final Color sheet = _sheetColor(tester);

    // Direct regression: the old fixed white sheet.
    expect(sheet, isNot(Colors.white));
    // Behavior: the sheet comes from the scheme's elevation scale, so a new
    // surface tone does not break this test; dropping out of the scale does.
    expect(
      _surfaceFamily(_cs),
      contains(sheet),
      reason:
          'SheetContainer must paint a surface/surfaceContainer color of the '
          'ColorScheme, not an ad-hoc color.',
    );
    // The app only ships a dark theme: a light sheet is a bug even if the
    // ColorScheme is edited at some point.
    expect(_relativeLuminance(sheet), lessThan(0.2));
  });

  testWidgets('drag handle and divider stay visible on the sheet surface', (
    tester,
  ) async {
    await _pumpSheet(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SheetDragHandle(),
          SizedBox(width: 240, child: CustomDivider()),
        ],
      ),
    );

    final Color sheet = _sheetColor(tester);
    final Color handle = _paintedColor(tester, find.byType(SheetDragHandle));
    final Color divider = _paintedColor(tester, find.byType(CustomDivider));

    // Computed on AppTheme: kAppTextAccessible is 6.57:1 over
    // surfaceContainerLowest (#16201B). The old colors were ~1.13:1 for the
    // #0e1411 handle and ~1.15:1 for the primaryContainer (#1F2C26) divider,
    // i.e. invisible. Non-text UI needs 3:1 (WCAG 1.4.11).
    expect(
      _contrast(handle, sheet),
      greaterThanOrEqualTo(3.0),
      reason: 'The drag handle must be visible on the sheet surface.',
    );
    expect(
      _contrast(divider, sheet),
      greaterThanOrEqualTo(3.0),
      reason: 'The divider must be visible on the sheet surface.',
    );
  });

  group('sheet width', () {
    testWidgets('600 px screens shrink the sheet to keep a 24 px margin', (
      tester,
    ) async {
      await _openSheet(tester, size: const Size(600, 800));

      // The design cap is 560, but at 600 the sheet would sit 20 px from each
      // edge. It is pulled in to 600 - 2 * 24 = 552 instead.
      final Rect sheet = tester.getRect(find.byType(SheetContainer));
      expect(sheet.width, closeTo(552, 1));
      expect(sheet.left, closeTo(kSheetHorizontalMargin, 1));
      expect(sheet.right, closeTo(600 - kSheetHorizontalMargin, 1));
      expect(
        sheet.center.dx,
        closeTo(600 / 2, 1),
        reason: 'the inset sheet must stay horizontally centered',
      );
      expect(sheet.bottom, closeTo(800, 0.5));

      // No overflow on the narrowest wide layout.
      expect(tester.takeException(), isNull);

      // The margin only applies to the sheet surface: the scrim still spans
      // the whole screen. (The opaque home route adds its own transparent
      // ModalBarrier in the overlay, hence the parent lookup.)
      final Finder scrim = find.descendant(
        of: find.byType(AnimatedModalBarrier),
        matching: find.byType(ModalBarrier),
      );
      expect(scrim, findsOneWidget);
      final Rect barrier = tester.getRect(scrim);
      expect(barrier.left, closeTo(0, 0.5));
      expect(barrier.top, closeTo(0, 0.5));
      expect(barrier.width, closeTo(600, 0.5));
      expect(barrier.height, closeTo(800, 0.5));
    });

    testWidgets('just below the breakpoint the sheet is still full width', (
      tester,
    ) async {
      await _openSheet(tester, size: const Size(580, 800));

      // 580 < 600 is the phone layout: edge to edge, no margin.
      final Rect sheet = tester.getRect(find.byType(SheetContainer));
      expect(sheet.width, closeTo(580, 1));
      expect(sheet.left, closeTo(0, 1));
      expect(sheet.right, closeTo(580, 1));
      expect(sheet.center.dx, closeTo(580 / 2, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('wide screens cap the sheet at kSheetMaxWidth and center it', (
      tester,
    ) async {
      await _openSheet(tester, size: const Size(1024, 768));

      final Rect sheet = tester.getRect(find.byType(SheetContainer));
      expect(sheet.width, closeTo(kSheetMaxWidth, 1));
      expect(
        sheet.center.dx,
        closeTo(1024 / 2, 1),
        reason: 'the capped sheet must be horizontally centered',
      );
      expect(sheet.bottom, closeTo(768, 0.5));
      expect(sheet.left, greaterThan(0));
      expect(sheet.right, lessThan(1024));

      // At 1024 the cap (560) already leaves far more than the minimum margin.
      expect(sheet.left, greaterThanOrEqualTo(kSheetHorizontalMargin));
      expect(sheet.right, lessThanOrEqualTo(1024 - kSheetHorizontalMargin));
      expect(tester.takeException(), isNull);

      // The cap only applies to the sheet surface: the scrim comes from the
      // route and still covers the whole screen. (The opaque home route adds
      // its own transparent ModalBarrier in the overlay, hence the parent
      // lookup.)
      final Finder scrim = find.descendant(
        of: find.byType(AnimatedModalBarrier),
        matching: find.byType(ModalBarrier),
      );
      expect(scrim, findsOneWidget);
      final Rect barrier = tester.getRect(scrim);
      expect(barrier.left, closeTo(0, 0.5));
      expect(barrier.top, closeTo(0, 0.5));
      expect(barrier.width, closeTo(1024, 0.5));
      expect(barrier.height, closeTo(768, 0.5));
    });

    testWidgets('narrow screens keep the sheet at full width', (tester) async {
      await _openSheet(tester, size: const Size(320, 568));

      final Rect sheet = tester.getRect(find.byType(SheetContainer));
      expect(sheet.width, closeTo(320, 1));
      expect(sheet.left, closeTo(0, 1));
      expect(sheet.center.dx, closeTo(320 / 2, 1));
    });

    testWidgets('dragging the capped sheet still dismisses it', (tester) async {
      await _openSheet(tester, size: const Size(1024, 768));
      expect(find.byType(SheetContainer), findsOneWidget);

      // The gesture lives on the whole capped surface, so the handle at the
      // top center still drives the route animation.
      await tester.drag(find.byType(SheetDragHandle), const Offset(0, 400));
      await tester.pumpAndSettle();

      expect(find.byType(SheetContainer), findsNothing);
    });

    testWidgets('dragging the inset sheet still dismisses it', (tester) async {
      await _openSheet(tester, size: const Size(600, 800));
      expect(find.byType(SheetContainer), findsOneWidget);

      await tester.drag(find.byType(SheetDragHandle), const Offset(0, 400));
      await tester.pumpAndSettle();

      expect(find.byType(SheetContainer), findsNothing);
    });
  });
}
