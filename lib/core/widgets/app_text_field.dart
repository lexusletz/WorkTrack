import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Color of the typed value. Fixed by product decision (white), not taken
/// from the theme, so it stays the same in every state.
const Color _kValueWhite = kAppTextWhite;

const double _kFieldHeight = 48;
const double _kFieldRadius = 24;
const double _kFieldHorizontalPadding = 20;
const double _kHelperSpacing = 4;

/// Helper/error line height. Fixed at 16 px so that a field with no helper
/// and a field with a one-line helper or error have the same height (68 px).
const double _kHelperLineHeight = 16;
const double _kHelperFontSize = 12;
const double _kLabelSpacing = 8;

/// Room kept around the field when it scrolls into view above the keyboard.
/// Values chosen by design, not derived from a spec: the top gives a little
/// air above the field; the bottom (48 = one field height) keeps the helper
/// line visible below the field as well.
const double _kScrollTop = 20;
const double _kScrollBottom = _kFieldHeight;
const EdgeInsets _kScrollPadding = EdgeInsets.fromLTRB(
  _kFieldHorizontalPadding,
  _kScrollTop,
  _kFieldHorizontalPadding,
  _kScrollBottom,
);

enum _FieldVisualState { error, focused, filled, defaults }

/// Pill-shaped text field from the WorkTrack design system (Figma
/// `Components / Inputs`, node 3:54).
///
/// If [controller] or [focusNode] are null, the field creates and disposes
/// its own. External ones are never disposed here.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.visibleLabel,
    this.prefixText,
    this.suffixText,
    this.hint,
    this.helperText,
    this.errorText,
    this.onChanged,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Semantic label only; it is not drawn.
  final String? label;

  /// Text drawn above the field. When [label] is also set, the visible text
  /// is excluded from semantics so the name is not read twice.
  final String? visibleLabel;

  /// Drawn inside the field, before and after the typed value.
  final String? prefixText;
  final String? suffixText;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  TextEditingController? _ownController;
  FocusNode? _ownFocusNode;

  // The instances we currently listen to. Tracked explicitly so that a swap
  // of controller or focus node in didUpdateWidget can move the listeners.
  TextEditingController? _listenedController;
  FocusNode? _listenedFocusNode;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    _unlisten();
    // Drop an owned instance once the caller provides its own, so we never
    // leak one.
    if (widget.controller != null) {
      _ownController?.dispose();
      _ownController = null;
    }
    if (widget.focusNode != null) {
      _ownFocusNode?.dispose();
      _ownFocusNode = null;
    }
    _listen();
  }

  @override
  void dispose() {
    _unlisten();
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  /// Subscribes to the controller and focus node in use, so the visual state
  /// (focus, filled) follows them.
  void _listen() {
    _listenedController = _controller..addListener(_onChanged);
    _listenedFocusNode = _focusNode..addListener(_onChanged);
  }

  void _unlisten() {
    _listenedController?.removeListener(_onChanged);
    _listenedFocusNode?.removeListener(_onChanged);
    _listenedController = null;
    _listenedFocusNode = null;
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    // Precedence: error > focused > filled > default.
    final bool hasError = widget.errorText != null;
    final _FieldVisualState state = hasError
        ? _FieldVisualState.error
        : _focusNode.hasFocus
        ? _FieldVisualState.focused
        : _controller.text.isNotEmpty
        ? _FieldVisualState.filled
        : _FieldVisualState.defaults;

    final bool isError = state == _FieldVisualState.error;
    final bool isFocused = state == _FieldVisualState.focused;

    const Color accent = kAppTextAccessible;
    const Color valueColor = _kValueWhite;
    // Affixes (prefix/suffix) read as placeholder until the field has text.
    final Color affixColor = _controller.text.isEmpty
        ? kAppTextAccessible
        : _kValueWhite;
    final Color fillColor = cs.surfaceContainerHighest;

    final Color borderColor = switch (state) {
      _FieldVisualState.error => cs.error,
      _FieldVisualState.focused => cs.primary,
      _ => cs.outline,
    };
    final double borderWidth = isFocused ? 2 : 1;

    // Font sizes 16 (value/hint) and 12 (helper) are literal, as in the
    // design, and are not derived from the theme's text styles.
    final TextStyle valueStyle = (tt.bodyLarge ?? const TextStyle()).copyWith(
      fontSize: 16,
      color: valueColor,
    );
    final TextStyle hintStyle = (tt.bodyLarge ?? const TextStyle()).copyWith(
      fontSize: 16,
      color: accent,
    );
    final TextStyle affixStyle = valueStyle.copyWith(color: affixColor);

    final Widget field = Semantics(
      label: widget.label,
      validationResult: isError
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: Container(
        key: const Key('app_text_field_box'),
        height: _kFieldHeight,
        padding: const EdgeInsets.symmetric(
          horizontal: _kFieldHorizontalPadding,
        ),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(_kFieldRadius),
        ),
        // The border is painted over the field, not with the fill: a
        // decoration border also insets the child by its width, which made the
        // field 46 px (44 px when focused) instead of 48 and left the centered
        // line 1-2 px below the pill's center.
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_kFieldRadius),
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          maxLines: 1,
          scrollPadding: _kScrollPadding,
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          textInputAction: widget.textInputAction,
          onChanged: widget.onChanged,
          style: valueStyle,
          cursorColor: cs.primary,
          decoration: InputDecoration(
            border: InputBorder.none,
            // Not collapsed and with no padding of its own: the pill already
            // supplies the 48 px box and the 20 px horizontal padding.
            //
            // A collapsed decoration has no vertical padding and no minimum
            // height, so it lays the single line out in a box exactly as tall
            // as the line and paints it at that box's top; the pill only
            // stretches the decoration's render box, so `textAlignVertical`
            // ends up with no room to align and the text looks glued to the
            // top (Android report in #46). Keeping the decoration's 48 px
            // interactive minimum (kMinInteractiveDimension, the same as the
            // pill) lets it center the shorter line by itself and keeps the
            // whole pill tappable.
            //
            // `textAlignVertical` must stay unset: a borderless decoration
            // defaults to top, and a centered value would be added on top of
            // that centering, pushing the line to the bottom.
            isCollapsed: false,
            contentPadding: EdgeInsets.zero,
            hintText: widget.hint,
            hintStyle: hintStyle,
            prefixText: widget.prefixText,
            prefixStyle: affixStyle,
            suffixText: widget.suffixText,
            suffixStyle: affixStyle,
          ),
        ),
      ),
    );

    final String? helper = widget.errorText ?? widget.helperText;
    final Color helperColor = isError ? cs.error : accent;
    final TextStyle helperStyle = (tt.bodySmall ?? const TextStyle()).copyWith(
      fontSize: _kHelperFontSize,
      height: _kHelperLineHeight / _kHelperFontSize,
      color: helperColor,
    );

    // The helper slot always takes its space: while there is no text, a
    // blank line keeps the field at the same height as with a message.
    final Widget helperSlot = Visibility(
      visible: helper != null,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Text(helper ?? ' ', style: helperStyle),
    );

    final Widget? labelWidget = widget.visibleLabel == null
        ? null
        : _VisibleLabel(
            text: widget.visibleLabel!,
            excludeSemantics: widget.label != null,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (labelWidget != null) ...<Widget>[
          labelWidget,
          const SizedBox(height: _kLabelSpacing),
        ],
        field,
        const SizedBox(height: _kHelperSpacing),
        isError ? Semantics(liveRegion: true, child: helperSlot) : helperSlot,
      ],
    );
  }
}

/// The text drawn above the field. Excluded from semantics when the field has
/// its own label, so the name is announced once.
class _VisibleLabel extends StatelessWidget {
  const _VisibleLabel({required this.text, required this.excludeSemantics});

  final String text;
  final bool excludeSemantics;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    final Widget label = Text(
      text,
      style: (tt.bodyMedium ?? const TextStyle()).copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: kAppTextAccessible,
      ),
    );
    return excludeSemantics ? ExcludeSemantics(child: label) : label;
  }
}
