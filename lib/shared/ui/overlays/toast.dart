import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

enum ToastTone { neutral, success, error, warning }

final class ToastMessage {
  const ToastMessage({
    required this.id,
    required this.text,
    this.tone = ToastTone.neutral,
    this.actionLabel,
    this.onAction,
  });

  final int id;
  final String text;
  final ToastTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class ToastController extends ChangeNotifier {
  ToastMessage? _current;
  Timer? _timer;
  int _nextId = 1;

  ToastMessage? get current => _current;

  void show(
    String text, {
    ToastTone tone = ToastTone.neutral,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    _timer?.cancel();
    _current = ToastMessage(
      id: _nextId++,
      text: text,
      tone: tone,
      actionLabel: actionLabel,
      onAction: onAction,
    );
    notifyListeners();
    _timer = Timer(duration, dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    if (_current != null) {
      _current = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class ToastHost extends StatelessWidget {
  const ToastHost({super.key, required this.controller, required this.child});

  final ToastController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final toast = controller.current;
            if (toast == null) {
              return const SizedBox.shrink();
            }
            final colors = context.colors;
            final icon = switch (toast.tone) {
              ToastTone.success => AppIconName.checkCircle,
              ToastTone.error => AppIconName.alertCircle,
              ToastTone.warning => AppIconName.alertCircle,
              ToastTone.neutral => AppIconName.info,
            };
            final accent = switch (toast.tone) {
              ToastTone.success => colors.success,
              ToastTone.error => colors.danger,
              ToastTone.warning => colors.warning,
              ToastTone.neutral => colors.primary,
            };

            return Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              bottom: MediaQuery.of(context).padding.bottom + 84,
              child: Semantics(
                liveRegion: true,
                container: true,
                label: toast.text,
                identifier: 'toast.banner',
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: colors.borderStrong),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        AppIcon(icon, size: 18, color: accent),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: AppText(
                            toast.text,
                            variant: AppTextVariant.body,
                          ),
                        ),
                        if (toast.actionLabel != null &&
                            toast.onAction != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          ScalePressable(
                            onPressed: () {
                              final cb = toast.onAction;
                              controller.dismiss();
                              cb?.call();
                            },
                            semanticLabel: toast.actionLabel,
                            semanticIdentifier: 'toast.action',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Center(
                                child: AppText(
                                  toast.actionLabel!,
                                  variant: AppTextVariant.label,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
