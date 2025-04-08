import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/constants/config.dart';
import 'package:zemen/utils/token_storage.dart';

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService();
});

/// Service for handling API requests
class ApiService {
  late final Dio _dio;
  
  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: Duration(seconds: ApiConfig.timeoutSeconds),
      receiveTimeout: Duration(seconds: ApiConfig.timeoutSeconds),
      validateStatus: (status) {
        return status! < 500; // Accept all non-500 status codes
      }
    ));
    
    // Add logging interceptor in development mode
    if (ApiConfig.enableLogging) {
      _dio.interceptors.add(LogInterceptor(
        request: true,
        requestHeader: true,
        requestBody: true,
        responseHeader: true,
        responseBody: true,
        error: true,
      ));
    }
    
    // Add authentication interceptor
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Add authorization header if available
        final headers = await TokenStorage.getAuthHeaders();
        options.headers.addAll(headers);
        return handler.next(options);
      },
      onError: (DioException error, handler) async {
        // Handle 401 errors (token expired)
        if (error.response?.statusCode == 401) {
          debugPrint('Token expired, attempting to refresh...');
          // This would be handled by the auth service
        }
        return handler.next(error);
      }
    ));
  }
  
  /// Perform a GET request
  Future<Response> get(String path, {Map<String, dynamic>? queryParameters, Options? options}) async {
    try {
      return await _dio.get(path, queryParameters: queryParameters, options: options);
    } catch (e) {
      debugPrint('GET error: $e');
      rethrow;
    }
  }
  
  /// Perform a POST request
  Future<Response> post(String path, {dynamic data, Map<String, dynamic>? queryParameters, Options? options}) async {
    try {
      return await _dio.post(path, data: data, queryParameters: queryParameters, options: options);
    } catch (e) {
      debugPrint('POST error: $e');
      rethrow;
    }
  }
  
  /// Perform a PUT request
  Future<Response> put(String path, {dynamic data, Map<String, dynamic>? queryParameters, Options? options}) async {
    try {
      return await _dio.put(path, data: data, queryParameters: queryParameters, options: options);
    } catch (e) {
      debugPrint('PUT error: $e');
      rethrow;
    }
  }
  
  /// Perform a DELETE request
  Future<Response> delete(String path, {dynamic data, Map<String, dynamic>? queryParameters, Options? options}) async {
    try {
      return await _dio.delete(path, data: data, queryParameters: queryParameters, options: options);
    } catch (e) {
      debugPrint('DELETE error: $e');
      rethrow;
    }
  }
}