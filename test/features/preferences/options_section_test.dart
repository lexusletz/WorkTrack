import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:worktrack/core/preferences/domain/preferences_save_status.dart';
import 'package:worktrack/core/preferences/providers/preferences_providers.dart';
import 'package:worktrack/features/preferences/widgets/options_section.dart';
import 'package:worktrack/l10n/app_localizations.dart';
import 'package:worktrack/l10n/app_localizations_en.dart';

class _FakeSaveStatusNotifier extends PreferencesSaveStatusNotifier {
  _FakeSaveStatusNotifier(this.initial);

  final PreferencesSaveStatus? initial;

  @override
  PreferencesSaveStatus? build() => initial;
}

Future<void> _pumpOptionsSection(
  WidgetTester tester,
  PreferencesSaveStatus? status,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesSaveStatusProvider.overrideWith(
          () => _FakeSaveStatusNotifier(status),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: OptionsSection(onSave: () {}, isActive: true)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final l10n = AppLocalizationsEn();

  testWidgets('remoteFailed shows cloudOff + "Not synced"', (tester) async {
    await _pumpOptionsSection(tester, PreferencesSaveStatus.remoteFailed);

    expect(find.byIcon(LucideIcons.cloudOff), findsOneWidget);
    expect(find.text(l10n.preferencesNotSynced), findsOneWidget);
  });

  testWidgets('synced does not show the not-synced indicator', (tester) async {
    await _pumpOptionsSection(tester, PreferencesSaveStatus.synced);

    expect(find.byIcon(LucideIcons.cloudOff), findsNothing);
    expect(find.text(l10n.preferencesNotSynced), findsNothing);
  });

  testWidgets('localFailed does not show the not-synced indicator', (
    tester,
  ) async {
    await _pumpOptionsSection(tester, PreferencesSaveStatus.localFailed);

    expect(find.byIcon(LucideIcons.cloudOff), findsNothing);
    expect(find.text(l10n.preferencesNotSynced), findsNothing);
  });

  testWidgets('null status does not show the not-synced indicator', (
    tester,
  ) async {
    await _pumpOptionsSection(tester, null);

    expect(find.byIcon(LucideIcons.cloudOff), findsNothing);
    expect(find.text(l10n.preferencesNotSynced), findsNothing);
  });

  testWidgets('save button label is always rendered', (tester) async {
    await _pumpOptionsSection(tester, null);

    expect(find.text(l10n.settingsSaveLabel), findsOneWidget);
  });
}
