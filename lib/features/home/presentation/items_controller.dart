import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/core/offline/offline_mutation_queue.dart';
import 'package:hg_flutter/core/utils/debouncer.dart';
import 'package:hg_flutter/features/home/model/item.dart';

enum ItemsFilter { all, open, done }

final class ItemsState {
  const ItemsState({
    this.items = const <WorkspaceItem>[],
    this.loading = false,
    this.loadingMore = false,
    this.error,
    this.search = '',
    this.filter = ItemsFilter.all,
    this.nextCursor,
    this.hasMore = false,
    this.total = 0,
  });

  final List<WorkspaceItem> items;
  final bool loading;
  final bool loadingMore;
  final String? error;
  final String search;
  final ItemsFilter filter;
  final String? nextCursor;
  final bool hasMore;
  final int total;

  List<WorkspaceItem> get filteredItems {
    final q = search.trim().toLowerCase();
    return items.where((item) {
      if (filter == ItemsFilter.open && item.done) {
        return false;
      }
      if (filter == ItemsFilter.done && !item.done) {
        return false;
      }
      if (q.isNotEmpty &&
          !item.title.toLowerCase().contains(q) &&
          !item.category.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  ItemsState copyWith({
    List<WorkspaceItem>? items,
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
    String? search,
    ItemsFilter? filter,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    int? total,
  }) {
    return ItemsState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: clearError ? null : (error ?? this.error),
      search: search ?? this.search,
      filter: filter ?? this.filter,
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
    );
  }
}

class ItemsNotifier extends Notifier<ItemsState> {
  static const int pageSize = 10;

  late final Debouncer _searchDebouncer;
  final LatestRequestToken _requestToken = LatestRequestToken();

  @override
  ItemsState build() {
    _searchDebouncer = Debouncer(duration: const Duration(milliseconds: 280));
    ref.onDispose(_searchDebouncer.dispose);
    return const ItemsState();
  }

  bool _isTransientNetworkError(Object error) {
    if (error is AppError) {
      return error.code == AppErrorCode.network ||
          error.code == AppErrorCode.timeout;
    }
    return false;
  }

  Future<void> load() async {
    final token = _requestToken.next();
    state = state.copyWith(
      loading: true,
      loadingMore: false,
      clearError: true,
      clearNextCursor: true,
    );
    try {
      final page = await ref
          .read(itemsApiProvider)
          .listPage(
            limit: pageSize,
            query: state.search,
            status: state.filter.name,
          );
      if (!_requestToken.isCurrent(token)) {
        return;
      }
      state = state.copyWith(
        items: page.items,
        nextCursor: page.nextCursor,
        hasMore: page.hasMore,
        total: page.total,
        loading: false,
        clearError: true,
      );
    } on AppError catch (e) {
      if (!_requestToken.isCurrent(token)) {
        return;
      }
      state = state.copyWith(loading: false, error: e.message);
    } catch (e) {
      if (!_requestToken.isCurrent(token)) {
        return;
      }
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.loading ||
        state.loadingMore ||
        !state.hasMore ||
        state.nextCursor == null) {
      return;
    }
    final token = _requestToken.next();
    state = state.copyWith(loadingMore: true, clearError: true);
    try {
      final page = await ref
          .read(itemsApiProvider)
          .listPage(
            cursor: state.nextCursor,
            limit: pageSize,
            query: state.search,
            status: state.filter.name,
          );
      if (!_requestToken.isCurrent(token)) {
        return;
      }
      final existingIds = state.items.map((e) => e.id).toSet();
      final merged = <WorkspaceItem>[
        ...state.items,
        ...page.items.where((it) => !existingIds.contains(it.id)),
      ];
      state = state.copyWith(
        items: merged,
        nextCursor: page.nextCursor,
        clearNextCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        total: page.total,
        loadingMore: false,
      );
    } on AppError catch (e) {
      if (!_requestToken.isCurrent(token)) {
        return;
      }
      state = state.copyWith(loadingMore: false, error: e.message);
    } catch (e) {
      if (!_requestToken.isCurrent(token)) {
        return;
      }
      state = state.copyWith(loadingMore: false, error: e.toString());
    }
  }

  void setSearch(String value) {
    state = state.copyWith(search: value);
    _searchDebouncer.run(() {
      load();
    });
  }

  void setFilter(ItemsFilter filter) {
    if (state.filter == filter) {
      return;
    }
    state = state.copyWith(filter: filter);
    _searchDebouncer.cancel();
    load();
  }

  Future<void> createItem({
    required String title,
    required String category,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedCategory = category.trim().isEmpty
        ? 'General'
        : category.trim();
    final tempId = 'temp_${DateTime.now().microsecondsSinceEpoch}';
    final idempotencyKey = 'idem_$tempId';
    final optimistic = WorkspaceItem(
      id: tempId,
      title: trimmedTitle,
      category: trimmedCategory,
      done: false,
      createdAt: DateTime.now().toIso8601String(),
    );

    final isOffline = ref.read(offlineSyncProvider).isOffline;
    if (isOffline) {
      state = state.copyWith(
        items: <WorkspaceItem>[optimistic, ...state.items],
        total: state.total + 1,
      );
      await ref
          .read(offlineMutationQueueProvider)
          .enqueue(
            kind: MutationKind.createItem,
            tempId: tempId,
            idempotencyKey: idempotencyKey,
            payload: <String, dynamic>{
              'title': trimmedTitle,
              'category': trimmedCategory,
            },
          );
      ref.read(offlineSyncProvider.notifier).refreshCount();
      return;
    }

    try {
      final created = await ref
          .read(itemsApiProvider)
          .create(
            title: trimmedTitle,
            category: trimmedCategory,
            idempotencyKey: idempotencyKey,
          );
      state = state.copyWith(
        items: <WorkspaceItem>[created, ...state.items],
        total: state.total + 1,
      );
    } catch (e) {
      if (_isTransientNetworkError(e)) {
        state = state.copyWith(
          items: <WorkspaceItem>[optimistic, ...state.items],
          total: state.total + 1,
        );
        await ref
            .read(offlineMutationQueueProvider)
            .enqueue(
              kind: MutationKind.createItem,
              tempId: tempId,
              idempotencyKey: idempotencyKey,
              payload: <String, dynamic>{
                'title': trimmedTitle,
                'category': trimmedCategory,
              },
            );
        ref.read(offlineSyncProvider.notifier).refreshCount();
        return;
      }
      rethrow;
    }
  }

  Future<void> updateItem(
    String id, {
    String? title,
    String? category,
    bool? done,
  }) async {
    final isToggleOnly = title == null && category == null && done != null;
    final previous = state.items;
    state = state.copyWith(
      items: state.items
          .map(
            (it) => it.id == id
                ? it.copyWith(title: title, category: category, done: done)
                : it,
          )
          .toList(),
    );

    final isOffline = ref.read(offlineSyncProvider).isOffline;
    if (isOffline) {
      await ref
          .read(offlineMutationQueueProvider)
          .enqueue(
            kind: isToggleOnly
                ? MutationKind.toggleItem
                : MutationKind.updateItem,
            targetId: id,
            payload: <String, dynamic>{
              if (title != null) 'title': title.trim(),
              if (category != null) 'category': category.trim(),
              'done': ?done,
            },
          );
      ref.read(offlineSyncProvider.notifier).refreshCount();
      return;
    }

    try {
      final updated = await ref
          .read(itemsApiProvider)
          .update(id, title: title, category: category, done: done);
      state = state.copyWith(
        items: state.items.map((it) => it.id == id ? updated : it).toList(),
      );
    } catch (e) {
      if (_isTransientNetworkError(e)) {
        await ref
            .read(offlineMutationQueueProvider)
            .enqueue(
              kind: isToggleOnly
                  ? MutationKind.toggleItem
                  : MutationKind.updateItem,
              targetId: id,
              payload: <String, dynamic>{
                if (title != null) 'title': title.trim(),
                if (category != null) 'category': category.trim(),
                'done': ?done,
              },
            );
        ref.read(offlineSyncProvider.notifier).refreshCount();
        return;
      }
      state = state.copyWith(items: previous);
      rethrow;
    }
  }

  Future<WorkspaceItem?> deleteItem(String id) async {
    final index = state.items.indexWhere((it) => it.id == id);
    if (index < 0) {
      return null;
    }
    final removed = state.items[index];
    final remaining = List<WorkspaceItem>.from(state.items)..removeAt(index);
    state = state.copyWith(
      items: remaining,
      total: state.total > 0 ? state.total - 1 : 0,
    );

    final isOffline = ref.read(offlineSyncProvider).isOffline;
    if (isOffline) {
      await ref
          .read(offlineMutationQueueProvider)
          .enqueue(
            kind: MutationKind.deleteItem,
            targetId: id,
            payload: const <String, dynamic>{},
          );
      ref.read(offlineSyncProvider.notifier).refreshCount();
      return removed;
    }

    try {
      await ref.read(itemsApiProvider).delete(id);
      return removed;
    } catch (e) {
      if (_isTransientNetworkError(e)) {
        await ref
            .read(offlineMutationQueueProvider)
            .enqueue(
              kind: MutationKind.deleteItem,
              targetId: id,
              payload: const <String, dynamic>{},
            );
        ref.read(offlineSyncProvider.notifier).refreshCount();
        return removed;
      }
      final restored = List<WorkspaceItem>.from(state.items)
        ..insert(index.clamp(0, state.items.length), removed);
      state = state.copyWith(items: restored, total: state.total + 1);
      rethrow;
    }
  }

  Future<void> restoreItem(WorkspaceItem item) async {
    final created = await ref
        .read(itemsApiProvider)
        .create(title: item.title, category: item.category);
    final finalItem = item.done
        ? await ref.read(itemsApiProvider).update(created.id, done: true)
        : created;
    state = state.copyWith(
      items: <WorkspaceItem>[finalItem, ...state.items],
      total: state.total + 1,
    );
  }

  /// Replays any queued offline mutations FIFO and reconciles tempIds.
  Future<MutationReplayResult> flushOfflineQueue({
    bool respectBackoff = false,
  }) async {
    final queue = ref.read(offlineMutationQueueProvider);
    final syncNotifier = ref.read(offlineSyncProvider.notifier);
    final api = ref.read(itemsApiProvider);

    syncNotifier.setSyncing(true);
    try {
      final result = await queue.replay((mutation) async {
        switch (mutation.kind) {
          case MutationKind.createItem:
            final created = await api.create(
              title: mutation.payload['title']?.toString() ?? '',
              category: mutation.payload['category']?.toString() ?? 'General',
              idempotencyKey: mutation.idempotencyKey,
            );
            return created.id;
          case MutationKind.updateItem:
          case MutationKind.toggleItem:
            final target = mutation.targetId;
            if (target == null || target.isEmpty) {
              return null;
            }
            await api.update(
              target,
              title: mutation.payload['title']?.toString(),
              category: mutation.payload['category']?.toString(),
              done: mutation.payload['done'] as bool?,
            );
            return null;
          case MutationKind.deleteItem:
            final target = mutation.targetId;
            if (target == null || target.isEmpty) {
              return null;
            }
            await api.delete(target);
            return null;
        }
      }, respectBackoff: respectBackoff);

      if (result.resolvedIds.isNotEmpty) {
        state = state.copyWith(
          items: state.items.map((it) {
            final realId = result.resolvedIds[it.id];
            return realId == null
                ? it
                : WorkspaceItem(
                    id: realId,
                    title: it.title,
                    category: it.category,
                    done: it.done,
                    createdAt: it.createdAt,
                  );
          }).toList(),
        );
      }

      syncNotifier.refreshCount();
      return result;
    } finally {
      syncNotifier.setSyncing(false);
    }
  }
}

final itemsProvider = NotifierProvider<ItemsNotifier, ItemsState>(
  ItemsNotifier.new,
);
