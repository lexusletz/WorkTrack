import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../core/forecast/forecast_providers.dart';

final browsedMonthProvider = StateProvider<DateTime>((ref) {
  final now = ref.read(nowProvider);
  return DateTime(now.year, now.month);
});

final selectedDayProvider = StateProvider<DateTime?>((_) => null);

/// Moves [browsedMonthProvider] by [deltaMonths] months and clears any
/// stale [selectedDayProvider] selection.
void changeBrowsedMonth(WidgetRef ref, int deltaMonths) {
  final current = ref.read(browsedMonthProvider);
  ref.read(browsedMonthProvider.notifier).state =
      DateTime(current.year, current.month + deltaMonths);
  ref.read(selectedDayProvider.notifier).state = null;
}