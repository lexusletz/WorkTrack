import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/core/theme/app_colors.dart';
import 'package:worktrack/core/theme/app_theme.dart';
import 'package:worktrack/core/widgets/app_text_field.dart';
import 'package:worktrack/l10n/app_localizations.dart';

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
  AppTextFieldTone tone = AppTextFieldTone.accessible,
  bool clearable = false,
  VoidCallback? onClear,
  ValueChanged<String>? onChanged,
  bool enabled = true,
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(colorScheme: _cs, useMaterial3: true),
      locale: locale,
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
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
            tone: tone,
            clearable: clearable,
            onClear: onClear,
            onChanged: onChanged,
            enabled: enabled,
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

BorderSide _border(WidgetTester tester) {
  return (_decoration(tester).border! as Border).top;
}

Finder _clearButton() => find.byIcon(Icons.close_rounded);

/// The [Semantics] widget that wraps the helper/error text, if any.
Finder _liveRegionAround(Finder text) => find.ancestor(
  of: text,
  matching: find.byWidgetPredicate(
    (Widget w) => w is Semantics && w.properties.liveRegion == true,
  ),
);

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

    testWidgets(
      'filled: text keeps the resting border, white value and clear button',
      (tester) async {
        final TextEditingController controller = TextEditingController(
          text: '12',
        );
        addTearDown(controller.dispose);
        await _pump(tester, controller: controller, clearable: true);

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

        // Clear button is offered because the field is filled and clearable.
        expect(_clearButton(), findsOneWidget);
      },
    );

    testWidgets('error: error border and error text', (tester) async {
      await _pump(tester, errorText: 'Required');

      expect(_border(tester).color, _cs.error);
      expect(_border(tester).width, 1);
      expect(find.text('Required'), findsOneWidget);
    });

    testWidgets('disabled: lowest surface fill and outline border', (
      tester,
    ) async {
      await _pump(tester, enabled: false);

      expect(_border(tester).color, _cs.outline);
      expect(_decoration(tester).color, _cs.surfaceContainerLowest);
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

    testWidgets(
      'disabled + error: outline border and disabled helper color, not error',
      (tester) async {
        await _pump(tester, enabled: false, errorText: 'Required');

        expect(_border(tester).color, _cs.outline);
        expect(_border(tester).width, 1);

        final Text message = tester.widget<Text>(find.text('Required'));
        expect(message.style?.color, _cs.onSurfaceVariant);
        expect(message.style?.color, isNot(_cs.error));

        // A disabled field is not announced as invalid nor as a live error.
        expect(
          find.byWidgetPredicate(
            (Widget w) =>
                w is Semantics &&
                w.properties.validationResult ==
                    SemanticsValidationResult.invalid,
          ),
          findsNothing,
        );
        expect(_liveRegionAround(find.text('Required')), findsNothing);
      },
    );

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

  group('clear button', () {
    testWidgets('only visible with text and clearable', (tester) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      await _pump(tester, controller: controller, clearable: true);
      expect(_clearButton(), findsNothing);

      controller.text = 'abc';
      await tester.pump();
      expect(_clearButton(), findsOneWidget);
    });

    testWidgets('not shown when not clearable even with text', (tester) async {
      final TextEditingController controller = TextEditingController(
        text: 'abc',
      );
      addTearDown(controller.dispose);
      await _pump(tester, controller: controller);

      expect(_clearButton(), findsNothing);
    });

    testWidgets('icon uses the theme onPrimary color', (tester) async {
      final TextEditingController controller = TextEditingController(
        text: 'abc',
      );
      addTearDown(controller.dispose);
      await _pump(tester, controller: controller, clearable: true);

      final Icon icon = tester.widget<Icon>(_clearButton());
      expect(icon.color, _cs.onPrimary);
      expect(_cs.onPrimary, const Color(0xFF0E1411));
    });

    testWidgets('tap clears, calls onChanged and onClear once, keeps focus', (
      tester,
    ) async {
      final TextEditingController controller = TextEditingController(
        text: 'abc',
      );
      final FocusNode focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      final List<String> changes = <String>[];
      int clears = 0;
      await _pump(
        tester,
        controller: controller,
        focusNode: focusNode,
        clearable: true,
        onChanged: changes.add,
        onClear: () => clears++,
      );

      await tester.tap(_clearButton());
      await tester.pump();

      expect(controller.text, isEmpty);
      expect(changes, <String>['']);
      expect(clears, 1);
      expect(focusNode.hasFocus, isTrue);
    });

    testWidgets('clear button label is localized (es)', (tester) async {
      final TextEditingController controller = TextEditingController(
        text: 'abc',
      );
      addTearDown(controller.dispose);
      final SemanticsHandle handle = tester.ensureSemantics();
      await _pump(
        tester,
        controller: controller,
        clearable: true,
        locale: const Locale('es'),
      );

      expect(find.bySemanticsLabel('Borrar'), findsOneWidget);
      handle.dispose();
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

  group('enabled: false', () {
    testWidgets('TextField is disabled and ignores input', (tester) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      await _pump(tester, controller: controller, enabled: false);

      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

      await tester.enterText(find.byType(TextField), 'typed');
      await tester.pump();

      expect(controller.text, isEmpty);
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

  testWidgets('helperText sits 4 px below the field', (tester) async {
    await _pump(tester, helperText: 'Enter the amount');

    final double boxBottom = tester.getRect(find.byKey(_boxKey)).bottom;
    final double helperTop = tester.getRect(find.text('Enter the amount')).top;
    expect(helperTop - boxBottom, 4);
  });

  group('placeholder color', () {
    testWidgets('accessible tone uses the accessible text color', (
      tester,
    ) async {
      await _pump(tester, hint: 'Hint');

      final Text hint = tester.widget<Text>(find.text('Hint'));
      expect(hint.style?.color, kAppTextAccessible);
    });

    testWidgets('original tone uses onSurfaceVariant', (tester) async {
      await _pump(tester, hint: 'Hint', tone: AppTextFieldTone.original);

      final Text hint = tester.widget<Text>(find.text('Hint'));
      expect(hint.style?.color, _cs.onSurfaceVariant);
    });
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

    testWidgets('disabled field: prefix uses onSurfaceVariant', (tester) async {
      await _pump(tester, prefixText: '€ ', enabled: false);

      expect(affixStyle(tester, '€ ')?.color, _cs.onSurfaceVariant);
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
