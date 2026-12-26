import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/features/notifications/model/app_notification.dart';

final class NotificationsApi {
  const NotificationsApi(this._client);

  final ApiClient _client;

  Future<List<AppNotification>> list() async {
    final data = await _client.get('/v1/notifications');
    final rawList =
        data['items'] as List<dynamic>? ??
        data['notifications'] as List<dynamic>? ??
        const <dynamic>[];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(AppNotification.fromJson)
        .toList();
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
