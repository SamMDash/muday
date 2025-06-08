import '../models/navigation_model.dart';

/// URL Service for generating consistent URLs based on category hierarchy
/// 
/// This service helps construct URLs for different types of pages:
/// - Base Paths: e.g., /pages/{category} for primary categories 
/// - Collection Paths: e.g., /collections/{subcategory}?division={primaryCategory}
class UrlService {
  // Base paths for different URL types
  static const String _baseCategoryPath = '/pages';
  static const String _baseCollectionPath = '/collections';
  
  /// Generates a URL for a primary category
  /// 
  /// Example: `/pages/women`
  static String generatePrimaryCategoryUrl(String category) {
    return '$_baseCategoryPath/${_sanitizeUrlPart(category)}';
  }
  
  /// Generates a URL for a subcategory with its parent category as query parameter
  /// 
  /// Example: `/collections/dresses?division=women`
  static String generateSubcategoryUrl(String subcategory, String primaryCategory) {
    return '$_baseCollectionPath/${_sanitizeUrlPart(subcategory)}?division=${_sanitizeUrlPart(primaryCategory)}';
  }
  
  /// Generates a URL for a catalog item based on its type and hierarchy
  /// 
  /// This method intelligently determines what type of URL to generate based on the catalog item's attributes
  static String generateUrlForCatalogItem(CatalogItem item) {
    // Primary category (brand level)
    if (item.parentId == null && item.brand != null) {
      return generatePrimaryCategoryUrl(item.name.toLowerCase());
    }
    
    // Subcategory with known parent
    if (item.parentId != null && item.brand != null) {
      return generateSubcategoryUrl(item.name, item.brand!);
    }
    
    // Subcategory with section-based categorization
    if (item.categoryType == 'subcategory' && item.brand != null) {
      return generateSubcategoryUrl(item.name, item.brand!);
    }
    
    // Meta item (typically special collections)
    if (item.categoryType == 'meta' && item.brand != null) {
      // Special case for meta items - we use a different format
      return '$_baseCollectionPath/featured/${_sanitizeUrlPart(item.name)}?division=${_sanitizeUrlPart(item.brand!)}';
    }
    
    // Default fallback - just use name as path
    return '$_baseCategoryPath/${_sanitizeUrlPart(item.name)}';
  }
    /// Generates a URL with multiple query parameters
  /// 
  /// Example: `/collections/dresses?division=women&sort=newest&filter=inStock`
  static String generateUrlWithParams(String basePath, Map<String, String> params) {
    // First ensure the path has proper format, preserving slashes between segments
    String processedPath = basePath;
    if (processedPath.startsWith('/')) {
      processedPath = processedPath.substring(1);
    }
    
    // Now split the path and sanitize each segment individually
    final pathSegments = processedPath.split('/')
        .map((segment) => _sanitizeUrlPart(segment))
        .join('/');
    
    if (params.isEmpty) {
      return '/$pathSegments';
    }
    
    final queryParams = params.entries
      .map((entry) => '${entry.key}=${_sanitizeUrlPart(entry.value)}')
      .join('&');
      
    return '/$pathSegments?$queryParams';
  }
  
  /// Helper method to sanitize URL parts
  /// 
  /// Removes special characters, converts spaces to hyphens, and lowercases
  static String _sanitizeUrlPart(String input) {
    return input
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^\w\s-]'), '') // Remove special characters
      .replaceAll(RegExp(r'\s+'), '-'); // Replace spaces with hyphens
  }
  
  /// Parse URL to extract category, subcategory and parameters
  /// 
  /// Returns a map with 'category', 'subcategory' and 'params' keys
  static Map<String, dynamic> parseUrl(String url) {
    final result = <String, dynamic>{
      'category': null,
      'subcategory': null,
      'params': <String, String>{},
    };
    
    // Split URL into path and query parts
    final urlParts = url.split('?');
    final path = urlParts[0].startsWith('/') ? urlParts[0] : '/$urlParts[0]';
    
    // Extract query parameters if present
    if (urlParts.length > 1) {
      final queryString = urlParts[1];
      final params = queryString.split('&');
      
      for (final param in params) {
        final keyValue = param.split('=');
        if (keyValue.length == 2) {
          result['params'][keyValue[0]] = keyValue[1];
        }
      }
    }
    
    // Parse the path
    final pathSegments = path.split('/')
      .where((segment) => segment.isNotEmpty)
      .toList();
    
    if (pathSegments.isNotEmpty) {
      // First segment is the base path type (pages, collections)
      final baseType = pathSegments[0];
      
      if (baseType == 'pages' && pathSegments.length > 1) {
        result['category'] = pathSegments[1];
      } else if (baseType == 'collections' && pathSegments.length > 1) {
        result['subcategory'] = pathSegments[1];
        
        // Check for primary category in query params
        if (result['params'].containsKey('division')) {
          result['category'] = result['params']['division'];
        }
      }
    }
    
    return result;
  }
}
