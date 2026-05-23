import 'package:zemen/core/utils/app_logger.dart';

final _logger = AppLogger.getModuleLogger('ProductOptionsFetcher');

/// Handles fetching product options from various endpoints
class ProductOptionsFetcher {
  final Function(bool) getCategories;
  final Function(bool) getBrands;
  final Function(bool) getSizes;
  final Function(bool) getColors;
  final Function(bool) getMaterials;
  final Function(bool) getMainCategories;
  final Function(bool) getSubCategories;
  final Function(bool) getSections;
  final Function(bool) getStyles;
  final Function(bool) getOccasions;
  final Function(bool) getTags;
  final Function(bool) getHierarchicalCategories;

  ProductOptionsFetcher({
    required this.getCategories,
    required this.getBrands,
    required this.getSizes,
    required this.getColors,
    required this.getMaterials,
    required this.getMainCategories,
    required this.getSubCategories,
    required this.getSections,
    required this.getStyles,
    required this.getOccasions,
    required this.getTags,
    required this.getHierarchicalCategories,
  });

  /// Fetch all product options concurrently with error handling
  Future<Map<String, dynamic>> fetchAllOptions({
    bool useCache = true,
    required Map<String, dynamic> Function() getDefaultOptions,
  }) async {
    try {
      _logger.i('Loading product options from individual endpoints...');

      final futures = _createOptionsFutures(useCache);
      final results = await Future.wait(futures);

      return _buildOptionsMap(results, useCache);
    } catch (e) {
      _logger.e('Error fetching product options: $e');
      return getDefaultOptions();
    }
  }

  /// Create list of futures for fetching options
  List<Future> _createOptionsFutures(bool useCache) {
    return [
      _safelyFetchOption(() => getCategories(useCache), 'categories'),
      _safelyFetchOption(() => getBrands(useCache), 'brands'),
      _safelyFetchOption(() => getSizes(useCache), 'sizes'),
      _safelyFetchOption(() => getColors(useCache), 'colors'),
      _safelyFetchOption(() => getMaterials(useCache), 'materials'),
      _safelyFetchOption(() => getMainCategories(useCache), 'mainCategories'),
      _safelyFetchOption(() => getSubCategories(useCache), 'subCategories'),
      _safelyFetchOption(() => getSections(useCache), 'sections'),
      _safelyFetchOption(() => getStyles(useCache), 'styles'),
      _safelyFetchOption(() => getOccasions(useCache), 'occasions'),
      _safelyFetchOption(() => getTags(useCache), 'tags'),
      _safelyFetchOption(
        () => getHierarchicalCategories(useCache),
        'hierarchicalCategories',
      ),
    ];
  }

  /// Safely fetch an option with error handling
  Future<dynamic> _safelyFetchOption(
    Future<dynamic> Function() fetchFunction,
    String optionType,
  ) async {
    try {
      return await fetchFunction();
    } catch (e) {
      _logger.w('Failed to fetch $optionType: $e');
      return _getDefaultForType(optionType);
    }
  }

  /// Build the options map from results
  Map<String, dynamic> _buildOptionsMap(List<dynamic> results, bool useCache) {
    final optionKeys = [
      'categories',
      'brands',
      'sizes',
      'colors',
      'materials',
      'mainCategories',
      'subCategories',
      'sections',
      'styles',
      'occasions',
      'tags',
      'hierarchicalCategories',
    ];

    final options = <String, dynamic>{};
    for (int i = 0; i < optionKeys.length && i < results.length; i++) {
      options[optionKeys[i]] = results[i];
    }

    return options;
  }

  /// Get default value for specific option type
  dynamic _getDefaultForType(String optionType) {
    switch (optionType) {
      case 'categories':
        return _getDefaultCategories();
      case 'brands':
        return _getDefaultBrands();
      case 'sizes':
        return _getDefaultSizes();
      case 'colors':
        return _getDefaultColors();
      case 'materials':
        return _getDefaultMaterials();
      case 'mainCategories':
        return _getDefaultMainCategories();
      case 'subCategories':
        return _getDefaultSubCategories();
      case 'sections':
        return _getDefaultSections();
      case 'styles':
        return _getDefaultStyles();
      case 'occasions':
        return _getDefaultOccasions();
      case 'tags':
        return _getDefaultTags();
      case 'hierarchicalCategories':
        return _getDefaultHierarchicalCategories();
      default:
        return [];
    }
  }

  // Default value methods (keeping them here to centralize)
  List<String> _getDefaultCategories() => [
    'Men\'s Clothing',
    'Women\'s Clothing',
    'Children\'s Clothing',
    'Shoes',
    'Accessories',
    'Electronics',
    'Home & Garden',
    'Sports & Outdoors',
    'Beauty & Personal Care',
    'Books & Media',
    'Toys & Games',
    'Health & Wellness',
  ];

  List<String> _getDefaultBrands() => [
    'Nike',
    'Adidas',
    'H&M',
    'Zara',
    'Uniqlo',
    'Gap',
    'Levi\'s',
    'Calvin Klein',
    'Tommy Hilfiger',
    'Puma',
    'Reebok',
    'Under Armour',
    'The North Face',
    'Patagonia',
    'Columbia',
    'Generic Brand',
    'Local Brand',
    'Other',
  ];

  List<String> _getDefaultSizes() => [
    'XXS',
    'XS',
    'S',
    'M',
    'L',
    'XL',
    'XXL',
    'XXXL',
    '28',
    '30',
    '32',
    '34',
    '36',
    '38',
    '40',
    '42',
    '44',
    '46',
    '48',
    '50',
    'One Size',
    'Free Size',
  ];

  List<String> _getDefaultColors() => [
    'Black',
    'White',
    'Red',
    'Blue',
    'Green',
    'Yellow',
    'Orange',
    'Purple',
    'Pink',
    'Brown',
    'Gray',
    'Navy',
    'Beige',
    'Khaki',
    'Maroon',
    'Turquoise',
    'Lavender',
    'Gold',
    'Silver',
    'Multi-color',
  ];

  List<String> _getDefaultMaterials() => [
    'Cotton',
    'Polyester',
    'Denim',
    'Leather',
    'Silk',
    'Wool',
    'Linen',
    'Spandex',
    'Nylon',
    'Rayon',
    'Cashmere',
    'Velvet',
    'Chiffon',
    'Satin',
    'Canvas',
    'Fleece',
    'Mesh',
    'Synthetic',
    'Blend',
    'Other',
  ];

  List<String> _getDefaultMainCategories() => [
    'CHIFFON',
    'HABESHA KEMIS',
    'LEATHER',
    'JEWELLERY',
    'OTHERS',
  ];

  List<String> _getDefaultSubCategories() => [
    'TRADITIONAL DRESS',
    'CULTURAL ACCESSORIES',
    'WEDDING KEMIS',
    'CASUAL KEMIS',
    'DRESSES',
    'SCARVES',
    'EVENING WEAR',
    'CASUAL WEAR',
    'BAGS',
    'BELTS',
    'SHOES',
    'JACKETS',
    'NECKLACES',
    'EARRINGS',
    'BRACELETS',
    'RINGS',
    'GENERAL',
  ];

  List<String> _getDefaultSections() => [
    'Tops',
    'Bottoms',
    'Dresses',
    'Outerwear',
    'Underwear',
    'Sleepwear',
    'Activewear',
    'Swimwear',
    'Formal',
    'Casual',
  ];

  List<String> _getDefaultStyles() => [
    'Casual',
    'Formal',
    'Business',
    'Sporty',
    'Trendy',
    'Classic',
    'Vintage',
    'Bohemian',
    'Minimalist',
    'Edgy',
    'Romantic',
    'Urban',
    'Preppy',
    'Gothic',
    'Hip Hop',
  ];

  List<String> _getDefaultOccasions() => [
    'Everyday',
    'Work',
    'Party',
    'Wedding',
    'Date Night',
    'Vacation',
    'Sports',
    'Gym',
    'Beach',
    'Shopping',
    'School',
    'Travel',
    'Festival',
    'Holiday',
    'Special Event',
  ];

  List<String> _getDefaultTags() => [
    'new',
    'bestseller',
    'sale',
    'limited edition',
    'eco-friendly',
    'organic',
    'handmade',
    'imported',
    'local',
    'premium',
    'budget-friendly',
    'designer',
    'vintage',
    'seasonal',
  ];

  Map<String, dynamic> _getDefaultHierarchicalCategories() => {
    'Chiffon': {
      'Clothing': ['Shirts', 'Pants', 'Suits', 'Outerwear', 'Underwear'],
      'Shoes': ['Sneakers', 'Dress Shoes', 'Boots', 'Sandals'],
      'Accessories': ['Watches', 'Belts', 'Wallets', 'Ties'],
    },
    'Habesha Kemis': {
      'Clothing': ['Tops', 'Dresses', 'Skirts', 'Pants', 'Outerwear'],
      'Shoes': ['Heels', 'Flats', 'Sneakers', 'Boots', 'Sandals'],
      'Accessories': ['Jewelry', 'Bags', 'Scarves', 'Sunglasses'],
    },
    'Leather': {
      'Clothing': ['Tops', 'Bottoms', 'Outerwear', 'Underwear'],
      'Shoes': ['Sneakers', 'Sandals', 'Boots'],
      'Accessories': ['Hats', 'Bags', 'Toys'],
    },
  };
}
