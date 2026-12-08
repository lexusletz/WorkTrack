import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/regex_constants.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/utils/currency_symbol_provider.dart';
import '../hourly_rate_flow/hourly_rate_flow_screen.dart';
import '../../../l10n/app_localizations.dart';
import 'preference_section.dart';

class HourlyRateSection extends ConsumerStatefulWidget {
  const HourlyRateSection({
    required this.value,
    required this.onChange,
    super.key,
  });

  final double value;
  final ValueChanged<double> onChange;

  @override
  ConsumerState<HourlyRateSection> createState() => _HourlyRateSectionState();
}

class _HourlyRateSectionState extends ConsumerState<HourlyRateSection> {
  late TextEditingController textController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    textController = TextEditingController(text: widget.value.toStringAsFixed(2));
  }

  @override
  void didUpdateWidget(covariant HourlyRateSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        !textController.selection.isValid? false : !FocusScope.of(context).hasFocus &&
        textController.text != widget.value.toStringAsFixed(2)) {
      textController.text = widget.value.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  Future<void> _openFlow() async {
    final rate = await Navigator.of(context).push<double>(
      MaterialPageRoute(builder: (_) => const HourlyRateFlowScreen()),
    );
    if (rate != null) {
      widget.onChange(rate);
      textController.text = rate.toStringAsFixed(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return PreferenceSection(
      title: l10n.sectionHourlyRateTitle,
      subtitle: l10n.sectionHourlyRateSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        ref.watch(currencySymbolProvider),
                        style: TextStyle(color: Color(0xFF9aa59e), fontSize: 22),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: textController,
                          onChanged: (String newValue) {
                            if (newValue.isEmpty) {
                              setState(() => _errorText = l10n.hourlyRateValidationMessage);
                              return;
                            }
                            String normalized = newValue;
                            if (newValue.contains(',')) {
                              normalized = newValue.replaceAll(',', '.');
                            }
                            final v = double.tryParse(normalized);
                            if (v != null) {
                              setState(() => _errorText = null);
                              widget.onChange(v);
                            } else {
                              setState(() => _errorText = l10n.hourlyRateValidationMessage);
                            }
                          },
                          keyboardType: TextInputType.numberWithOptions(
                            signed: false,
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegexConstants.decimalNumber,
                            ),
                          ],
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            errorText: _errorText,
                            hintText: "8.5",
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 42,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        "/H",
                        style: TextStyle(color: Color(0xFF5c6b62), fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              variant: AppButtonVariant.secondary,
              enabled: _errorText == null,
              onTap: _openFlow,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calculate, color: colorScheme.onSurface),
                  const SizedBox(width: 8),
                  Text(
                    l10n.hourlyRateFlowOpenButton,
                    style: TextStyle(color: colorScheme.onSurface),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}