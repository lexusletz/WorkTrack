import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// One numbered instruction: a primary-colored badge with a 1-based numeral
/// followed by the instruction text.
///
/// The text scales with the global text scale factor, which `main.dart`
/// clamps to the 1.0–1.3 range, so the row must not overflow up to 1.3.
class AppNumberedStep extends StatelessWidget {
  const AppNumberedStep({super.key, required this.number, required this.text});

  /// 1-based numeral shown inside the badge.
  final int number;
  final String text;

  static const double _badgeSize = 24;
  static const double _badgeRadius = 12;
  static const double _badgeSpacing = 12;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    final TextStyle numeralStyle = (tt.bodySmall ?? const TextStyle()).copyWith(
      fontSize: 13,
      height: 18 / 13,
      fontWeight: FontWeight.w700,
      color: cs.onPrimary,
    );
    final TextStyle textStyle = (tt.bodyLarge ?? const TextStyle()).copyWith(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w400,
      color: kAppTextAccessible,
    );

    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: _badgeSize,
            height: _badgeSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.primary,
              borderRadius: BorderRadius.circular(_badgeRadius),
            ),
            child: Text('$number', style: numeralStyle),
          ),
          const SizedBox(width: _badgeSpacing),
          Expanded(child: Text(text, style: textStyle)),
        ],
      ),
    );
  }
}
