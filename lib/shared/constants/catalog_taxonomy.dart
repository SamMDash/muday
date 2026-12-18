/// Canonical product categories shared by navigation, product forms, and filters.
class CatalogTaxonomy {
  static const primaryCategories = <String>[
    'HABESHA DRESS',
    'CHIFFON',
    'LEATHER',
    'JEWELRIES',
    'OTHERS',
  ];

  static const subcategories = <String, List<String>>{
    'HABESHA DRESS': [
      "MEN'S HABESHA WEAR",
      'CASUAL HABESHA DRESS',
      'WEDDING HABESHA DRESS',
      'MODERN HABESHA DRESS',
    ],
    'CHIFFON': ['DRESSES', 'SCARVES', 'EVENING WEAR', 'CASUAL WEAR'],
    'LEATHER': ['JACKET', 'BAGS', 'SHOES', 'LEATHER ACCESSORIES'],
    'JEWELRIES': ['NECKLACE', 'BRACELET', 'RINGS', 'EARRING'],
    'OTHERS': ['ARTS', 'BOOKS', 'HOME DECOR', 'MISCELLANEOUS'],
  };

  static String normalizePrimary(String value) {
    final normalized = value.trim().toUpperCase();
    if (normalized == 'HABESHA KEMIS') return 'HABESHA DRESS';
    if (normalized == 'JEWELLERY' || normalized == 'JEWELRY') {
      return 'JEWELRIES';
    }
    return normalized;
  }

  static List<String> subcategoriesFor(String primary) {
    return subcategories[normalizePrimary(primary)] ?? const ['GENERAL'];
  }
}
