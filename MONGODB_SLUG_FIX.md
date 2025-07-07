# MongoDB Duplicate Key Error Fix

## Problem
When creating products in the Zemen Flutter application, users encountered this error:
```
E11000 duplicate key error collection: ProductDB.products index: slug_1 dup key: { slug: null }
```

This error occurs because:
1. The Product model has a `slug` field with `unique: true` constraint
2. Multiple products were created without slug values (null)
3. MongoDB's unique index doesn't allow multiple null values

## Solution Implemented

### 1. Client-Side Fix (Flutter)
- **File**: `lib/features/products/presentation/screens/add_product_screen.dart`
- **Changes**:
  - Added `_generateSlug()` method that creates URL-friendly slugs from product names
  - Integrated slug generation into the product creation flow
  - Each slug includes a timestamp suffix to ensure uniqueness

```dart
String _generateSlug() {
  final productName = _nameController.text.trim();
  if (productName.isEmpty) {
    return 'product-${DateTime.now().millisecondsSinceEpoch}';
  }
  
  // Convert to lowercase, replace spaces and special characters with hyphens
  String slug = productName.toLowerCase()
      .replaceAll(RegExp(r'[^\w\s-]'), '')
      .replaceAll(RegExp(r'\s+'), '-')
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
  
  // Add timestamp to ensure uniqueness
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  return '$slug-$timestamp';
}
```

### 2. Database Cleanup Script
- **File**: `server/scripts/fix-null-slugs.js`
- **Purpose**: Clean up existing products with null slugs
- **Usage**: Run this script to update existing products in the database

```bash
cd server
node scripts/fix-null-slugs.js
```

## How the Fix Works

1. **Unique Slug Generation**: Each product now gets a unique slug based on its name plus timestamp
2. **No More Null Values**: Every product will have a valid slug value
3. **SEO Friendly**: Slugs are URL-friendly and descriptive
4. **Backward Compatible**: Existing products can be updated using the cleanup script

## Example Slug Generation

| Product Name | Generated Slug |
|-------------|----------------|
| "Red Summer Dress" | `red-summer-dress-1704123456789` |
| "Nike Air Max 90" | `nike-air-max-90-1704123456790` |
| "" (empty) | `product-1704123456791` |

## Testing

After implementing this fix:
1. Product creation should work without duplicate key errors
2. Each product will have a unique, SEO-friendly slug
3. No null slug values will be created

## Future Considerations

- Consider implementing slug conflict detection for better UX
- Add slug editing capability in product management screens
- Implement slug-based product URLs for better SEO
