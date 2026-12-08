import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_numbered_step.dart';
import '../../../l10n/app_localizations.dart';

/// U+2212 MINUS SIGN, the mathematical minus used in the formula card.
const String _kMinus = '\u2212';

/// Page 1 of the hourly-rate flow: why the rate is computed, the formula and
/// the numbered steps to fill the calculator in.
class ExplanationStep extends StatelessWidget {
  const ExplanationStep({super.key, required this.onNext});

  final VoidCallback onNext;

  static const double _pad = 24;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Column(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(_pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 20,
                children: <Widget>[
                  _Header(l10n: l10n),
                  _FormulaCard(l10n: l10n),
                  Column(
                    spacing: 16,
                    children: <Widget>[
                      AppNumberedStep(
                        number: 1,
                        text: l10n.hourlyRateFlowExplanationBullet1,
                      ),
                      AppNumberedStep(
                        number: 2,
                        text: l10n.hourlyRateFlowExplanationBullet2,
                      ),
                      AppNumberedStep(
                        number: 3,
                        text: l10n.hourlyRateFlowExplanationBullet3,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: cs.surface,
            padding: const EdgeInsets.fromLTRB(_pad, 16, _pad, _pad),
            child: AppButton(
              variant: AppButtonVariant.primary,
              onTap: onNext,
              child: Text(
                l10n.hourlyRateFlowNext,
                style: (tt.bodyLarge ?? const TextStyle()).copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: cs.onPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l10n.hourlyRateFlowExplanationTitle,
            style: tt.headlineMedium?.copyWith(
              fontSize: 28,
              height: 34 / 28,
              fontWeight: FontWeight.w700,
              color: kAppTextWhite,
            ),
          ),
        ),
        Text(
          l10n.hourlyRateFlowExplanationParagraph1,
          style: (tt.bodyLarge ?? const TextStyle()).copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            height: 24 / 16,
            color: kAppTextAccessible,
          ),
        ),
        Text(
          l10n.hourlyRateFlowExplanationParagraph2,
          style: (tt.bodyMedium ?? const TextStyle()).copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 20 / 14,
            color: kAppTextAccessible,
          ),
        ),
      ],
    );
  }
}

class _FormulaCard extends StatelessWidget {
  const _FormulaCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    final TextStyle term = (tt.bodyLarge ?? const TextStyle()).copyWith(
      fontSize: 16,
      height: 22 / 16,
      fontWeight: FontWeight.w600,
      color: kAppTextAccessible,
    );

    return Semantics(
      // One node for the whole card: read separately, the terms and the minus
      // sign sound like a subtraction, so the label spells out the division.
      container: true,
      excludeSemantics: true,
      label: l10n.hourlyRateFlowFormulaSemantics,
      child: Container(
        key: const Key('hourly_rate_formula_card'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: <Widget>[
            // The two numerator terms share a run while they fit and wrap as
            // whole terms (never splitting the minus from social security).
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                Text(l10n.hourlyRateFlowFormulaEarnings, style: term),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _kMinus,
                      style: term.copyWith(
                        fontWeight: FontWeight.w400,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.hourlyRateFlowFormulaSocialSecurity,
                        style: term,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Container(height: 1, color: cs.onSurfaceVariant),
            Text(
              l10n.hourlyRateFlowFormulaHours,
              textAlign: TextAlign.center,
              style: term,
            ),
          ],
        ),
      ),
    );
  }
}
