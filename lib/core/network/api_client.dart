import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../storage/secure_storage.dart';
import 'api_constants.dart';
import '../services/websocket_service.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late Dio dio;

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

    // Add interceptors
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Automatically inject the JWT token if available
        final token = await SecureStorage.getToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        
        if (kDebugMode) {
          print('🚀 [API REQ] ${options.method} ${options.uri}');
          if (options.data != null) print('Data: ${options.data}');
        }
        
        return handler.next(options);
      },
      onResponse: (response, handler) {
        if (kDebugMode) {
          print('✅ [API RES] ${response.statusCode} ${response.requestOptions.path}');
        }
        return handler.next(response);
      },
      onError: (DioException e, handler) async {
        if (kDebugMode) {
          print('❌ [API ERR] ${e.response?.statusCode} ${e.requestOptions.path}');
          print('Error Data: ${e.response?.data}');
        }

        // Handle 401 Unauthorized globally (Token expired)
        if (e.response?.statusCode == 401) {
          // If the failed request was already a refresh attempt, log out
          if (e.requestOptions.path.contains('/auth/refresh')) {
            WebSocketService().disconnect();
            await SecureStorage.clearAll();
            return handler.next(e);
          }

          try {
            final refreshToken = await SecureStorage.getRefreshToken();
            if (refreshToken != null) {
              // Create a new temporary dio instance to refresh token
              final refreshDio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
              final refreshResponse = await refreshDio.post(
                '/auth/refresh',
                data: {'refresh_token': refreshToken},
              );

              if (refreshResponse.statusCode == 200) {
                final newAccessToken = refreshResponse.data['access_token'];
                final newRefreshToken = refreshResponse.data['refresh_token'];
                
                await SecureStorage.saveToken(newAccessToken);
                if (newRefreshToken != null) {
                  await SecureStorage.saveRefreshToken(newRefreshToken);
                }

                // Retry the original request with new token
                final options = e.requestOptions;
                options.headers['Authorization'] = 'Bearer $newAccessToken';
                final retryResponse = await dio.fetch(options);
                return handler.resolve(retryResponse);
              }
            }
          } catch (refreshError) {
            if (kDebugMode) print('❌ [REFRESH ERR] $refreshError');
            WebSocketService().disconnect();
            await SecureStorage.clearAll();
          }
          
          WebSocketService().disconnect();
          await SecureStorage.clearAll();
        }

        return handler.next(e);
      },
    ));
  }
}
