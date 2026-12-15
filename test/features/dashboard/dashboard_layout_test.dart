import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:worktrack/core/preferences/domain/preferences_model.dart';
import 'package:worktrack/core/preferences/domain/preferences_repository_interface.dart';
import 'package:worktrack/core/preferences/domain/preferences_save_status.dart';
import 'package:worktrack/core/preferences/providers/preferences_providers.dart';
import 'package:worktrack/core/theme/app_theme.dart';
import 'package:worktrack/core/utils/result.dart';
import 'package:worktrack/core/widgets/bottom_padding.dart';
import 'package:worktrack/core/widgets/spring_bottom_sheet.dart';
import 'package:worktrack/core/worklog/worklog_model.dart';
import 'package:worktrack/core/worklog/worklog_providers.dart';
import 'package:worktrack/features/dashboard/dashboard_screen.dart';
import 'package:worktrack/features/dashboard/widgets/amounts_section.dart';
import 'package:worktrack/features/dashboard/widgets/day_cell.dart';
import 'package:worktrack/features/dashboard/widgets/day_editor_panel.dart';
import 'package:worktrack/features/dashboard/widgets/month_calendar.dart';
import 'package:worktrack/l10n/app_localizations.dart';

/// Hand-written fakes. The project has no mocking package (see AGENTS.md).
class _FakePreferencesRepository implements PreferencesRepositoryInterface {
  @override
  Future<Result<Preferences>> load() async => const Ok(Preferences.defaults);

  @override
  Future<Result<PreferencesSaveStatus>> save(Preferences prefs) async =>
      const Ok(PreferencesSaveStatus.synced);
}

/// Mounts the real [DashboardScreen] with just the providers it needs.
///
/// The worklog stream is overridden instead of opening a Hive box: the
/// dashboard only reads it through `worklogsForMonthProvider`. The seeded
/// entries keep the accumulated amount wide enough to exercise the text-scale
/// fitting paths.
Future<void> _pumpDashboard(
  WidgetTester tester, {
  required Size size,
  double textScale = 1.0,
  FakeViewPadding viewPadding = const FakeViewPadding(),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1.0
    ..viewPadding = viewPadding;
  addTearDown(tester.view.reset);

  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(
          _FakePreferencesRepository(),
        ),
        worklogsForMonthProvider.overrideWith((_, month) {
          // Seed the elapsed days so the accumulated amount is wide enough to
          // exercise the FittedBox/stacked-amount paths at 1.3x.
          final now = DateTime.now();
          final bool currentMonth =
              month.year == now.year && month.month == now.month;
          final int lastDay = currentMonth ? now.day : 0;
          return Stream<List<WorkLog>>.value([
            for (int day = 1; day <= lastDay; day++)
              WorkLog(
                date: DateTime(month.year, month.month, day),
                hoursWorked: 12,
              ),
          ]);
        }),
      ],
      child: MaterialApp(
        theme: AppTheme.build(),
        locale: const Locale('es'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const DashboardScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('wide dashboard layout', () {
    for (final size in const <Size>[
      Size(1024, 768),
      Size(1280, 800),
    ]) {
      testWidgets(
        '${size.width.toInt()}x${size.height.toInt()} uses a 30/70 split, '
        '14 px gap and 14 px side margins with a full-height calendar',
        (tester) async {
          await _pumpDashboard(tester, size: size);

          final summary = tester.getRect(find.byKey(kDashboardSummaryKey));
          final calendar = tester.getRect(find.byType(MonthCalendar));
          final contentWidth =
              size.width - 2 * kDashboardHorizontalPadding - 14;
          final gap = calendar.left - summary.right;

          expect(
            summary.width / contentWidth,
            closeTo(0.3, 0.01),
            reason: 'summary must take 30 % of the useful width',
          );
          expect(
            calendar.width / contentWidth,
            closeTo(0.7, 0.01),
            reason: 'calendar must take 70 % of the useful width',
          );
          expect(gap, closeTo(kDashboardHorizontalPadding, 1));
          expect(summary.left, closeTo(kDashboardHorizontalPadding, 1));
          expect(
            calendar.right,
            closeTo(size.width - kDashboardHorizontalPadding, 1),
          );
          expect(calendar.height, closeTo(size.height, 0.5));

          // #47: no permanent side panel, no reserved gutter for the editor.
          expect(find.byType(DayEditorPanel), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('tapping a day opens the editor as a bottom sheet', (
      tester,
    ) async {
      await _pumpDashboard(
        tester,
        size: const Size(1024, 768),
        // A non-zero inset proves the sheet still adds its bottom padding
        // inside the capped surface.
        viewPadding: const FakeViewPadding(bottom: 24),
      );
      expect(find.byType(DayEditorPanel), findsNothing);

      await tester.tap(find.byType(DayCell).first);
      await tester.pumpAndSettle();

      expect(find.byType(DayEditorPanel), findsOneWidget);
      expect(find.byType(SheetContainer), findsOneWidget);

      final Rect sheet = tester.getRect(find.byType(SheetContainer));
      expect(
        sheet.width,
        closeTo(kSheetMaxWidth, 1),
        reason: 'wide screens must cap the sheet at kSheetMaxWidth',
      );
      expect(
        sheet.center.dx,
        closeTo(1024 / 2, 1),
        reason: 'the capped sheet must be horizontally centered',
      );
      expect(
        sheet.bottom,
        closeTo(768, 0.5),
        reason: 'the sheet must be anchored to the bottom edge',
      );

      // The scrim still spans the whole screen, not just the sheet width.
      // (Only the sheet route has a colored barrier; the home route keeps a
      // transparent one, so target the animated barrier's child.)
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

      // Bottom safe-area padding is preserved inside the sheet.
      expect(tester.getSize(find.byType(BottomPadding)).height, 24);

      expect(tester.takeException(), isNull);
    });

    testWidgets('600x800 portrait keeps a 24 px margin around the editor sheet', (
      tester,
    ) async {
      await _pumpDashboard(tester, size: const Size(600, 800));
      expect(
        find.byKey(kDashboardSummaryKey),
        findsNothing,
        reason: '600x800 is portrait, so the dashboard uses the compact layout',
      );
      expect(find.byType(DayEditorPanel), findsNothing);

      await tester.tap(find.byType(DayCell).first);
      await tester.pumpAndSettle();

      final Rect sheet = tester.getRect(find.byType(SheetContainer));
      // 600 - 2 * kSheetHorizontalMargin = 552; the design cap (560) would
      // leave only 20 px per side.
      expect(sheet.width, closeTo(552, 1));
      expect(sheet.left, closeTo(kSheetHorizontalMargin, 1));
      expect(sheet.right, closeTo(600 - kSheetHorizontalMargin, 1));
      expect(
        sheet.center.dx,
        closeTo(600 / 2, 1),
        reason: 'the inset sheet must stay horizontally centered',
      );
      expect(sheet.bottom, closeTo(800, 0.5));
      expect(tester.takeException(), isNull);

      // The inset only affects the sheet surface; the scrim still spans the
      // whole screen.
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

    testWidgets('800x600 landscape fits at text scale 1.3', (tester) async {
      await _pumpDashboard(
        tester,
        size: const Size(800, 600),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(kDashboardSummaryKey), findsOneWidget);
      expect(find.byType(MonthCalendar), findsOneWidget);
      expect(find.byType(DayCell), findsWidgets);
      expect(find.textContaining('OBJETIVO'), findsOneWidget);
      expect(find.text('ESTIMADO'), findsOneWidget);
      expect(find.byType(DayEditorPanel), findsNothing);
      expect(
        tester.getRect(find.byType(MonthCalendar)).height,
        closeTo(600, 0.5),
      );
    });

    testWidgets('scrolls the summary when the viewport is shorter', (
      tester,
    ) async {
      await _pumpDashboard(
        tester,
        size: const Size(1024, 240),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(kDashboardSummaryKey), findsOneWidget);
      expect(find.byType(MonthCalendar), findsOneWidget);

      final scrollable = find.descendant(
        of: find.byKey(kDashboardSummaryKey),
        matching: find.byType(Scrollable),
      );
      expect(scrollable, findsOneWidget);
      expect(
        tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
        greaterThan(0),
        reason: 'short viewports must scroll the summary instead of overflowing',
      );

      await tester.drag(
        find.byKey(kDashboardSummaryKey),
        const Offset(0, -120),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('compact dashboard at text scale 1.3', () {
    testWidgets('portrait tablet 800x1280 stays compact and stacked', (
      tester,
    ) async {
      await _pumpDashboard(tester, size: const Size(800, 1280));

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(kDashboardSummaryKey),
        findsNothing,
        reason: 'portrait must not use the wide 30/70 row',
      );
      final amounts = tester.getRect(find.byType(AmountsSection));
      final calendar = tester.getRect(find.byType(MonthCalendar));
      expect(amounts.bottom, lessThanOrEqualTo(calendar.top));
      expect(calendar.left, closeTo(kDashboardHorizontalPadding, 1));
      expect(
        calendar.right,
        closeTo(800 - kDashboardHorizontalPadding, 1),
      );
      expect(
        calendar.width,
        closeTo(800 - 2 * kDashboardHorizontalPadding, 1),
      );
      expect(calendar.bottom, lessThanOrEqualTo(1280));
      expect(find.byType(DayCell), findsWidgets);
    });

    for (final size in const <Size>[
      Size(320, 568),
      Size(360, 800),
      Size(412, 915),
      Size(600, 800),
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()} does not '
          'overflow and keeps the calendar on screen', (tester) async {
        await _pumpDashboard(tester, size: size, textScale: 1.3);

        expect(tester.takeException(), isNull);
        expect(find.byKey(kDashboardSummaryKey), findsNothing);
        expect(find.byType(MonthCalendar), findsOneWidget);
        expect(find.byType(DayCell), findsWidgets);
        expect(find.text('ESTIMADO'), findsOneWidget);
        expect(find.text('RESTANTE'), findsOneWidget);
        expect(find.textContaining('OBJETIVO'), findsOneWidget);
        expect(find.text('Lun'), findsOneWidget);
        expect(find.text('Dom'), findsOneWidget);
        expect(find.byType(DayEditorPanel), findsNothing);

        final calendar = tester.getRect(find.byType(MonthCalendar));
        expect(calendar.top, greaterThanOrEqualTo(0));
        expect(calendar.bottom, lessThanOrEqualTo(size.height));
      });
    }

    testWidgets('tapping a day still opens the editor as a bottom sheet', (
      tester,
    ) async {
      await _pumpDashboard(
        tester,
        size: const Size(320, 568),
        textScale: 1.3,
      );
      expect(find.byType(DayEditorPanel), findsNothing);

      await tester.tap(find.byType(DayCell).first);
      await tester.pumpAndSettle();

      expect(find.byType(DayEditorPanel), findsOneWidget);
      expect(find.byType(SheetContainer), findsOneWidget);
      expect(
        tester.getRect(find.byType(SheetContainer)).width,
        closeTo(320, 1),
        reason: 'compact screens keep the sheet at full width',
      );
      expect(tester.takeException(), isNull);
    });
  });
}
