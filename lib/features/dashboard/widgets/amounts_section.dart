import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/forecast/forecast_providers.dart';
import '../../../core/utils/currency_symbol_provider.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../l10n/app_localizations.dart';
import 'custom_divider.dart';

class AmountsSection extends ConsumerWidget {
  const AmountsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final forecastAsync = ref.watch(forecastProvider);
    final l10n = AppLocalizations.of(context)!;

    final symbol = ref.watch(currencySymbolProvider);

    return forecastAsync.when(
      loading: () => CircularProgressIndicator(),
      error: (e, _) => Text(e.toString()),
      data: (f) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomDivider(),
          _AmountItem(
            title: l10n.estimatedLabel.toUpperCase(),
            subtitle: l10n.projectionLabel,
            value: f.estimate,
            symbol: symbol,
            valueColor: colorScheme.primary,
          ),
          CustomDivider(),
          _AmountItem(
            title: l10n.remainingLabel.toUpperCase(),
            subtitle: "${f.remainingDays}${l10n.remainingDaysLabel}",
            value: f.remaining,
            symbol: symbol,
            valueColor: colorScheme.tertiary,
          ),
          CustomDivider(),
        ],
      ),
    );
  }
}

class _AmountItem extends StatelessWidget {
  const _AmountItem({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.symbol,
    this.valueColor = Colors.white,
  });

  final String title;
  final String subtitle;
  final double value;
  final String symbol;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(color: colorScheme.onSurfaceVariant)),

        Row(
          children: [
            Text(
              subtitle,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
            SizedBox(width: 10),
            TweenAnimationBuilder(
              tween: Tween<double>(
                begin: 0,
                end: value,
              ),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return Text(
                  fmt(value, symbol: symbol),
                  style: TextStyle(
                     color: valueColor,
                     fontWeight: FontWeight.bold,
                     fontFeatures: [FontFeature.tabularFigures()],
                   ),
                );
              }
            ),
          ],
        ),
      ],
    );
  }
}
