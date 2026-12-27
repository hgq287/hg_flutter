import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/offline/offline_mutation_queue.dart';
import 'package:hg_flutter/core/storage/storage.dart';
import 'package:hg_flutter/core/utils/debouncer.dart';
import 'package:hg_flutter/features/home/presentation/items_controller.dart';
import 'package:hg_flutter/features/notifications/presentation/notifications_controller.dart';

class _PaginatedFakeApi implements ApiClient {
  final List<Map<String, dynamic>> allItems =
      List<Map<String, dynamic>>.generate(
        15,
        (i) => <String, dynamic>{
          'id': 'item_${i + 1}',
          'title': 'Task #${i + 1}',
          'category': i.isEven ? 'Setup' : 'QA',
          'status': i % 3 == 0 ? 'done' : 'open',
          'createdAt': '2026-12-20T09:00:00.000Z',
        },
      );

  final List<Map<String, dynamic>> allNotifs =
      List<Map<String, dynamic>>.generate(
        12,
        (i) => <String, dynamic>{
          'id': 'notif_${i + 1}',
          'title': 'Notice #${i + 1}',
          'body': 'Body #${i + 1}',
          'read': i > 2,
          'createdAt': '2026-12-20T09:00:00.000Z',
        },
      );

  final Map<String, Map<String, dynamic>> createdByIdemKey =
      <String, Map<String, dynamic>>{};
  final List<String> seenIdemKeys = <String>[];
  bool failNextWithNetwork = false;
  Completer<void>? slowFirstSearch;
  int getCalls = 0;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    getCalls += 1;
    if (path == '/v1/items') {
      final q = (queryParameters?['q']?.toString() ?? '').toLowerCase();
      if (q == 'slow' && slowFirstSearch != null) {
        await slowFirstSearch!.future;
      }
      final status = queryParameters?['status']?.toString() ?? 'all';
      final filtered = allItems.where((it) {
        if (status == 'open' && it['status'] != 'open') return false;
        if (status == 'done' && it['status'] != 'done') return false;
        if (q.isNotEmpty &&
            !it['title'].toString().toLowerCase().contains(q) &&
            !it['category'].toString().toLowerCase().contains(q)) {
          return false;
        }
        return true;
      }).toList();

      final limit = (queryParameters?['limit'] as int?) ?? 10;
      final cursor = queryParameters?['cursor']?.toString();
      var start = 0;
      if (cursor != null) {
        final idx = filtered.indexWhere((e) => e['id'] == cursor);
        start = idx >= 0 ? idx + 1 : filtered.length;
      }
      final page = filtered.skip(start).take(limit).toList();
      final hasMore = start + page.length < filtered.length;
      return <String, dynamic>{
        'items': page,
        'nextCursor': hasMore && page.isNotEmpty ? page.last['id'] : null,
        'hasMore': hasMore,
        'total': filtered.length,
      };
    }

    if (path == '/v1/notifications') {
      final limit = (queryParameters?['limit'] as int?) ?? 10;
      final cursor = queryParameters?['cursor']?.toString();
      var start = 0;
      if (cursor != null) {
        final idx = allNotifs.indexWhere((e) => e['id'] == cursor);
        start = idx >= 0 ? idx + 1 : allNotifs.length;
      }
      final page = allNotifs.skip(start).take(limit).toList();
      final hasMore = start + page.length < allNotifs.length;
      return <String, dynamic>{
        'items': page,
        'nextCursor': hasMore && page.isNotEmpty ? page.last['id'] : null,
        'hasMore': hasMore,
        'total': allNotifs.length,
      };
    }

    return <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    if (failNextWithNetwork) {
      failNextWithNetwork = false;
      throw const AppError(
        code: AppErrorCode.network,
        message: 'Offline network failure',
      );
    }
    final idem = headers?['Idempotency-Key'];
    if (idem != null) {
      seenIdemKeys.add(idem);
      if (createdByIdemKey.containsKey(idem)) {
        return createdByIdemKey[idem]!;
      }
    }
    final created = <String, dynamic>{
      'id': 'srv_${allItems.length + 1}',
      'title': data?['title'] ?? '',
      'category': data?['category'] ?? 'General',
      'status': 'open',
      'createdAt': '2026-12-26T00:00:00.000Z',
    };
    allItems.insert(0, created);
    if (idem != null) {
      createdByIdemKey[idem] = created;
    }
    return created;
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    final id = path.split('/').last;
    final idx = allItems.indexWhere((e) => e['id'] == id);
    if (idx < 0) {
      throw const AppError(
        code: AppErrorCode.notFound,
        statusCode: 404,
        message: 'Item not found',
      );
    }
    final next = Map<String, dynamic>.from(allItems[idx]);
    if (data?['title'] != null) next['title'] = data!['title'];
    if (data?['category'] != null) next['category'] = data!['category'];
    if (data?['done'] != null) {
      next['status'] = (data!['done'] == true) ? 'done' : 'open';
    }
    allItems[idx] = next;
    return next;
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    final id = path.split('/').last;
    allItems.removeWhere((e) => e['id'] == id);
    return <String, dynamic>{'deleted': true, 'id': id};
  }
}

void main() {
  group('Debouncer & LatestRequestToken', () {
    test('Debouncer coalesces rapid triggers into one call', () async {
      final debouncer = Debouncer(duration: const Duration(milliseconds: 30));
      var calls = 0;
      debouncer.run(() => calls += 1);
      debouncer.run(() => calls += 1);
      debouncer.run(() => calls += 1);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(calls, 1);
      debouncer.dispose();
    });

    test('LatestRequestToken ignores stale tokens', () {
      final token = LatestRequestToken();
      final t1 = token.next();
      final t2 = token.next();
      expect(token.isCurrent(t1), isFalse);
      expect(token.isCurrent(t2), isTrue);
    });
  });

  group('OfflineMutationQueue', () {
    test(
      'persists across restarts and replays FIFO with tempId remapping',
      () async {
        final storage = InMemoryKeyValueStorage();
        final q1 = OfflineMutationQueue(storage);
        await q1.enqueue(
          kind: MutationKind.createItem,
          tempId: 'temp_1',
          idempotencyKey: 'idem_1',
          payload: <String, dynamic>{
            'title': 'Offline task',
            'category': 'Sync',
          },
        );
        await q1.enqueue(
          kind: MutationKind.toggleItem,
          targetId: 'temp_1',
          payload: <String, dynamic>{'done': true},
        );

        // Recreate queue from same storage to verify persistence
        final q2 = OfflineMutationQueue(storage);
        expect(q2.length, 2);

        final executed = <String>[];
        final res = await q2.replay((m) async {
          if (m.kind == MutationKind.createItem) {
            executed.add('create:${m.idempotencyKey}');
            return 'srv_100';
          }
          executed.add('toggle:${m.targetId}');
          return null;
        });

        expect(res.replayed, 2);
        expect(res.remaining, 0);
        expect(res.resolvedIds['temp_1'], 'srv_100');
        expect(executed, <String>['create:idem_1', 'toggle:srv_100']);
        expect(q2.isEmpty, isTrue);
      },
    );

    test(
      'applies exponential backoff on transient errors and dead-letters 4xx',
      () async {
        final storage = InMemoryKeyValueStorage();
        final deadLetters = <PendingMutation>[];
        final q = OfflineMutationQueue(
          storage,
          maxAttempts: 3,
          baseBackoff: const Duration(seconds: 2),
          maxBackoff: const Duration(seconds: 30),
          onDeadLetter: (m, _) => deadLetters.add(m),
        );

        expect(q.backoffForAttempt(1), const Duration(seconds: 2));
        expect(q.backoffForAttempt(2), const Duration(seconds: 4));
        expect(q.backoffForAttempt(3), const Duration(seconds: 8));

        // 4xx validation error is dead-lettered immediately
        await q.enqueue(
          kind: MutationKind.createItem,
          payload: <String, dynamic>{'title': ''},
        );
        // Followed by a mutation that hits a transient network error
        await q.enqueue(
          kind: MutationKind.deleteItem,
          targetId: 'item_9',
          payload: const <String, dynamic>{},
        );

        var now = DateTime.utc(2026, 12, 26, 12, 0, 0);
        final r1 = await q.replay((m) async {
          if (m.kind == MutationKind.createItem) {
            throw const AppError(
              code: AppErrorCode.validation,
              statusCode: 422,
              message: 'Title is required',
            );
          }
          throw const AppError(
            code: AppErrorCode.network,
            message: 'Still offline',
          );
        }, now: () => now);

        expect(r1.deadLettered.length, 1);
        expect(deadLetters.length, 1);
        expect(r1.remaining, 1);
        expect(q.pending.first.attempts, 1);

        // Immediate replay respects backoff window (does not retry yet)
        var callsDuringBackoff = 0;
        await q.replay(
          (_) async {
            callsDuringBackoff += 1;
            return null;
          },
          now: () => now.add(const Duration(seconds: 1)),
          respectBackoff: true,
        );
        expect(callsDuringBackoff, 0);

        // After backoff elapses, replay succeeds
        now = now.add(const Duration(seconds: 3));
        final r2 = await q.replay((_) async => null, now: () => now);
        expect(r2.replayed, 1);
        expect(q.isEmpty, isTrue);
      },
    );
  });

  group(
    'ItemsNotifier & NotificationsNotifier pagination and offline sync',
    () {
      test('paginates items and notifications with nextCursor', () async {
        final api = _PaginatedFakeApi();
        final container = ProviderContainer(
          overrides: [apiClientProvider.overrideWithValue(api)],
        );
        addTearDown(container.dispose);

        await container.read(itemsProvider.notifier).load();
        var itemsState = container.read(itemsProvider);
        expect(itemsState.items.length, 10);
        expect(itemsState.hasMore, isTrue);
        expect(itemsState.nextCursor, 'item_10');

        await container.read(itemsProvider.notifier).loadMore();
        itemsState = container.read(itemsProvider);
        expect(itemsState.items.length, 15);
        expect(itemsState.hasMore, isFalse);

        await container.read(notificationsProvider.notifier).load();
        var nState = container.read(notificationsProvider);
        expect(nState.items.length, 10);
        expect(nState.hasMore, isTrue);

        await container.read(notificationsProvider.notifier).loadMore();
        nState = container.read(notificationsProvider);
        expect(nState.items.length, 12);
        expect(nState.hasMore, isFalse);
      });

      test(
        'queues offline optimistic create + toggle and reconciles on flush',
        () async {
          final api = _PaginatedFakeApi();
          final container = ProviderContainer(
            overrides: [apiClientProvider.overrideWithValue(api)],
          );
          addTearDown(container.dispose);

          await container.read(itemsProvider.notifier).load();
          container.read(offlineSyncProvider.notifier).setOffline(true);

          await container
              .read(itemsProvider.notifier)
              .createItem(title: 'Queued offline item', category: 'Sync');
          final tempItem = container.read(itemsProvider).items.first;
          expect(tempItem.id.startsWith('temp_'), isTrue);
          expect(container.read(offlineSyncProvider).pendingCount, 1);

          await container
              .read(itemsProvider.notifier)
              .updateItem(tempItem.id, done: true);
          expect(container.read(offlineSyncProvider).pendingCount, 2);

          // Go back online and flush queue
          container.read(offlineSyncProvider.notifier).setOffline(false);
          final res = await container
              .read(itemsProvider.notifier)
              .flushOfflineQueue();
          expect(res.replayed, 2);
          expect(res.remaining, 0);
          expect(api.seenIdemKeys.length, 1);
          final reconciled = container.read(itemsProvider).items.first;
          expect(reconciled.id.startsWith('srv_'), isTrue);
          expect(reconciled.done, isTrue);
        },
      );
    },
  );
}
