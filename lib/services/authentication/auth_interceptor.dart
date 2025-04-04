import 'package:dio/dio.dart';
import 'package:zemen/utils/token_storage.dart';
import 'package:zemen/utils/logger.dart';

/// Dio interceptor to handle token refreshing
class AuthInterceptor extends Interceptor {
  final Dio dio;
  final String baseUrl;

  AuthInterceptor({
    required this.dio,
    required this.baseUrl,
  });

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    // Get access token from storage
    final accessToken = await TokenStorage.getAccessToken();

    // Add access token to the request header
    if (accessToken != null) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      // Access token expired, try to refresh
      final refreshToken = await TokenStorage.getRefreshToken();

      if (refreshToken != null) {
        try {
          // Refresh the token
          final newAccessToken = await _refreshToken(refreshToken);

          // Update the request header with the new access token
          err.requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';

          // Repeat the request with the updated header
          final response = await dio.request(
            err.requestOptions.path,
            options: Options(
              method: err.requestOptions.method,
              headers: err.requestOptions.headers,
            ),
            data: err.requestOptions.data,
            queryParameters: err.requestOptions.queryParameters,
          );

          // Resolve the request with the new response
          return handler.resolve(response);
        } catch (refreshError) {
          // Refresh token expired or failed, redirect to login
          // You might want to dispatch an event or use a navigation service here
          AppLogger.warning('Refresh token expired or invalid, redirecting to login');
          // Example: Navigator.pushReplacementNamed(context, '/login');
        }
      } else {
        // No refresh token available, redirect to login
        AppLogger.warning('No refresh token available, redirecting to login');
        // Example: Navigator.pushReplacementNamed(context, '/login');
      }
    }

    return handler.next(err);
  }

  Future<String> _refreshToken(String refreshToken) async {
    try {
      final response = await dio.post(
        '$baseUrl/api/v1/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200) {
        final newAccessToken = response.data['accessToken'];
        final newRefreshToken = response.data['refreshToken'];

        // Store the new tokens
        await TokenStorage.saveAccessToken(newAccessToken);
        await TokenStorage.saveRefreshToken(newRefreshToken);

        return newAccessToken;
      } else {
        throw Exception('Failed to refresh token: ${response.statusCode}');
      }
    } catch (e) {
      AppLogger.error('Error refreshing token', e);
      rethrow;
    }
  }
}