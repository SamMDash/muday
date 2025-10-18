import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ProductMgmt');

final productManagementServiceProvider = Provider<ProductManagementService>((
  ref,
) {
  return ProductManagementService();
});

class ProductManagementService {
  final String baseUrl;
  final http.Client _client;
  final ProductService _productService;

  ProductManagementService({
    String? baseUrl,
    http.Client? client,
    ProductService? productService,
  }) : baseUrl = baseUrl ?? ApiConfig.apiUrl,
       _client = client ?? http.Client(),
       _productService = productService ?? ProductService();

  /// Get auth headers for requests
  Future<Map<String, String>> _getAuthHeaders() async {
    final token = await TokenStorage.getToken();
    if (token == null) {
      throw Exception('Not authenticated');
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// Add a new product
  Future<Product> addProduct(Map<String, dynamic> productData) async {
    try {
      final headers = await _getAuthHeaders();

      // Ensure the product is set to pending status when created
      if (!productData.containsKey('status')) {
        productData['status'] = 'pending';
      }

      // Get the current user's ID from the token to set as seller
      final token = await TokenStorage.getToken();
      if (token != null) {
        final payload = TokenStorage.parseJwt(token);
        if (payload != null && payload.containsKey('id')) {
          productData['seller'] = payload['id'];
          logger.i('Setting product seller to: ${payload['id']}');
        } else {
          logger.w('No user ID found in token payload');
        }
      } else {
        logger.w('No authentication token found');
      }

      logger.i('Creating product with data: ${productData.keys.toList()}');
      logger.i('Product status: ${productData['status']}');

      final response = await _client.post(
        Uri.parse('$baseUrl/products'),
        headers: headers,
        body: json.encode(productData),
      );

      if (response.statusCode == 201) {
        final product = Product.fromJson(json.decode(response.body));

        // Clear the cache to ensure fresh data is loaded
        await _productService.clearCache();

        return product;
      } else {
        final errorData = json.decode(response.body);
        String errorMessage = errorData['message'] ?? 'Failed to add product';

        // Handle specific error cases
        if (response.statusCode == 409) {
          // Conflict - duplicate product
          errorMessage =
              'Product already exists. Please check your product details.';
        } else if (response.statusCode == 400) {
          // Bad request - validation error
          errorMessage =
              errorData['message'] ??
              'Invalid product data. Please check all fields.';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      logger.e('Add product error: $e');
      rethrow;
    }
  }

  /// Update an existing product
  Future<Product> updateProduct(
    String productId,
    Map<String, dynamic> productData,
  ) async {
    try {
      final headers = await _getAuthHeaders();
      final response = await _client.put(
        Uri.parse('$baseUrl/products/$productId'),
        headers: headers,
        body: json.encode(productData),
      );

      if (response.statusCode == 200) {
        return Product.fromJson(json.decode(response.body));
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to update product');
      }
    } catch (e) {
      logger.e('Update product error: $e');
      rethrow;
    }
  }

  /// Delete a product
  Future<bool> deleteProduct(String productId) async {
    try {
      final headers = await _getAuthHeaders();
      final response = await _client.delete(
        Uri.parse('$baseUrl/products/$productId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to delete product');
      }
    } catch (e) {
      logger.e('Delete product error: $e');
      rethrow;
    }
  }

  /// Update product status (approve/reject)
  Future<Product> updateProductStatus(
    String productId,
    String status, [
    String? rejectionReason,
  ]) async {
    try {
      logger.i('Updating product $productId status to: $status');
      final headers = await _getAuthHeaders();
      final body = {
        'status': status,
        if (rejectionReason != null) 'rejectionReason': rejectionReason,
      };

      logger.i('Request body: $body');
      logger.i('Request URL: $baseUrl/products/$productId/status');

      final response = await _client.put(
        Uri.parse('$baseUrl/products/$productId/status'),
        headers: headers,
        body: json.encode(body),
      );

      logger.i('Response status: ${response.statusCode}');
      logger.i('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        logger.i('Response data keys: ${responseData.keys.toList()}');

        final product = Product.fromJson(responseData);
        logger.i('Successfully updated product status to: ${product.status}');
        logger.i('Product has ${product.variants.length} variants');

        // Clear the cache to ensure fresh data is loaded
        await _productService.clearCache();

        return product;
      } else {
        final errorData = json.decode(response.body);
        final errorMessage =
            errorData['message'] ?? 'Failed to update product status';
        logger.e(
          'Failed to update product status: ${response.statusCode} - $errorMessage',
        );
        throw Exception('$errorMessage (Status: ${response.statusCode})');
      }
    } catch (e) {
      logger.e('Error updating product status: $e');
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Failed to update product status: $e');
    }
  }

  /// Upload product image from XFile (web-compatible) using optimized endpoint
  Future<String> uploadProductImageFromXFile(XFile imageFile) async {
    try {
      final headers = await _getAuthHeaders();

      logger.i('Starting image upload for: ${imageFile.name}');

      // Read file bytes
      final bytes = await imageFile.readAsBytes();
      logger.i('File size: ${bytes.length} bytes');

      // Validate file size (5MB limit)
      if (bytes.length > 5 * 1024 * 1024) {
        throw Exception('Image file is too large. Maximum size is 5MB.');
      }

      // Validate file type
      final extension = imageFile.name.toLowerCase();
      if (!extension.endsWith('.jpg') &&
          !extension.endsWith('.jpeg') &&
          !extension.endsWith('.png') &&
          !extension.endsWith('.webp')) {
        throw Exception(
          'Invalid file type. Only JPG, PNG, and WebP images are allowed.',
        );
      }

      // Use web-optimized endpoint for better performance
      final uploadEndpoint =
          kIsWeb
              ? '$baseUrl/products/upload-web' // Direct buffer upload for web
              : '$baseUrl/products/upload'; // Standard upload for mobile

      // Create a multipart request
      final request = http.MultipartRequest('POST', Uri.parse(uploadEndpoint));

      // Add authorization header
      request.headers.addAll({'Authorization': headers['Authorization']!});

      // Add file to request using bytes (web-compatible) with proper content type
      String? contentType;
      if (extension.endsWith('.jpg') || extension.endsWith('.jpeg')) {
        contentType = 'image/jpeg';
      } else if (extension.endsWith('.png')) {
        contentType = 'image/png';
      } else if (extension.endsWith('.webp')) {
        contentType = 'image/webp';
      }

      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: imageFile.name,
          contentType:
              contentType != null ? MediaType.parse(contentType) : null,
        ),
      );

      logger.i('Sending upload request to: ${request.url}');

      // Send the request with timeout
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          logger.e('Upload request timed out');
          throw Exception(
            'Upload timed out. Please check your internet connection and try again.',
          );
        },
      );
      final response = await http.Response.fromStream(streamedResponse);

      logger.i('Upload response status: ${response.statusCode}');
      logger.i('Upload response body: ${response.body}');

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        final imageUrl = responseData['url'] as String;
        logger.i('Image uploaded successfully: $imageUrl');
        return imageUrl;
      } else {
        logger.e('Image upload failed with status ${response.statusCode}');
        logger.e('Response body: ${response.body}');

        // Handle empty or invalid response body
        if (response.body.isEmpty) {
          throw Exception(
            'Upload failed: Server returned empty response (Status: ${response.statusCode})',
          );
        }

        try {
          final errorData = json.decode(response.body);
          final errorMessage =
              errorData['message'] ??
              errorData['userMessage'] ??
              'Failed to upload image';
          throw Exception('Upload failed: $errorMessage');
        } catch (parseError) {
          // If JSON parsing fails, provide a more informative error
          logger.e('Failed to parse error response as JSON: $parseError');
          throw Exception(
            'Upload failed: Server error (Status: ${response.statusCode}). Response: ${response.body}',
          );
        }
      }
    } catch (e) {
      logger.e('Upload product image error: $e');
      // Re-throw with more context for network-related errors
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection')) {
        throw Exception(
          'Network error: Please check your internet connection and try again.',
        );
      }
      rethrow;
    }
  }

  /// Upload product image (legacy method for File objects)
  Future<String> uploadProductImage(File imageFile) async {
    try {
      final headers = await _getAuthHeaders();

      logger.i('Starting image upload for: ${imageFile.path}');
      logger.i('File size: ${await imageFile.length()} bytes');

      // Create a multipart request
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/products/upload'),
      );

      // Add authorization header
      request.headers.addAll({'Authorization': headers['Authorization']!});

      // Add file to request
      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );

      logger.i('Sending upload request to: ${request.url}');

      // Send the request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      logger.i('Upload response status: ${response.statusCode}');
      logger.i('Upload response body: ${response.body}');

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        final imageUrl = responseData['url'] as String;
        logger.i('Image uploaded successfully: $imageUrl');
        return imageUrl;
      } else {
        logger.e('Image upload failed with status ${response.statusCode}');
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to upload image');
      }
    } catch (e) {
      logger.e('Upload product image error: $e');
      rethrow;
    }
  }
}
