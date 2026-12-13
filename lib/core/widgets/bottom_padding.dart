import 'package:flutter/widgets.dart';

class BottomPadding extends StatelessWidget {
  const BottomPadding({super.key});

  static double of(BuildContext context) =>
      MediaQuery.of(context).viewPadding.bottom;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: of(context));
  }
}
