import 'package:material_ui/material_ui.dart';

/// A [ShaderMask] that fades its child's top edge to transparent.
class ProgressiveFade extends StatelessWidget {
  const ProgressiveFade({super.key, required this.child, this.height = 24.0});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (Rect bounds) {
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.transparent, Colors.white],
          stops: [0.0, height / bounds.height.clamp(1.0, double.infinity)],
        ).createShader(bounds);
      },
      blendMode: BlendMode.dstIn,
      child: child,
    );
  }
}
