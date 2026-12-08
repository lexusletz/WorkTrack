import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../preferences/providers/preferences_providers.dart';
import '../worklog/worklog_providers.dart';
import 'forecast_engine.dart';
import 'forecast_model.dart';

final nowProvider = StateProvider<DateTime>((_) => DateTime.now());

final browsedMonthProvider = StateProvider<DateTime>((ref) {
  final now = ref.read(nowProvider);
  return DateTime(now.year, now.month);
});
final selectedDayProvider = StateProvider<DateTime?>((_) => null);
void changeBrowsedMonth(WidgetRef ref, int deltaMonths) {
  final current = ref.read(browsedMonthProvider);
  final now = ref.read(nowProvider);
  final newMonth = DateTime(current.year, current.month + deltaMonths);
  final nowMonth = DateTime(now.year, now.month);
  // Do not allow navigating to months after the current month.
  if (newMonth.isAfter(nowMonth)) return;
  ref.read(browsedMonthProvider.notifier).state = newMonth;
  ref.read(selectedDayProvider.notifier).state = null;
}

bool refreshNow(WidgetRef ref) {
  final current = ref.read(nowProvider);
  final now = DateTime.now();
  if (current.year == now.year && current.month == now.month && current.day == now.day) {
    return false;
  }
  ref.read(nowProvider.notifier).state = now;
  return true;
}

final forecastProvider = Provider<AsyncValue<Forecast>>((ref) {
  final preferencesAsync = ref.watch(preferencesProvider);
  final today = ref.watch(nowProvider);
  final browsedMonth = ref.watch(browsedMonthProvider);
  final logsAsync = ref.watch(worklogsForMonthProvider(browsedMonth));

  return preferencesAsync.when(
    loading: () => const AsyncLoading(),
    error: (e, st) => AsyncError(e, st),
    data: (preferences) => logsAsync.when(
      loading: () => const AsyncLoading(),
      error: (e, st) => AsyncError(e, st),
      data: (logs) => AsyncData(
        ForecastEngine.compute(
          preferences: preferences,
          monthLogs: logs,
          today: today,
          month: browsedMonth,
        ),
      ),
    ),
  );
});
