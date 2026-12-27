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
import 'package:hg_flutter/shared/ui/offline_banner.dart';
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
                fieldKey: const ValueKey<String>('itemSheet.title'),
                semanticIdentifier: 'itemSheet.title',
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: categoryCtrl,
                label: s.t('home.itemCategoryLabel'),
                placeholder: s.t('home.itemCategoryPlaceholder'),
                fieldKey: const ValueKey<String>('itemSheet.category'),
                semanticIdentifier: 'itemSheet.category',
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: s.t('common.save'),
                loading: saving,
                semanticIdentifier: 'itemSheet.save',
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
                  } catch (e) {
                    if (ctx.mounted) {
                      setSheetState(() => saving = false);
                      ref
                          .read(toastControllerProvider)
                          .show(e.toString(), tone: ToastTone.error);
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
            semanticIdentifier: 'itemActions.toggle',
            onTap: () => unawaited(
              ref
                  .read(itemsProvider.notifier)
                  .updateItem(item.id, done: !item.done),
            ),
          ),
          ActionSheetItem(
            label: s.t('common.edit'),
            icon: AppIconName.edit,
            semanticIdentifier: 'itemActions.edit',
            onTap: () => unawaited(_openItemEditor(existing: item)),
          ),
          ActionSheetItem(
            label: s.t('home.deleteItem'),
            icon: AppIconName.trash,
            destructive: true,
            semanticIdentifier: 'itemActions.delete',
            onTap: () => unawaited(_deleteWithUndo(item)),
          ),
        ],
      ),
    );
  }

  Future<void> _flushOfflineQueue() async {
    final result = await ref
        .read(itemsProvider.notifier)
        .flushOfflineQueue(respectBackoff: false);
    if (!mounted) {
      return;
    }
    final msg = result.replayed > 0
        ? 'Synced ${result.replayed} pending change(s)'
        : (result.remaining > 0
              ? '${result.remaining} change(s) still pending'
              : 'All changes synced');
    ref
        .read(toastControllerProvider)
        .show(
          msg,
          tone: result.remaining == 0 ? ToastTone.success : ToastTone.warning,
        );
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification.metrics.pixels >=
        notification.metrics.maxScrollExtent - 160) {
      final state = ref.read(itemsProvider);
      if (state.hasMore && !state.loading && !state.loadingMore) {
        unawaited(ref.read(itemsProvider.notifier).loadMore());
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final env = ref.watch(envConfigProvider);
    final flags = ref.watch(featureFlagsProvider);
    final state = ref.watch(itemsProvider);
    final syncState = ref.watch(offlineSyncProvider);
    final colors = context.colors;
    final items = state.filteredItems;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            if (syncState.isOffline || syncState.pendingCount > 0)
              OfflineBanner(
                message: syncState.isOffline
                    ? 'Offline mode'
                    : 'Offline changes ready to sync',
                pendingCount: syncState.pendingCount,
                isSyncing: syncState.isSyncing,
                onSyncTap: syncState.isOffline
                    ? null
                    : () => unawaited(_flushOfflineQueue()),
              ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: _handleScroll,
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
                                Semantics(
                                  header: true,
                                  child: AppText(
                                    s.t('home.greeting'),
                                    variant: AppTextVariant.title,
                                  ),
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
                            semanticIdentifier: 'home.add',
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
                              'flavor': env.flavor.name.toUpperCase(),
                            }),
                            tone: AppBadgeTone.primary,
                          ),
                          if (flags.mockBanner)
                            AppBadge(
                              label: s.t('home.mockBadge'),
                              tone: AppBadgeTone.warning,
                            ),
                          if (syncState.pendingCount > 0)
                            AppBadge(
                              label: 'Pending sync (${syncState.pendingCount})',
                              tone: AppBadgeTone.warning,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _searchCtrl,
                        placeholder: s.t('home.searchPlaceholder'),
                        leadingIcon: AppIconName.search,
                        fieldKey: const ValueKey<String>('home.search'),
                        semanticIdentifier: 'home.search',
                        onChanged: (v) =>
                            ref.read(itemsProvider.notifier).setSearch(v),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SegmentedControl<ItemsFilter>(
                        selected: state.filter,
                        onChanged: (f) =>
                            ref.read(itemsProvider.notifier).setFilter(f),
                        options: <SegmentOption<ItemsFilter>>[
                          SegmentOption<ItemsFilter>(
                            value: ItemsFilter.all,
                            label: s.t('home.filterAll'),
                            semanticIdentifier: 'home.filter.all',
                          ),
                          SegmentOption<ItemsFilter>(
                            value: ItemsFilter.open,
                            label: s.t('home.filterOpen'),
                            semanticIdentifier: 'home.filter.open',
                          ),
                          SegmentOption<ItemsFilter>(
                            value: ItemsFilter.done,
                            label: s.t('home.filterDone'),
                            semanticIdentifier: 'home.filter.done',
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (state.error != null) ...[
                        ErrorBanner(
                          message: state.error!,
                          retryLabel: s.t('common.retry'),
                          onRetry: () =>
                              ref.read(itemsProvider.notifier).load(),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (state.loading && state.items.isEmpty)
                        const Column(
                          children: [
                            SkeletonCard(),
                            SizedBox(height: AppSpacing.sm),
                            SkeletonCard(),
                            SizedBox(height: AppSpacing.sm),
                            SkeletonCard(),
                          ],
                        )
                      else if (items.isEmpty)
                        EmptyState(
                          icon: AppIconName.inbox,
                          title: s.t('home.emptyTitle'),
                          subtitle: s.t('home.emptyBody'),
                          actionLabel: s.t('home.addItem'),
                          onAction: () => _openItemEditor(),
                        )
                      else ...[
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: ScalePressable(
                              key: ValueKey<String>('home.item.${item.id}'),
                              semanticLabel:
                                  '${item.title}, ${item.category}, ${item.done ? "done" : "open"}',
                              semanticIdentifier: 'home.item.${item.id}',
                              onPressed: () =>
                                  context.push('/home/items/${item.id}'),
                              child: AppCard(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ScalePressable(
                                      onPressed: () => unawaited(
                                        ref
                                            .read(itemsProvider.notifier)
                                            .updateItem(
                                              item.id,
                                              done: !item.done,
                                            ),
                                      ),
                                      semanticLabel: item.done
                                          ? s.t('home.markOpen')
                                          : s.t('home.markDone'),
                                      semanticIdentifier:
                                          'home.item.${item.id}.toggle',
                                      toggled: item.done,
                                      child: Center(
                                        child: AppIcon(
                                          item.done
                                              ? AppIconName.checkCircle
                                              : AppIconName.sparkles,
                                          size: 20,
                                          color: item.done
                                              ? colors.success
                                              : colors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            AppText(
                                              item.title,
                                              variant:
                                                  AppTextVariant.bodyMedium,
                                            ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: AppSpacing.xs,
                                              runSpacing: AppSpacing.xxs,
                                              children: [
                                                AppBadge(label: item.category),
                                                AppBadge(
                                                  label: item.done
                                                      ? s.t('home.statusDone')
                                                      : s.t('home.statusOpen'),
                                                  tone: item.done
                                                      ? AppBadgeTone.success
                                                      : AppBadgeTone.neutral,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    ScalePressable(
                                      onPressed: () => _openItemActions(item),
                                      semanticLabel: s.t(
                                        'home.itemActionsTitle',
                                      ),
                                      semanticIdentifier:
                                          'home.item.${item.id}.actions',
                                      child: Center(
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
                        if (state.loadingMore)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            child: Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          )
                        else if (!state.hasMore && items.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                            child: Center(
                              child: AppText(
                                'Showing ${items.length} of ${state.total > items.length ? state.total : items.length} items',
                                variant: AppTextVariant.caption,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
