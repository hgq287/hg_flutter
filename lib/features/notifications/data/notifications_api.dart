import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/http/paginated_result.dart';
import 'package:hg_flutter/features/notifications/model/app_notification.dart';

final class NotificationsApi {
  const NotificationsApi(this._client);

  final ApiClient _client;

  Future<List<AppNotification>> list() async {
    final page = await listPage();
    return page.items;
  }

  Future<PaginatedResult<AppNotification>> listPage({
    String? cursor,
    int? limit,
  }) async {
    final params = <String, dynamic>{
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      'limit': ?limit,
    };
    final data = await _client.get(
      '/v1/notifications',
      queryParameters: params.isEmpty ? null : params,
    );
    final rawList =
        data['items'] as List<dynamic>? ??
        data['notifications'] as List<dynamic>? ??
        const <dynamic>[];
    final items = rawList
        .whereType<Map<String, dynamic>>()
        .map(AppNotification.fromJson)
        .toList();
    final nextCursor = data['nextCursor']?.toString();
    final hasMore = data['hasMore'] == true;
    final total = (data['total'] as num?)?.toInt() ?? items.length;
    final unreadCount = (data['unreadCount'] as num?)?.toInt();
    return PaginatedResult<AppNotification>(
      items: items,
      nextCursor: (nextCursor == null || nextCursor.isEmpty)
          ? null
          : nextCursor,
      hasMore: hasMore,
      total: total,
      unreadCount: unreadCount,
    );
  }

  Future<AppNotification> markRead(String id) async {
    final data = await _client.patch('/v1/notifications/$id/read');
    final raw = data['notification'];
    if (raw is Map<String, dynamic>) {
      return AppNotification.fromJson(raw);
    }
    return AppNotification.fromJson(data);
  }
}
