import 'dart:convert';
import 'dart:math';

import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/core/storage/storage.dart';

enum MutationKind { createItem, updateItem, toggleItem, deleteItem }

final class PendingMutation {
  const PendingMutation({
    required this.id,
    required this.kind,
    required this.idempotencyKey,
    required this.payload,
    required this.createdAtIso,
    this.tempId,
    this.targetId,
    this.attempts = 0,
    this.nextAttemptAtMs = 0,
    this.lastError,
  });

  final String id;
  final MutationKind kind;
  final String idempotencyKey;
  final Map<String, dynamic> payload;
  final String createdAtIso;
  final String? tempId;
  final String? targetId;
  final int attempts;
  final int nextAttemptAtMs;
  final String? lastError;

  PendingMutation copyWith({
    String? targetId,
    int? attempts,
    int? nextAttemptAtMs,
    String? lastError,
    bool clearError = false,
  }) {
    return PendingMutation(
      id: id,
      kind: kind,
      idempotencyKey: idempotencyKey,
      payload: payload,
      createdAtIso: createdAtIso,
      tempId: tempId,
      targetId: targetId ?? this.targetId,
      attempts: attempts ?? this.attempts,
      nextAttemptAtMs: nextAttemptAtMs ?? this.nextAttemptAtMs,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'kind': kind.name,
    'idempotencyKey': idempotencyKey,
    'payload': payload,
    'createdAtIso': createdAtIso,
    'tempId': tempId,
    'targetId': targetId,
    'attempts': attempts,
    'nextAttemptAtMs': nextAttemptAtMs,
    'lastError': lastError,
  };

  factory PendingMutation.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind']?.toString() ?? 'createItem';
    final kind = MutationKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => MutationKind.createItem,
    );
    return PendingMutation(
      id: json['id']?.toString() ?? '',
      kind: kind,
      idempotencyKey: json['idempotencyKey']?.toString() ?? '',
      payload: (json['payload'] is Map)
          ? Map<String, dynamic>.from(json['payload'] as Map)
          : <String, dynamic>{},
      createdAtIso:
          json['createdAtIso']?.toString() ?? DateTime.now().toIso8601String(),
      tempId: json['tempId']?.toString(),
      targetId: json['targetId']?.toString(),
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      nextAttemptAtMs: (json['nextAttemptAtMs'] as num?)?.toInt() ?? 0,
      lastError: json['lastError']?.toString(),
    );
  }
}

final class MutationReplayResult {
  const MutationReplayResult({
    required this.replayed,
    required this.deadLettered,
    required this.remaining,
    required this.resolvedIds,
  });

  final int replayed;
  final List<PendingMutation> deadLettered;
  final int remaining;
  final Map<String, String> resolvedIds;
}

/// Executes a single queued mutation against the remote API.
/// For [MutationKind.createItem], returns the server-assigned record id.
typedef MutationExecutor = Future<String?> Function(PendingMutation mutation);

/// Persistent FIFO offline mutation queue with idempotency keys,
/// tempId -> serverId remapping, exponential backoff, and 4xx dead-lettering.
final class OfflineMutationQueue {
  OfflineMutationQueue(
    this._storage, {
    this.storageKey = 'offline.mutation_queue.v1',
    this.maxAttempts = 5,
    this.baseBackoff = const Duration(seconds: 2),
    this.maxBackoff = const Duration(seconds: 60),
    this.onDeadLetter,
  }) {
    _hydrate();
  }

  final KeyValueStorage _storage;
  final String storageKey;
  final int maxAttempts;
  final Duration baseBackoff;
  final Duration maxBackoff;
  final void Function(PendingMutation mutation, AppError error)? onDeadLetter;

  final List<PendingMutation> _queue = <PendingMutation>[];
  int _counter = 0;

  List<PendingMutation> get pending =>
      List<PendingMutation>.unmodifiable(_queue);
  int get length => _queue.length;
  bool get isEmpty => _queue.isEmpty;

  void _hydrate() {
    final raw = _storage.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _queue
          ..clear()
          ..addAll(
            decoded.whereType<Map<Object?, Object?>>().map(
              (m) => PendingMutation.fromJson(Map<String, dynamic>.from(m)),
            ),
          );
      }
    } catch (_) {
      // Corrupt persisted queue is discarded safely.
    }
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(_queue.map((m) => m.toJson()).toList());
    await _storage.setString(storageKey, encoded);
  }

  String _nextKey(String prefix) {
    _counter += 1;
    final ts = DateTime.now().microsecondsSinceEpoch;
    return '${prefix}_${ts}_$_counter';
  }

  Future<PendingMutation> enqueue({
    required MutationKind kind,
    required Map<String, dynamic> payload,
    String? tempId,
    String? targetId,
    String? idempotencyKey,
  }) async {
    final mutation = PendingMutation(
      id: _nextKey('mut'),
      kind: kind,
      idempotencyKey: idempotencyKey ?? _nextKey('idem'),
      payload: Map<String, dynamic>.from(payload),
      createdAtIso: DateTime.now().toIso8601String(),
      tempId: tempId,
      targetId: targetId,
    );
    _queue.add(mutation);
    await _persist();
    return mutation;
  }

  Future<void> clear() async {
    _queue.clear();
    await _persist();
  }

  Duration backoffForAttempt(int attempt) {
    final exponent = max(0, attempt - 1);
    final rawMs = baseBackoff.inMilliseconds * (1 << min(exponent, 10));
    final clampedMs = min(rawMs, maxBackoff.inMilliseconds);
    return Duration(milliseconds: clampedMs);
  }

  bool _isPermanentClientError(AppError error) {
    return switch (error.code) {
      AppErrorCode.validation ||
      AppErrorCode.forbidden ||
      AppErrorCode.notFound ||
      AppErrorCode.locked => true,
      _ => false,
    };
  }

  /// Replays queued mutations in FIFO order.
  ///
  /// - If [respectBackoff] is true, stops when the head item's backoff window
  ///   has not elapsed yet. Set false for explicit manual flushes.
  Future<MutationReplayResult> replay(
    MutationExecutor executor, {
    DateTime Function()? now,
    bool respectBackoff = true,
  }) async {
    final clock = now ?? DateTime.now;
    var replayed = 0;
    final deadLettered = <PendingMutation>[];
    final resolvedIds = <String, String>{};

    while (_queue.isNotEmpty) {
      var head = _queue.first;
      final nowMs = clock().millisecondsSinceEpoch;
      if (respectBackoff && head.nextAttemptAtMs > nowMs) {
        break;
      }

      // Remap targetId if an earlier createItem resolved a tempId in this batch.
      if (head.targetId != null && resolvedIds.containsKey(head.targetId)) {
        head = head.copyWith(targetId: resolvedIds[head.targetId]);
        _queue[0] = head;
      }

      try {
        final serverId = await executor(head);
        _queue.removeAt(0);
        replayed += 1;

        if (head.kind == MutationKind.createItem &&
            head.tempId != null &&
            serverId != null &&
            serverId.isNotEmpty) {
          resolvedIds[head.tempId!] = serverId;
          for (var i = 0; i < _queue.length; i++) {
            if (_queue[i].targetId == head.tempId) {
              _queue[i] = _queue[i].copyWith(targetId: serverId);
            }
          }
        }
        await _persist();
      } on AppError catch (e) {
        if (_isPermanentClientError(e)) {
          _queue.removeAt(0);
          final dropped = head.copyWith(
            attempts: head.attempts + 1,
            lastError: e.message,
          );
          deadLettered.add(dropped);
          onDeadLetter?.call(dropped, e);
          await _persist();
          continue;
        }

        final nextAttempts = head.attempts + 1;
        if (nextAttempts >= maxAttempts) {
          _queue.removeAt(0);
          final dropped = head.copyWith(
            attempts: nextAttempts,
            lastError: e.message,
          );
          deadLettered.add(dropped);
          onDeadLetter?.call(dropped, e);
          await _persist();
          continue;
        }

        final delay = backoffForAttempt(nextAttempts);
        _queue[0] = head.copyWith(
          attempts: nextAttempts,
          nextAttemptAtMs: nowMs + delay.inMilliseconds,
          lastError: e.message,
        );
        await _persist();
        break;
      } catch (e) {
        final appErr = AppError(
          code: AppErrorCode.unknown,
          message: e.toString(),
          cause: e,
        );
        final nextAttempts = head.attempts + 1;
        if (nextAttempts >= maxAttempts) {
          _queue.removeAt(0);
          final dropped = head.copyWith(
            attempts: nextAttempts,
            lastError: appErr.message,
          );
          deadLettered.add(dropped);
          onDeadLetter?.call(dropped, appErr);
          await _persist();
          continue;
        }
        final delay = backoffForAttempt(nextAttempts);
        _queue[0] = head.copyWith(
          attempts: nextAttempts,
          nextAttemptAtMs: nowMs + delay.inMilliseconds,
          lastError: appErr.message,
        );
        await _persist();
        break;
      }
    }

    return MutationReplayResult(
      replayed: replayed,
      deadLettered: deadLettered,
      remaining: _queue.length,
      resolvedIds: resolvedIds,
    );
  }
}
