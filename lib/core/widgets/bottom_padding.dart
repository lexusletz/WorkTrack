import 'package:flutter/widgets.dart';

class BottomPadding extends StatelessWidget {
  const BottomPadding({super.key, this.minimum = 0.0});

  final double minimum;

  static double of(BuildContext context, {double minimum = 0.0}) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;
    return bottom > minimum ? bottom : minimum;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: of(context, minimum: minimum));
  }
}
