import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/features/home/model/item.dart';

final class ItemsApi {
  const ItemsApi(this._client);

  final ApiClient _client;

  Future<List<WorkspaceItem>> list() async {
    final data = await _client.get('/v1/items');
    final rawList = data['items'] as List<dynamic>? ?? const <dynamic>[];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(WorkspaceItem.fromJson)
        .toList();
  }

  Future<WorkspaceItem> create({
    required String title,
    required String category,
  }) async {
    final data = await _client.post(
      '/v1/items',
      data: <String, dynamic>{
        'title': title.trim(),
        'category': category.trim().isEmpty ? 'General' : category.trim(),
      },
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
