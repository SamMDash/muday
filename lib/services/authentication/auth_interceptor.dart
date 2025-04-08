import 'package:dio/dio.dart';
import 'package:zemen/services/authentication/core/token_service.dart';
import 'package:zemen/services/authentication/core/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/utils/logger.dart';

/// Dio interceptor to handle token refreshing
class AuthInterceptor extends Interceptor {
  final Dio dio;
  final String baseUrl;
  final ProviderContainer container;

  AuthInterceptor({
    required this.dio,
    required this.baseUrl,
    required this.container,
  });

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    // Get access token from TokenService
    final accessToken = await TokenService.getAccessToken();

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
      final refreshToken = await TokenService.getRefreshToken();

      if (refreshToken != null) {
        try {
          // Use the auth service directly for token refresh
          final authService = container.read(authServiceProvider.notifier);
          final refreshed = await authService.refreshToken();
          
          if (refreshed) {
            // Get the new access token
            final newAccessToken = await TokenService.getAccessToken();
            
            if (newAccessToken != null) {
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
            }
          }
          
          // If we get here, refresh failed
          // Silently handle token refresh failure and continue to normal error handling
          AppLogger.warning('Token refresh failed, forcing logout');
          
          // Log the user out
          await authService.logout();
        } catch (refreshError) {
          // Refresh token expired or failed
          AppLogger.warning('Refresh token expired or invalid: $refreshError');
          
          // Log the user out
          final authService = container.read(authServiceProvider.notifier);
          await authService.logout();
        }
      } else {
        // No refresh token available
        AppLogger.warning('No refresh token available');
        
        // Log the user out
        final authService = container.read(authServiceProvider.notifier);
        await authService.logout();
      }
    }

    return handler.next(err);
  }
}