import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:logger/logger.dart';

final logger = Logger();

final productManagementServiceProvider = Provider<ProductManagementService>((ref) {
  return ProductManagementService();
});

class ProductManagementService {
  final String baseUrl;
  final http.Client _client;

  ProductManagementService({
    String? baseUrl,
    http.Client? client,
  }) : 
    baseUrl = baseUrl ?? ApiConfig.apiUrl,
    _client = client ?? http.Client();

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
        }
      }
      
      final response = await _client.post(
        Uri.parse('$baseUrl/products'),
        headers: headers,
        body: json.encode(productData),
      );

      if (response.statusCode == 201) {
        return Product.fromJson(json.decode(response.body));
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to add product');
      }
    } catch (e) {
      logger.e('Add product error: $e');
      rethrow;
    }
  }

  /// Update an existing product
  Future<Product> updateProduct(String productId, Map<String, dynamic> productData) async {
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

  /// Upload product image
  Future<String> uploadProductImage(File imageFile) async {
    try {
      final headers = await _getAuthHeaders();
      
      // Create a multipart request
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/products/upload'),
      );
      
      // Add authorization header
      request.headers.addAll({
        'Authorization': headers['Authorization']!,
      });
      
      // Add file to request
      request.files.add(await http.MultipartFile.fromPath(
        'image', 
        imageFile.path,
      ));
      
      // Send the request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        return responseData['url'];
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to upload image');
      }
    } catch (e) {
      logger.e('Upload product image error: $e');
      rethrow;
    }
  }
}
