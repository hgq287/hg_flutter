import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/features/notifications/presentation/notifications_controller.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_badge.dart';
import 'package:hg_flutter/shared/ui/app_card.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/empty_state.dart';
import 'package:hg_flutter/shared/ui/error_banner.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/pull_to_refresh.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';
import 'package:hg_flutter/shared/ui/motion/skeleton.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(notificationsProvider.notifier).load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final state = ref.watch(notificationsProvider);
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: SvgPullToRefresh(
          onRefresh: () => ref.read(notificationsProvider.notifier).load(),
          pullLabel: s.t('common.pullToRefresh'),
          releaseLabel: s.t('common.releaseToRefresh'),
          refreshingLabel: s.t('common.refreshing'),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      s.t('notifications.title'),
                      variant: AppTextVariant.title,
                    ),
                  ),
                  if (state.unreadCount > 0)
                    AppBadge(
                      label: s.t('notifications.unreadCount', <String, Object?>{
                        'count': state.unreadCount,
                      }),
                      tone: AppBadgeTone.primary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              AppText(
                s.t('notifications.markReadHint'),
                variant: AppTextVariant.caption,
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.error != null) ...[
                ErrorBanner(
                  message: state.error!,
                  retryLabel: s.t('common.retry'),
                  onRetry: () =>
                      ref.read(notificationsProvider.notifier).load(),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (state.loading && state.items.isEmpty)
                const SkeletonList(count: 3)
              else if (state.items.isEmpty)
                EmptyState(
                  icon: AppIconName.bell,
                  title: s.t('notifications.emptyTitle'),
                  subtitle: s.t('notifications.emptySubtitle'),
                )
              else
                for (final item in state.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ScalePressable(
                      onPressed: () => unawaited(
                        ref
                            .read(notificationsProvider.notifier)
                            .markRead(item.id),
                      ),
                      child: AppCard(
                        subtle: item.read,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: BoxDecoration(
                                color: item.read
                                    ? colors.borderStrong
                                    : colors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    item.title,
                                    variant: AppTextVariant.bodyMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  AppText(
                                    item.body,
                                    variant: AppTextVariant.subtitle,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
