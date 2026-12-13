import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// A rule separating blocks of content.
///
/// The color is [kAppTextAccessible], not `primaryContainer` (#1F2C26): on the
/// sheet surface (`surfaceContainerLowest`, #16201B) that tone reads at
/// 1.15:1 and the line disappears; on `surface` (#0E1411) it reads at 1.28:1.
/// [kAppTextAccessible] scores 6.57:1 and 7.32:1 on those two backgrounds,
/// above the 3:1 required for non-text UI.
class CustomDivider extends StatelessWidget {
  const CustomDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 2,
      margin: EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: kAppTextAccessible),
    );
  }
}
