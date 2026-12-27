import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.message,
    this.pendingCount = 0,
    this.isSyncing = false,
    this.syncLabel = 'Sync now',
    this.onSyncTap,
  });

  final String message;
  final int pendingCount;
  final bool isSyncing;
  final String syncLabel;
  final VoidCallback? onSyncTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fullMessage = pendingCount > 0
        ? '$message (Pending sync: $pendingCount)'
        : message;

    return Semantics(
      liveRegion: true,
      container: true,
      label: fullMessage,
      identifier: 'offline.banner',
      child: Container(
        width: double.infinity,
        color: colors.warningTint,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            AppIcon(AppIconName.wifiOff, size: 16, color: colors.warning),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: AppText(
                fullMessage,
                variant: AppTextVariant.caption,
                color: colors.warning,
              ),
            ),
            if (pendingCount > 0 && onSyncTap != null) ...[
              const SizedBox(width: AppSpacing.xs),
              ScalePressable(
                onPressed: isSyncing ? null : onSyncTap,
                semanticLabel: syncLabel,
                semanticIdentifier: 'offline.syncNow',
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  child: Center(
                    child: AppText(
                      isSyncing ? 'Syncing...' : syncLabel,
                      variant: AppTextVariant.label,
                      color: colors.warning,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
