import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/models/attribute_models.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('AttributeService');

/// Service for managing product attributes (colors, sizes, materials, etc.)
/// Loads data from Supabase
class AttributeService {
  final SupabaseClient _client;

  AttributeService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  /// Get all available colors
  Future<List<AttributeValue>> getColors() async {
    try {
      final response = await _client
          .from('attribute_values')
          .select('*, attribute_definitions!inner(*)')
          .eq('attribute_definitions.name', 'color')
          .eq('is_active', true);

      final List<dynamic> data = response;
      if (data.isNotEmpty) {
        return data.map((json) => AttributeValue.fromJson(json)).toList();
      }
      return _getDefaultColors();
    } catch (e) {
      logger.e('Error loading colors from Supabase: $e');
      return _getDefaultColors();
    }
  }

  List<AttributeValue> _getDefaultColors() {
    return [
      AttributeValue(id: 'default-red', value: 'red', displayName: 'Red', hexCode: '#F44336'),
      AttributeValue(id: 'default-green', value: 'green', displayName: 'Green', hexCode: '#4CAF50'),
      AttributeValue(id: 'default-blue', value: 'blue', displayName: 'Blue', hexCode: '#2196F3'),
      AttributeValue(id: 'default-black', value: 'black', displayName: 'Black', hexCode: '#212121'),
      AttributeValue(id: 'default-white', value: 'white', displayName: 'White', hexCode: '#FFFFFF'),
    ];
  }

  /// Get sizes for a specific category
  Future<List<AttributeValue>> getSizes(String category) async {
    try {
      final response = await _client
          .from('attribute_values')
          .select('*, attribute_definitions!inner(*)')
          .eq('attribute_definitions.name', 'size')
          .eq('attribute_definitions.category', category)
          .eq('is_active', true);

      final List<dynamic> data = response;
      return data.map((json) => AttributeValue.fromJson(json)).toList();
    } catch (e) {
      logger.e('Error loading sizes from Supabase: $e');
      return [];
    }
  }

  /// Get materials for a specific category
  Future<List<AttributeValue>> getMaterials(String category) async {
    try {
      final response = await _client
          .from('attribute_values')
          .select('*, attribute_definitions!inner(*)')
          .eq('attribute_definitions.name', 'material')
          .eq('attribute_definitions.category', category)
          .eq('is_active', true);

      final List<dynamic> data = response;
      return data.map((json) => AttributeValue.fromJson(json)).toList();
    } catch (e) {
      logger.e('Error loading materials from Supabase: $e');
      return [];
    }
  }

  /// Get all attributes for a specific category
  Future<Map<String, AttributeDefinition>> getCategoryAttributes(String category) async {
    try {
      final response = await _client
          .from('attribute_definitions')
          .select('*, attribute_values(*)')
          .eq('category', category)
          .eq('is_active', true);

      final List<dynamic> data = response;
      Map<String, AttributeDefinition> attributes = {};

      for (var item in data) {
        final def = AttributeDefinition.fromJson(item);
        attributes[def.name] = def;
      }

      return attributes;
    } catch (e) {
      logger.e('Error loading category attributes from Supabase: $e');
      return {};
    }
  }
}
