import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/preferences/domain/hourly_rate_calculator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_symbol_provider.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/app_localizations.dart';
import 'calculator_input_parser.dart';

class CalculatorFormStep extends ConsumerStatefulWidget {
  const CalculatorFormStep({
    super.key,
    required this.onApply,
    required this.isActive,
  });
  final ValueChanged<double> onApply;

  /// Whether this page is the one on screen. The earnings field takes focus
  /// when this becomes true, and gives it up when it becomes false.
  final bool isActive;

  @override
  ConsumerState<CalculatorFormStep> createState() => _CalculatorFormStepState();
}

class _CalculatorFormStepState extends ConsumerState<CalculatorFormStep>
    with AutomaticKeepAliveClientMixin {
  static const _pad = 24.0;
  static const _fieldSpacing = 16.0;
  static const _summaryPadding = 16.0;
  static const _summaryRadius = 12.0;
  static const _switchDuration = Duration(milliseconds: 200);
  static const _minDisplayableRate = 0.005;
  static final _numberFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'[0-9.,]'),
  );

  final _earningsController = TextEditingController();
  final _hoursController = TextEditingController();
  final _ssController = TextEditingController(text: '0');
  final _earningsFocus = FocusNode();
  final _hoursFocus = FocusNode();
  final _ssFocus = FocusNode();

  // Keep the typed values alive while the page is off-screen (PageView).
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.isActive) _earningsFocus.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(covariant CalculatorFormStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive == oldWidget.isActive) return;
    if (widget.isActive) {
      _earningsFocus.requestFocus();
    } else {
      _earningsFocus.unfocus();
      _hoursFocus.unfocus();
      _ssFocus.unfocus();
    }
  }

  @override
  void dispose() {
    _earningsController.dispose();
    _hoursController.dispose();
    _ssController.dispose();
    _earningsFocus.dispose();
    _hoursFocus.dispose();
    _ssFocus.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  /// Single source of truth for the parsed inputs and the computed rate.
  ({
    ParsedDecimal earnings,
    ParsedDecimal hours,
    ParsedDecimal socialSecurity,
    double? rate,
    bool rateNotComputable,
    bool rateTooSmall,
  })
  _compute() {
    final earnings = parsePositiveAmount(_earningsController.text);
    final hours = parsePositiveAmount(_hoursController.text);
    final socialSecurity = parseSocialSecurityPercent(_ssController.text);
    double? rate;
    var rateNotComputable = false;
    var rateTooSmall = false;
    if (earnings.isValid && hours.isValid && socialSecurity.isValid) {
      // Every input parsed and passed range checks, so a null rate here means
      // the quotient is not finite (or underflowed to zero).
      final raw = HourlyRateCalculator.compute(
        earnings: earnings.value!,
        hoursWorked: hours.value!,
        socialSecurityPercent: socialSecurity.value!,
      );
      rateNotComputable = raw == null;
      // A rate below half a cent would be displayed as 0,00: do not offer it.
      rateTooSmall = raw != null && raw < _minDisplayableRate;
      rate = rateTooSmall ? null : raw;
    }
    return (
      earnings: earnings,
      hours: hours,
      socialSecurity: socialSecurity,
      rate: rate,
      rateNotComputable: rateNotComputable,
      rateTooSmall: rateTooSmall,
    );
  }

  /// Maps a parse error to a localized message. An empty value is only an
  /// error when [emptyMessage] is non-null; it is then shown with that text.
  String? _messageFor(
    AppLocalizations l10n,
    CalcInputError? error, {
    String? emptyMessage,
  }) {
    return switch (error) {
      null => null,
      CalcInputError.empty => emptyMessage,
      CalcInputError.invalidNumber => l10n.calcInvalidNumber,
      CalcInputError.thousandsSeparator => l10n.calcNoThousandsSeparator,
      CalcInputError.notPositive => l10n.calcMustBePositive,
      CalcInputError.outOfRange => l10n.calcSocialSecurityRange,
    };
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    final symbol = ref.watch(currencySymbolProvider);
    final locale = Localizations.localeOf(context).toString();
    // Placeholder shows the zero the user is expected to type, in the locale's
    // number format ("0.00" in en, "0,00" in es).
    final zeroHint = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: 2,
    ).format(0);

    final evaluation = _compute();
    final rate = evaluation.rate;
    final socialSecurityText = _ssController.text;

    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(_pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: _earningsController,
                    focusNode: _earningsFocus,
                    label: l10n.earningsLabel,
                    visibleLabel: l10n.earningsLabel,
                    prefixText: '$symbol ',
                    hint: zeroHint,
                    errorText: _messageFor(l10n, evaluation.earnings.error),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [_numberFormatter],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _onChanged(),
                  ),
                  const SizedBox(height: _fieldSpacing),
                  AppTextField(
                    controller: _hoursController,
                    focusNode: _hoursFocus,
                    label: l10n.hourlyRateFlowHoursLabel,
                    visibleLabel: l10n.hourlyRateFlowHoursLabel,
                    hint: '0',
                    errorText:
                        _messageFor(l10n, evaluation.hours.error) ??
                        (evaluation.rateNotComputable
                            ? l10n.calcRateNotComputable
                            : null),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [_numberFormatter],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _onChanged(),
                  ),
                  const SizedBox(height: _fieldSpacing),
                  AppTextField(
                    controller: _ssController,
                    focusNode: _ssFocus,
                    label: l10n.socialSecurityLabel,
                    visibleLabel: l10n.socialSecurityLabel,
                    // "%" only while there is a value to qualify.
                    suffixText: socialSecurityText.isEmpty ? null : '%',
                    helperText: l10n.calcSocialSecurityHelper,
                    errorText: _messageFor(
                      l10n,
                      evaluation.socialSecurity.error,
                      emptyMessage: l10n.calcSocialSecurityRequired,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [_numberFormatter],
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => _onChanged(),
                  ),
                  const SizedBox(height: _fieldSpacing),
                  // The live region stays mounted so screen readers announce
                  // changes; only the text inside it animates.
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(_summaryPadding),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(_summaryRadius),
                      ),
                      child: AnimatedSwitcher(
                        duration: _switchDuration,
                        child: rate == null
                            ? Text(
                                evaluation.rateTooSmall
                                    ? l10n.calcRateTooSmall
                                    : l10n.calcSummaryIncomplete,
                                key: const ValueKey('summary-incomplete'),
                                style: textTheme.bodyLarge?.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: kAppTextAccessible,
                                ),
                              )
                            : Text(
                                key: const ValueKey('summary-rate'),
                                '${l10n.computedRateLabel}: ${fmt(rate, symbol: symbol, locale: locale)}',
                                style: textTheme.bodyLarge?.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(_pad, 16, _pad, _pad),
            child: AppButton(
              variant: AppButtonVariant.primary,
              enabled: rate != null,
              onTap: rate == null ? null : () => widget.onApply(rate),
              child: Text(
                l10n.applyRateButton,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
