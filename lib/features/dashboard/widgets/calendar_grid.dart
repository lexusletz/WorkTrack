import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/preferences/providers/preferences_providers.dart';
import '../../../core/widgets/spring_bottom_sheet.dart';
import 'day_editor_panel.dart';
import '../../../core/forecast/forecast_providers.dart';
import '../../../core/worklog/worklog_model.dart';
import '../../../core/worklog/worklog_providers.dart';
import '../../../l10n/app_localizations.dart';
import 'day_cell.dart';

class CalendarGrid extends ConsumerWidget {
  final DateTime? month;
  const CalendarGrid({super.key, this.month});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DateTime browsedMonth = month ?? ref.watch(browsedMonthProvider);
    final selectedDay = ref.watch(selectedDayProvider);
    final settingsAsync = ref.watch(preferencesProvider);
    final logsAsync = ref.watch(worklogsForMonthProvider(browsedMonth));
    final now = ref.read(nowProvider);
    final today = DateTime(now.year, now.month, now.day);

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final weekdayHeaders = [
      l10n.monShort,
      l10n.tueShort,
      l10n.wedShort,
      l10n.thuShort,
      l10n.friShort,
      l10n.satShort,
      l10n.sunShort,
    ];

    final settings = settingsAsync.value;
    final logMap = <String, WorkLog>{
      for (final l in logsAsync.value ?? []) l.key: l,
    };

    final daysInMonth = DateUtils.getDaysInMonth(
      browsedMonth.year,
      browsedMonth.month,
    );
    final firstWeekday = DateTime(
      browsedMonth.year,
      browsedMonth.month,
      1,
    ).weekday;
    final leadingBlanks = firstWeekday - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: weekdayHeaders
                .map(
                  (h) => Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          h,
                          maxLines: 1,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final int rows = (leadingBlanks + daysInMonth + 6) ~/ 7;
              const double cellAspectRatio = 1.15;
              const double bottomPadding = 8;
              final double cellHeight =
                  constraints.maxWidth / 7 / cellAspectRatio;
              // Prefer the regular square-ish cells. When the viewport is too
              // short (1.3 text scale, small phone) the grid becomes scrollable
              // instead of clipping the last week beyond reach.
              final bool fitsHeight =
                  rows * cellHeight + bottomPadding <= constraints.maxHeight;

              return GridView.builder(
                padding: const EdgeInsets.only(bottom: bottomPadding),
                physics: fitsHeight
                    ? const NeverScrollableScrollPhysics()
                    : null,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: cellAspectRatio,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (_, i) {
                  if (i < leadingBlanks) return const SizedBox.shrink();

                  final dayNum = i - leadingBlanks + 1;

                  final date = DateTime(
                    browsedMonth.year,
                    browsedMonth.month,
                    dayNum,
                  );

                  final log = logMap[WorkLog.keyFor(date)];
                  final status = settings != null
                      ? dayStatusFor(date, log, settings)
                      : DayStatus.NONWORKDAY;
                  final isSelected =
                      selectedDay != null &&
                      selectedDay.year == date.year &&
                      selectedDay.month == date.month &&
                      selectedDay.day == date.day;
                  final isToday = date == today;

                  return DayCell(
                    day: dayNum,
                    status: status,
                    isSelected: isSelected,
                    isToday: isToday,
                    hoursWorked: log?.hoursWorked,
                    onTap: () {
                      ref.read(selectedDayProvider.notifier).state = date;
                      // Same interaction on every width: the editor is a
                      // modal sheet, never a permanently mounted side panel.
                      showSpringBottomSheet(
                        context: context,
                        builder: (_) => const DayEditorPanel(),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}