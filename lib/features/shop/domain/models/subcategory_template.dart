class SubcategoryTemplate {
  final String id;
  final String name;
  final List<SubcategoryGroup> groups;

  const SubcategoryTemplate({
    required this.id,
    required this.name,
    required this.groups,
  });
}

class SubcategoryGroup {
  final String title;
  final List<SubcategoryItem> items;

  const SubcategoryGroup({
    required this.title,
    required this.items,
  });
}

class SubcategoryItem {
  final String name;
  final String filterProperty;
  final List<String> filterValues;
  final String? imageUrl;

  const SubcategoryItem({
    required this.name,
    required this.filterProperty,
    required this.filterValues,
    this.imageUrl,
  });
}

// Predefined templates that can be assigned to categories
class SubcategoryTemplates {
  static const swimmingTemplate = SubcategoryTemplate(
    id: 'swimming',
    name: 'Swimming/Beach',
    groups: [
      SubcategoryGroup(
        title: 'Shop by Style',
        items: [
          SubcategoryItem(
            name: 'Bikinis',
            filterProperty: 'subcategory',
            filterValues: ['bikini'],
          ),
          SubcategoryItem(
            name: 'One-Pieces',
            filterProperty: 'subcategory',
            filterValues: ['one-piece', 'one piece'],
          ),
          SubcategoryItem(
            name: 'Cover-Ups',
            filterProperty: 'subcategory',
            filterValues: ['cover-up', 'cover up'],
          ),
          SubcategoryItem(
            name: 'Beach Accessories',
            filterProperty: 'subcategory',
            filterValues: ['beach accessories', 'beach bag'],
          ),
        ],
      ),
      SubcategoryGroup(
        title: 'Shop by Coverage',
        items: [
          SubcategoryItem(
            name: 'Full Coverage',
            filterProperty: 'coverage',
            filterValues: ['full', 'full coverage'],
          ),
          SubcategoryItem(
            name: 'Medium Coverage',
            filterProperty: 'coverage',
            filterValues: ['medium', 'medium coverage'],
          ),
          SubcategoryItem(
            name: 'Minimal Coverage',
            filterProperty: 'coverage',
            filterValues: ['minimal', 'minimal coverage'],
          ),
        ],
      ),
      SubcategoryGroup(
        title: 'Shop by Size',
        items: [
          SubcategoryItem(
            name: 'XS-S',
            filterProperty: 'size',
            filterValues: ['XS', 'S'],
          ),
          SubcategoryItem(
            name: 'M-L',
            filterProperty: 'size',
            filterValues: ['M', 'L'],
          ),
          SubcategoryItem(
            name: 'XL+',
            filterProperty: 'size',
            filterValues: ['XL', 'XXL', '3XL'],
          ),
        ],
      ),
    ],
  );

  static const clothingTemplate = SubcategoryTemplate(
    id: 'clothing',
    name: 'General Clothing',
    groups: [
      SubcategoryGroup(
        title: 'Shop by Type',
        items: [
          SubcategoryItem(
            name: 'Dresses',
            filterProperty: 'subcategory',
            filterValues: ['dress', 'dresses'],
          ),
          SubcategoryItem(
            name: 'Tops',
            filterProperty: 'subcategory',
            filterValues: ['top', 'tops', 'blouse', 'shirt'],
          ),
          SubcategoryItem(
            name: 'Bottoms',
            filterProperty: 'subcategory',
            filterValues: ['pants', 'jeans', 'shorts', 'skirt'],
          ),
          SubcategoryItem(
            name: 'Outerwear',
            filterProperty: 'subcategory',
            filterValues: ['jacket', 'coat', 'sweater', 'cardigan'],
          ),
        ],
      ),
      SubcategoryGroup(
        title: 'Shop by Occasion',
        items: [
          SubcategoryItem(
            name: 'Casual',
            filterProperty: 'occasion',
            filterValues: ['casual', 'everyday'],
          ),
          SubcategoryItem(
            name: 'Work',
            filterProperty: 'occasion',
            filterValues: ['work', 'business', 'professional'],
          ),
          SubcategoryItem(
            name: 'Party',
            filterProperty: 'occasion',
            filterValues: ['party', 'night out', 'club'],
          ),
          SubcategoryItem(
            name: 'Formal',
            filterProperty: 'occasion',
            filterValues: ['formal', 'elegant', 'dressy'],
          ),
        ],
      ),
      SubcategoryGroup(
        title: 'Shop by Size',
        items: [
          SubcategoryItem(
            name: 'XS-S',
            filterProperty: 'size',
            filterValues: ['XS', 'S'],
          ),
          SubcategoryItem(
            name: 'M-L',
            filterProperty: 'size',
            filterValues: ['M', 'L'],
          ),
          SubcategoryItem(
            name: 'XL+',
            filterProperty: 'size',
            filterValues: ['XL', 'XXL', '3XL'],
          ),
        ],
      ),
    ],
  );

  static const beautyTemplate = SubcategoryTemplate(
    id: 'beauty',
    name: 'Beauty & Cosmetics',
    groups: [
      SubcategoryGroup(
        title: 'Shop by Category',
        items: [
          SubcategoryItem(
            name: 'Makeup',
            filterProperty: 'subcategory',
            filterValues: ['makeup', 'cosmetics'],
          ),
          SubcategoryItem(
            name: 'Skincare',
            filterProperty: 'subcategory',
            filterValues: ['skincare', 'skin care'],
          ),
          SubcategoryItem(
            name: 'Haircare',
            filterProperty: 'subcategory',
            filterValues: ['haircare', 'hair care'],
          ),
          SubcategoryItem(
            name: 'Fragrance',
            filterProperty: 'subcategory',
            filterValues: ['fragrance', 'perfume'],
          ),
        ],
      ),
      SubcategoryGroup(
        title: 'Shop by Brand',
        items: [
          SubcategoryItem(
            name: 'Premium Brands',
            filterProperty: 'brand',
            filterValues: ['Chanel', 'Dior', 'Lancôme'],
          ),
          SubcategoryItem(
            name: 'Drugstore Finds',
            filterProperty: 'brand',
            filterValues: ['Maybelline', 'L\'Oréal', 'CoverGirl'],
          ),
        ],
      ),
    ],
  );

  // Map categories to templates
  static const Map<String, SubcategoryTemplate> categoryTemplates = {
    'swim': swimmingTemplate,
    'swimming': swimmingTemplate,
    'swimwear': swimmingTemplate,
    'beach': swimmingTemplate,
    'dresses': clothingTemplate,
    'tops': clothingTemplate,
    'bottoms': clothingTemplate,
    'outerwear': clothingTemplate,
    'clothing': clothingTemplate,
    'beauty': beautyTemplate,
    'cosmetics': beautyTemplate,
    'makeup': beautyTemplate,
    'skincare': beautyTemplate,
  };

  /// Get template for a category, fallback to clothing template
  static SubcategoryTemplate getTemplateForCategory(String categoryName) {
    final key = categoryName.toLowerCase();
    return categoryTemplates[key] ?? clothingTemplate;
  }
}
