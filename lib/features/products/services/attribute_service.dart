import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import '../data/models/attribute_models.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';

/// Service for managing product attributes (colors, sizes, materials, etc.)
/// Loads data from the server API
class AttributeService {
  static String get _baseUrl => '${ApiConfig.apiUrl}/attributes';
  final Logger _logger = Logger();

  /// Get all available colors
  Future<List<AttributeValue>> getColors() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/colors'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final List<dynamic> colorsJson = data['data'];
          final colors =
              colorsJson.map((json) => AttributeValue.fromJson(json)).toList();

          if (colors.isNotEmpty) {
            return colors;
          }

          _logger.i('Colors endpoint returned empty data, using defaults');
          return _getDefaultColors();
        }
      }
      throw Exception('Failed to load colors: ${response.statusCode}');
    } catch (e) {
      _logger.e('Error loading colors from API: $e');
      // Keep add-product usable even when backend is unavailable.
      return _getDefaultColors();
    }
  }

  List<AttributeValue> _getDefaultColors() {
    return [
      AttributeValue(
        id: 'default-red',
        value: 'red',
        displayName: 'Red',
        hexCode: '#F44336',
      ),
      AttributeValue(
        id: 'default-green',
        value: 'green',
        displayName: 'Green',
        hexCode: '#4CAF50',
      ),
      AttributeValue(
        id: 'default-blue',
        value: 'blue',
        displayName: 'Blue',
        hexCode: '#2196F3',
      ),
      AttributeValue(
        id: 'default-black',
        value: 'black',
        displayName: 'Black',
        hexCode: '#212121',
      ),
      AttributeValue(
        id: 'default-white',
        value: 'white',
        displayName: 'White',
        hexCode: '#FFFFFF',
      ),
      AttributeValue(
        id: 'default-yellow',
        value: 'yellow',
        displayName: 'Yellow',
        hexCode: '#FFEB3B',
      ),
      AttributeValue(
        id: 'default-orange',
        value: 'orange',
        displayName: 'Orange',
        hexCode: '#FF9800',
      ),
      AttributeValue(
        id: 'default-purple',
        value: 'purple',
        displayName: 'Purple',
        hexCode: '#9C27B0',
      ),
      AttributeValue(
        id: 'default-brown',
        value: 'brown',
        displayName: 'Brown',
        hexCode: '#795548',
      ),
      AttributeValue(
        id: 'default-gray',
        value: 'gray',
        displayName: 'Gray',
        hexCode: '#9E9E9E',
      ),
    ];
  }

  /// Get sizes for a specific category
  Future<List<AttributeValue>> getSizes(String category) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/sizes',
        ).replace(queryParameters: {'category': category}),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final List<dynamic> sizesJson = data['data'];
          return sizesJson
              .map((json) => AttributeValue.fromJson(json))
              .toList();
        }
      }
      throw Exception('Failed to load sizes: ${response.statusCode}');
    } catch (e) {
      _logger.e('Error loading sizes from API: $e');
      // Fallback to empty list
      return [];
    }
  }

  /// Get materials for a specific category
  Future<List<AttributeValue>> getMaterials(String category) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/materials',
        ).replace(queryParameters: {'category': category}),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final List<dynamic> materialsJson = data['data'];
          return materialsJson
              .map((json) => AttributeValue.fromJson(json))
              .toList();
        }
      }
      throw Exception('Failed to load materials: ${response.statusCode}');
    } catch (e) {
      _logger.e('Error loading materials from API: $e');
      // Fallback to empty list
      return [];
    }
  }

  /// Get all attributes for a specific category
  /// Get category attributes including user-specific custom colors
  Future<Map<String, AttributeDefinition>> getCategoryAttributes(
    String category,
  ) async {
    try {
      // Get user token for authentication (to include user-specific custom colors)
      final token = await TokenStorage.getAccessToken();

      final headers = <String, String>{'Content-Type': 'application/json'};

      // Add auth header if user is logged in
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }

      final url = '$_baseUrl/categories/$category/attributes';

      final response = await http.get(Uri.parse(url), headers: headers);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true && data['attributes'] != null) {
          final Map<String, dynamic> attributesJson = data['attributes'];

          Map<String, AttributeDefinition> attributes = {};

          attributesJson.forEach((key, value) {
            // The API response has 'definition' and 'values' fields
            // We need to merge them for the AttributeDefinition model
            final definition = value['definition'];
            final values = value['values'] as List<dynamic>;

            // Create a merged JSON object for AttributeDefinition
            final mergedJson = Map<String, dynamic>.from(definition);
            mergedJson['values'] = values;

            attributes[key] = AttributeDefinition.fromJson(mergedJson);
          });

          return attributes;
        }
      }
      throw Exception(
        'Failed to load category attributes: ${response.statusCode}',
      );
    } catch (e) {
      // Fallback to empty map
      return {};
    }
  }

  /// Generate product variants based on selected attributes
  Future<List<Map<String, dynamic>>> generateVariants({
    required List<String> colorIds,
    required List<String> sizeIds,
    List<String> materialIds = const [],
    double basePrice = 0.0,
  }) async {
    try {
      final requestBody = {
        'colorIds': colorIds,
        'sizeIds': sizeIds,
        'materialIds': materialIds,
        'basePrice': basePrice,
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/variants/generate'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> variantsJson = data['data'] ?? [];
        return variantsJson
            .whereType<Map>()
            .map((json) => Map<String, dynamic>.from(json))
            .toList();
      }
      throw Exception('Failed to generate variants: ${response.statusCode}');
    } catch (e) {
      _logger.e('Error generating variants from API: $e');
      return [];
    }
  }

  /// Add a custom color to the server (user-specific)
  Future<AttributeValue?> addCustomColor(
    String colorName,
    String hexCode,
  ) async {
    try {
      // Get user token for authentication
      final token = await TokenStorage.getAccessToken();
      if (token == null) {
        _logger.e('No authentication token available');
        return null;
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/colors/custom'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({'colorName': colorName, 'hexCode': hexCode}),
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return AttributeValue.fromJson(data['data']);
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        _logger.e(
          'Custom color rejected as unauthorized (${response.statusCode})',
        );
        throw Exception('AUTH_REQUIRED:${response.statusCode}');
      }

      throw Exception('Failed to add custom color: ${response.statusCode}');
    } catch (e) {
      _logger.e('Error adding custom color: $e');
      return null;
    }
  }

  /// Remove a custom color from the server (user-specific)
  Future<bool> removeCustomColor(String colorId) async {
    try {
      // Get user token for authentication
      final token = await TokenStorage.getAccessToken();
      if (token == null) {
        _logger.e('No authentication token available');
        return false;
      }

      final response = await http.delete(
        Uri.parse('$_baseUrl/colors/custom/$colorId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      return response.statusCode == 200;
    } catch (e) {
      _logger.e('Error removing custom color: $e');
      return false;
    }
  }
}
