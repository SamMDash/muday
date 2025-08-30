import '../models/navigation_model.dart';

/// URL Service for generating consistent navigation URLs based on hierarchical structure
/// Aligned with backend navigationUtils.js URL generation patterns
///
/// This service helps construct URLs for different navigation levels:
/// - Primary Category URLs: e.g., /pages/{primaryCategory}
/// - Secondary Category URLs: e.g., /collections/{secondaryCategory}?division={primaryCategory}
/// - Tertiary Category URLs: e.g., /collections/{tertiaryCategory}?division={primaryCategory}&category={secondaryCategory}
class UrlService {
  // Base paths for different URL types (matching backend structure)
  static const String _basePrimaryPath = '/pages';
  static const String _baseCollectionPath = '/collections';
  static const String _baseFeaturedPath = '/collections/featured';

  /// Generates a URL for a primary category
  ///
  /// Example: `/pages/women`
  static String generatePrimaryCategoryUrl(String primaryCategory) {
    return '$_basePrimaryPath/${_generateSlug(primaryCategory)}';
  }

  /// Generates a URL for a secondary category with its primary category as query parameter
  ///
  /// Example: `/collections/clothing?division=women`
  static String generateSecondaryCategoryUrl(
    String secondaryCategory,
    String primaryCategory,
  ) {
    return '$_baseCollectionPath/${_generateSlug(secondaryCategory)}?division=${_generateSlug(primaryCategory)}';
  }

  /// Generates a URL for a tertiary category with both primary and secondary categories
  ///
  /// Example: `/collections/dresses?division=women&category=clothing`
  static String generateTertiaryCategoryUrl(
    String tertiaryCategory,
    String primaryCategory,
    String secondaryCategory,
  ) {
    return '$_baseCollectionPath/${_generateSlug(tertiaryCategory)}?division=${_generateSlug(primaryCategory)}&category=${_generateSlug(secondaryCategory)}';
  }

  /// Generates a URL for a navigation item based on its type and hierarchy
  ///
  /// This method intelligently determines what type of URL to generate based on the navigation item's attributes
  static String generateUrlForNavigationItem(CatalogItem item) {
    // Primary category (top level)
    if (item.categoryType == 'primary' ||
        (item.parentId == null && item.brand != null)) {
      return generatePrimaryCategoryUrl(item.name.toLowerCase());
    }

    // Secondary category with known primary category
    if (item.categoryType == 'secondary' ||
        (item.parentId != null && item.brand != null)) {
      return generateSecondaryCategoryUrl(item.name, item.brand!);
    }

    // Tertiary category with section-based categorization
    if (item.categoryType == 'tertiary' &&
        item.brand != null &&
        item.sectionName != null) {
      return generateTertiaryCategoryUrl(
        item.name,
        item.brand!,
        item.sectionName!,
      );
    }

    // Meta item (typically special collections)
    if (item.categoryType == 'meta' && item.brand != null) {
      // Special case for meta items - we use featured path
      return '$_baseFeaturedPath/${_generateSlug(item.name)}?division=${_generateSlug(item.brand!)}';
    }

    // Default fallback - just use name as path
    return '$_basePrimaryPath/${_generateSlug(item.name)}';
  }

  /// Generates a URL with multiple query parameters
  ///
  /// Example: `/collections/dresses?division=women&sort=newest&filter=inStock`
  static String generateUrlWithParams(
    String basePath,
    Map<String, String> params,
  ) {
    // First ensure the path has proper format, preserving slashes between segments
    String processedPath = basePath;
    if (processedPath.startsWith('/')) {
      processedPath = processedPath.substring(1);
    }

    // Now split the path and sanitize each segment individually
    final pathSegments = processedPath
        .split('/')
        .map((segment) => _generateSlug(segment))
        .join('/');

    if (params.isEmpty) {
      return '/$pathSegments';
    }

    final queryParams = params.entries
        .map((entry) => '${entry.key}=${_generateSlug(entry.value)}')
        .join('&');

    return '/$pathSegments?$queryParams';
  }

  /// Generate a URL-friendly slug from text (matching backend generateSlug function)
  ///
  /// Removes special characters, converts spaces to hyphens, and lowercases
  static String _generateSlug(String text) {
    return text
        .toLowerCase()
        .replaceAll(
          RegExp(r'[^a-z0-9 -]'),
          '',
        ) // Remove special characters except spaces and hyphens
        .replaceAll(RegExp(r'\s+'), '-') // Replace spaces with hyphens
        .replaceAll(RegExp(r'-+'), '-') // Replace multiple hyphens with single
        .replaceAll(RegExp(r'^-+|-+$'), ''); // Remove leading/trailing hyphens
  }

  /// Parse URL to extract primary category, secondary category, tertiary category and parameters
  ///
  /// Returns a map with 'primaryCategory', 'secondaryCategory', 'tertiaryCategory' and 'params' keys
  static Map<String, dynamic> parseNavigationUrl(String url) {
    final result = <String, dynamic>{
      'primaryCategory': null,
      'secondaryCategory': null,
      'tertiaryCategory': null,
      'params': <String, String>{},
      'breadcrumbs': <Map<String, String>>[],
    };

    // Split URL into path and query parts
    final urlParts = url.split('?');
    final path = urlParts[0].startsWith('/') ? urlParts[0] : '/${urlParts[0]}';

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
    final pathSegments = path
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .toList();

    if (pathSegments.isNotEmpty) {
      // First segment is the base path type (pages, collections)
      final baseType = pathSegments[0];

      if (baseType == 'pages' && pathSegments.length > 1) {
        result['primaryCategory'] = pathSegments[1];
        result['breadcrumbs'].add({'name': pathSegments[1], 'url': path});
      } else if (baseType == 'collections' && pathSegments.length > 1) {
        // For collections, the item name is the tertiary category
        result['tertiaryCategory'] = pathSegments[1];

        // Check for primary category in query params
        if (result['params'].containsKey('division')) {
          result['primaryCategory'] = result['params']['division'];
        }

        // Check for secondary category in query params
        if (result['params'].containsKey('category')) {
          result['secondaryCategory'] = result['params']['category'];
        }

        // Build breadcrumbs
        if (result['primaryCategory'] != null) {
          result['breadcrumbs'].add({
            'name': result['primaryCategory'],
            'url': '$_basePrimaryPath/${result['primaryCategory']}',
          });
        }
        if (result['secondaryCategory'] != null) {
          result['breadcrumbs'].add({
            'name': result['secondaryCategory'],
            'url':
                '$_baseCollectionPath/${result['secondaryCategory']}?division=${result['primaryCategory']}',
          });
        }
        result['breadcrumbs'].add({'name': pathSegments[1], 'url': path});
      }
    }

    return result;
  }
}
