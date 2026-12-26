import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class SvgPullToRefresh extends StatefulWidget {
  const SvgPullToRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    required this.pullLabel,
    required this.releaseLabel,
    required this.refreshingLabel,
  });

  final Widget child;
  final Future<void> Function() onRefresh;
  final String pullLabel;
  final String releaseLabel;
  final String refreshingLabel;

  @override
  State<SvgPullToRefresh> createState() => _SvgPullToRefreshState();
}

class _SvgPullToRefreshState extends State<SvgPullToRefresh>
    with SingleTickerProviderStateMixin {
  static const double _triggerDistance = 68;

  double _pullDistance = 0;
  bool _refreshing = false;
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  Future<void> _startRefresh() async {
    if (_refreshing) {
      return;
    }
    setState(() {
      _refreshing = true;
      _pullDistance = _triggerDistance;
    });
    _spinController.repeat();
    try {
      await widget.onRefresh();
    } finally {
      _spinController.stop();
      if (mounted) {
        setState(() {
          _refreshing = false;
          _pullDistance = 0;
        });
      }
    }
  }

  bool _handleScroll(ScrollNotification notification) {
    if (_refreshing) {
      return false;
    }
    if (notification is OverscrollNotification && notification.overscroll < 0) {
      setState(() {
        _pullDistance = math.min(
          100,
          _pullDistance + (-notification.overscroll * 0.55),
        );
      });
    } else if (notification is ScrollUpdateNotification &&
        notification.metrics.pixels < 0) {
      setState(() {
        _pullDistance = math.min(100, -notification.metrics.pixels);
      });
    } else if (notification is ScrollEndNotification) {
      if (_pullDistance >= _triggerDistance) {
        _startRefresh();
      } else if (_pullDistance > 0) {
        setState(() => _pullDistance = 0);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final progress = (_pullDistance / _triggerDistance).clamp(0.0, 1.0);
    final label = _refreshing
        ? widget.refreshingLabel
        : (progress >= 1.0 ? widget.releaseLabel : widget.pullLabel);

    return NotificationListener<ScrollNotification>(
      onNotification: _handleScroll,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: _refreshing
                ? 52
                : (_pullDistance > 6 ? _pullDistance * 0.6 : 0),
            clipBehavior: Clip.hardEdge,
            decoration: const BoxDecoration(),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _spinController,
                    builder: (context, child) {
                      final angle = _refreshing
                          ? _spinController.value * 2 * math.pi
                          : progress * math.pi;
                      return Transform.rotate(angle: angle, child: child);
                    },
                    child: AppIcon(
                      AppIconName.refresh,
                      size: 16,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    label,
                    style: appTextStyle(
                      AppTextVariant.caption,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _startRefresh,
              color: colors.primary,
              backgroundColor: colors.surface,
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}
