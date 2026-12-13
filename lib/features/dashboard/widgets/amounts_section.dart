import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/forecast/forecast_providers.dart';
import '../../../core/utils/currency_symbol_provider.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../l10n/app_localizations.dart';
import 'custom_divider.dart';

class AmountsSection extends ConsumerWidget {
  const AmountsSection({super.key});

  /// Below this width the label and the subtitle/amount no longer fit on a
  /// single line (the wide layout left column is ~172–299 px wide).
  static const double _stackedAmountBreakpoint = 260;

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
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

    final Widget titleText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: colorScheme.onSurfaceVariant),
    );

    final Widget subtitleText = Text(
      subtitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: colorScheme.onSurfaceVariant),
    );

    final Widget valueText = TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          fmt(value, symbol: symbol),
          maxLines: 1,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        );
      },
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // The wide layout gives this column only ~30 % of the screen. When
        // that is too tight, stack the label above the subtitle/amount instead
        // of clipping or ellipsizing the figures. Normal phone widths keep the
        // single-row design; FittedBox absorbs the extra width the 1.3 text
        // scale needs.
        final bool stacked =
            constraints.maxWidth < AmountsSection._stackedAmountBreakpoint;

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              titleText,
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    subtitleText,
                    const SizedBox(width: 10),
                    valueText,
                  ],
                ),
              ),
            ],
          );
        }

        return Row(
          children: [
            titleText,
            const SizedBox(width: 10),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    subtitleText,
                    const SizedBox(width: 10),
                    valueText,
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
