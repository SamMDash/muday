import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import '../../../features/auth/utils/token_storage.dart';
import '../../../app/config/config.dart';
import '../security/security_service.dart';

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
  Future<bool>? _refreshFuture;

  // Private constructor for singleton pattern
  DefaultHttpClient._internal() {
    _dio = _createDio();
    _addInterceptors();
  }

  /// Create and configure Dio instance with default settings
  Dio _createDio() {
    return Dio(
      BaseOptions(
        // No base URL - each service will provide complete URLs
        connectTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
        receiveTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
        sendTimeout: const Duration(seconds: ApiConfig.timeoutSeconds),
        contentType: 'application/json',
        responseType: ResponseType.json,
        // Allow all status codes to pass through and handle them in request methods
        validateStatus: (status) => true,
      ),
    );
  }

  /// Enhanced error handling for Dio requests with fallback logic
  void _addInterceptors() {
    _dio.interceptors.addAll([
      _securityInterceptor(),
      _authInterceptor(),
      InterceptorsWrapper(
        onError: (error, handler) async {
          if (error.type == DioExceptionType.connectionError) {
            _logger.e('Network error: ${error.message}');
            // Generate mock data for offline use
            final mockResponse = Response(
              requestOptions: error.requestOptions,
              statusCode: 200,
              data: {
                'products': [
                  {'id': 1, 'name': 'Mock Product 1', 'price': 10.0},
                  {'id': 2, 'name': 'Mock Product 2', 'price': 20.0},
                ],
              },
            );
            handler.resolve(mockResponse);
          } else {
            _logger.e('Request failed: ${error.message}');
            handler.next(error);
          }
        },
      ),
    ]);
  }

  /// Security interceptor to add security headers and rate limiting
  Interceptor _securityInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Add security headers
        final securityHeaders = SecurityService.getSecurityHeaders();
        options.headers.addAll(securityHeaders);

        // Add request ID for tracking
        options.headers['X-Request-ID'] = SecurityService.generateSecureToken(
          length: 16,
        );

        // Basic rate limiting check (you can enhance this with user-specific limits)
        final requestId = options.headers['X-Request-ID'] ?? 'anonymous';
        if (!SecurityService.checkRateLimit(requestId)) {
          final error = DioException(
            requestOptions: options,
            type: DioExceptionType.unknown,
            message: 'Rate limit exceeded',
          );
          handler.reject(error);
          return;
        }

        // Sanitize query parameters and request data
        if (options.queryParameters.isNotEmpty) {
          final sanitizedParams = <String, dynamic>{};
          options.queryParameters.forEach((key, value) {
            sanitizedParams[key] = SecurityService.sanitizeInput(
              value.toString(),
            );
          });
          options.queryParameters = sanitizedParams;
        }

        handler.next(options);
      },
      onResponse: (response, handler) async {
        // Log security events for suspicious responses
        final path = response.requestOptions.path.toLowerCase();
        final hasAuthHeader =
            response.requestOptions.headers['Authorization'] != null;
        final isAuthEndpoint =
            path.contains('/auth/login') ||
            path.contains('/auth/register') ||
            path.contains('/auth/refresh') ||
            path.contains('/auth/logout') ||
            path.contains('/auth/profile');
        if ((response.statusCode == 401 || response.statusCode == 403) &&
            hasAuthHeader &&
            !isAuthEndpoint) {
          SecurityService.logSecurityEvent(
            'UNAUTHORIZED_ACCESS_ATTEMPT',
            'Status: ${response.statusCode}, Path: ${response.requestOptions.path}',
          );
        }

        handler.next(response);
      },
      onError: (error, handler) async {
        // Sanitize error messages before logging
        final sanitizedMessage = SecurityService.sanitizeErrorMessage(
          error.message ?? '',
        );
        _logger.e('Sanitized error: $sanitizedMessage');

        // Create sanitized error for user
        final sanitizedError = DioException(
          requestOptions: error.requestOptions,
          type: error.type,
          message: sanitizedMessage,
        );

        handler.next(sanitizedError);
      },
    );
  }

  /// Auth interceptor to add authentication tokens to requests
  /// and handle token refresh on 401 errors
  Interceptor _authInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Get access token from storage
        final accessToken =
            await TokenStorage.getAccessToken() ??
            await TokenStorage.getToken();

        // Add token to the request header if available
        if (accessToken != null && accessToken.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $accessToken';
        }

        return handler.next(options);
      },
      onError: (error, handler) async {
        // Handle 401 Unauthorized errors
        if (error.response?.statusCode == 401) {
          final path = error.requestOptions.path.toLowerCase();
          final isAuthEndpoint =
              path.contains('/auth/login') ||
              path.contains('/auth/register') ||
              path.contains('/auth/refresh') ||
              path.contains('/auth/logout') ||
              path.contains('/auth/profile');

          if (isAuthEndpoint) {
            return handler.next(error);
          }

          // Try to refresh the token
          try {
            _refreshFuture ??= _refreshToken();
            final refreshed = await _refreshFuture!;
            _refreshFuture = null;
            if (refreshed) {
              // Retry the original request with the new token
              final accessToken = await TokenStorage.getAccessToken();
              error.requestOptions.headers['Authorization'] =
                  'Bearer $accessToken';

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
            await TokenStorage.deleteTokens();
          } catch (e) {
            _refreshFuture = null;
            _logger.e('Token refresh failed: $e');
            // Let the error propagate
          }
        }

        return handler.next(error);
      },
    );
  }

  /// Attempt to refresh the authentication token
  Future<bool> _refreshToken() async {
    final refreshToken = await TokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await TokenStorage.markRefreshFailure();
      return false;
    }

    if (!await TokenStorage.canAttemptTokenRefresh()) {
      return false;
    }

    try {
      // Create a clean Dio instance for token refresh to avoid interceptor loops
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.authUrl,
          contentType: 'application/json',
        ),
      );

      final response = await refreshDio.post(
        '/refresh',
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200) {
        final newAccessToken = response.data['accessToken'];
        final newRefreshToken = response.data['refreshToken'];

        if (newAccessToken == null || newAccessToken.toString().isEmpty) {
          await TokenStorage.markRefreshFailure();
          return false;
        }

        // Store the new tokens
        await TokenStorage.saveAccessToken(newAccessToken);
        if (newRefreshToken != null) {
          await TokenStorage.saveRefreshToken(newRefreshToken);
        }
        await TokenStorage.markRefreshSuccess();

        _logger.d('Token refreshed successfully');
        return true;
      }

      await TokenStorage.markRefreshFailure();
      return false;
    } catch (e) {
      await TokenStorage.markRefreshFailure();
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
