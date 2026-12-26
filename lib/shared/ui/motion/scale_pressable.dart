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
  });

  final Widget child;
  final VoidCallback? onPressed;
  final double pressedScale;
  final BorderRadius? borderRadius;
  final String? semanticLabel;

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

    return Semantics(
      button: true,
      enabled: !disabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: disabled ? null : (_) => _setPressed(true),
        onTapUp: disabled ? null : (_) => _setPressed(false),
        onTapCancel: disabled ? null : () => _setPressed(false),
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: scale,
          duration: reduced ? Duration.zero : MotionTokens.fast,
          curve: MotionTokens.standard,
          child: widget.child,
        ),
      ),
    );
  }
}
