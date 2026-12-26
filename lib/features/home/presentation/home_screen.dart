import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/features/home/model/item.dart';
import 'package:hg_flutter/features/home/presentation/items_controller.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_badge.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_card.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/app_text_field.dart';
import 'package:hg_flutter/shared/ui/empty_state.dart';
import 'package:hg_flutter/shared/ui/error_banner.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/pull_to_refresh.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';
import 'package:hg_flutter/shared/ui/motion/skeleton.dart';
import 'package:hg_flutter/shared/ui/overlays/bottom_sheet.dart';
import 'package:hg_flutter/shared/ui/overlays/toast.dart';
import 'package:hg_flutter/shared/ui/segmented_control.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() => ref.read(itemsProvider.notifier).load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openItemEditor({WorkspaceItem? existing}) async {
    final s = ref.read(stringsProvider);
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final categoryCtrl = TextEditingController(
      text: existing?.category ?? 'General',
    );
    var saving = false;

    await showAppBottomSheet<void>(
      context,
      title: existing == null
          ? s.t('home.newItemTitle')
          : s.t('home.editItemTitle'),
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: titleCtrl,
                label: s.t('home.itemTitleLabel'),
                placeholder: s.t('home.itemTitlePlaceholder'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: categoryCtrl,
                label: s.t('home.itemCategoryLabel'),
                placeholder: s.t('home.itemCategoryPlaceholder'),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: s.t('common.save'),
                loading: saving,
                onPressed: () async {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) {
                    return;
                  }
                  setSheetState(() => saving = true);
                  try {
                    if (existing == null) {
                      await ref
                          .read(itemsProvider.notifier)
                          .createItem(
                            title: title,
                            category: categoryCtrl.text.trim(),
                          );
                    } else {
                      await ref
                          .read(itemsProvider.notifier)
                          .updateItem(
                            existing.id,
                            title: title,
                            category: categoryCtrl.text.trim(),
                          );
                    }
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                    }
                  } finally {
                    if (ctx.mounted) {
                      setSheetState(() => saving = false);
                    }
                  }
                },
              ),
            ],
          );
        },
      ),
    );
    titleCtrl.dispose();
    categoryCtrl.dispose();
  }

  Future<void> _deleteWithUndo(WorkspaceItem item) async {
    final s = ref.read(stringsProvider);
    final removed = await ref.read(itemsProvider.notifier).deleteItem(item.id);
    if (removed == null) {
      return;
    }
    ref
        .read(toastControllerProvider)
        .show(
          s.t('home.itemDeleted'),
          tone: ToastTone.neutral,
          duration: const Duration(seconds: 5),
          actionLabel: s.t('common.undo'),
          onAction: () {
            unawaited(() async {
              await ref.read(itemsProvider.notifier).restoreItem(removed);
              ref
                  .read(toastControllerProvider)
                  .show(s.t('home.itemRestored'), tone: ToastTone.success);
            }());
          },
        );
  }

  void _openItemActions(WorkspaceItem item) {
    final s = ref.read(stringsProvider);
    unawaited(
      showAppActionSheet(
        context,
        title: s.t('home.itemActionsTitle'),
        actions: <ActionSheetItem>[
          ActionSheetItem(
            label: item.done ? s.t('home.markOpen') : s.t('home.markDone'),
            icon: AppIconName.checkCircle,
            onTap: () => unawaited(
              ref
                  .read(itemsProvider.notifier)
                  .updateItem(item.id, done: !item.done),
            ),
          ),
          ActionSheetItem(
            label: s.t('common.edit'),
            icon: AppIconName.edit,
            onTap: () => unawaited(_openItemEditor(existing: item)),
          ),
          ActionSheetItem(
            label: s.t('home.deleteItem'),
            icon: AppIconName.trash,
            destructive: true,
            onTap: () => unawaited(_deleteWithUndo(item)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final env = ref.watch(envConfigProvider);
    final flags = ref.watch(featureFlagsProvider);
    final state = ref.watch(itemsProvider);
    final colors = context.colors;
    final items = state.filteredItems;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: SvgPullToRefresh(
          onRefresh: () => ref.read(itemsProvider.notifier).load(),
          pullLabel: s.t('common.pullToRefresh'),
          releaseLabel: s.t('common.releaseToRefresh'),
          refreshingLabel: s.t('common.refreshing'),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          s.t('home.greeting'),
                          variant: AppTextVariant.title,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        AppText(
                          s.t('home.subtitle'),
                          variant: AppTextVariant.subtitle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppButton(
                    label: s.t('home.addItem'),
                    icon: AppIconName.plus,
                    fullWidth: false,
                    compact: true,
                    onPressed: () => _openItemEditor(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppBadge(
                    label: s.t('home.envBadge', <String, Object?>{
                      'env': env.envName,
                    }),
                    tone: AppBadgeTone.primary,
                  ),
                  if (flags.mockBanner && env.isMockApi)
                    AppBadge(
                      label: s.t('home.mockBadge'),
                      tone: AppBadgeTone.info,
                    ),
                  AppBadge(
                    label: s.t('home.itemsCount', <String, Object?>{
                      'count': items.length,
                    }),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _searchCtrl,
                placeholder: s.t('home.searchPlaceholder'),
                leadingIcon: AppIconName.search,
                onChanged: (v) => ref.read(itemsProvider.notifier).setSearch(v),
              ),
              const SizedBox(height: AppSpacing.sm),
              SegmentedControl<ItemsFilter>(
                selected: state.filter,
                onChanged: (f) => ref.read(itemsProvider.notifier).setFilter(f),
                options: <SegmentOption<ItemsFilter>>[
                  SegmentOption(
                    value: ItemsFilter.all,
                    label: s.t('home.filterAll'),
                  ),
                  SegmentOption(
                    value: ItemsFilter.open,
                    label: s.t('home.filterOpen'),
                  ),
                  SegmentOption(
                    value: ItemsFilter.done,
                    label: s.t('home.filterDone'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.error != null) ...[
                ErrorBanner(
                  message: state.error!,
                  retryLabel: s.t('common.retry'),
                  onRetry: () => ref.read(itemsProvider.notifier).load(),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (state.loading && state.items.isEmpty)
                const SkeletonList(count: 3)
              else if (items.isEmpty)
                EmptyState(
                  icon: AppIconName.inbox,
                  title: s.t('home.emptyTitle'),
                  subtitle: s.t('home.emptySubtitle'),
                  actionLabel: s.t('home.addItem'),
                  onAction: () => _openItemEditor(),
                )
              else
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ScalePressable(
                      onPressed: () => context.push('/home/items/${item.id}'),
                      child: AppCard(
                        child: Row(
                          children: [
                            ScalePressable(
                              onPressed: () => unawaited(
                                ref
                                    .read(itemsProvider.notifier)
                                    .updateItem(item.id, done: !item.done),
                              ),
                              semanticLabel: item.done
                                  ? s.t('home.markOpen')
                                  : s.t('home.markDone'),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: item.done
                                      ? colors.successTint
                                      : colors.surfaceSubtle,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: item.done
                                        ? colors.success
                                        : colors.borderStrong,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: item.done
                                    ? AppIcon(
                                        AppIconName.check,
                                        size: 14,
                                        color: colors.success,
                                      )
                                    : null,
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
                                    color: item.done
                                        ? colors.textMuted
                                        : colors.textPrimary,
                                  ),
                                  const SizedBox(height: 2),
                                  AppText(
                                    item.category,
                                    variant: AppTextVariant.caption,
                                  ),
                                ],
                              ),
                            ),
                            ScalePressable(
                              onPressed: () => _openItemActions(item),
                              semanticLabel: s.t('home.itemActionsTitle'),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: AppIcon(
                                  AppIconName.moreHorizontal,
                                  size: 18,
                                  color: colors.textMuted,
                                ),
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
