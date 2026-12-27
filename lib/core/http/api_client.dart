import 'dart:async';

import 'package:dio/dio.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/core/http/refresh_coordinator.dart';
import 'package:hg_flutter/core/http/token_store.dart';

abstract interface class ApiClient {
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  });

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  });

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  });

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, String>? headers,
    bool requiresAuth = true,
  });
}

final class DioApiClient implements ApiClient {
  DioApiClient({
    required String baseUrl,
    required this._tokenStore,
    Future<void> Function()? onSessionExpired,
    Dio? dio,
    this._maxGetRetries = 2,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl,
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 15),
               sendTimeout: const Duration(seconds: 15),
               headers: const <String, Object>{
                 'Accept': 'application/json',
                 'Content-Type': 'application/json',
               },
             ),
           ) {
    _refreshCoordinator = RefreshCoordinator(
      tokenStore: _tokenStore,
      onSessionExpired: onSessionExpired,
      onRefresh: _performRefresh,
    );
  }

  final Dio _dio;
  final TokenStore _tokenStore;
  final int _maxGetRetries;
  late final RefreshCoordinator _refreshCoordinator;

  Future<TokenPair?> _performRefresh(String refreshToken) async {
    final response = await _dio.post<Object?>(
      '/v1/auth/refresh',
      data: <String, Object?>{'refreshToken': refreshToken},
    );
    final body = _unwrapData(response.data);
    final access = body['accessToken']?.toString();
    final refresh = body['refreshToken']?.toString();
    if (access == null ||
        access.isEmpty ||
        refresh == null ||
        refresh.isEmpty) {
      return null;
    }
    return TokenPair(accessToken: access, refreshToken: refresh);
  }

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) {
    return _requestWithRetry(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      requiresAuth: requiresAuth,
      retryable: true,
    );
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) {
    return _requestWithRetry(
      method: 'POST',
      path: path,
      data: data,
      extraHeaders: headers,
      requiresAuth: requiresAuth,
      retryable: false,
    );
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) {
    return _requestWithRetry(
      method: 'PATCH',
      path: path,
      data: data,
      extraHeaders: headers,
      requiresAuth: requiresAuth,
      retryable: false,
    );
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) {
    return _requestWithRetry(
      method: 'DELETE',
      path: path,
      extraHeaders: headers,
      requiresAuth: requiresAuth,
      retryable: false,
    );
  }

  Future<Map<String, dynamic>> _requestWithRetry({
    required String method,
    required String path,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? data,
    Map<String, String>? extraHeaders,
    required bool requiresAuth,
    required bool retryable,
  }) async {
    var attempt = 0;
    var refreshed = false;

    while (true) {
      try {
        final headers = <String, Object?>{...?extraHeaders};
        if (requiresAuth) {
          final tokens = await _tokenStore.read();
          if (tokens != null) {
            headers['Authorization'] = 'Bearer ${tokens.accessToken}';
          }
        }
        final response = await _dio.request<Object?>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: Options(method: method, headers: headers),
        );
        return _unwrapData(response.data);
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status == 401 && requiresAuth && !refreshed) {
          refreshed = true;
          final nextTokens = await _refreshCoordinator.refresh();
          if (nextTokens != null) {
            continue;
          }
        }

        final appError = _mapDioError(e);
        if (retryable && appError.isRetryable && attempt < _maxGetRetries) {
          attempt += 1;
          final waitMs = appError.retryAfterSeconds != null
              ? appError.retryAfterSeconds! * 1000
              : 250 * attempt;
          await Future<void>.delayed(Duration(milliseconds: waitMs));
          continue;
        }
        throw appError;
      } catch (e) {
        if (e is AppError) {
          rethrow;
        }
        throw AppError(
          code: AppErrorCode.unknown,
          message: e.toString(),
          cause: e,
        );
      }
    }
  }

  Map<String, dynamic> _unwrapData(Object? raw) {
    if (raw is Map<String, dynamic>) {
      if (raw.containsKey('data') && raw['data'] is Map<String, dynamic>) {
        return raw['data'] as Map<String, dynamic>;
      }
      return raw;
    }
    if (raw is Map) {
      final mapped = Map<String, dynamic>.from(raw);
      if (mapped['data'] is Map) {
        return Map<String, dynamic>.from(mapped['data'] as Map);
      }
      return mapped;
    }
    return <String, dynamic>{};
  }

  AppError _mapDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return AppError(
        code: AppErrorCode.timeout,
        message: 'The request timed out. Please try again.',
        cause: e,
      );
    }

    if (e.type == DioExceptionType.connectionError) {
      return AppError(
        code: AppErrorCode.network,
        message: 'Could not reach the server. Check your connection.',
        cause: e,
      );
    }

    final status = e.response?.statusCode;
    final body = e.response?.data;
    String? serverMessage;
    if (body is Map) {
      final errObj = body['error'];
      if (errObj is Map && errObj['message'] != null) {
        serverMessage = errObj['message'].toString();
      } else if (body['message'] != null) {
        serverMessage = body['message'].toString();
      }
    }

    final retryAfterHeader = e.response?.headers.value('retry-after');
    final retryAfter = retryAfterHeader != null
        ? int.tryParse(retryAfterHeader)
        : null;

    final code = switch (status) {
      400 || 422 => AppErrorCode.validation,
      401 => AppErrorCode.unauthorized,
      403 => AppErrorCode.forbidden,
      404 => AppErrorCode.notFound,
      423 => AppErrorCode.locked,
      429 => AppErrorCode.rateLimited,
      final s when s != null && s >= 500 => AppErrorCode.server,
      _ => AppErrorCode.unknown,
    };

    return AppError(
      code: code,
      statusCode: status,
      retryAfterSeconds: retryAfter,
      message: serverMessage ?? e.message ?? 'Unexpected network error',
      cause: e,
    );
  }
}
