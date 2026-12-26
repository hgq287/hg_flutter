import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/http/token_store.dart';
import 'package:hg_flutter/core/session/session.dart';
import 'package:hg_flutter/core/settings/settings_repository.dart';
import 'package:hg_flutter/core/telemetry/telemetry.dart';

final class AuthService {
  const AuthService({
    required this._apiClient,
    required this._tokenStore,
    required this._settings,
    required this._telemetry,
  });

  final ApiClient _apiClient;
  final TokenStore _tokenStore;
  final SettingsRepository _settings;
  final DefaultTelemetryService _telemetry;

  Future<AuthUser?> restoreSession() async {
    final tokens = await _tokenStore.read();
    if (tokens == null) {
      return null;
    }
    try {
      final me = await _apiClient.get('/v1/me');
      final user = AuthUser.fromJson(me);
      _telemetry.setUserId(user.id);
      return user;
    } catch (_) {
      await _tokenStore.clear();
      _telemetry.setUserId(null);
      return null;
    }
  }

  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/v1/auth/login',
      data: <String, dynamic>{'email': email.trim(), 'password': password},
      requiresAuth: false,
    );
    return _persistAuthResponse(data, email.trim());
  }

  Future<AuthUser> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/v1/auth/register',
      data: <String, dynamic>{
        'displayName': displayName.trim(),
        'email': email.trim(),
        'password': password,
      },
      requiresAuth: false,
    );
    return _persistAuthResponse(data, email.trim());
  }

  Future<void> forgotPassword(String email) async {
    await _apiClient.post(
      '/v1/auth/forgot-password',
      data: <String, dynamic>{'email': email.trim()},
      requiresAuth: false,
    );
    _telemetry.trackEvent('auth_forgot_password');
  }

  Future<void> signOut() async {
    final tokens = await _tokenStore.read();
    if (tokens != null) {
      try {
        await _apiClient.post(
          '/v1/auth/logout',
          data: <String, dynamic>{'refreshToken': tokens.refreshToken},
        );
      } catch (_) {
        // Best-effort server logout
      }
    }
    await _tokenStore.clear();
    _telemetry.setUserId(null);
    _telemetry.trackEvent('auth_sign_out');
  }

  Future<void> deleteAccount() async {
    await _apiClient.delete('/v1/me');
    await _tokenStore.clear();
    _telemetry.setUserId(null);
    _telemetry.trackEvent('auth_delete_account');
  }

  Future<AuthUser> _persistAuthResponse(
    Map<String, dynamic> data,
    String email,
  ) async {
    final access = data['accessToken']?.toString() ?? '';
    final refresh = data['refreshToken']?.toString() ?? '';
    if (access.isNotEmpty && refresh.isNotEmpty) {
      await _tokenStore.save(
        TokenPair(accessToken: access, refreshToken: refresh),
      );
    }
    await _settings.setLastEmail(email);

    final rawUser = data['user'];
    final user = rawUser is Map<String, dynamic>
        ? AuthUser.fromJson(rawUser)
        : AuthUser.fromJson(await _apiClient.get('/v1/me'));

    _telemetry.setUserId(user.id);
    _telemetry.trackEvent(
      'auth_sign_in',
      properties: <String, Object?>{'userId': user.id},
    );
    return user;
  }
}
