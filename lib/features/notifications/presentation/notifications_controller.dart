import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/features/notifications/model/app_notification.dart';

final class NotificationsState {
  const NotificationsState({
    this.items = const <AppNotification>[],
    this.loading = false,
    this.error,
  });

  final List<AppNotification> items;
  final bool loading;
  final String? error;

  int get unreadCount => items.where((n) => !n.read).length;

  NotificationsState copyWith({
    List<AppNotification>? items,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class NotificationsNotifier extends Notifier<NotificationsState> {
  @override
  NotificationsState build() => const NotificationsState();

  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final list = await ref.read(notificationsApiProvider).list();
      state = state.copyWith(items: list, loading: false, clearError: true);
    } on AppError catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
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
