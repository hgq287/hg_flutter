import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/ui/motion/motion_tokens.dart';

class ScalePressable extends StatefulWidget {
  const ScalePressable({
    super.key,
    required this.child,
    this.onPressed,
    this.pressedScale = 0.97,
    this.borderRadius,
    this.semanticLabel,
    this.semanticHint,
    this.semanticIdentifier,
    this.selected,
    this.toggled,
    this.minTapSize = 44.0,
    this.ensureMinTapTarget = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final double pressedScale;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final String? semanticHint;
  final String? semanticIdentifier;
  final bool? selected;
  final bool? toggled;
  final double minTapSize;
  final bool ensureMinTapTarget;

  @override
  State<ScalePressable> createState() => _ScalePressableState();
}

class _ScalePressableState extends State<ScalePressable> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed == next || !mounted) {
      return;
    }
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null;
    final reduced = MotionTokens.reduceMotion(context);
    final scale = (!disabled && _pressed && !reduced)
        ? widget.pressedScale
        : 1.0;

    Widget content = AnimatedScale(
      scale: scale,
      duration: reduced ? Duration.zero : MotionTokens.fast,
      curve: MotionTokens.editorial,
      child: widget.child,
    );

    if (widget.ensureMinTapTarget) {
      content = ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.minTapSize,
          minHeight: widget.minTapSize,
        ),
        child: content,
      );
    }

    return Semantics(
      button: true,
      enabled: !disabled,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      identifier: widget.semanticIdentifier,
      selected: widget.selected,
      toggled: widget.toggled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: disabled ? null : (_) => _setPressed(true),
        onTapUp: disabled ? null : (_) => _setPressed(false),
        onTapCancel: disabled ? null : () => _setPressed(false),
        onTap: widget.onPressed,
        child: content,
      ),
    );
  }
}
