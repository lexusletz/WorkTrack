import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:worktrack/core/preferences/providers/preferences_providers.dart';
import 'package:worktrack/core/updater/updater_providers.dart';
import 'package:worktrack/core/utils/currency_utils.dart';
import 'package:worktrack/core/widgets/app_button.dart';
import 'package:worktrack/core/widgets/app_text_field.dart';
import 'package:worktrack/core/worklog/worklog_model.dart';
import 'package:worktrack/core/worklog/worklog_providers.dart';
import 'package:worktrack/features/dashboard/dashboard_screen.dart';
import 'package:worktrack/features/dashboard/widgets/amounts_section.dart';
import 'package:worktrack/features/dashboard/widgets/calendar_grid.dart';
import 'package:worktrack/features/dashboard/widgets/dashboard_header.dart';
import 'package:worktrack/features/dashboard/widgets/month_calendar.dart';
import 'package:worktrack/features/preferences/hourly_rate_flow/calculator_form_step.dart';
import 'package:worktrack/features/preferences/hourly_rate_flow/explanation_step.dart';
import 'package:worktrack/features/preferences/hourly_rate_flow/hourly_rate_flow_screen.dart';
import 'package:worktrack/features/preferences/widgets/hourly_rate_section.dart';
import 'package:worktrack/features/preferences/widgets/preferences_form.dart';
import 'package:worktrack/l10n/app_localizations.dart';
import 'package:worktrack/main.dart';

/// End-to-end flow on a real device/simulator: dashboard → preferences →
/// hourly-rate calculator (validations included) → apply → back.
///
/// Startup mirrors `main()` in lib/main.dart, except that
/// `NotificationRepository.initialize()` is skipped: it would enable the
/// notification scheduler and its iOS permission dialog, which blocks taps.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('calculadora de tarifa: flujo completo con toques reales', (
    tester,
  ) async {
    var greenSteps = 0;

    Future<void> step(String name, Future<void> Function() body) async {
      try {
        await body();
      } on TestFailure catch (e) {
        fail('Paso "$name" falló: ${e.message}');
      } catch (e) {
        fail('Paso "$name" lanzó una excepción: $e');
      }
      final pending = tester.takeException();
      if (pending != null) {
        fail('Paso "$name" dejó una excepción de Flutter: $pending');
      }
      greenSteps++;
      debugPrint('[calculator_flow] paso $greenSteps OK: $name');
    }

    // --- Arranque idéntico a main() (sin notificaciones) ---
    await GoogleFonts.pendingFonts([
      GoogleFonts.geologica(fontWeight: FontWeight.w400),
      GoogleFonts.geologica(fontWeight: FontWeight.w500),
      GoogleFonts.geologica(fontWeight: FontWeight.w600),
      GoogleFonts.geologica(fontWeight: FontWeight.w700),
    ]);
    final prefs = await SharedPreferences.getInstance();
    await Hive.initFlutter();
    Hive.registerAdapter(WorkLogAdapter());
    final worklogBox = await Hive.openBox<WorkLog>('worklogs');
    final packageInfo = await PackageInfo.fromPlatform();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          worklogBoxProvider.overrideWithValue(worklogBox),
          packageInfoProvider.overrideWithValue(packageInfo),
        ],
        child: const WorkTrackApp(),
      ),
    );

    // --- 1. Dashboard ---
    await step('1. arranque y dashboard (importes y calendario)', () async {
      await _pumpUntilFound(tester, find.byType(DashboardHeader), 'dashboard');
      await tester.pumpAndSettle();
      final l10n = _l10n(tester);

      _expectOne(find.byType(DashboardScreen), 'la pantalla de dashboard');
      _expectOne(find.byType(AmountsSection), 'la sección de importes');
      _expectOne(
        find.text(l10n.estimatedLabel.toUpperCase()),
        'la etiqueta de importe estimado (${l10n.estimatedLabel})',
      );
      _expectOne(
        find.text(l10n.remainingLabel.toUpperCase()),
        'la etiqueta de importe restante (${l10n.remainingLabel})',
      );
      final amounts = find.descendant(
        of: find.byType(AmountsSection),
        matching: find.textContaining('€'),
      );
      if (amounts.evaluate().length != 2) {
        throw TestFailure(
          'Se esperaban 2 importes con símbolo € en AmountsSection, '
          'encontrados: ${amounts.evaluate().length}',
        );
      }
      _expectOne(find.byType(MonthCalendar), 'el calendario mensual');
      if (find.byType(CalendarGrid).evaluate().isEmpty) {
        throw TestFailure('No se encontró ninguna CalendarGrid visible');
      }
      final localeTag = _localeOf(tester);
      final monthLabel = _monthLabel(DateTime.now(), localeTag);
      _expectOne(find.text(monthLabel), 'la etiqueta del mes actual "$monthLabel"');
    });

    // --- 2. Abrir Preferencias ---
    await step('2. abrir Preferencias y ver el formulario de tarifa', () async {
      _expectOne(
        find.byIcon(LucideIcons.settings),
        'el icono de ajustes (LucideIcons.settings) en la cabecera',
      );
      await tester.tap(find.byIcon(LucideIcons.settings));
      // The loading spinner never settles, so wait for the form explicitly.
      await _pumpUntilFound(tester, find.byType(PreferencesForm), 'PreferencesForm');
      await tester.pumpAndSettle();

      _expectOne(find.byType(HourlyRateSection), 'la sección de tarifa por hora');
      _expectOne(
        find.text(_l10n(tester).hourlyRateFlowOpenButton),
        'el botón "${_l10n(tester).hourlyRateFlowOpenButton}"',
      );
    });

    // --- 3. Flujo de tarifa: explicación → calculadora ---
    await step('3. flujo de tarifa: explicación y paso a la calculadora', () async {
      final l10n = _l10n(tester);
      await _tapText(
        tester,
        l10n.hourlyRateFlowOpenButton,
        'botón "${l10n.hourlyRateFlowOpenButton}"',
      );

      _expectOne(find.byType(HourlyRateFlowScreen), 'la pantalla del flujo de tarifa');
      final flowAppBar = find.descendant(
        of: find.byType(HourlyRateFlowScreen),
        matching: find.byType(AppBar),
      );
      _expectOne(flowAppBar, 'la AppBar del flujo de tarifa');
      _expectOne(
        find.descendant(of: flowAppBar, matching: find.byType(BackButton)),
        'la flecha atrás del flujo de tarifa',
      );
      if (find
          .descendant(
            of: flowAppBar,
            matching: find.text(l10n.hourlyRateFlowTitle),
          )
          .evaluate()
          .isNotEmpty) {
        throw TestFailure('La AppBar del flujo no debe mostrar título');
      }
      _expectOne(
        find.byType(ExplanationStep),
        'el paso de explicación (página 1)',
      );
      _expectOne(
        find.text(l10n.hourlyRateFlowExplanationTitle),
        'el título de la explicación "${l10n.hourlyRateFlowExplanationTitle}"',
      );
      expect(_flowPageIndex(), 0.0, reason: 'el flujo debe empezar en la página 1');

      await _tapText(tester, l10n.hourlyRateFlowNext, 'botón "${l10n.hourlyRateFlowNext}"');

      if (_flowPageIndex() != 1.0) {
        throw TestFailure(
          'Tras "${l10n.hourlyRateFlowNext}" la página debía ser 1 (calculadora), '
          'es ${_flowPageIndex()}',
        );
      }
      _expectOne(find.byType(CalculatorFormStep), 'la calculadora (página 2)');
      _expectOne(
        _flowField(l10n.earningsLabel),
        'el campo "${l10n.earningsLabel}"',
      );
    });

    // --- 4. Cálculo correcto: 1000 / 160 / 0 → 6,25 € ---
    await step('4. calculadora: 1000 / 160 / 0 → tarifa 6,25 € y Aplicar habilitado', () async {
      final l10n = _l10n(tester);
      await _typeInto(tester, l10n.earningsLabel, '1000');
      await _typeInto(tester, l10n.hourlyRateFlowHoursLabel, '160');
      await _typeInto(tester, l10n.socialSecurityLabel, '0');

      final localeTag = _localeOf(tester);
      final expectedSummary =
          '${l10n.computedRateLabel}: ${fmt(6.25, symbol: '€', locale: localeTag)}';
      if (!expectedSummary.contains('€')) {
        throw TestFailure('El resumen esperado no contiene "€": "$expectedSummary"');
      }
      _expectOne(find.text(expectedSummary), 'el resumen "$expectedSummary"');
      _expectApplyEnabled(tester, l10n, true);
    });

    // --- 5. Validaciones ---
    await step('5a. validación: horas 0 → "mayor que 0"', () async {
      final l10n = _l10n(tester);
      await _typeInto(tester, l10n.hourlyRateFlowHoursLabel, '0');
      _expectOne(find.text(l10n.calcMustBePositive), 'el mensaje "${l10n.calcMustBePositive}"');
      _expectApplyEnabled(tester, l10n, false);
    });

    await step('5b. validación: SS vacía → mensaje de porcentaje', () async {
      final l10n = _l10n(tester);
      await _typeInto(tester, l10n.hourlyRateFlowHoursLabel, '160');
      await _typeInto(tester, l10n.socialSecurityLabel, '');
      _expectOne(
        find.text(l10n.calcSocialSecurityRequired),
        'el mensaje "${l10n.calcSocialSecurityRequired}"',
      );
      _expectApplyEnabled(tester, l10n, false);
    });

    await step('5c. validación: ganancias "1.000" → aviso de separador de miles', () async {
      final l10n = _l10n(tester);
      await _typeInto(tester, l10n.socialSecurityLabel, '0');
      await _typeInto(tester, l10n.earningsLabel, '1.000');
      _expectOne(
        find.text(l10n.calcNoThousandsSeparator),
        'el aviso "${l10n.calcNoThousandsSeparator}"',
      );
      _expectApplyEnabled(tester, l10n, false);
    });

    await step('5d. restaurar 1000 / 160 / 0 → vuelve a 6,25 €', () async {
      final l10n = _l10n(tester);
      await _typeInto(tester, l10n.earningsLabel, '1000');
      final localeTag = _localeOf(tester);
      _expectOne(
        find.text('${l10n.computedRateLabel}: ${fmt(6.25, symbol: '€', locale: localeTag)}'),
        'el resumen de tarifa restaurado',
      );
      _expectApplyEnabled(tester, l10n, true);
    });

    // --- 6. Aplicar y comprobar en Preferencias ---
    await step('6. Aplicar → vuelta a Preferencias con la tarifa aplicada', () async {
      final l10n = _l10n(tester);
      await _tapText(tester, l10n.applyRateButton, 'botón "${l10n.applyRateButton}"');

      if (find.byType(HourlyRateFlowScreen).evaluate().isNotEmpty) {
        throw TestFailure('El flujo de tarifa sigue abierto tras pulsar "${l10n.applyRateButton}"');
      }
      _expectOne(find.byType(PreferencesForm), 'el formulario de Preferencias');
      final rateField = find.descendant(
        of: find.byType(HourlyRateSection),
        matching: find.byType(EditableText),
      );
      _expectOne(rateField, 'el campo de tarifa en Preferencias');
      final applied = tester.widget<EditableText>(rateField).controller.text;
      if (applied != '6.25') {
        throw TestFailure('La tarifa aplicada en Preferencias es "$applied", se esperaba "6.25"');
      }
    });

    // --- 7. Volver atrás ---
    await step('7. volver atrás al dashboard sin errores', () async {
      final l10n = _l10n(tester);
      await _tapText(tester, l10n.settingsBackLabel, 'botón "${l10n.settingsBackLabel}"');

      if (find.byType(PreferencesForm).evaluate().isNotEmpty) {
        throw TestFailure('Preferencias sigue abierto tras pulsar "${l10n.settingsBackLabel}"');
      }
      _expectOne(find.byType(DashboardScreen), 'el dashboard tras volver atrás');
    });

    expect(greenSteps, 10, reason: 'se esperaban 10 pasos en verde');
  });
}

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Navigator).first))!;

String _localeOf(WidgetTester tester) =>
    Localizations.localeOf(tester.element(find.byType(Navigator).first)).toString();

String _monthLabel(DateTime month, String localeTag) {
  final raw = DateFormat('MMMM yyyy', localeTag).format(month);
  return raw.isEmpty ? raw : raw[0].toUpperCase() + raw.substring(1);
}

/// Current page of the calculator flow's PageView (0 = explanation, 1 = calculator).
double? _flowPageIndex() {
  final pageView = find.descendant(
    of: find.byType(HourlyRateFlowScreen),
    matching: find.byType(PageView),
  );
  if (pageView.evaluate().length != 1) {
    throw TestFailure('No se encontró el PageView del flujo de tarifa');
  }
  return (pageView.evaluate().single.widget as PageView).controller?.page;
}

/// Matches the AppTextField whose label is [label], inside the rate flow only.
Finder _flowField(String label) => find.descendant(
      of: find.byType(HourlyRateFlowScreen),
      matching: find.byWidgetPredicate(
        (w) => w is AppTextField && w.label == label,
        description: 'AppTextField(label: $label)',
      ),
    );

void _expectOne(Finder finder, String what) {
  final count = finder.evaluate().length;
  if (count != 1) {
    throw TestFailure('No se encontró $what (coincidencias: $count)');
  }
}

void _expectApplyEnabled(WidgetTester tester, AppLocalizations l10n, bool enabled) {
  final apply = find.ancestor(
    of: find.text(l10n.applyRateButton),
    matching: find.byType(AppButton),
  );
  _expectOne(apply, 'el botón "${l10n.applyRateButton}"');
  final actual = tester.widget<AppButton>(apply).enabled;
  if (actual != enabled) {
    throw TestFailure(
      'El botón "${l10n.applyRateButton}" debía estar '
      '${enabled ? 'habilitado' : 'deshabilitado'}',
    );
  }
}

/// Taps a text widget (exactly one match) and lets the UI settle.
Future<void> _tapText(WidgetTester tester, String text, String what) async {
  final finder = find.text(text);
  _expectOne(finder, what);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Taps the calculator field labelled [label], replaces its text with [value]
/// and lets the UI settle. Taps first so the field gets focus like a user would.
Future<void> _typeInto(WidgetTester tester, String label, String value) async {
  final field = _flowField(label);
  _expectOne(field, 'el campo "$label"');
  // The editable text is the TextField inside the AppTextField.
  final input = find.descendant(of: field, matching: find.byType(TextField));
  _expectOne(input, 'el TextField interno del campo "$label"');
  await tester.tap(input);
  await tester.pumpAndSettle();
  await tester.enterText(input, value);
  await tester.pumpAndSettle();
}

/// Pumps frames until [finder] matches, failing with [what] after 20 s.
/// Needed where a spinner never settles, so pumpAndSettle would time out.
Future<void> _pumpUntilFound(WidgetTester tester, Finder finder, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 20));
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(deadline)) {
      throw TestFailure('Tiempo agotado esperando $what');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}
