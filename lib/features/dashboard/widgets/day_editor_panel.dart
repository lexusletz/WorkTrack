import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/preferences/providers/preferences_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/custom_snackbar.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/currency_symbol_provider.dart';
import '../../../core/widgets/bottom_padding.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/spring_bottom_sheet.dart';
import '../../../core/worklog/worklog_model.dart';
import '../../../core/worklog/worklog_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../state/dashboard_providers.dart';
import 'custom_divider.dart';
import 'hour_field.dart';
import 'text_number_animation.dart';

class DayEditorPanel extends ConsumerStatefulWidget {
  const DayEditorPanel({super.key});

  @override
  ConsumerState<DayEditorPanel> createState() => _DayEditorPanelState();
}

class _DayEditorPanelState extends ConsumerState<DayEditorPanel> {
  DateTime? _initializedFor;
  double _hours = 0;

  Future<void> _save(DateTime day) async {
    final repo = ref.read(worklogRepositoryProvider);

    try {
      if (_hours == 0) {
        await repo.delete(day);
      } else {
        await repo.put(WorkLog(date: day, hoursWorked: _hours));
      }
    } catch (e) {
      if (!mounted) return;
      CustomSnackbar(text: AppLocalizations.of(context)!.errorSavingWorkLog).showSnackbar(context);
      return;
    }

    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      CustomSnackbar(text: AppLocalizations.of(context)!.savedLabel).showSnackbar(context);
    }
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(selectedDayProvider, (_, _) => _loadInitialHours());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialHours());
  }

  void _loadInitialHours() {
    if (!mounted) return;
    final selectedDay = ref.read(selectedDayProvider);
    if (selectedDay == null) return;

    if (_initializedFor == selectedDay) return;

    final settings = ref.read(preferencesProvider);
    final month = DateTime(selectedDay.year, selectedDay.month);
    final logsAsync = ref.read(worklogsForMonthProvider(month));

    if (!settings.hasValue || !logsAsync.hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialHours());
      return;
    }

    final log = logsAsync.value!.cast<WorkLog?>().firstWhere(
      (l) => l?.key == WorkLog.keyFor(selectedDay),
      orElse: () => null,
    );

    setState(() {
      _hours = 0;
      _initializedFor = null;
    });
    setState(() {
      _hours = log?.hoursWorked ?? settings.value!.dailyTargetHours;
      _initializedFor = selectedDay;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedDay = ref.watch(selectedDayProvider);
    final settingsAsync = ref.watch(preferencesProvider);
    final symbol = ref.watch(currencySymbolProvider);
    final hourPrice = settingsAsync.value?.hourlyRate ?? 0.0;

    if (selectedDay == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            AppLocalizations.of(context)!.selectADayLabel,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final equivalence = _hours * hourPrice;

    return Scrollbar(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          const SheetDragHandle(),
          SizedBox(height: 18),
          Text(
            AppDateUtils.getFormattedDate(selectedDay, locale: Localizations.localeOf(context).languageCode),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: kAppTextAccessible),
          ),
          const SizedBox(height: 20),
          HourField(
            value: _hours,
            onChange: (value) {
              setState(() {
                _hours = value;
              });
            },
          ),
          CustomDivider(),
          Row(
            children: [
              Text(
                AppLocalizations.of(context)!.equivalentLabel,
                maxLines: 1,
                style: TextStyle(color: kAppTextAccessible),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: TextNumberAnimation(
                    duration: Duration(milliseconds: 800),
                    value: equivalence,
                    currencySymbol: symbol,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                    decimals: 2,
                    curve: Curves.easeOutCubic,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 15),
          AppButton(
            variant: AppButtonVariant.primary,
            onTap: () {
              _save(selectedDay);
            },
            label: AppLocalizations.of(context)!.confirmLabel,
          ),
          if (Platform.isIOS) SizedBox(height: 20),
          const BottomPadding(),
        ],
      ),
    ),
    ),
    );
  }
}
