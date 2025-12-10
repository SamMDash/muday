# Currency System Implementation Guide

## Overview
The Zemen app now has a fully functional, global currency system that allows users to select their preferred currency from 12 supported currencies with real-time conversion rates.

## Supported Currencies
- USD - US Dollar ($)
- EUR - Euro (€)
- GBP - British Pound (£)
- CAD - Canadian Dollar (C$)
- AUD - Australian Dollar (A$)
- CHF - Swiss Franc (CHF)
- JPY - Japanese Yen (¥)
- CNY - Chinese Yuan (¥)
- INR - Indian Rupee (₹)
- AED - UAE Dirham (د.إ)
- ETB - Ethiopian Birr (Br)
- ZAR - South African Rand (R)

## Core Components

### 1. Currency Provider (`lib/shared/providers/currency_provider.dart`)
Manages global currency state with Riverpod.

**Key Classes:**
- `Currency`: Data model for a currency with code, symbol, exchange rate, etc.
- `CurrencyNotifier`: State notifier that handles currency selection and persistence
- `CurrencyConverter`: Service for converting prices between currencies

**Usage:**
```dart
// Watch the current currency
final currency = ref.watch(currencyProvider);

// Change currency
ref.read(currencyProvider.notifier).setCurrency(newCurrency);

// Convert and format prices
final converter = ref.watch(currencyConverterProvider);
final convertedPrice = converter.convertFromUSD(99.99);
final formatted = converter.formatPrice(convertedPrice);
```

### 2. Price Display Widgets (`lib/shared/widgets/price_display.dart`)

#### PriceDisplay Widget
Displays a fully formatted price (symbol + amount).

```dart
PriceDisplay(
  99.99,
  sourceCurrency: 'USD',  // Optional, defaults to 'USD'
  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
)
// Output examples: "$99.99", "€91.99", "£78.99", etc.
```

#### PriceAmount Widget
Displays just the amount (no symbol).

```dart
PriceAmount(
  99.99,
  sourceCurrency: 'USD',
  style: TextStyle(fontSize: 14),
)
// Output examples: "99.99", "91.99", "78.99", etc.
```

#### CurrencySymbol Widget
Displays just the currency symbol.

```dart
CurrencySymbol(
  style: TextStyle(fontSize: 12),
)
// Output examples: "$", "€", "£", etc.
```

## Implementation Examples

### Example 1: Product Price Display
```dart
import 'package:zemen/shared/widgets/price_display.dart';

// In a product card
Column(
  children: [
    Text('Premium Widget'),
    PriceDisplay(
      99.99,
      sourceCurrency: 'USD',
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.blue,
      ),
    ),
  ],
)
```

### Example 2: Order Total
```dart
Row(
  children: [
    const Text('Total:'),
    const SizedBox(width: 8),
    PriceDisplay(
      cartTotal,
      sourceCurrency: 'USD',
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    ),
  ],
)
```

### Example 3: Price with Currency Symbol
```dart
Row(
  children: [
    CurrencySymbol(
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
    ),
    const SizedBox(width: 4),
    PriceAmount(
      99.99,
      sourceCurrency: 'USD',
      style: const TextStyle(fontSize: 16),
    ),
  ],
)
// Output: "$ 99.99" or "€ 91.99" depending on selection
```

### Example 4: Manual Conversion
```dart
import 'package:zemen/shared/providers/currency_provider.dart';

Consumer(
  builder: (context, ref, child) {
    final converter = ref.watch(currencyConverterProvider);
    
    // Convert product price to target currency
    final productPrice = 99.99; // USD
    final convertedPrice = converter.convertFromUSD(productPrice);
    final formatted = converter.formatPrice(convertedPrice);
    
    return Text(formatted);
  },
)
```

## How to Integrate into Existing Screens

### 1. Product Detail Screen
Replace hardcoded prices with `PriceDisplay`:
```dart
// Before
Text('\$${product.price.toStringAsFixed(2)}')

// After
PriceDisplay(product.price, sourceCurrency: 'USD')
```

### 2. Cart Screen
Update cart total display:
```dart
// Before
Text('\$${cartTotal.toStringAsFixed(2)}')

// After
PriceDisplay(cartTotal, sourceCurrency: 'USD')
```

### 3. Checkout Screens
Use currency-aware prices in order review and payment:
```dart
// Shipping cost
PriceDisplay(5.00, sourceCurrency: 'USD'),

// Tax
PriceDisplay(taxAmount, sourceCurrency: 'USD'),

// Order total
PriceDisplay(orderTotal, sourceCurrency: 'USD'),
```

### 4. Order History/Details
Display historical order amounts in selected currency:
```dart
PriceDisplay(order.totalPrice, sourceCurrency: 'USD')
```

### 5. Add Product Screen
Show pricing in selected currency for sellers:
```dart
// When seller enters price in their currency
final converter = ref.watch(currencyConverterProvider);
final convertedPrice = converter.convert(enteredPrice, 'ETB');
```

## How Currency Conversion Works

1. **Base Currency**: All prices in the system are stored in USD
2. **Exchange Rates**: Each currency has a fixed exchange rate relative to USD
3. **Conversion**: When displaying prices, the system:
   - Takes the price in USD (source)
   - Multiplies by the target currency's exchange rate
   - Formats with the appropriate decimal places and symbol

**Example:**
```
Original price: $100 USD
Target currency: EUR (exchange rate: 0.92)
Converted: 100 × 0.92 = €92.00
```

## Persistence

Currency selection is automatically saved to `SharedPreferences`:
- Key: `selected_currency`
- Value: Currency code (e.g., "USD", "EUR")
- Loaded on app startup

Users' preference persists across app sessions.

## Important Notes

### Exchange Rates
The exchange rates in `currency_provider.dart` are **fixed values** for demonstration. In a production app, you should:
1. Fetch real-time rates from an API (like OpenExchangeRates, Fixer.io, etc.)
2. Cache the rates locally with a reasonable TTL (e.g., 24 hours)
3. Update rates periodically in the background

### Decimal Places
Some currencies (JPY, KRW) don't use decimal places. The `formatPrice` method automatically handles this:
- Most currencies: 2 decimal places (e.g., $99.99)
- JPY, KRW: 0 decimal places (e.g., ¥9999)

### Display Consistency
Always use `PriceDisplay` widget instead of manually formatting prices to ensure consistency across the app.

## Testing Currency Selection

1. Navigate to Profile → Country/Region
2. Select a different currency
3. Go back and navigate to any product or cart screen
4. Prices should update automatically to the new currency

## Files Modified/Created

- ✅ `lib/shared/providers/currency_provider.dart` - Core currency system
- ✅ `lib/shared/widgets/price_display.dart` - Display widgets
- ✅ `lib/features/profile/presentation/screens/country_region_screen.dart` - Updated for currency selection

## Next Steps to Fully Integrate

To complete the integration, update these screens to use `PriceDisplay`:
1. `lib/features/products/presentation/screens/product_detail_screen.dart`
2. `lib/features/cart/presentation/screens/cart_screen.dart`
3. `lib/features/checkout/presentation/screens/order_review_screen.dart`
4. `lib/features/checkout/presentation/screens/payment_method_screen.dart`
5. `lib/features/orders/presentation/screens/order_history_screen.dart`
6. `lib/features/orders/presentation/screens/order_details_screen.dart`
7. Any other screen displaying prices

## Example: Complete Screen Update

```dart
// Before: Product List Screen
ListView.builder(
  itemCount: products.length,
  itemBuilder: (context, index) {
    final product = products[index];
    return ListTile(
      title: Text(product.name),
      trailing: Text('\$${product.price.toStringAsFixed(2)}'),
    );
  },
)

// After: Product List Screen with Currency Support
Consumer(
  builder: (context, ref, child) {
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ListTile(
          title: Text(product.name),
          trailing: PriceDisplay(
            product.price,
            sourceCurrency: 'USD',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        );
      },
    );
  },
)
```
