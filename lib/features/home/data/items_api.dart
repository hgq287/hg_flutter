import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/http/paginated_result.dart';
import 'package:hg_flutter/features/home/model/item.dart';

final class ItemsApi {
  const ItemsApi(this._client);

  final ApiClient _client;

  Future<List<WorkspaceItem>> list() async {
    final page = await listPage();
    return page.items;
  }

  Future<PaginatedResult<WorkspaceItem>> listPage({
    String? cursor,
    int? limit,
    String? query,
    String? status,
  }) async {
    final params = <String, dynamic>{
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      'limit': ?limit,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (status != null && status.isNotEmpty && status != 'all')
        'status': status,
    };
    final data = await _client.get(
      '/v1/items',
      queryParameters: params.isEmpty ? null : params,
    );
    final rawList = data['items'] as List<dynamic>? ?? const <dynamic>[];
    final items = rawList
        .whereType<Map<String, dynamic>>()
        .map(WorkspaceItem.fromJson)
        .toList();
    final nextCursor = data['nextCursor']?.toString();
    final hasMore = data['hasMore'] == true;
    final total = (data['total'] as num?)?.toInt() ?? items.length;
    return PaginatedResult<WorkspaceItem>(
      items: items,
      nextCursor: (nextCursor == null || nextCursor.isEmpty)
          ? null
          : nextCursor,
      hasMore: hasMore,
      total: total,
    );
  }

  Future<WorkspaceItem> create({
    required String title,
    required String category,
    String? idempotencyKey,
  }) async {
    final data = await _client.post(
      '/v1/items',
      data: <String, dynamic>{
        'title': title.trim(),
        'category': category.trim().isEmpty ? 'General' : category.trim(),
      },
      headers: (idempotencyKey != null && idempotencyKey.isNotEmpty)
          ? <String, String>{'Idempotency-Key': idempotencyKey}
          : null,
    );
    final rawItem = data['item'];
    if (rawItem is Map<String, dynamic>) {
      return WorkspaceItem.fromJson(rawItem);
    }
    return WorkspaceItem.fromJson(data);
  }

  Future<WorkspaceItem> update(
    String id, {
    String? title,
    String? category,
    bool? done,
  }) async {
    final payload = <String, dynamic>{
      if (title != null) 'title': title.trim(),
      if (category != null) 'category': category.trim(),
      'done': ?done,
      if (done != null) 'status': done ? 'done' : 'open',
    };
    final data = await _client.patch('/v1/items/$id', data: payload);
    final rawItem = data['item'];
    if (rawItem is Map<String, dynamic>) {
      return WorkspaceItem.fromJson(rawItem);
    }
    return WorkspaceItem.fromJson(data);
  }

  Future<void> delete(String id) async {
    await _client.delete('/v1/items/$id');
  }
}
