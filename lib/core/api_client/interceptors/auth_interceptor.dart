import 'dart:async';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/features/auth/data/datasources/auth_local_datasource.dart';

@lazySingleton
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._localDataSource);

  static const _protected = 'authenticatedRequest';
  static const _retried = 'retriedAfterRefresh';
  final AuthLocalDataSource _localDataSource;
  late final Dio _client;
  Completer<String?>? _refresh;
  ({String previous, String current})? _rotation;
  final _sessionInvalidated = StreamController<void>.broadcast();

  Stream<void> get sessionInvalidated => _sessionInvalidated.stream;

  void attach(Dio client) {
    _client = client;
    client.interceptors.add(this);
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final requiresToken =
        options.headers.remove('requiresToken') as bool? ??
        options.extra[_protected] as bool? ??
        true;
    options.extra[_protected] = requiresToken;
    if (!requiresToken) {
      options.headers.remove('Authorization');
      handler.next(options);
      return;
    }

    try {
      final access = await _localDataSource.getAccessToken();
      if (options.extra[_retried] == true &&
          options.headers['Authorization'] != 'Bearer $access') {
        handler.reject(DioException(requestOptions: options));
        return;
      }
      if (access != null && access.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $access';
      } else {
        options.headers.remove('Authorization');
      }
      handler.next(options);
    } on Exception {
      handler.reject(
        DioException(requestOptions: options, type: DioExceptionType.unknown),
      );
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        request.extra[_protected] != true ||
        request.extra[_retried] == true) {
      handler.next(err);
      return;
    }

    try {
      final access = await _localDataSource.getAccessToken();
      final sent = request.headers['Authorization'];
      final rotation = _rotation;
      final String? token;
      if (sent == (access == null ? null : 'Bearer $access')) {
        token = await _refreshAccess(access);
      } else {
        token =
            rotation?.current == access &&
                sent == 'Bearer ${rotation?.previous}'
            ? access
            : null;
      }
      // The mobile architecture prohibits automatically replaying writes.
      if (token == null || !const {'GET', 'HEAD'}.contains(request.method)) {
        handler.next(err);
        return;
      }
      final retry = request.copyWith(
        headers: {...request.headers, 'Authorization': 'Bearer $token'},
        extra: {...request.extra, _retried: true},
      );
      handler.resolve(await _client.fetch<dynamic>(retry));
    } on DioException catch (retryError) {
      handler.next(retryError);
    } on Exception {
      handler.next(err);
    }
  }

  Future<String?> _refreshAccess(String? previousAccess) async {
    final inFlight = _refresh;
    if (inFlight != null) return inFlight.future;

    final completer = _refresh = Completer<String?>();
    String? access;
    String? previous;
    try {
      previous = await _localDataSource.getRefreshToken();
      if (previous == null || previous.isEmpty) return null;

      final result = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.authTokenRefresh,
        data: {'refresh': previous},
        options: Options(headers: {'requiresToken': false}),
      );
      final nextAccess = result.data?['access'];
      final nextRefresh = result.data?['refresh'];
      if (nextAccess is! String ||
          nextAccess.isEmpty ||
          nextRefresh is! String ||
          nextRefresh.isEmpty ||
          await _localDataSource.getRefreshToken() != previous) {
        return null;
      }
      await _localDataSource.saveTokens(
        access: nextAccess,
        refresh: nextRefresh,
      );
      access = nextAccess;
      if (previousAccess != null) {
        _rotation = (previous: previousAccess, current: nextAccess);
      }
    } on DioException catch (error) {
      if (previous != null &&
          const {400, 401}.contains(error.response?.statusCode) &&
          await _localDataSource.getRefreshToken() == previous) {
        await _localDataSource.clearAuthData();
        _rotation = null;
        _sessionInvalidated.add(null);
      }
    } on Exception {
      // Preserve the stored session on a transient or malformed response.
    } finally {
      _refresh = null;
      completer.complete(access);
    }
    return access;
  }
}
