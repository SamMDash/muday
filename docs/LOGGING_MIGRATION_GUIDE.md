# Quick Guide: Replacing debugPrint with AppLogger

## Why Replace debugPrint?

1. **Production Visibility:** `debugPrint()` outputs are visible in production builds
2. **No Log Levels:** Can't differentiate between debug, info, warning, and error messages
3. **Performance:** No filtering capability - always processes all messages
4. **Security:** May accidentally log sensitive data without proper controls

## Using AppLogger

### Import
```dart
import 'package:zemen/core/utils/app_logger.dart';
```

### Basic Usage

```dart
// Before
debugPrint('User logged in: $userId');

// After - Debug (development only)
AppLogger.debug('User logged in: $userId');

// After - Info (important events)
AppLogger.info('User logged in: $userId');

// After - Warning (recoverable issues)
AppLogger.warning('API timeout, retrying...');

// After - Error (critical issues)
AppLogger.error('Failed to load products', error, stackTrace);
```

### Log Levels

| Level | When to use | Appears in Production? |
|-------|-------------|----------------------|
| `debug()` | Development debugging, detailed traces | ❌ No |
| `info()` | Important events (user actions, state changes) | ❌ No |
| `warning()` | Recoverable errors, deprecated usage, retries | ✅ Yes |
| `error()` | Critical failures, exceptions, crashes | ✅ Yes |

### Examples by Context

#### Service Layers
```dart
// Bad
debugPrint('=== Cart Service: Adding item $productId ===');

// Good
AppLogger.debug('Cart Service: Adding item $productId');
```

#### API Calls
```dart
// Bad
debugPrint('API Response: ${response.data}');

// Good
AppLogger.debug('API Response received: ${response.statusCode}');
AppLogger.error('API call failed', error, stackTrace);
```

#### State Changes
```dart
// Bad
debugPrint('Auth state changed: ${user.email}');

// Good
AppLogger.info('User authentication state changed: ${user.isAuthenticated}');
```

#### Errors & Exceptions
```dart
// Bad
debugPrint('Error loading products: $e');

// Good - With context
AppLogger.error(
  'Failed to load products from API',
  e,
  StackTrace.current,
);
```

### Module-Specific Loggers

For fine-grained control:

```dart
final logger = AppLogger.getModuleLogger('ProductService');

logger.d('Fetching product details for $productId');
logger.e('Product fetch failed', error: e);
```

### Sensitive Data Protection

**❌ NEVER log:**
- Passwords
- Auth tokens
- Credit card numbers
- Personal identification numbers
- API keys or secrets

```dart
// BAD - Logs password!
AppLogger.debug('Login attempt: email=$email, password=$password');

// GOOD - Sanitized
AppLogger.debug('Login attempt: email=$email');
```

### Configuration

The logger automatically adjusts based on build mode:

- **Debug Mode:** All debug/info/warning/error messages
- **Profile Mode:** Only warning/error messages
- **Release Mode:** Only error messages
- **Production Flag:** Can override to only show errors

Configuration in `lib/core/config/logger_config.dart`:
```dart
class LoggerConfig {
  static const bool productionMode = false; // Set to true in production
  static const bool enableVerboseLogging = false;
  
  // Enable/disable specific modules
  static Map<String, bool> moduleSettings = {
    'ProductService': true,
    'CartService': false,
    // ...
  };
}
```

## Find & Replace Strategy

### Step 1: Find all debugPrint calls
```bash
grep -r "debugPrint" lib/ --include="*.dart"
```

### Step 2: Replace systematically
```bash
# Example: Replace in navigation_service.dart
# Before:
debugPrint('Navigation: Fetching categories');

# After:
AppLogger.debug('Navigation: Fetching categories');
```

### Step 3: Add import at top of file
```dart
import 'package:zemen/core/utils/app_logger.dart';
```

### Step 4: Choose appropriate log level
- Routine operations → `debug()`
- User actions → `info()`
- Recoverable issues → `warning()`
- Failures → `error()`

### Step 5: Test
```bash
# Debug build - should see logs
flutter run

# Release build - should NOT see debug/info logs
flutter run --release
```

## Files to Update (Priority Order)

1. **High Priority** (User-facing services):
   - `lib/features/auth/services/auth_service.dart`
   - `lib/features/checkout/services/payment_service.dart`
   - `lib/features/products/services/product_draft_service.dart`
   - `lib/features/cart/services/cart_service.dart`
   - `lib/features/orders/services/order_service.dart`

2. **Medium Priority** (Supporting services):
   - `lib/shared/services/navigation_service.dart`
   - `lib/core/services/api/api_service.dart`
   - `lib/features/products/services/product_service.dart`

3. **Low Priority** (UI screens - less critical):
   - `lib/features/products/presentation/screens/add_product_screen.dart`
   - Other presentation layer files

## Testing Checklist

After replacing debugPrint calls:

- [ ] Code compiles without errors
- [ ] Debug build shows appropriate logs
- [ ] Release build shows NO debug/info logs
- [ ] Error logs include proper context (error object, stack trace)
- [ ] No sensitive data in log messages
- [ ] Performance not impacted (logger is efficient)

## Migration Script (Optional)

```bash
#!/bin/bash
# migrate-to-applogger.sh

# Find all files with debugPrint
FILES=$(grep -rl "debugPrint" lib/ --include="*.dart")

for file in $FILES; do
  echo "Processing: $file"
  
  # Add import if not present
  if ! grep -q "import 'package:zemen/core/utils/app_logger.dart';" "$file"; then
    sed -i "1i import 'package:zemen/core/utils/app_logger.dart';" "$file"
  fi
  
  # Replace debugPrint with AppLogger.debug
  # Note: Manual review recommended for appropriate log level
  sed -i "s/debugPrint(/AppLogger.debug(/g" "$file"
  
  echo "✓ Updated: $file"
done

echo "Migration complete! Please review changes and adjust log levels as needed."
```

## Common Pitfalls

### ❌ Don't do this:
```dart
// Over-logging in hot paths
for (var product in products) {
  AppLogger.debug('Processing product: ${product.id}');
}

// Logging entire objects (performance hit)
AppLogger.debug('User data: $user');

// Using wrong log level
AppLogger.error('User clicked button'); // Too severe!
```

### ✅ Do this instead:
```dart
// Log summaries in loops
AppLogger.debug('Processing ${products.length} products');

// Log specific properties
AppLogger.debug('User authenticated: ${user.id}');

// Use appropriate severity
AppLogger.debug('User clicked button'); // Correct level
```

## Need Help?

- **Documentation:** See `lib/core/utils/app_logger.dart`
- **Configuration:** See `lib/core/config/logger_config.dart`
- **Examples:** Search for `AppLogger` usage in existing files

---

**Last Updated:** March 5, 2026  
**Status:** Phase 1 - Logging Migration in Progress
