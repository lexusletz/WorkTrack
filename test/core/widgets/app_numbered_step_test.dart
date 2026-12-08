import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/core/theme/app_colors.dart';
import 'package:worktrack/core/theme/app_theme.dart';
import 'package:worktrack/core/widgets/app_numbered_step.dart';

const _text = "Enter last month's total earnings.";
const _width = 312.0;

Future<void> _pump(
  WidgetTester tester, {
  double textScale = 1,
  String text = _text,
}) async {
  tester.view
    ..physicalSize = const Size(400, 800)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(colorScheme: AppTheme.colorScheme, useMaterial3: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(
            textScale,
          ).clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3),
        ),
        child: child!,
      ),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: _width,
            child: AppNumberedStep(number: 1, text: text),
          ),
        ),
      ),
    ),
  );
}

Finder _badge() =>
    find.ancestor(of: find.text('1'), matching: find.byType(Container));

void main() {
  testWidgets('renders the numeral and the text', (tester) async {
    await _pump(tester);

    expect(find.text('1'), findsOneWidget);
    expect(find.text(_text), findsOneWidget);
  });

  testWidgets('badge is a 24 px primary circle with a 12 radius', (
    tester,
  ) async {
    await _pump(tester);

    final badge = _badge();
    expect(badge, findsOneWidget);
    expect(tester.getSize(badge), const Size(24, 24));

    final decoration = tester.widget<Container>(badge).decoration!;
    expect(decoration, isA<BoxDecoration>());
    final box = decoration as BoxDecoration;
    expect(box.color, AppTheme.colorScheme.primary);
    expect(box.borderRadius, BorderRadius.circular(12));
  });

  testWidgets('numeral is 13/18 w700 onPrimary', (tester) async {
    await _pump(tester);

    final numeral = tester.widget<Text>(find.text('1'));
    expect(numeral.style?.fontSize, 13);
    expect(numeral.style?.height, 18 / 13);
    expect(numeral.style?.fontWeight, FontWeight.w700);
    expect(numeral.style?.color, AppTheme.colorScheme.onPrimary);
  });

  testWidgets('text is 16/24 w400 accessible and sits 12 px from the badge', (
    tester,
  ) async {
    await _pump(tester);

    final text = tester.widget<Text>(find.text(_text));
    expect(text.style?.fontSize, 16);
    expect(text.style?.height, 24 / 16);
    expect(text.style?.fontWeight, FontWeight.w400);
    expect(text.style?.color, kAppTextAccessible);

    final badgeRect = tester.getRect(_badge());
    final textRect = tester.getRect(find.text(_text));
    expect(textRect.left - badgeRect.right, 12);
  });

  testWidgets('does not overflow at text scale 1.3 on a 312 px width', (
    tester,
  ) async {
    await _pump(
      tester,
      textScale: 1.3,
      text: 'We subtract social security and divide by hours.',
    );

    expect(tester.takeException(), isNull);
    expect(
      find.text('We subtract social security and divide by hours.'),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byType(AppNumberedStep)).width,
      lessThanOrEqualTo(_width),
    );
  });

  testWidgets('exposes a single merged semantics node', (tester) async {
    final handle = tester.ensureSemantics();

    await _pump(tester);

    expect(
      tester.getSemantics(find.byType(AppNumberedStep)),
      matchesSemantics(label: '1\n$_text'),
    );
    handle.dispose();
  });
}
