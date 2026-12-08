import 'package:material_ui/material_ui.dart';

enum AppButtonVariant { primary, secondary }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.onTap,
    this.label,
    this.child,
    this.variant = AppButtonVariant.primary,
    this.enabled = true,
  }) : assert(label != null || child != null, 'Provide either label or child.');

  final VoidCallback? onTap;
  final String? label;
  final Widget? child;
  final AppButtonVariant variant;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    final bool isPrimary = variant == AppButtonVariant.primary;

    final Color background = isPrimary ? cs.primary : const Color(0xff1f2c26);
    final Color foreground = isPrimary ? cs.onPrimary : const Color(0xff9aa59e);
 
    final BoxDecoration decoration = BoxDecoration(
      color: enabled ? background : background.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(12),
      border: isPrimary
          ? null
          : Border.all(color: const Color(0xFFFFFFFF).withValues(alpha: 0.06)),
      boxShadow: isPrimary
          ? const [
              BoxShadow(
                color: Color(0x4D000000),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ]
          : null,
    );

    final Widget content = child ??
        Text(
          label!,
          textAlign: TextAlign.center,
          style: tt.labelLarge?.copyWith(
                color: foreground,
                fontWeight: FontWeight.bold,
              ) ??
              TextStyle(
                color: foreground,
                fontWeight: FontWeight.bold,
              ),
        );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onTap : null,
      excludeSemantics: label != null,
      child: MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: Container(
            height: 48,
            decoration: decoration,
            alignment: Alignment.center,
            child: content,
          ),
        ),
      ),
    );
  }
}
