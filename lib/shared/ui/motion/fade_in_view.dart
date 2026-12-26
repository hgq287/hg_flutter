import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/ui/motion/motion_tokens.dart';

class FadeInView extends StatefulWidget {
  const FadeInView({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 10,
  });

  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  State<FadeInView> createState() => _FadeInViewState();
}

class _FadeInViewState extends State<FadeInView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MotionTokens.normal,
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: MotionTokens.standard,
    );
    _slide = Tween<Offset>(begin: Offset(0, widget.offsetY), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _controller, curve: MotionTokens.editorial),
        );

    if (widget.delayMs <= 0) {
      _controller.value = 1;
    } else {
      Future<void>.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) {
          _controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MotionTokens.reduceMotion(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(offset: _slide.value, child: child),
        );
      },
      child: widget.child,
    );
  }
}
