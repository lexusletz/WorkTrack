import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/dashboard/state/dashboard_providers.dart';
import '../preferences/providers/preferences_providers.dart';
import '../worklog/worklog_providers.dart';
import 'forecast_engine.dart';
import 'forecast_model.dart';

final nowProvider = StateProvider<DateTime>((_) => DateTime.now());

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
