# Category System Migration Guide

## Overview
The category system has been consolidated and simplified to follow Fashion Nova's structure consistently across the entire application.

## What Changed

### ✅ New Unified Structure
- **Single Source of Truth**: `shared/categories/fashion_nova_categories.js` (server) and `shared/services/category_service.dart` (client)
- **Unified Model**: `shared/models/category_model.dart` - handles all category scenarios
- **Simplified Providers**: `shared/providers/category_providers.dart` - consolidated all category state management
- **Unified Widgets**: `shared/widgets/unified_category_list.dart` - single widget for all category displays

### ❌ Removed Files
- `lib/features/home/domain/models/category_model.dart` → Use `lib/shared/models/category_model.dart`
- `lib/features/shop/domain/models/category_tree_model.dart` → Use `lib/shared/models/category_model.dart`
- `lib/features/shop/domain/models/subcategory_template.dart` → Integrated into unified model
- `lib/features/home/presentation/providers/category_providers.dart` → Use `lib/shared/providers/category_providers.dart`
- `lib/features/shop/presentation/providers/enhanced_category_provider.dart` → Use `lib/shared/providers/category_providers.dart`
- `lib/features/shop/domain/services/category_service.dart` → Use `lib/shared/services/category_service.dart`
- `lib/features/shop/data/repositories/category_repository.dart` → Use `lib/shared/services/category_service.dart`

## Migration Steps

### 1. Update Imports
**Old:**
```dart
import '../../domain/models/category_model.dart';
import '../../../home/presentation/providers/category_providers.dart';
```

**New:**
```dart
import '../../../shared/models/category_model.dart';
import '../../../shared/providers/category_providers.dart';
```

### 2. Update Provider Usage
**Old:**
```dart
final categories = ref.watch(selectedBrandCategoriesProvider);
final categoryTree = ref.watch(dynamicCategoriesProvider(brand));
```

**New:**
```dart
final categories = ref.watch(selectedBrandCategoriesProvider);
// categoryTree is now handled automatically in the unified model
```

### 3. Update Category Model Usage
**Old:**
```dart
CategoryTreeModel category = CategoryTreeModel.fromJson(json);
```

**New:**
```dart
CategoryModel category = CategoryModel.fromJson(json);
// Now supports both simple and hierarchical structures
```

### 4. Update Widgets
**Old:**
```dart
CategoryList(categories: categories)
CategoryNavigation(categories: categories)
```

**New:**
```dart
UnifiedCategoryList(
  showBrandNavigation: true,
  showSubcategories: true,
  onCategoryTap: (category) => navigateTo(category),
)
```

## New Features

### Fashion Nova Structure Support
- **Brands**: WOMEN, MEN, KIDS, BEAUTY, PLUS+CURVE
- **Meta Items**: "Shop All", "New In", etc.
- **Sections**: Organized subcategories (e.g., "Shop by Style", "Shop by Occasion")
- **Hierarchical**: Supports both flat and tree structures

### Unified Category Model
```dart
CategoryModel(
  id: 'unique_id',
  name: 'SWIM',
  brand: 'WOMEN',
  metaItems: ['Shop All Swimwear'],
  sections: {
    'Shop by Style': ['Bikinis', 'One Pieces'],
    'Shop by Size': ['XS-S Swim', 'M-L Swim'],
  },
  isHighlighted: true, // Auto-detected for special categories
)
```

### Simplified Providers
```dart
// Get current brand's categories
final categories = ref.watch(selectedBrandCategoriesProvider);

// Get subcategories for a specific category
final subcategories = ref.watch(subcategoriesProvider('SWIM'));

// Switch brands
ref.read(brandProvider.notifier).selectBrandByName('MEN');

// Select category
ref.read(categoryProvider.notifier).selectCategoryByName('NEW IN');
```

## Benefits

1. **Consistency**: Same category structure across frontend and backend
2. **Maintainability**: Single source of truth for all category data
3. **Performance**: Reduced provider complexity and file count
4. **Fashion Nova Compliance**: Exact structure match with Fashion Nova
5. **Flexibility**: Supports both static and dynamic category loading
6. **Backward Compatibility**: Gradual migration possible

## Breaking Changes

### Provider Names
- `dynamicCategoriesProvider` → `selectedBrandCategoriesProvider`
- `categoryTreeProvider` → Built into `CategoryModel`
- `compatibleCategoriesProvider` → `selectedBrandCategoriesProvider`

### Model Properties
- `CategoryTreeModel.subcategories` → `CategoryModel.sections` + `CategoryModel.metaItems`
- `CategoryTreeModel.metaItems` → `CategoryModel.metaItems`
- `CategoryTreeModel.getAllChildren()` → `CategoryModel.getAllChildren()`

### Widget APIs
- All category widgets now use `UnifiedCategoryList`
- Custom styling through widget properties instead of separate widgets

## Testing

After migration, test these scenarios:
1. Brand switching works correctly
2. Category selection updates properly
3. Subcategories display correctly
4. Special categories (SALE, NOVA DEALS) are highlighted
5. Search functionality works across all brands
6. Navigation between categories works

## Support

The old files will be marked as deprecated but remain for backward compatibility during migration. Remove them once all references are updated.
