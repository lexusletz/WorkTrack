import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/domain/preferences_model.dart';
import '../../../core/preferences/providers/preferences_providers.dart';
import 'app_footer.dart';
import 'currency_symbol_section.dart';
import 'hourly_rate_section.dart';
import 'options_section.dart';
import 'working_days_section.dart';

class PreferencesForm extends ConsumerStatefulWidget {
  const PreferencesForm({
    super.key,
    required this.initialPreferences,
    required this.scrollController,
  });

  final Preferences initialPreferences;
  final ScrollController scrollController;

  @override
  ConsumerState<PreferencesForm> createState() => _PreferencesFormState();
}

class _PreferencesFormState extends ConsumerState<PreferencesForm> {
  late Preferences _prevPrefs;
  late Preferences _draft;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _prevPrefs = widget.initialPreferences;
    _draft = widget.initialPreferences;
  }

  // No didUpdateWidget hydration: a provider refresh must not overwrite an
  // in-progress draft. The screen keeps this form mounted while hasValue is
  // true, so the user's edits survive background reloads.

  Future<void> _save() async {
    if (_saving) return;
    _saving = true;

    try {
      final success = await ref
          .read(preferencesProvider.notifier)
          .savePreferences(_draft);

      if (!mounted) return;
      if (success) {
        Navigator.of(context).pop();
      }
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SingleChildScrollView(
              controller: widget.scrollController,
              child: Column(
                children: [
                  HourlyRateSection(
                    value: _draft.hourlyRate,
                    symbol: _draft.currency,
                    onChange: (value) {
                      setState(() {
                        _draft = _draft.copyWith(hourlyRate: value);
                      });
                    },
                  ),
                  SizedBox(height: 18),
                  WorkingDaysSection(
                    selectedWorkingDays: _draft.workingDays,
                    onChange: (workingDays) {
                      setState(() {
                        _draft = _draft.copyWith(workingDays: workingDays);
                      });
                    },
                  ),
                  SizedBox(height: 18),
                  CurrencySymbolSection(
                    selectedSymbol: _draft.currency,
                    onChange: (symbol) {
                      setState(() {
                        _draft = _draft.copyWith(currency: symbol);
                      });
                    },
                  ),
                  SizedBox(height: 18),
                ],
              ),
            ),
          ),
        ),
        OptionsSection(onSave: _save, isActive: _draft != _prevPrefs),
        AppFooter(),
        // We use 20 so it gives time for the keyboard to remove the
        // bottom padding so it doesn't "jumps" when the keyboard is dismissed.
        // It just gives a better UX.
        if (MediaQuery.of(context).viewInsets.bottom >= 20)
          SizedBox(height: 10),
      ],
    );
  }
}
