import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../widgets/app_toast.dart';
import 'api_exception.dart';
import 'token_storage.dart';

/// Override with --dart-define=API_BASE_URL=https://yourdomain.com/api/v1
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  // defaultValue: 'https://api.rolexacademy.in/api/v1',
  defaultValue: 'http://13.232.127.84/api/v1',


);

/// Builds the single Dio instance used by every repository.
///
/// - [tokenStorage] supplies the bearer token and persists refreshed tokens.
/// - [refreshToken] is called on a 401 to attempt a silent token refresh;
///   it should return the new access token, or null if the refresh failed.
/// - [onUnauthenticated] fires when refresh also fails, so the app can
///   drop back to the login screen.
Dio buildDio({
  required TokenStorage tokenStorage,
  required Future<String?> Function() refreshToken,
  required void Function() onUnauthenticated,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      contentType: 'application/json',
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (kDebugMode) {
          options.headers['ngrok-skip-browser-warning'] = 'true';
        }

        final token = await tokenStorage.readAccessToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }

        handler.next(options);
      },
      onError: (error, handler) async {
        final path = error.requestOptions.path;
        final isAuthEndpoint = path.contains('/auth/');
        final isLoginEndpoint = path.contains('/login');

        if (error.response?.statusCode == 401 &&
            !isAuthEndpoint &&
            error.requestOptions.extra['retried'] != true) {
          final newToken = await refreshToken();
          if (newToken != null) {
            final retryOptions = error.requestOptions;
            retryOptions.extra['retried'] = true;
            retryOptions.headers['Authorization'] = 'Bearer $newToken';
            try {
              final response = await dio.fetch(retryOptions);
              return handler.resolve(response);
            } catch (_) {
              // fall through to unauthenticated handling below
            }
          }
          onUnauthenticated();
        }

        if (!isLoginEndpoint && error.type != DioExceptionType.cancel) {
          final apiException = ApiException.fromDioException(error);
          AppToast.error(apiException.message);
        }

        handler.next(error);
      },
    ),
  );

  return dio;
}
