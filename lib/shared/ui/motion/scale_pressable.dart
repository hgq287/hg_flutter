import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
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
      // Keep the 44pt touch target, but center the child inside it so
      // inline links line up with the text next to them.
      content = _CenteredMinTapTarget(
        minSize: widget.minTapSize,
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

/// Sizes itself to at least [minSize] on both axes without growing past its
/// child when the child is already larger, and centers the child.
///
/// Unlike [ConstrainedBox], the child is laid out with loose constraints, so a
/// text child keeps its natural size instead of stretching and painting its
/// glyphs at the top left.
class _CenteredMinTapTarget extends SingleChildRenderObjectWidget {
  const _CenteredMinTapTarget({required this.minSize, super.child});

  final double minSize;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderCenteredMinTapTarget(minSize);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCenteredMinTapTarget renderObject,
  ) {
    renderObject.minSize = minSize;
  }
}

class _RenderCenteredMinTapTarget extends RenderShiftedBox {
  _RenderCenteredMinTapTarget(this._minSize) : super(null);

  double _minSize;
  double get minSize => _minSize;
  set minSize(double value) {
    if (_minSize == value) {
      return;
    }
    _minSize = value;
    markNeedsLayout();
  }

  Size _computeSize(BoxConstraints constraints, Size childSize) {
    return constraints.constrain(
      Size(
        math.max(childSize.width, _minSize),
        math.max(childSize.height, _minSize),
      ),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    return math.max(super.computeMinIntrinsicWidth(height), _minSize);
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    return math.max(super.computeMaxIntrinsicWidth(height), _minSize);
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    return math.max(super.computeMinIntrinsicHeight(width), _minSize);
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    return math.max(super.computeMaxIntrinsicHeight(width), _minSize);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final childSize = child?.getDryLayout(constraints.loosen()) ?? Size.zero;
    return _computeSize(constraints, childSize);
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = _computeSize(constraints, Size.zero);
      return;
    }
    child.layout(constraints.loosen(), parentUsesSize: true);
    size = _computeSize(constraints, child.size);
    final childParentData = child.parentData! as BoxParentData;
    childParentData.offset = Offset(
      (size.width - child.size.width) / 2,
      (size.height - child.size.height) / 2,
    );
  }
}
