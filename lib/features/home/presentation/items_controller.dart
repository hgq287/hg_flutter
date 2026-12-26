import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/features/home/model/item.dart';

enum ItemsFilter { all, open, done }

final class ItemsState {
  const ItemsState({
    this.items = const <WorkspaceItem>[],
    this.loading = false,
    this.error,
    this.search = '',
    this.filter = ItemsFilter.all,
  });

  final List<WorkspaceItem> items;
  final bool loading;
  final String? error;
  final String search;
  final ItemsFilter filter;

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
    String? error,
    bool clearError = false,
    String? search,
    ItemsFilter? filter,
  }) {
    return ItemsState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      search: search ?? this.search,
      filter: filter ?? this.filter,
    );
  }
}

class ItemsNotifier extends Notifier<ItemsState> {
  @override
  ItemsState build() => const ItemsState();

  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final list = await ref.read(itemsApiProvider).list();
      state = state.copyWith(items: list, loading: false, clearError: true);
    } on AppError catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  void setSearch(String value) {
    state = state.copyWith(search: value);
  }

  void setFilter(ItemsFilter filter) {
    state = state.copyWith(filter: filter);
  }

  Future<void> createItem({
    required String title,
    required String category,
  }) async {
    final created = await ref
        .read(itemsApiProvider)
        .create(title: title, category: category);
    state = state.copyWith(items: <WorkspaceItem>[created, ...state.items]);
  }

  Future<void> updateItem(
    String id, {
    String? title,
    String? category,
    bool? done,
  }) async {
    final updated = await ref
        .read(itemsApiProvider)
        .update(id, title: title, category: category, done: done);
    state = state.copyWith(
      items: state.items.map((it) => it.id == id ? updated : it).toList(),
    );
  }

  Future<WorkspaceItem?> deleteItem(String id) async {
    final index = state.items.indexWhere((it) => it.id == id);
    if (index < 0) {
      return null;
    }
    final removed = state.items[index];
    final remaining = List<WorkspaceItem>.from(state.items)..removeAt(index);
    state = state.copyWith(items: remaining);
    try {
      await ref.read(itemsApiProvider).delete(id);
      return removed;
    } catch (_) {
      final restored = List<WorkspaceItem>.from(state.items)
        ..insert(index.clamp(0, state.items.length), removed);
      state = state.copyWith(items: restored);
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
    state = state.copyWith(items: <WorkspaceItem>[finalItem, ...state.items]);
  }
}

final itemsProvider = NotifierProvider<ItemsNotifier, ItemsState>(
  ItemsNotifier.new,
);
