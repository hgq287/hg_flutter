import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/session/session.dart';

final class ProfileApi {
  const ProfileApi(this._client);

  final ApiClient _client;

  Future<AuthUser> getMe() async {
    final data = await _client.get('/v1/me');
    return AuthUser.fromJson(data);
  }

  Future<AuthUser> updateMe({
    required String displayName,
    required String bio,
  }) async {
    final data = await _client.patch(
      '/v1/me',
      data: <String, dynamic>{
        'displayName': displayName.trim(),
        'bio': bio.trim(),
      },
    );
    return AuthUser.fromJson(data);
  }
}
