import '../models/catalog_item.dart';

/// Catalog Service for store navigation
/// Handles both static data and dynamic API calls
class CatalogService {
  static const Map<String, String> _brandMappings = {
    'WOMEN': 'women',
    'MEN': 'men',
    'KIDS': 'kids',
    'BEAUTY': 'beauty',
    'PLUS+CURVE': 'women', // Uses same categories as women
  };

  /// Store Categories Data (embedded for offline support)
  static const Map<String, dynamic> _storeCategories = {
    'women': {
      'NEW IN': {
        'metaItems': [
          'Shop All New In',
          'New In This Week',
          'Back In Stock',
          'Best Sellers',
          'Coming Soon',
        ],
        'sections': {
          'By Category': [
            'New In Matching Sets',
            'New In Dresses',
            'New In Tops',
            'New In Bottoms',
            'New In Jeans',
            'New In Shoes',
            'New In Nova Luxe',
            'New In Jumpsuits',
            'New In Rompers',
            'New In Jackets',
            'New In Sweaters',
            'New In Swimwear',
            'New In Accessories',
            'New In Lingerie',
          ],
        },
      },
      'CLOTHING': {
        'metaItems': ['All Clothing'],
        'sections': {
          'Shop By Category': [
            'Tops',
            'Matching Sets',
            'Dresses',
            'Bottoms',
            'Jeans',
            'Jackets',
            'Graphics',
            'Sweaters',
            'Jumpsuits',
            'Rompers',
            'Skirts',
            'Swimwear',
            'Activewear',
            'Loungewear',
            'Scrubs',
            'Gift Bags',
          ],
          'Shop By Occasion': [
            'Going Out Outfits',
            'Vacation Outfits',
            'Office Outfits',
            'Graduation Outfits',
            'Everyday Outfits',
            'Date Night Outfits',
            'Concert Outfits',
            'Prom & Party Outfits',
          ],
          'Shop By Trend': [
            'The White Affair',
            'Pride Shop',
            'Island Escape',
            'Hotel Paradiso',
            'Florals',
            'Fresh Pastels',
            'Resort',
            'Linen',
            'Crochet',
            'Snatched',
            'Boho Chic',
            'Old Money',
            'Leopard',
            'Femme & Flirty',
            'Y2K Brands',
          ],
        },
      },
      'SALE': {
        'metaItems': [
          'Shop All Sale',
          '80% Blowout Sale',
          'New To Sale',
        ],
        'sections': {
          'Shop By Price': [
            '\$5 & Under Sale',
            '\$9 & Under Sale',
            '\$15 & Under Sale',
            '\$18 & Under Sale',
          ],
          'Shop By Category': [
            'Sale Matching Sets',
            'Sale Dresses',
            'Sale Tops',
            'Sale Bottoms',
            'Sale Jeans',
            'Sale Jumpsuits',
            'Sale Rompers',
            'Sale Shoes',
            'Sale Accessories',
            'Sale Swimwear',
            'Sale Lingerie',
            'Sale Jackets',
            'Sale Sweaters',
          ],
        },
      },
      'NOVA DEALS': {
        'metaItems': ['Shop All Deals'],
        'sections': {
          'Shop by Category': [
            'Dress Deals',
            'Tops Deals',
            'Jeans Deals',
            'Bottoms Deals',
            'Swim Deals',
            'Hoodies & Jogger Deals',
            'Matching Set Deals',
            'Jumpsuit Deals',
            'Shoe Deals',
            'Lingerie Deals',
            'Sleepwear Deals',
            'Accessory Deals',
            'Scrubs',
          ],
          'Shop by Price': [
            '\$5 & Under Deals',
            '\$10 & Under Deals',
            '\$15 & Under Deals',
            '\$20 & Under Deals',
            '\$25 & Under Deals',
          ],
        },
      },
      'SWIM': {
        'metaItems': ['Shop All Swimwear'],
        'sections': {
          'Shop by Style': [
            'Bikinis',
            'One Pieces',
            'Cover Ups',
            'Beach Accessories',
            'Swim Sets',
            'High Waisted',
            'Brazilian Cut',
            'Triangle Tops',
            'Bandeau Tops',
          ],
          'Shop by Size': [
            'XS-S Swim',
            'M-L Swim',
            'XL-XXL Swim',
            'Plus Size Swim',
          ],
        },
      },
      'DRESSES': {
        'metaItems': ['Shop All Dresses'],
        'sections': {
          'Shop by Style': [
            'Bodycon Dresses',
            'Maxi Dresses',
            'Mini Dresses',
            'Midi Dresses',
            'Party Dresses',
            'Casual Dresses',
            'Formal Dresses',
            'Wedding Guest Dresses',
          ],
          'Shop by Occasion': [
            'Date Night',
            'Party',
            'Work',
            'Vacation',
            'Wedding Guest',
            'Prom',
          ],
        },
      },
      'MATCHING SETS': {
        'metaItems': ['Shop All Matching Sets'],
        'sections': {
          'Shop by Style': [
            'Two Piece Sets',
            'Crop Top Sets',
            'Skirt Sets',
            'Pant Sets',
            'Short Sets',
            'Lounge Sets',
            'Active Sets',
          ],
        },
      },
      'TOPS': {
        'metaItems': ['Shop All Tops'],
        'sections': {
          'Shop by Style': [
            'Crop Tops',
            'Blouses',
            'Tank Tops',
            'T-Shirts',
            'Bodysuits',
            'Sweaters',
            'Hoodies',
            'Jackets',
          ],
        },
      },
      'JEANS': {
        'metaItems': ['Shop All Jeans'],
        'sections': {
          'Shop by Fit': [
            'Skinny Jeans',
            'High Waisted',
            'Mom Jeans',
            'Boyfriend Jeans',
            'Straight Leg',
            'Bootcut',
            'Wide Leg',
            'Flare Jeans',
          ],
          'Shop by Wash': [
            'Light Wash',
            'Medium Wash',
            'Dark Wash',
            'Black Jeans',
            'White Jeans',
          ],
        },
      },
      'SHOES': {
        'metaItems': ['Shop All Shoes'],
        'sections': {
          'Shop by Style': [
            'Heels',
            'Boots',
            'Sneakers',
            'Sandals',
            'Flats',
            'Platforms',
            'Wedges',
          ],
          'Shop by Occasion': [
            'Party Shoes',
            'Work Shoes',
            'Casual Shoes',
            'Athletic Shoes',
          ],
        },
      },
      'ACCESSORIES': {
        'metaItems': ['Shop All Accessories'],
        'sections': {
          'Shop by Category': [
            'Jewelry',
            'Bags',
            'Sunglasses',
            'Hair Accessories',
            'Belts',
            'Hats',
            'Scarves',
            'Phone Cases',
          ],
        },
      },
      'LINGERIE': {
        'metaItems': ['Shop All Lingerie'],
        'sections': {
          'Shop by Category': [
            'Bras',
            'Panties',
            'Lingerie Sets',
            'Sleepwear',
            'Shapewear',
            'Robes',
          ],
        },
      },
      'NOVA LUXE': {
        'metaItems': ['Shop All Nova Luxe'],
        'sections': {
          'Shop by Category': [
            'Luxe Dresses',
            'Luxe Tops',
            'Luxe Sets',
            'Luxe Outerwear',
            'Luxe Accessories',
          ],
        },
      },
    },
    'men': {
      'NEW IN': {
        'metaItems': [
          'Shop All New In',
          'New In This Week',
          'Back In Stock',
          'Best Sellers',
        ],
        'sections': {
          'By Category': [
            'New In Tops',
            'New In Bottoms',
            'New In Jeans',
            'New In Shoes',
            'New In Accessories',
            'New In Activewear',
          ],
        },
      },
      'CLOTHING': {
        'metaItems': ['All Clothing'],
        'sections': {
          'Shop By Category': [
            'Tops',
            'Bottoms',
            'Jeans',
            'Jackets',
            'Activewear',
            'Underwear',
            'Swimwear',
          ],
          'Shop By Occasion': [
            'Casual',
            'Work',
            'Gym',
            'Party',
            'Date Night',
          ],
        },
      },
      'TOPS': {
        'metaItems': ['Shop All Tops'],
        'sections': {
          'Shop by Style': [
            'T-Shirts',
            'Hoodies',
            'Sweaters',
            'Button-Ups',
            'Tank Tops',
            'Polo Shirts',
            'Graphic Tees',
          ],
        },
      },
      'BOTTOMS': {
        'metaItems': ['Shop All Bottoms'],
        'sections': {
          'Shop by Style': [
            'Jeans',
            'Joggers',
            'Shorts',
            'Chinos',
            'Sweatpants',
            'Cargo Pants',
          ],
        },
      },
      'SHOES': {
        'metaItems': ['Shop All Shoes'],
        'sections': {
          'Shop by Style': [
            'Sneakers',
            'Boots',
            'Dress Shoes',
            'Sandals',
            'Athletic Shoes',
            'Casual Shoes',
          ],
        },
      },
      'ACCESSORIES': {
        'metaItems': ['Shop All Accessories'],
        'sections': {
          'Shop by Category': [
            'Watches',
            'Jewelry',
            'Bags',
            'Sunglasses',
            'Hats',
            'Belts',
            'Wallets',
          ],
        },
      },
      'SALE': {
        'metaItems': [
          'Shop All Sale',
          'New To Sale',
        ],
        'sections': {
          'Shop By Category': [
            'Sale Tops',
            'Sale Bottoms',
            'Sale Jeans',
            'Sale Shoes',
            'Sale Accessories',
          ],
        },
      },
    },
    'kids': {
      'NEW IN': {
        'metaItems': [
          'Shop All New In',
          'New In This Week',
        ],
        'sections': {
          'By Category': [
            'New In Girls',
            'New In Boys',
            'New In Baby',
            'New In Shoes',
          ],
        },
      },
      'GIRLS': {
        'metaItems': ['Shop All Girls'],
        'sections': {
          'Shop by Category': [
            'Dresses',
            'Tops',
            'Bottoms',
            'Sets',
            'Shoes',
            'Accessories',
          ],
          'Shop by Age': [
            'Baby (0-24m)',
            'Toddler (2T-4T)',
            'Little Kids (4-6X)',
            'Big Kids (7-16)',
          ],
        },
      },
      'BOYS': {
        'metaItems': ['Shop All Boys'],
        'sections': {
          'Shop by Category': [
            'Tops',
            'Bottoms',
            'Sets',
            'Shoes',
            'Accessories',
          ],
          'Shop by Age': [
            'Baby (0-24m)',
            'Toddler (2T-4T)',
            'Little Kids (4-6X)',
            'Big Kids (7-16)',
          ],
        },
      },
      'BABY': {
        'metaItems': ['Shop All Baby'],
        'sections': {
          'Shop by Category': [
            'Onesies',
            'Outfits',
            'Sleepwear',
            'Accessories',
          ],
        },
      },
      'SALE': {
        'metaItems': ['Shop All Kids Sale'],
        'sections': {
          'Shop by Category': [
            'Girls Sale',
            'Boys Sale',
            'Baby Sale',
            'Shoes Sale',
          ],
        },
      },
    },
    'beauty': {
      'NEW IN': {
        'metaItems': [
          'Shop All New In',
          'New Arrivals',
          'Best Sellers',
        ],
        'sections': {
          'By Category': [
            'New In Makeup',
            'New In Skincare',
            'New In Hair',
            'New In Tools',
          ],
        },
      },
      'MAKEUP': {
        'metaItems': ['Shop All Makeup'],
        'sections': {
          'Shop by Category': [
            'Face',
            'Eyes',
            'Lips',
            'Cheeks',
            'Tools & Brushes',
          ],
          'Shop by Brand': [
            'Nova Beauty',
            'Fenty Beauty',
            'Rare Beauty',
            'Glossier',
          ],
        },
      },
      'SKINCARE': {
        'metaItems': ['Shop All Skincare'],
        'sections': {
          'Shop by Category': [
            'Cleansers',
            'Moisturizers',
            'Serums',
            'Masks',
            'Sunscreen',
          ],
          'Shop by Concern': [
            'Anti-Aging',
            'Acne',
            'Brightening',
            'Hydration',
          ],
        },
      },
      'HAIR': {
        'metaItems': ['Shop All Hair'],
        'sections': {
          'Shop by Category': [
            'Shampoo & Conditioner',
            'Styling Products',
            'Hair Tools',
            'Hair Accessories',
          ],
        },
      },
      'FRAGRANCE': {
        'metaItems': ['Shop All Fragrance'],
        'sections': {
          'Shop by Type': [
            'Perfume',
            'Body Spray',
            'Body Lotion',
            'Gift Sets',
          ],
        },
      },
      'SALE': {
        'metaItems': ['Shop All Beauty Sale'],
        'sections': {
          'Shop by Category': [
            'Makeup Sale',
            'Skincare Sale',
            'Hair Sale',
            'Fragrance Sale',
          ],
        },
      },
    },
  };

  /// Get all available brands
  static List<String> getAllBrands() {
    return _brandMappings.keys.toList();
  }

  /// Get main categories for a brand
  static List<CatalogItem> getCategoriesForBrand(String brand) {
    final normalizedBrand = _brandMappings[brand.toUpperCase()];
    if (normalizedBrand == null) return [];

    final brandData = _storeCategories[normalizedBrand] as Map<String, dynamic>?;
    if (brandData == null) return [];

    return brandData.keys.map((categoryName) {
      final categoryData = brandData[categoryName] as Map<String, dynamic>;
      return CatalogItem.fromFashionNovaJson(categoryName, categoryData, brand);
    }).toList();
  }

  /// Get specific category structure
  static CatalogItem? getCategoryStructure(String brand, String categoryName) {
    final categories = getCategoriesForBrand(brand);
    return categories.firstWhere(
      (cat) => cat.name.toUpperCase() == categoryName.toUpperCase(),
      orElse: () => categories.first,
    );
  }

  /// Get all subcategories for a category (flattened)
  static List<CatalogItem> getSubcategories(String brand, String categoryName) {
    final category = getCategoryStructure(brand, categoryName);
    if (category == null) return [];

    List<CatalogItem> subcategories = [];

    // Add meta items
    for (String metaItem in category.metaItems) {
      subcategories.add(CatalogItem.fromMetaItem(metaItem, categoryName, brand));
    }

    // Add section items
    category.sections.forEach((sectionName, items) {
      for (String item in items) {
        subcategories.add(CatalogItem.fromSectionItem(item, categoryName, sectionName, brand));
      }
    });

    return subcategories;
  }
  /// Get flat list of all categories and subcategories
  static List<CatalogItem> getFlatCategoriesList(String brand) {
    final categories = getCategoriesForBrand(brand);
    List<CatalogItem> flatList = [];

    // Add main categories
    flatList.addAll(categories);

    // Add all subcategories
    for (CatalogItem category in categories) {
      flatList.addAll(getSubcategories(brand, category.name));
    }

    return flatList;
  }

  /// Get all brands as CatalogItem list
  static List<CatalogItem> getBrands() {
    return getBrandNavigationCategories();
  }

  /// Get sections for a specific brand and category
  static List<CatalogItem> getSectionsForCategory(String brand, String categoryName) {
    final category = getCategoryStructure(brand, categoryName);
    if (category == null) return [];

    List<CatalogItem> sections = [];

    // Add section items
    category.sections.forEach((sectionName, items) {
      for (String item in items) {
        sections.add(CatalogItem.fromSectionItem(item, categoryName, sectionName, brand));
      }
    });

    return sections;
  }

  /// Get brand categories for navigation (backward compatibility)
  static List<CatalogItem> getBrandNavigationCategories() {
    return [
      CatalogItem(
        id: 'women',
        name: 'WOMEN',
        isSelected: true,
        categoryType: 'brand',
      ),
      CatalogItem(
        id: 'plus_curve',
        name: 'PLUS+CURVE',
        categoryType: 'brand',
      ),
      CatalogItem(
        id: 'men',
        name: 'MEN',
        categoryType: 'brand',
      ),
      CatalogItem(
        id: 'kids',
        name: 'KIDS',
        categoryType: 'brand',
      ),
      CatalogItem(
        id: 'beauty',
        name: 'BEAUTY',
        categoryType: 'brand',
      ),
    ];
  }

  /// Search categories by name
  static List<CatalogItem> searchCategories(String query, {String? brand}) {
    if (query.isEmpty) return [];

    final searchQuery = query.toLowerCase();
    List<CatalogItem> allCategories = [];

    if (brand != null) {
      allCategories = getFlatCategoriesList(brand);
    } else {
      // Search across all brands
      for (String brandName in getAllBrands()) {
        allCategories.addAll(getFlatCategoriesList(brandName));
      }
    }

    return allCategories
        .where((category) => category.name.toLowerCase().contains(searchQuery))
        .toList();
  }

  /// Check if category should be highlighted
  static bool shouldHighlightCategory(String categoryName) {
    const highlightedCategories = ['SALE', 'NOVA DEALS', 'SWIM', 'BEAUTY'];
    return highlightedCategories.contains(categoryName.toUpperCase());
  }

  /// Get highlight color for special categories
  static String? getHighlightColor(String categoryName) {
    switch (categoryName.toUpperCase()) {
      case 'SALE':
        return '#FF0000'; // Red
      case 'NOVA DEALS':
        return '#FF8C00'; // Orange
      case 'SWIM':
        return '#0080FF'; // Blue
      case 'BEAUTY':
        return '#800080'; // Purple
      default:
        return null;
    }
  }
}
