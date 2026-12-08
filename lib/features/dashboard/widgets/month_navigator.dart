import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../state/dashboard_providers.dart';

class MonthNavigator extends ConsumerStatefulWidget {
  const MonthNavigator({super.key});

  @override
  ConsumerState<MonthNavigator> createState() => _MonthNavigatorState();
}

class _MonthNavigatorState extends ConsumerState<MonthNavigator> {
  late final PageController _controller;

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
    final now = ref.read(nowProvider);
    final months = _months(now);
    final browsed = ref.read(browsedMonthProvider);
    final initial = months.indexWhere((m) => m.year == browsed.year && m.month == browsed.month);
    _controller = PageController(initialPage: initial < 0 ? months.length - 1 : initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _navigate(int delta) {
    HapticFeedback.lightImpact();
    changeBrowsedMonth(ref, delta);
  }

  @override
  Widget build(BuildContext context) {
    final browsedMonth = ref.watch(browsedMonthProvider);
    final now = ref.watch(nowProvider);
    final locale = Localizations.localeOf(context);
    final months = _months(now);

    ref.listen<DateTime>(browsedMonthProvider, (prev, next) {
      final idx = months.indexWhere((m) => m.year == next.year && m.month == next.month);
      if (idx >= 0 && _controller.hasClients && _controller.page?.round() != idx) {
        _controller.animateToPage(idx, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });

    final nowMonth = DateTime(now.year, now.month);
    final canGoForward = browsedMonth.isBefore(nowMonth);

    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _navigate(-1),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: PageView.builder(
              controller: _controller,
              itemCount: months.length,
              onPageChanged: (index) {
                final selected = months[index];
                ref.read(browsedMonthProvider.notifier).state = selected;
                ref.read(selectedDayProvider.notifier).state = null;
              },
              itemBuilder: (context, index) {
                final month = months[index];
                return Center(
                  child: Text(
                    _label(month, locale),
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
          onPressed: canGoForward ? () => _navigate(1) : null,
        ),
      ],
    );
  }
}