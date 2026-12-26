import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class ErrorBoundaryController extends ChangeNotifier {
  Object? _error;

  Object? get error => _error;
  bool get hasError => _error != null;

  void triggerError(Object error) {
    _error = error;
    notifyListeners();
  }

  void reset() {
    if (_error == null) {
      return;
    }
    _error = null;
    notifyListeners();
  }
}

class AppErrorBoundary extends StatelessWidget {
  const AppErrorBoundary({
    super.key,
    required this.controller,
    required this.title,
    required this.subtitle,
    required this.retryLabel,
    required this.child,
  });

  final ErrorBoundaryController controller;
  final String title;
  final String subtitle;
  final String retryLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.hasError) {
          return child;
        }
        final colors = context.colors;
        return Scaffold(
          backgroundColor: colors.canvas,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: colors.dangerTint,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        AppIconName.alertCircle,
                        size: 28,
                        color: colors.danger,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppText(
                      title,
                      variant: AppTextVariant.title,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppText(
                      subtitle,
                      variant: AppTextVariant.subtitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: retryLabel,
                      onPressed: controller.reset,
                      fullWidth: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
