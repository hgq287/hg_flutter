import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/features/notifications/model/app_notification.dart';

final class NotificationsState {
  const NotificationsState({
    this.items = const <AppNotification>[],
    this.loading = false,
    this.loadingMore = false,
    this.error,
    this.nextCursor,
    this.hasMore = false,
    this.total = 0,
  });

  final List<AppNotification> items;
  final bool loading;
  final bool loadingMore;
  final String? error;
  final String? nextCursor;
  final bool hasMore;
  final int total;

  int get unreadCount => items.where((n) => !n.read).length;

  NotificationsState copyWith({
    List<AppNotification>? items,
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    int? total,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: clearError ? null : (error ?? this.error),
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
    );
  }
}

class NotificationsNotifier extends Notifier<NotificationsState> {
  static const int pageSize = 10;

  @override
  NotificationsState build() => const NotificationsState();

  Future<void> load() async {
    state = state.copyWith(
      loading: true,
      loadingMore: false,
      clearError: true,
      clearNextCursor: true,
    );
    try {
      final page = await ref
          .read(notificationsApiProvider)
          .listPage(limit: pageSize);
      state = state.copyWith(
        items: page.items,
        nextCursor: page.nextCursor,
        hasMore: page.hasMore,
        total: page.total,
        loading: false,
        clearError: true,
      );
    } on AppError catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    } catch (e) {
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
    state = state.copyWith(loadingMore: true, clearError: true);
    try {
      final page = await ref
          .read(notificationsApiProvider)
          .listPage(cursor: state.nextCursor, limit: pageSize);
      final existingIds = state.items.map((e) => e.id).toSet();
      final merged = <AppNotification>[
        ...state.items,
        ...page.items.where((n) => !existingIds.contains(n.id)),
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
      state = state.copyWith(loadingMore: false, error: e.message);
    } catch (e) {
      state = state.copyWith(loadingMore: false, error: e.toString());
    }
  }

  Future<void> markRead(String id) async {
    final target = state.items.where((n) => n.id == id);
    if (target.isEmpty || target.first.read) {
      return;
    }
    state = state.copyWith(
      items: state.items
          .map((n) => n.id == id ? n.copyWith(read: true) : n)
          .toList(),
    );
    try {
      await ref.read(notificationsApiProvider).markRead(id);
    } catch (_) {
      // Keep optimistic state or reload on next pull
    }
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, NotificationsState>(
      NotificationsNotifier.new,
    );
