import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:zemen/core/utils/app_logger.dart';

final _logger = AppLogger.getModuleLogger('HttpHelper');

/// Helper class for handling HTTP operations with caching
class ProductHttpHelper {
  final http.Client _client;
  final String baseUrl;

  ProductHttpHelper({required this.baseUrl, required http.Client client})
    : _client = client;

  /// Perform a GET request with optional caching
  Future<dynamic> performGetRequest({
    required String endpoint,
    Map<String, String>? queryParameters,
    bool useCache = true,
    required Future<dynamic> Function(String) getCachedData,
    required Future<void> Function(String, dynamic) cacheData,
  }) async {
    final uri = Uri.parse(
      '$baseUrl$endpoint',
    ).replace(queryParameters: queryParameters);

    // Try cache first if enabled
    if (useCache) {
      final cachedData = await getCachedData(uri.toString());
      if (cachedData != null) {
        return cachedData;
      }
    }

    // Make HTTP request
    final response = await _client.get(
      uri,
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      // Cache response if enabled
      if (useCache) {
        await cacheData(uri.toString(), data);
      }

      return data;
    } else {
      _logger.e('HTTP request failed: ${response.statusCode} for $uri');
      throw HttpException(
        'Request failed with status ${response.statusCode}',
        response.statusCode,
      );
    }
  }

  /// Perform a POST request
  Future<dynamic> performPostRequest({
    required String endpoint,
    required Map<String, dynamic> body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');

    final response = await _client.post(
      uri,
      headers: headers ?? {'Content-Type': 'application/json'},
      body: json.encode(body),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return response.statusCode == 204 ? null : json.decode(response.body);
    } else {
      _logger.e('POST request failed: ${response.statusCode} for $uri');
      throw HttpException(
        'Request failed with status ${response.statusCode}',
        response.statusCode,
      );
    }
  }

  /// Perform a PUT request
  Future<dynamic> performPutRequest({
    required String endpoint,
    required Map<String, dynamic> body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');

    final response = await _client.put(
      uri,
      headers: headers ?? {'Content-Type': 'application/json'},
      body: json.encode(body),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      _logger.e('PUT request failed: ${response.statusCode} for $uri');
      throw HttpException(
        'Request failed with status ${response.statusCode}',
        response.statusCode,
      );
    }
  }
}

/// Custom exception for HTTP errors
class HttpException implements Exception {
  final String message;
  final int statusCode;

  HttpException(this.message, this.statusCode);

  @override
  String toString() => 'HttpException: $message (Status: $statusCode)';
}
