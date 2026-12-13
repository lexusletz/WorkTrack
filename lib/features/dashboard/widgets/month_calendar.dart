import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../state/dashboard_providers.dart';
import 'calendar_grid.dart';

class MonthCalendar extends ConsumerStatefulWidget {
  final DateTime? month;
  const MonthCalendar({super.key, this.month});

  @override
  ConsumerState<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends ConsumerState<MonthCalendar> {
  PageController? _labelController;
  PageController? _calendarController;
  int _lastIndex = 0;
  bool _syncing = false;

  List<DateTime> _months(DateTime now) {
    final nowMonth = DateTime(now.year, now.month);
    return List.generate(13, (i) => DateTime(nowMonth.year, nowMonth.month - 12 + i));
  }

  String _label(DateTime month, Locale locale) {
    final raw = DateFormat('MMMM yyyy', locale.toLanguageTag()).format(month);
    return raw.isEmpty ? raw : raw[0].toUpperCase() + raw.substring(1);
  }

  @override
  void initState() {
    super.initState();
    if (widget.month == null) {
      final now = ref.read(nowProvider);
      final months = _months(now);
      final browsed = ref.read(browsedMonthProvider);
      final initial = months.indexWhere((m) => m.year == browsed.year && m.month == browsed.month);
      final page = initial < 0 ? months.length - 1 : initial;
      _lastIndex = page;
      _labelController = PageController(initialPage: page);
      _calendarController = PageController(initialPage: page);
    }
  }

  @override
  void dispose() {
    _labelController?.dispose();
    _calendarController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.month != null) {
      return CalendarGrid(month: widget.month);
    }

    final browsedMonth = ref.watch(browsedMonthProvider);
    final now = ref.watch(nowProvider);
    final locale = Localizations.localeOf(context);
    final months = _months(now);
    final labelController = _labelController!;
    final calendarController = _calendarController!;

    ref.listen<DateTime>(browsedMonthProvider, (prev, next) {
      final idx = months.indexWhere((m) => m.year == next.year && m.month == next.month);
      if (idx >= 0 && calendarController.hasClients && _lastIndex != idx) {
        _lastIndex = idx;
        _syncing = true;
        labelController.animateToPage(idx, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        calendarController.animateToPage(idx, duration: const Duration(milliseconds: 250), curve: Curves.easeOut).then((_) => _syncing = false);
      }
    });

    final nowMonth = DateTime(now.year, now.month);
    final canGoForward = browsedMonth.isBefore(nowMonth);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => changeBrowsedMonth(ref, -1),
            ),
            Expanded(
              child: SizedBox(
                height: 48,
                child: PageView.builder(
                  controller: labelController,
                  itemCount: months.length,
                  onPageChanged: (index) {
                    if (_syncing) return;
                    _syncing = true;
                    if (calendarController.hasClients) {
                      calendarController
                          .animateToPage(index, duration: const Duration(milliseconds: 250), curve: Curves.easeOut)
                          .then((_) => _syncing = false);
                    } else {
                      _syncing = false;
                    }
                  },
                  itemBuilder: (context, index) {
                    final month = months[index];
                    return Center(
                      child: Text(
                        _label(month, locale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: canGoForward ? () => changeBrowsedMonth(ref, 1) : null,
            ),
          ],
        ),
        Expanded(
          child: PageView.builder(
            controller: calendarController,
            itemCount: months.length,
            onPageChanged: (index) {
              final selected = months[index];
              ref.read(browsedMonthProvider.notifier).state = selected;
              ref.read(selectedDayProvider.notifier).state = null;
              _lastIndex = index;
              if (!_syncing) {
                _syncing = true;
                if (labelController.hasClients) {
                  labelController
                      .animateToPage(index, duration: const Duration(milliseconds: 250), curve: Curves.easeOut)
                      .then((_) => _syncing = false);
                } else {
                  _syncing = false;
                }
              }
            },
            itemBuilder: (context, index) {
              final month = months[index];
              return CalendarGrid(month: month);
            },
          ),
        ),
      ],
    );
  }
}