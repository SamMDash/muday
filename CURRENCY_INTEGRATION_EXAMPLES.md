# Quick Currency Integration Examples

Copy-paste these examples into your screens to start using the currency system.

## 1. Product Card/Tile

```dart
import 'package:zemen/shared/widgets/price_display.dart';

// Replace this:
// Card(
//   child: Column(
//     children: [
//       Text(product.name),
//       Text('\$${product.price.toStringAsFixed(2)}'),
//     ],
//   ),
// )

// With this:
Card(
  child: Column(
    children: [
      Text(product.name),
      PriceDisplay(
        product.price,
        sourceCurrency: 'USD',
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    ],
  ),
)
```

## 2. Cart Item Price

```dart
import 'package:zemen/shared/widgets/price_display.dart';

Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text('Subtotal:'),
    PriceDisplay(
      cartItem.price * cartItem.quantity,
      sourceCurrency: 'USD',
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
  ],
)
```

## 3. Order Summary

```dart
import 'package:zemen/shared/widgets/price_display.dart';

Column(
  children: [
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Subtotal:'),
        PriceDisplay(orderSubtotal, sourceCurrency: 'USD'),
      ],
    ),
    const SizedBox(height: 8),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Shipping:'),
        PriceDisplay(5.00, sourceCurrency: 'USD'),
      ],
    ),
    const SizedBox(height: 8),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Tax:'),
        PriceDisplay(taxAmount, sourceCurrency: 'USD'),
      ],
    ),
    const Divider(),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Total:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        PriceDisplay(
          orderTotal,
          sourceCurrency: 'USD',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.green,
          ),
        ),
      ],
    ),
  ],
)
```

## 4. Product List with Prices

```dart
import 'package:zemen/shared/widgets/price_display.dart';

Consumer(
  builder: (context, ref, child) {
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ListTile(
          leading: Image.network(product.imageUrl),
          title: Text(product.name),
          subtitle: Text(product.description),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              PriceDisplay(
                product.price,
                sourceCurrency: 'USD',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              if (product.originalPrice > product.price) ...[
                const SizedBox(height: 4),
                PriceDisplay(
                  product.originalPrice,
                  sourceCurrency: 'USD',
                  style: TextStyle(
                    fontSize: 12,
                    decoration: TextDecoration.lineThrough,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
          onTap: () => context.push('/product/${product.id}'),
        );
      },
    );
  },
)
```

## 5. Price with Currency Symbol Separate

```dart
import 'package:zemen/shared/widgets/price_display.dart';

Row(
  children: [
    CurrencySymbol(
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    ),
    const SizedBox(width: 4),
    PriceAmount(
      99.99,
      sourceCurrency: 'USD',
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    ),
  ],
)
```

## 6. Order History Item

```dart
import 'package:zemen/shared/widgets/price_display.dart';

Card(
  child: ListTile(
    title: Text('Order #${order.id}'),
    subtitle: Text(order.date),
    trailing: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        PriceDisplay(
          order.totalPrice,
          sourceCurrency: 'USD',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: order.status == 'delivered'
                ? Colors.green.shade100
                : Colors.orange.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            order.status,
            style: TextStyle(
              fontSize: 10,
              color: order.status == 'delivered'
                  ? Colors.green
                  : Colors.orange,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
    onTap: () => context.push('/orders/${order.id}'),
  ),
)
```

## 7. Checkout Payment Amount

```dart
import 'package:zemen/shared/widgets/price_display.dart';

Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: Colors.blue.shade50,
    borderRadius: BorderRadius.circular(12),
  ),
  child: Column(
    children: [
      const Text(
        'Amount to Pay',
        style: TextStyle(fontSize: 14, color: Colors.grey),
      ),
      const SizedBox(height: 8),
      PriceDisplay(
        totalAmount,
        sourceCurrency: 'USD',
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    ],
  ),
)
```

## 8. Registration Fee Display

```dart
import 'package:zemen/shared/widgets/price_display.dart';

// In registration fee screen
Text('Registration Fee:'),
PriceDisplay(
  9.99,
  sourceCurrency: 'USD',
  style: const TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
  ),
)
```

## 9. Product with Discount Percentage

```dart
import 'package:zemen/shared/widgets/price_display.dart';

Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(product.name),
    const SizedBox(height: 8),
    Row(
      children: [
        PriceDisplay(
          product.price,
          sourceCurrency: 'USD',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        PriceDisplay(
          product.originalPrice,
          sourceCurrency: 'USD',
          style: TextStyle(
            fontSize: 16,
            decoration: TextDecoration.lineThrough,
            color: Colors.grey[500],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.red.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            '-${((1 - product.price / product.originalPrice) * 100).toStringAsFixed(0)}%',
            style: const TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  ],
)
```

## 10. Manual Currency Conversion (Advanced)

```dart
import 'package:zemen/shared/providers/currency_provider.dart';

Consumer(
  builder: (context, ref, child) {
    final converter = ref.watch(currencyConverterProvider);
    
    // Convert a price manually
    final priceInUSD = 99.99;
    final convertedPrice = converter.convertFromUSD(priceInUSD);
    final formatted = converter.formatPrice(convertedPrice);
    
    return Text(formatted);
  },
)
```

## Tips

1. **Always use `sourceCurrency: 'USD'`** if your prices are stored in USD (which they are)
2. **Use `Consumer` wrapper** only when manually converting - `PriceDisplay` handles this internally
3. **Test with different currencies** to ensure proper decimal handling
4. **Keep styling consistent** by reusing the same TextStyle across your app
5. **Don't hardcode currency symbols** - let the system handle it

## Common Mistakes to Avoid

❌ Wrong:
```dart
Text('\$${price.toStringAsFixed(2)}')  // Hardcoded, doesn't change
```

✅ Correct:
```dart
PriceDisplay(price, sourceCurrency: 'USD')  // Dynamic, changes with selection
```

❌ Wrong:
```dart
PriceDisplay(price)  // Missing source currency
```

✅ Correct:
```dart
PriceDisplay(price, sourceCurrency: 'USD')  // Explicit source
```

❌ Wrong:
```dart
// Converting already-converted prices
final converted1 = converter.convertFromUSD(100);
final converted2 = converter.convertFromUSD(converted1);  // Wrong!
```

✅ Correct:
```dart
// Always convert from original USD price
final converted = converter.convertFromUSD(100);  // Right!
```
