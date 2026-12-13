import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/features/updater/updater_dialog.dart';
import 'package:worktrack/l10n/app_localizations.dart';

Future<void> _pumpDialog(
  WidgetTester tester, {
  String version = '1.1.0',
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: UpdaterDialog(version: version, onUpdateSelected: () {}),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dialog content is scrollable', (tester) async {
    await _pumpDialog(tester);

    final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
    expect(dialog.scrollable, isTrue);
    // A scrollable AlertDialog wraps its content in a SingleChildScrollView;
    // asserting the widget proves the scroll path is actually built.
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
  });

  testWidgets('does not overflow at 320x480 with 1.3 text scale', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 480)
      ..devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    // A long version string keeps the title and body long enough to stress
    // the dialog layout at this size.
    await _pumpDialog(tester, version: '123.456.789-rc.1+build.98765');

    expect(tester.takeException(), isNull);
    final l10n = AppLocalizations.of(
      tester.element(find.byType(UpdaterDialog)),
    )!;
    expect(
      find.text(l10n.updateDialogTitle('123.456.789-rc.1+build.98765')),
      findsOneWidget,
    );
    expect(find.text(l10n.updateNowLabel), findsOneWidget);
    expect(find.text(l10n.updateLaterLabel), findsOneWidget);
  });
}
