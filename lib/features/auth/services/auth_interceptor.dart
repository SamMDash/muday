import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/core/utils/logger.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

/// Dio interceptor to handle token refreshing and authentication
class AuthInterceptor extends Interceptor {
  final Dio dio;
  final String baseUrl;
  final ProviderContainer container;
  bool _isRefreshing = false;
  
  AuthInterceptor({
    required this.dio,
    required this.baseUrl,
    required this.container,
  });

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    // Add access token to the request header
    final accessToken = await TokenStorage.getAccessToken();
    
    if (accessToken != null) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }
    
    return handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      // Avoid simultaneous refresh requests
      if (_isRefreshing) {
        // Wait briefly and then retry with the new token
        await Future.delayed(const Duration(milliseconds: 500));
        return _retryWithNewToken(err, handler);
      }

      _isRefreshing = true;
      
      try {
        // Get the auth service from the provider
        final authService = container.read(authServiceProvider.notifier);
        
        // Attempt to refresh the token
        final refreshed = await authService.refreshToken();
        
        _isRefreshing = false;
        
        if (refreshed) {
          return _retryWithNewToken(err, handler);
        } else {
          AppLogger.warning('Token refresh failed, forcing logout');
          await authService.logout();
        }
      } catch (e) {
        _isRefreshing = false;
        AppLogger.error('Auth error during token refresh: $e');
        
        // Log the user out on critical auth errors
        final authService = container.read(authServiceProvider.notifier);
        await authService.logout();
      }
    }

    // Continue with the error if we couldn't fix it
    return handler.next(err);
  }
  
  /// Retry the failed request with a new access token
  Future<void> _retryWithNewToken(
      DioException err, ErrorInterceptorHandler handler) async {
    try {
      // Get the new access token
      final newAccessToken = await TokenStorage.getAccessToken();
      
      if (newAccessToken == null) {
        return handler.next(err);
      }
      
      // Update the request header with the new token
      final options = Options(
        method: err.requestOptions.method,
        headers: {
          ...err.requestOptions.headers,
          'Authorization': 'Bearer $newAccessToken',
        }
      );
      
      // Repeat the request with the updated token
      final response = await dio.request(
        err.requestOptions.path,
        options: options,
        data: err.requestOptions.data,
        queryParameters: err.requestOptions.queryParameters,
      );
      
      // Resolve the request with the new response
      return handler.resolve(response);
    } catch (retryError) {
      // If retry also fails, continue with the original error
      AppLogger.error('Request retry failed: $retryError');
      return handler.next(err);
    }
  }
}