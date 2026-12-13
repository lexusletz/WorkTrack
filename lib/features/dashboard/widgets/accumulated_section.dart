import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/forecast/forecast_providers.dart';
import '../../../core/utils/currency_symbol_provider.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/double_utils.dart';
import '../../../l10n/app_localizations.dart';

class AccumulatedSection extends ConsumerStatefulWidget {
  const AccumulatedSection({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _AccumulatedSectionState();
}

class _AccumulatedSectionState extends ConsumerState<AccumulatedSection> {
  @override
  Widget build(BuildContext context) {
    final forecastAsync = ref.watch(forecastProvider);
    final symbol = ref.watch(currencySymbolProvider);

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final Widget symbolText = Text(
      symbol,
      style: TextStyle(
        color: colorScheme.onSurfaceVariant,
        fontSize: 24,
        fontWeight: FontWeight.w500,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        forecastAsync.when(
          loading: () => Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              symbolText,
              const Expanded(child: LinearProgressIndicator()),
            ],
          ),
          error: (e, _) => Text(e.toString()),
          data: (f) => SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              // The symbol and the amount scale as one group so their
              // baseline stays aligned when the figure has to shrink.
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  symbolText,
                  _AnimatedSplitAmount(
                    duration: const Duration(milliseconds: 900),
                    value: f.accumulated,
                    curve: Curves.easeInCubic,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: 10),
        forecastAsync.when(
          loading: () => CircularProgressIndicator(),
          error: (e, _) => Text(e.toString()),
          data: (f) {
            return Row(
              children: [
                Expanded(
                  child: TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0, end: f.target),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      final goalFormated = fmt(value, symbol: symbol);
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "${l10n.goalLabel} $goalFormated",
                          maxLines: 1,
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: f.accumulated / f.target * 100,
                  ),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Text(
                    "${value.toPercentageString()}%",
                    maxLines: 1,
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 5),
        forecastAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text(e.toString()),
          data: (f) => TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0,
              end: (f.accumulated / f.target).toProgress,
            ),
            duration: const Duration(milliseconds: 900),
            curve: Curves.bounceOut,
            builder: (context, value, _) => LinearProgressIndicator(
              borderRadius: BorderRadius.circular(2),
              value: value,
              backgroundColor: colorScheme.primaryContainer,
              minHeight: 8,
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimatedSplitAmount extends StatefulWidget {
  final double value;
  final Duration duration;
  final Curve curve;

  const _AnimatedSplitAmount({
    required this.value,
    required this.duration,
    this.curve = Curves.easeOutCubic,
  });

  @override
  State<_AnimatedSplitAmount> createState() => _AnimatedSplitAmountState();
}

class _AnimatedSplitAmountState extends State<_AnimatedSplitAmount>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _fromValue = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = CurvedAnimation(parent: _controller, curve: widget.curve);
    _controller.forward();
  }

  @override
  void didUpdateWidget(_AnimatedSplitAmount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _fromValue =
          _fromValue + (oldWidget.value - _fromValue) * _animation.value;
      _controller
        ..duration = widget.duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _currentValue =>
      _fromValue + (widget.value - _fromValue) * _animation.value;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final v = _currentValue;
        final integer = fmt(v, symbol: '', decimals: 0);
        final decimal = fmtDecimal(v);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              integer,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 84,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              ".$decimal",
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 24,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      },
    );
  }
}
