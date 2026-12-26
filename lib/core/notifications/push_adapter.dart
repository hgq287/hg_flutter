import 'dart:async';

import 'package:hg_flutter/core/http/api_client.dart';

enum PushPermissionStatus { notDetermined, granted, denied }

final class PushMessage {
  const PushMessage({required this.title, required this.body, this.deepLink});

  final String title;
  final String body;
  final String? deepLink;
}

abstract interface class PushNotificationAdapter {
  Future<PushPermissionStatus> getPermissionStatus();
  Future<PushPermissionStatus> requestPermission();
  Future<String?> getToken();
  Stream<PushMessage> get onMessageTap;
  void simulateMessageTap(PushMessage message);
  void dispose();
}

final class MockPushNotificationAdapter implements PushNotificationAdapter {
  PushPermissionStatus _status = PushPermissionStatus.notDetermined;
  String? _token;
  final StreamController<PushMessage> _tapController =
      StreamController<PushMessage>.broadcast();

  @override
  Future<PushPermissionStatus> getPermissionStatus() async => _status;

  @override
  Future<PushPermissionStatus> requestPermission() async {
    _status = PushPermissionStatus.granted;
    _token ??= 'mock-push-token-hg-flutter';
    return _status;
  }

  @override
  Future<String?> getToken() async => _token;

  @override
  Stream<PushMessage> get onMessageTap => _tapController.stream;

  @override
  void simulateMessageTap(PushMessage message) {
    if (!_tapController.isClosed) {
      _tapController.add(message);
    }
  }

  @override
  void dispose() {
    unawaited(_tapController.close());
  }
}

final class PushRegistrationService {
  const PushRegistrationService({
    required this._adapter,
    required this._apiClient,
    this.platform = 'ios',
  });

  final PushNotificationAdapter _adapter;
  final ApiClient _apiClient;
  final String platform;

  Future<String?> enableAndRegister() async {
    final status = await _adapter.requestPermission();
    if (status != PushPermissionStatus.granted) {
      return null;
    }
    final token = await _adapter.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }
    await _apiClient.post(
      '/v1/devices',
      data: <String, dynamic>{'token': token, 'platform': platform},
    );
    return token;
  }

  Future<void> unregister() async {
    final token = await _adapter.getToken();
    if (token == null || token.isEmpty) {
      return;
    }
    await _apiClient.delete('/v1/devices/$token');
  }
}
