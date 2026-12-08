import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/widgets/app_button.dart';

Future<void> _pumpButton(
  WidgetTester tester, {
  required VoidCallback? onTap,
  required bool enabled,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: AppButton(
            label: 'Save',
            onTap: onTap,
            enabled: enabled,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('enabled button exposes button, enabled and tap semantics',
      (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();

    var taps = 0;
    await _pumpButton(tester, onTap: () => taps++, enabled: true);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Save')),
      matchesSemantics(
        label: 'Save',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('disabled button exposes button, disabled and no tap semantics',
      (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();

    var taps = 0;
    await _pumpButton(tester, onTap: () => taps++, enabled: false);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Save')),
      matchesSemantics(
        label: 'Save',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(taps, 0);
    handle.dispose();
  });
}
