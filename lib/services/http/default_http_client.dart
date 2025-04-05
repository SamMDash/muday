import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import '../../utils/token_storage.dart';
import '../../constants/config.dart';

/// A centralized HTTP client service using Dio.
/// This class handles all network requests and provides common functionality:
/// - Authentication token management
/// - Request/response logging
/// - Error handling
/// - Timeout configuration
class DefaultHttpClient {
  static final DefaultHttpClient _instance = DefaultHttpClient._internal();
  static DefaultHttpClient get instance => _instance;

  late final Dio _dio;
  final Logger _logger = Logger();
  
  // Private constructor for singleton pattern
  DefaultHttpClient._internal() {
    _dio = _createDio();
    _addInterceptors();
  }
  
  /// Create and configure Dio instance with default settings
  Dio _createDio() {
    return Dio(BaseOptions(
      // No base URL - each service will provide complete URLs
      connectTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
      receiveTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
      sendTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
      contentType: 'application/json',
      responseType: ResponseType.json,
      validateStatus: (status) {
        return status != null && status >= 200 && status < 300;
      },
    ));
  }
  
  /// Add all interceptors to the Dio instance
  void _addInterceptors() {
    _dio.interceptors.addAll([
      _authInterceptor(),
      _loggingInterceptor(),
    ]);
  }
  
  /// Auth interceptor to add authentication tokens to requests
  /// and handle token refresh on 401 errors
  Interceptor _authInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Get access token from storage
        final accessToken = await TokenStorage.getAccessToken() ?? await TokenStorage.getToken();
        
        // Add token to the request header if available
        if (accessToken != null && accessToken.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $accessToken';
        }
        
        return handler.next(options);
      },
      onError: (error, handler) async {
        // Handle 401 Unauthorized errors
        if (error.response?.statusCode == 401) {
          // Try to refresh the token
          try {
            final refreshed = await _refreshToken();
            if (refreshed) {
              // Retry the original request with the new token
              final accessToken = await TokenStorage.getAccessToken();
              error.requestOptions.headers['Authorization'] = 'Bearer $accessToken';
              
              // Create a new request with the original parameters
              final response = await _dio.request(
                error.requestOptions.path,
                data: error.requestOptions.data,
                queryParameters: error.requestOptions.queryParameters,
                options: Options(
                  method: error.requestOptions.method,
                  headers: error.requestOptions.headers,
                  contentType: error.requestOptions.contentType,
                ),
              );
              
              return handler.resolve(response);
            }
          } catch (e) {
            _logger.e('Token refresh failed: $e');
            // Let the error propagate
          }
        }
        
        return handler.next(error);
      },
    );
  }
  
  /// Logging interceptor to log requests and responses
  Interceptor _loggingInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        _logger.d('REQUEST[${options.method}] => PATH: ${options.uri}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        _logger.d(
          'RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.uri}',
        );
        return handler.next(response);
      },
      onError: (error, handler) {
        _logger.e(
          'ERROR[${error.response?.statusCode}] => PATH: ${error.requestOptions.uri}',
          error: error.error,
          stackTrace: error.stackTrace,
        );
        return handler.next(error);
      },
    );
  }
  
  /// Attempt to refresh the authentication token
  Future<bool> _refreshToken() async {
    final refreshToken = await TokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }
    
    try {
      // Create a clean Dio instance for token refresh to avoid interceptor loops
      final refreshDio = Dio(BaseOptions(
        baseUrl: ApiConfig.authUrl,
        contentType: 'application/json',
      ));
      
      final response = await refreshDio.post(
        '/auth/refresh-token',
        data: {'refreshToken': refreshToken},
      );
      
      if (response.statusCode == 200) {
        final newAccessToken = response.data['accessToken'];
        final newRefreshToken = response.data['refreshToken'];
        
        // Store the new tokens
        await TokenStorage.saveAccessToken(newAccessToken);
        if (newRefreshToken != null) {
          await TokenStorage.saveRefreshToken(newRefreshToken);
        }
        
        _logger.d('Token refreshed successfully');
        return true;
      }
      
      return false;
    } catch (e) {
      _logger.e('Error refreshing token: $e');
      return false;
    }
  }
  
  /// Make a GET request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
    } catch (e) {
      _logger.e('GET request failed: $e');
      rethrow;
    }
  }
  
  /// Make a POST request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } catch (e) {
      _logger.e('POST request failed: $e');
      rethrow;
    }
  }
  
  /// Make a PUT request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } catch (e) {
      _logger.e('PUT request failed: $e');
      rethrow;
    }
  }
  
  /// Make a PATCH request
  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } catch (e) {
      _logger.e('PATCH request failed: $e');
      rethrow;
    }
  }
  
  /// Make a DELETE request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } catch (e) {
      _logger.e('DELETE request failed: $e');
      rethrow;
    }
  }
}