# Currency System Deployment Guide

## 📋 Overview
Complete app-wide currency system implementation with server-side schema updates and client-side support for multi-currency product pricing.

## 🔧 Changes Made

### Server-Side Changes (Ready for Deployment)

#### 1. Product Schema (`server/models/Product.js`)
```javascript
currency: { 
  type: String, 
  default: 'USD', 
  enum: ['USD', 'EUR', 'GBP', 'CAD', 'AUD', 'CHF', 'JPY', 'CNY', 'INR', 'AED', 'ETB', 'ZAR']
}
```
- Added currency field to Product schema
- Default: USD
- Validated against 12 supported currencies
- ETB (Ethiopian Birr) included

#### 2. Migration Script (`server/scripts/migrate-currency.js`)
- Updates all existing products without currency field
- Sets currency to ETB by default
- Can be customized: `node scripts/migrate-currency.js USD`

### Client-Side Changes (Already in Code)

#### 1. Product Model (`lib/features/products/data/models/product.dart`)
- Added `final String currency` field
- Defaults to 'USD' for backwards compatibility
- Included in fromJson, toJson, and copyWith

#### 2. CartItem Model (`lib/features/cart/data/models/cart_item.dart`)
- Added `final String currency` field
- Defaults to 'USD' for backwards compatibility
- Full support in serialization/deserialization

#### 3. Add Product Screen
- Currency dropdown already exists (12 currencies)
- Now sends `'currency': _selectedCurrency` with product data

#### 4. Price Display Updates
- All PriceDisplay widgets updated to use actual product/item currency
- Files updated:
  - product_card.dart
  - product_detail_info_section.dart
  - product_detail_screen.dart
  - cart_item_widget.dart
  - order_review_screen.dart

#### 5. Currency Settings Screen
- Existing `country_region_screen.dart` provides full UI
- Search, filter by popular currencies
- Persistent via SharedPreferences

## 🚀 Deployment Steps

### Step 1: Commit and Push
```bash
# Add all changes
git add .

# Commit with descriptive message
git commit -m "feat: Add comprehensive currency system with ETB support

- Add currency field to Product schema with enum validation
- Add currency to Product and CartItem models in Flutter
- Update add product flow to save currency
- Update all PriceDisplay widgets to use product currency
- Add migration script for existing products
- Support 12 currencies: USD, EUR, GBP, CAD, AUD, CHF, JPY, CNY, INR, AED, ETB, ZAR"

# Push to repository
git push origin main
```

### Step 2: Deploy to Azure
Your deployment will automatically trigger via GitHub Actions or:
```bash
# Manual deployment if needed
az webapp deployment source sync --name zemen --resource-group <your-resource-group>
```

### Step 3: Run Migration (After Deployment)
```bash
# SSH into Azure or run via Azure Console
cd /home/site/wwwroot
node scripts/migrate-currency.js ETB
```

Or use API method (as done in this session):
```bash
BASE="https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net"
# Authenticate and run update script
bash /tmp/update_products_currency.sh
```

### Step 4: Verify Deployment
```bash
# Check a product has currency field
BASE="https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net"
TOKEN="[your-access-token]"

curl -sS -X GET "$BASE/api/v1/products?limit=1" \
  -H "Authorization: Bearer $TOKEN" | jq '.products[0] | {name, price, currency}'

# Expected output:
# {
#   "name": "Maraki Leathers",
#   "price": 200,
#   "currency": "ETB"
# }
```

## ✅ Verification Checklist

After deployment, verify:

- [ ] Product schema accepts currency field
- [ ] New products can be created with currency
- [ ] Existing products have been migrated to ETB
- [ ] Product API returns currency in response
- [ ] Flutter app displays prices in correct currency
- [ ] Currency conversion works (user changes preference)
- [ ] Cart maintains product currencies
- [ ] Checkout shows correct currency totals

## 🎯 Testing Scenarios

### Test 1: Create Product with ETB
```bash
# Add new product with ETB currency
curl -X POST "$BASE/api/v1/products" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Test Product",
    "description": "Test",
    "price": 500,
    "currency": "ETB",
    "brand": "TEST",
    "category": "CLOTHING"
  }'
```

### Test 2: User Currency Preference
1. Open app
2. Go to Profile → Currency & Region
3. Select USD
4. Browse products - all prices should show in USD
5. Switch to ETB - prices convert back to Birr

### Test 3: Mixed Currency Cart
1. Add product priced in ETB to cart
2. Add product priced in USD to cart
3. View cart - each item shows in original currency
4. View in user's preferred currency - both convert

## 📊 Supported Currencies

| Code | Currency | Symbol | Country |
|------|----------|--------|---------|
| USD | US Dollar | $ | United States |
| EUR | Euro | € | European Union |
| GBP | British Pound | £ | United Kingdom |
| CAD | Canadian Dollar | C$ | Canada |
| AUD | Australian Dollar | A$ | Australia |
| CHF | Swiss Franc | CHF | Switzerland |
| JPY | Japanese Yen | ¥ | Japan |
| CNY | Chinese Yuan | ¥ | China |
| INR | Indian Rupee | ₹ | India |
| AED | UAE Dirham | د.إ | UAE |
| **ETB** | **Ethiopian Birr** | **Br** | **Ethiopia** |
| ZAR | South African Rand | R | South Africa |

## 🐛 Troubleshooting

### Issue: Currency still shows as null
**Solution**: Run migration script or update products manually

### Issue: Validation error on currency
**Solution**: Ensure currency is one of the enum values

### Issue: Old products show USD instead of ETB
**Solution**: Re-run migration script with ETB parameter

### Issue: Price conversion not working
**Solution**: Check CurrencyProvider exchange rates are loaded

## 📝 Notes

- **Default currency**: USD (schema default)
- **Migration default**: ETB (for existing products)
- **Exchange rates**: Hardcoded in `currency_provider.dart` (ETB rate: 128.5)
- **Future enhancement**: Integrate live exchange rate API (e.g., exchangerate-api.com)

## 🔗 Related Files

### Server Files
- `server/models/Product.js` - Schema with currency field
- `server/services/productService.js` - Handles product updates
- `server/scripts/migrate-currency.js` - Migration script

### Client Files
- `lib/features/products/data/models/product.dart` - Product model
- `lib/features/cart/data/models/cart_item.dart` - Cart item model
- `lib/shared/providers/currency_provider.dart` - Currency logic
- `lib/shared/widgets/price_display.dart` - Display widget
- `lib/features/profile/presentation/screens/country_region_screen.dart` - Settings UI

---

**Last Updated**: March 8, 2026
**Status**: Ready for Deployment ✅
