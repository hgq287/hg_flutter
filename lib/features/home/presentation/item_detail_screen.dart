import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/features/home/presentation/items_controller.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_badge.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_card.dart';
import 'package:hg_flutter/shared/ui/app_header_bar.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/empty_state.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class ItemDetailScreen extends ConsumerWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final colors = context.colors;
    final items = ref.watch(itemsProvider).items;
    final match = items.where((it) => it.id == itemId);
    final item = match.isEmpty ? null : match.first;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            AppHeaderBar(
              title: s.t('home.itemDetailTitle'),
              onBack: () =>
                  context.canPop() ? context.pop() : context.go('/home'),
            ),
            Expanded(
              child: item == null
                  ? EmptyState(
                      icon: AppIconName.inbox,
                      title: s.t('home.emptyTitle'),
                      subtitle: s.t('home.emptySubtitle'),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppBadge(
                                  label: item.done
                                      ? s.t('home.filterDone')
                                      : s.t('home.filterOpen'),
                                  tone: item.done
                                      ? AppBadgeTone.success
                                      : AppBadgeTone.primary,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                AppText(
                                  item.title,
                                  variant: AppTextVariant.title,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                AppText(
                                  item.category,
                                  variant: AppTextVariant.subtitle,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: item.done
                                ? s.t('home.markOpen')
                                : s.t('home.markDone'),
                            icon: AppIconName.checkCircle,
                            onPressed: () => unawaited(
                              ref
                                  .read(itemsProvider.notifier)
                                  .updateItem(item.id, done: !item.done),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppButton(
                            label: s.t('home.deleteItem'),
                            icon: AppIconName.trash,
                            variant: AppButtonVariant.danger,
                            onPressed: () async {
                              await ref
                                  .read(itemsProvider.notifier)
                                  .deleteItem(item.id);
                              if (context.mounted) {
                                context.pop();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
