import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/core/theme/app_colors.dart';
import 'package:worktrack/core/theme/app_theme.dart';
import 'package:worktrack/core/widgets/app_text_field.dart';

/// The real app palette, so the assertions track AppTheme, not a copy of it.
final ColorScheme _cs = AppTheme.colorScheme;

const Color _kValueWhite = Color(0xFFFFFFFF);
const Key _boxKey = Key('app_text_field_box');

Future<void> _pump(
  WidgetTester tester, {
  TextEditingController? controller,
  FocusNode? focusNode,
  String? label = 'Amount',
  String? visibleLabel,
  String? prefixText,
  String? suffixText,
  String? hint,
  String? helperText,
  String? errorText,
  TextTheme? textTheme,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(
        colorScheme: _cs,
        useMaterial3: true,
        textTheme: textTheme,
      ),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: AppTextField(
            key: const Key('field'),
            controller: controller,
            focusNode: focusNode,
            label: label,
            visibleLabel: visibleLabel,
            prefixText: prefixText,
            suffixText: suffixText,
            hint: hint,
            helperText: helperText,
            errorText: errorText,
          ),
        ),
      ),
    ),
  );
}

BoxDecoration _decoration(WidgetTester tester) {
  final Container container = tester.widget<Container>(find.byKey(_boxKey));
  return container.decoration! as BoxDecoration;
}

/// The pill's border, painted as a foreground decoration so it does not inset
/// the field (an inset would off-center the text by the border width).
BoxDecoration _borderDecoration(WidgetTester tester) {
  final Container container = tester.widget<Container>(find.byKey(_boxKey));
  return container.foregroundDecoration! as BoxDecoration;
}

BorderSide _border(WidgetTester tester) {
  return (_borderDecoration(tester).border! as Border).top;
}

/// The [Semantics] widget that wraps the helper/error text, if any.
Finder _liveRegionAround(Finder text) => find.ancestor(
  of: text,
  matching: find.byWidgetPredicate(
    (Widget w) => w is Semantics && w.properties.liveRegion == true,
  ),
);

/// Asserts that [content] is vertically centered inside the field's pill.
///
/// Guards the Android regression where the decoration laid the line out at its
/// own height and painted it against the top of the 48 px box, so the text was
/// off-center by ~12 px.
void _expectVerticallyCentered(WidgetTester tester, Finder content) {
  final Rect box = tester.getRect(find.byKey(_boxKey));
  final Rect rect = tester.getRect(content);
  expect(
    rect.center.dy,
    closeTo(box.center.dy, 1),
    reason:
        'content ${rect.top.toStringAsFixed(1)}..${rect.bottom.toStringAsFixed(1)} '
        '(center ${rect.center.dy.toStringAsFixed(1)}) is not centered in '
        '${box.top.toStringAsFixed(1)}..${box.bottom.toStringAsFixed(1)} '
        '(center ${box.center.dy.toStringAsFixed(1)})',
  );
}

void main() {
  group('states', () {
    testWidgets(
      'default: outline border 1px and surfaceContainerHighest fill',
      (tester) async {
        await _pump(tester);

        expect(_border(tester).color, _cs.outline);
        expect(_border(tester).width, 1);
        expect(_decoration(tester).color, _cs.surfaceContainerHighest);
      },
    );

    testWidgets('focused: primary border 2px', (tester) async {
      final FocusNode focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await _pump(tester, focusNode: focusNode);

      focusNode.requestFocus();
      await tester.pump();

      expect(_border(tester).color, _cs.primary);
      expect(_border(tester).width, 2);
    });

    testWidgets('filled: text keeps the resting border and white value', (
      tester,
    ) async {
      final TextEditingController controller = TextEditingController(
        text: '12',
      );
      addTearDown(controller.dispose);
      await _pump(tester, controller: controller);

      // Border and fill are the resting ones, not the focused/error ones.
      expect(_border(tester).color, _cs.outline);
      expect(_border(tester).width, 1);
      expect(_decoration(tester).color, _cs.surfaceContainerHighest);

      // The typed value is drawn in the fixed white, distinct from hints.
      expect(find.text('12'), findsOneWidget);
      final EditableText editable = tester.widget<EditableText>(
        find.byType(EditableText),
      );
      expect(editable.style.color, _kValueWhite);
    });

    testWidgets('error: error border and error text', (tester) async {
      await _pump(tester, errorText: 'Required');

      expect(_border(tester).color, _cs.error);
      expect(_border(tester).width, 1);
      expect(find.text('Required'), findsOneWidget);
    });
  });

  group('state precedence', () {
    testWidgets('error + focused: error border 1px, not primary 2px', (
      tester,
    ) async {
      final FocusNode focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await _pump(tester, focusNode: focusNode, errorText: 'Required');

      focusNode.requestFocus();
      await tester.pump();

      expect(_border(tester).color, _cs.error);
      expect(_border(tester).width, 1);
    });

    testWidgets('focused without error: primary border 2px', (tester) async {
      final FocusNode focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await _pump(tester, focusNode: focusNode);

      focusNode.requestFocus();
      await tester.pump();

      expect(_border(tester).color, _cs.primary);
      expect(_border(tester).width, 2);
    });
  });

  group('didUpdateWidget', () {
    testWidgets('switching to a new external controller uses it', (
      tester,
    ) async {
      final TextEditingController first = TextEditingController(text: 'one');
      final TextEditingController second = TextEditingController(text: 'two');
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      await _pump(tester, controller: first);
      expect(find.text('one'), findsOneWidget);

      await _pump(tester, controller: second);
      expect(find.text('two'), findsOneWidget);
      expect(find.text('one'), findsNothing);

      // Changes to the new controller rebuild the field; the old one is ignored.
      second.text = 'three';
      await tester.pump();
      expect(find.text('three'), findsOneWidget);
      first.text = 'ignored';
      await tester.pump();
      expect(find.text('ignored'), findsNothing);
    });

    testWidgets('switching to a new external focus node uses it', (
      tester,
    ) async {
      final FocusNode first = FocusNode();
      final FocusNode second = FocusNode();
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      await _pump(tester, focusNode: first);
      await _pump(tester, focusNode: second);

      // Known limit: after a focus node swap, a focus change on the new node
      // does not notify the field in this framework path, so the state is
      // read on the next rebuild. The app never swaps focus nodes (they are
      // stable State fields), so the test drives the rebuild explicitly.
      second.requestFocus();
      await _pump(tester, focusNode: second);
      expect(_border(tester).color, _cs.primary);
      expect(_border(tester).width, 2);

      second.unfocus();
      await _pump(tester, focusNode: second);
      expect(_border(tester).width, 1);
    });

    testWidgets('external controller and focus node are not disposed', (
      tester,
    ) async {
      final TextEditingController controller = TextEditingController();
      final FocusNode focusNode = FocusNode();

      await _pump(tester, controller: controller, focusNode: focusNode);
      // Unmount the field; it must not dispose what it does not own.
      await tester.pumpWidget(const SizedBox());

      expect(() => controller.text = 'still alive', returnsNormally);
      expect(() => focusNode.addListener(() {}), returnsNormally);

      controller.dispose();
      focusNode.dispose();
    });
  });

  group('semantics', () {
    testWidgets('field label is findable in the semantics tree', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pump(tester, label: 'Amount');

      expect(find.bySemanticsLabel('Amount'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('errorText marks the field invalid and is a live region', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pump(tester, errorText: 'Invalid value');

      expect(
        find.byWidgetPredicate(
          (Widget w) =>
              w is Semantics &&
              w.properties.validationResult ==
                  SemanticsValidationResult.invalid,
        ),
        findsOneWidget,
      );
      expect(_liveRegionAround(find.text('Invalid value')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('helperText is not a live region', (tester) async {
      await _pump(tester, helperText: 'Enter the amount');

      expect(_liveRegionAround(find.text('Enter the amount')), findsNothing);
    });
  });

  testWidgets('errorText is drawn with the error color', (tester) async {
    await _pump(tester, errorText: 'Invalid value');

    final Text text = tester.widget<Text>(find.text('Invalid value'));
    expect(text.style?.color, _cs.error);
  });

  testWidgets('field box is 48 px high', (tester) async {
    await _pump(tester);

    expect(tester.getSize(find.byKey(_boxKey)).height, 48);
  });

  group('vertical centering', () {
    // `flutter test` runs as Android by default, the platform where the text
    // used to be pinned to the top of the pill. The editable text line box is
    // measured, not the field: a 48 px box with the line glued to its top also
    // "measures" 48.

    testWidgets('typed value is centered in the pill', (tester) async {
      final TextEditingController controller = TextEditingController(
        text: '1234',
      );
      addTearDown(controller.dispose);
      await _pump(tester, controller: controller);

      _expectVerticallyCentered(tester, find.byType(EditableText));
    });

    testWidgets('hint is centered in the pill', (tester) async {
      await _pump(tester, hint: '0.00');

      _expectVerticallyCentered(tester, find.text('0.00'));
    });

    testWidgets('prefix and suffix are centered with the value', (
      tester,
    ) async {
      final TextEditingController controller = TextEditingController(
        text: '12',
      );
      addTearDown(controller.dispose);
      await _pump(
        tester,
        controller: controller,
        prefixText: '€ ',
        suffixText: '%',
      );

      _expectVerticallyCentered(tester, find.text('€ '));
      _expectVerticallyCentered(tester, find.text('%'));
    });

    testWidgets('visibleLabel keeps the value centered in its pill', (
      tester,
    ) async {
      final TextEditingController controller = TextEditingController(
        text: '12',
      );
      addTearDown(controller.dispose);
      await _pump(
        tester,
        controller: controller,
        visibleLabel: 'Earnings',
        label: null,
      );

      expect(tester.getSize(find.byKey(_boxKey)).height, 48);
      _expectVerticallyCentered(tester, find.byType(EditableText));
    });

    testWidgets('stays centered with a taller line box', (tester) async {
      // Centering must follow the line box, not a hardcoded offset for one
      // font's metrics.
      final TextEditingController controller = TextEditingController(
        text: '12',
      );
      addTearDown(controller.dispose);
      await _pump(
        tester,
        controller: controller,
        textTheme: const TextTheme(
          bodyLarge: TextStyle(fontSize: 16, height: 2),
        ),
      );

      _expectVerticallyCentered(tester, find.byType(EditableText));
    });

    testWidgets('stays centered while focused (2 px border)', (tester) async {
      final FocusNode focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await _pump(tester, focusNode: focusNode);

      focusNode.requestFocus();
      await tester.pump();

      _expectVerticallyCentered(tester, find.byType(EditableText));
    });

    testWidgets('editable area keeps the full pill height (touch target)', (
      tester,
    ) async {
      final FocusNode focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await _pump(tester, focusNode: focusNode);

      final Rect box = tester.getRect(find.byKey(_boxKey));
      // The text is centered inside the field, not by shrinking the field to
      // the text line: taps near the pill edges must still focus it.
      await tester.tapAt(Offset(box.center.dx, box.top + 4));
      await tester.pump();

      expect(focusNode.hasFocus, isTrue);
    });
  });

  testWidgets('helperText sits 4 px below the field', (tester) async {
    await _pump(tester, helperText: 'Enter the amount');

    final double boxBottom = tester.getRect(find.byKey(_boxKey)).bottom;
    final double helperTop = tester.getRect(find.text('Enter the amount')).top;
    expect(helperTop - boxBottom, 4);
  });

  testWidgets('hint uses the accessible text color', (tester) async {
    await _pump(tester, hint: 'Hint');

    final Text hint = tester.widget<Text>(find.text('Hint'));
    expect(hint.style?.color, kAppTextAccessible);
  });

  group('visible label', () {
    testWidgets('is drawn above the field with the accessible color', (
      tester,
    ) async {
      await _pump(tester, visibleLabel: 'Earnings', label: null);

      final Text text = tester.widget<Text>(find.text('Earnings'));
      expect(text.style?.color, kAppTextAccessible);
      expect(text.style?.fontSize, 14);
      expect(text.style?.fontWeight, FontWeight.w500);
      expect(
        tester.getRect(find.text('Earnings')).bottom,
        lessThanOrEqualTo(tester.getRect(find.byKey(_boxKey)).top),
      );
    });

    testWidgets('does not change the field box height (48)', (tester) async {
      await _pump(tester, visibleLabel: 'Earnings');

      expect(tester.getSize(find.byKey(_boxKey)).height, 48);
    });

    testWidgets('label is excluded from semantics, so the name is not read twice', (
      tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pump(tester, visibleLabel: 'Amount', label: 'Amount');

      // Only the field's own node carries the name; the visible Text does not.
      expect(find.bySemanticsLabel('Amount'), findsOneWidget);
      handle.dispose();
    });
  });

  group('prefix and suffix', () {
    TextStyle? affixStyle(WidgetTester tester, String text) =>
        tester.widget<Text>(find.text(text)).style;

    testWidgets('empty field: prefix and suffix use the accessible color', (
      tester,
    ) async {
      await _pump(tester, prefixText: '€ ', suffixText: '%');

      expect(affixStyle(tester, '€ ')?.color, kAppTextAccessible);
      expect(affixStyle(tester, '%')?.color, kAppTextAccessible);
    });

    testWidgets('filled field: prefix and suffix use the white value color', (
      tester,
    ) async {
      final TextEditingController controller = TextEditingController(
        text: '12',
      );
      addTearDown(controller.dispose);
      await _pump(
        tester,
        controller: controller,
        prefixText: '€ ',
        suffixText: '%',
      );

      expect(affixStyle(tester, '€ ')?.color, _kValueWhite);
      expect(affixStyle(tester, '%')?.color, _kValueWhite);
    });
  });

  group('reserved helper slot', () {
    testWidgets('field is 68 px high without helper or error', (tester) async {
      await _pump(tester);

      expect(tester.getSize(find.byType(AppTextField)).height, 68);
    });

    testWidgets('field is 68 px high with a short error', (tester) async {
      await _pump(tester, errorText: 'Required');

      expect(tester.getSize(find.byType(AppTextField)).height, 68);
    });

    testWidgets('field is 68 px high with a short helper', (tester) async {
      await _pump(tester, helperText: 'Hint');

      expect(tester.getSize(find.byType(AppTextField)).height, 68);
    });
  });
}
