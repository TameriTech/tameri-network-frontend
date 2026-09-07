import 'dart:async';

import 'package:dio/dio.dart';

import '../storage/secure_storage.dart';
import '../utils/app_logger.dart';
import 'api_constants.dart';
import '../services/websocket_service.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;

  /// Single-flight guard: while one token refresh is running, every other
  /// request that hits 401 waits on this instead of firing its own
  /// `/auth/refresh` (which, with refresh-token rotation, would invalidate the
  /// token the others are using and log everyone out).
  Completer<void>? _refreshLock;

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await SecureStorage.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          AppLog.d('[API REQ] ${options.method} ${options.uri.path}');
          handler.next(options);
        },
        onResponse: (response, handler) {
          AppLog.d('[API RES] ${response.statusCode} ${response.requestOptions.path}');
          handler.next(response);
        },
        onError: (DioException e, handler) async {
          final status = e.response?.statusCode;
          AppLog.w('[API ERR] $status ${e.requestOptions.path}');

          final path = e.requestOptions.path;
          final isAuthCall =
              path.contains('/auth/refresh') || path.contains('/auth/login');
          final alreadyRetried = e.requestOptions.extra['__retried__'] == true;

          if (status != 401 || isAuthCall || alreadyRetried) {
            return handler.next(e);
          }

          try {
            await _ensureRefreshed();
          } catch (_) {
            await _forceLogout();
            return handler.next(e);
          }

          // Refresh succeeded - replay the original request exactly once.
          try {
            final newToken = await SecureStorage.getToken();
            final opts = e.requestOptions
              ..headers['Authorization'] = 'Bearer $newToken'
              ..extra['__retried__'] = true;
            // A FormData body is single-use; rebuild it for the retry.
            if (opts.data is FormData) {
              opts.data = (opts.data as FormData).clone();
            }
            final retryResponse = await dio.fetch(opts);
            return handler.resolve(retryResponse);
          } catch (retryErr) {
            return handler.next(retryErr is DioException ? retryErr : e);
          }
        },
      ),
    );
  }

  /// Refresh the access token once, coalescing concurrent callers.
  Future<void> _ensureRefreshed() {
    final existing = _refreshLock;
    if (existing != null) return existing.future;

    final lock = Completer<void>();
    _refreshLock = lock;

    _doRefresh()
        .then((_) => lock.complete())
        .catchError((Object err) => lock.completeError(err))
        .whenComplete(() => _refreshLock = null);

    return lock.future;
  }

  Future<void> _doRefresh() async {
    final refreshToken = await SecureStorage.getRefreshToken();
    if (refreshToken == null) {
      throw StateError('no refresh token stored');
    }

    // Bare Dio instance so this call bypasses the interceptor.
    final bare = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
    final res = await bare.post(
      '/auth/refresh',
      data: {'refresh_token': refreshToken},
    );

    final newAccess = res.data['access_token'];
    final newRefresh = res.data['refresh_token'];
    if (newAccess == null) {
      throw StateError('refresh response missing access_token');
    }

    await SecureStorage.saveToken(newAccess);
    if (newRefresh != null) {
      await SecureStorage.saveRefreshToken(newRefresh);
    }
    AppLog.d('[API] access token refreshed');
  }

  Future<void> _forceLogout() async {
    AppLog.w('[API] token refresh failed - signing out');
    WebSocketService().disconnect();
    await SecureStorage.clearAll();
  }
}
