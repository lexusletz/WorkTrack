import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../state/dashboard_providers.dart';

class MonthNavigator extends ConsumerWidget {
  const MonthNavigator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browsedMonth = ref.watch(browsedMonthProvider);
    final locale = Localizations.localeOf(context);
    final label = DateFormat('MMMM yyyy', locale.toLanguageTag())
        .format(browsedMonth);

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity < -200) {
          changeBrowsedMonth(ref, 1);
        } else if (velocity > 200) {
          changeBrowsedMonth(ref, -1);
        }
      },
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => changeBrowsedMonth(ref, -1),
          ),
          Expanded(
            child: Center(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => changeBrowsedMonth(ref, 1),
          ),
        ],
      ),
    );
  }
}