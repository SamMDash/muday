import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/models/category_tree_model.dart';

/// Category repository for handling API calls
class CategoryRepository {
  final String baseUrl;
  final http.Client httpClient;
  
  CategoryRepository({
    required this.baseUrl,
    http.Client? httpClient,
  }) : httpClient = httpClient ?? http.Client();
  
  /// Get all categories with hierarchical structure
  Future<List<CategoryTreeModel>> getCategories({
    String? brand,
    bool includeHidden = false,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/categories').replace(
        queryParameters: {
          if (brand != null) 'brand': brand,
          if (includeHidden) 'includeHidden': 'true',
        },
      );
      
      final response = await httpClient.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CategoryTreeModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load categories: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching categories: $e');
    }
  }
  
  /// Get categories for a specific brand
  Future<List<CategoryTreeModel>> getCategoriesForBrand(String brand) async {
    return getCategories(brand: brand);
  }
  
  /// Get category tree structure (hierarchical)
  Future<List<CategoryTreeModel>> getCategoryTree({
    String? brand,
    int? maxDepth,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/categories/tree').replace(
        queryParameters: {
          if (brand != null) 'brand': brand,
          if (maxDepth != null) 'maxDepth': maxDepth.toString(),
        },
      );
      
      final response = await httpClient.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CategoryTreeModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load category tree: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching category tree: $e');
    }
  }
  
  /// Get subcategories for a specific category
  Future<List<CategoryTreeModel>> getSubcategories(String categoryId) async {
    try {
      final response = await httpClient.get(
        Uri.parse('$baseUrl/api/categories/$categoryId/subcategories'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CategoryTreeModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load subcategories: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching subcategories: $e');
    }
  }
  
  /// Get category by ID
  Future<CategoryTreeModel?> getCategoryById(String id) async {
    try {
      final response = await httpClient.get(
        Uri.parse('$baseUrl/api/categories/$id'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return CategoryTreeModel.fromJson(data);
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw Exception('Failed to load category: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching category: $e');
    }
  }
  
  /// Create a new category (admin only)
  Future<CategoryTreeModel> createCategory(CategoryTreeModel category) async {
    try {
      final response = await httpClient.post(
        Uri.parse('$baseUrl/api/categories'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(category.toJson()),
      );
      
      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        return CategoryTreeModel.fromJson(data);
      } else {
        throw Exception('Failed to create category: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error creating category: $e');
    }
  }
  
  /// Update an existing category (admin only)
  Future<CategoryTreeModel> updateCategory(CategoryTreeModel category) async {
    try {
      final response = await httpClient.put(
        Uri.parse('$baseUrl/api/categories/${category.id}'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(category.toJson()),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return CategoryTreeModel.fromJson(data);
      } else {
        throw Exception('Failed to update category: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error updating category: $e');
    }
  }
  
  /// Delete a category (admin only)
  Future<void> deleteCategory(String id) async {
    try {
      final response = await httpClient.delete(
        Uri.parse('$baseUrl/api/categories/$id'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to delete category: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error deleting category: $e');
    }
  }
  
  /// Reorder categories (admin only)
  Future<void> reorderCategories(List<String> categoryIds) async {
    try {
      final response = await httpClient.put(
        Uri.parse('$baseUrl/api/categories/reorder'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'categoryIds': categoryIds}),
      );
      
      if (response.statusCode != 200) {
        throw Exception('Failed to reorder categories: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error reordering categories: $e');
    }
  }
  
  /// Import template categories for a brand (admin only)
  Future<List<CategoryTreeModel>> importTemplateCategories({
    required String brand,
    bool overwrite = false,
  }) async {
    try {
      final response = await httpClient.post(
        Uri.parse('$baseUrl/api/categories/import-template'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'brand': brand,
          'overwrite': overwrite,
        }),
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => CategoryTreeModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to import template: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error importing template: $e');
    }
  }
  
  /// Dispose resources
  void dispose() {
    httpClient.close();
  }
}
