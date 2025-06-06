/// Data models for admin dropdown options
/// These would typically come from your backend API
class AdminDropdownData {
  static const List<String> brands = [
    'WOMEN',
    'PLUS+CURVE',
    'MEN',
    'KIDS', 
    'BEAUTY',
  ];

  static const Map<String, List<String>> categoriesByBrand = {
    'WOMEN': [
      'Dresses',
      'Tops',
      'Bottoms',
      'Outerwear',
      'Activewear',
      'Intimates',
      'Swimwear',
      'Shoes',
      'Accessories',
    ],
    'PLUS+CURVE': [
      'Dresses',
      'Tops',
      'Bottoms', 
      'Outerwear',
      'Activewear',
      'Intimates',
      'Swimwear',
    ],
    'MEN': [
      'Shirts',
      'T-Shirts & Tanks',
      'Bottoms',
      'Outerwear',
      'Activewear',
      'Underwear',
      'Shoes',
      'Accessories',
    ],
    'KIDS': [
      'Girls',
      'Boys',
      'Baby',
      'Shoes',
      'Accessories',
    ],
    'BEAUTY': [
      'Makeup',
      'Skincare',
      'Hair Care',
      'Fragrance',
      'Tools & Accessories',
    ],
  };
  static const Map<String, List<String>> subcategoriesByCategory = {
    // Women's Categories
    'Dresses': [
      'Bodycon Dresses',
      'Maxi Dresses',
      'Mini Dresses',
      'Midi Dresses',
      'Party Dresses',
      'Casual Dresses',
      'Formal Dresses',
    ],
    'Tops': [
      'Blouses',
      'T-Shirts',
      'Tank Tops',
      'Crop Tops',
      'Sweaters',
      'Hoodies',
    ],
    'Bottoms': [
      'Jeans',
      'Leggings',
      'Shorts',
      'Skirts',
      'Pants',
      'Joggers',
    ],
    'Outerwear': [
      'Jackets',
      'Coats',
      'Blazers',
      'Cardigans',
    ],
    
    // Swimwear Categories (Fashion Nova style)
    'Swimwear': [
      'Shop All Swim',
      'New Arrivals',
      'Bikinis',
      'One Pieces',
      'Cover Ups',
      'Beach Accessories',
      'Sale Swim',
    ],
    
    // Activewear Categories
    'Activewear': [
      'Shop All Active',
      'Sports Bras',
      'Leggings',
      'Shorts',
      'Tops',
      'Sets',
      'Outerwear',
    ],
    
    // Intimates Categories
    'Intimates': [
      'Shop All Intimates',
      'Bras',
      'Panties',
      'Lingerie Sets',
      'Sleep & Lounge',
      'Shapewear',
    ],
    
    // Men's Categories  
    'Shirts': [
      'Dress Shirts',
      'Casual Shirts',
      'Polo Shirts',
    ],
    'T-Shirts & Tanks': [
      'Basic Tees',
      'Graphic Tees',
      'Tank Tops',
      'Long Sleeve',
    ],
    
    // Beauty Categories
    'Makeup': [
      'Face',
      'Eyes',
      'Lips',
      'Cheeks',
    ],
    'Skincare': [
      'Cleansers',
      'Moisturizers',
      'Serums',
      'Masks',
    ],
    
    // Kids Categories
    'Girls': [
      'Shop All Girls',
      'Dresses',
      'Tops',
      'Bottoms',
      'Outerwear',
      'Activewear',
    ],
    'Boys': [
      'Shop All Boys',
      'Shirts',
      'T-Shirts',
      'Bottoms',
      'Outerwear',
      'Activewear',
    ],
    
    // Add more as needed...
  };

  static const List<String> sizes = [
    'XXS',
    'XS', 
    'S',
    'M',
    'L',
    'XL',
    'XXL',
    'XXXL',
    // Numeric sizes
    '0',
    '2', 
    '4',
    '6',
    '8',
    '10',
    '12',
    '14',
    '16',
    '18',
    '20',
    // Shoe sizes
    '5',
    '5.5',
    '6',
    '6.5',
    '7',
    '7.5',
    '8',
    '8.5',
    '9',
    '9.5',
    '10',
    '10.5',
    '11',
  ];

  static const List<String> colors = [
    'Black',
    'White',
    'Gray',
    'Navy',
    'Red',
    'Pink',
    'Blue',
    'Green',
    'Yellow',
    'Orange',
    'Purple',
    'Brown',
    'Beige',
    'Tan',
    'Gold',
    'Silver',
    'Multi',
  ];

  static const List<String> commonTags = [
    'trending',
    'bestseller',
    'new-arrival',
    'sale',
    'limited-edition',
    'eco-friendly',
    'premium',
    'basic',
    'statement',
    'versatile',
    'party',
    'work',
    'casual',
    'formal',
    'vacation',
    'date-night',
  ];

  /// Get categories for a specific brand
  static List<String> getCategoriesForBrand(String brand) {
    return categoriesByBrand[brand] ?? [];
  }
  /// Get subcategories for a specific category
  static List<String> getSubcategoriesForCategory(String category) {
    return subcategoriesByCategory[category] ?? [];
  }

  /// Get structured subcategories with grouping (Fashion Nova style)
  /// This returns a map with section headers and their subcategories
  static Map<String, List<String>> getStructuredSubcategories(String category) {
    switch (category.toLowerCase()) {
      case 'swimwear':
        return {
          'Shop by Style': [
            'Shop All Swim',
            'New Arrivals',
            'Bikinis',
            'One Pieces',
            'Cover Ups',
          ],
          'Shop by Coverage': [
            'Full Coverage',
            'Medium Coverage', 
            'Minimal Coverage',
            'High Cut',
            'Brazilian',
          ],
          'Shop by Trend': [
            'Neon Brights',
            'Tie Dye',
            'Animal Print',
            'Metallic',
            'Solid Colors',
          ],
          'Accessories': [
            'Beach Bags',
            'Sun Hats',
            'Sunglasses',
            'Beach Towels',
            'Flip Flops',
          ],
        };
      case 'activewear':
        return {
          'Shop by Category': [
            'Shop All Active',
            'Sports Bras',
            'Leggings',
            'Shorts',
            'Tops',
            'Sets',
          ],
          'Shop by Activity': [
            'Yoga',
            'Running',
            'Gym',
            'Pilates',
            'Dance',
            'Loungewear',
          ],
          'Shop by Feature': [
            'High Waisted',
            'Seamless',
            'Compression',
            'Moisture Wicking',
            'Squat Proof',
          ],
        };
      case 'dresses':
        return {
          'Shop by Style': [
            'Shop All Dresses',
            'Bodycon',
            'Maxi',
            'Mini',
            'Midi',
          ],
          'Shop by Occasion': [
            'Party Dresses',
            'Casual',
            'Work',
            'Date Night',
            'Wedding Guest',
          ],
          'Shop by Trend': [
            'New Arrivals',
            'Trending Now',
            'Bestsellers',
            'Sale',
          ],
        };
      default:
        // Return simple list as single section for categories without special structure
        final subcats = getSubcategoriesForCategory(category);
        return subcats.isEmpty ? {} : {'Shop All': subcats};
    }
  }

  /// Check if a category has structured subcategories
  static bool hasStructuredSubcategories(String category) {
    const structuredCategories = ['swimwear', 'activewear', 'dresses'];
    return structuredCategories.contains(category.toLowerCase());
  }

  /// Validate if a brand-category-subcategory combination is valid
  static bool isValidCombination(String brand, String category, String subcategory) {
    if (!brands.contains(brand)) return false;
    if (!getCategoriesForBrand(brand).contains(category)) return false;
    if (!getSubcategoriesForCategory(category).contains(subcategory)) return false;
    return true;
  }
}
