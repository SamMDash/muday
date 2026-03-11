import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Helper class for integration tests
class TestHelpers {
  /// Finds a widget by key and scrolls until it's visible
  static Future<void> scrollUntilVisible({
    required WidgetTester tester,
    required Key scrollableKey,
    required Key itemKey,
    double delta = 100,
  }) async {
    final scrollableFinder = find.byKey(scrollableKey);

    bool found = false;
    while (!found) {
      if (find.byKey(itemKey).evaluate().isNotEmpty) {
        found = true;
        continue;
      }

      await tester.drag(scrollableFinder, Offset(0, -delta));
      await tester.pumpAndSettle();

      // Prevent infinite loop - if we've scrolled to the end
      if (find.text('End of list').evaluate().isNotEmpty) {
        break;
      }
    }
  }

  /// Logs in with test credentials
  static Future<void> loginWithTestCredentials(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('loginEmailField')),
      'test@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('loginPasswordField')),
      'password123',
    );
    await tester.tap(find.byKey(const Key('loginButton')));
    await tester.pumpAndSettle();
  }

  /// Add product to cart and navigate to cart
  static Future<void> addProductToCartAndNavigate(
    WidgetTester tester,
    int productIndex,
  ) async {
    // Find and tap the product at the given index
    final productItems = find.byKey(const Key('productItem'));
    await tester.tap(productItems.at(productIndex));
    await tester.pumpAndSettle();

    // Add to cart
    await tester.tap(find.byKey(const Key('addToCartButton')));
    await tester.pumpAndSettle();

    // Navigate to cart
    await tester.tap(find.byKey(const Key('cartIcon')));
    await tester.pumpAndSettle();
  }

  /// Complete checkout process
  static Future<void> completeCheckout(WidgetTester tester) async {
    // Proceed to checkout
    await tester.tap(find.byKey(const Key('checkoutButton')));
    await tester.pumpAndSettle();

    // Fill shipping details
    await tester.enterText(
      find.byKey(const Key('addressField')),
      '123 Main St',
    );
    await tester.enterText(find.byKey(const Key('cityField')), 'New York');
    await tester.enterText(find.byKey(const Key('postalCodeField')), '10001');
    await tester.enterText(find.byKey(const Key('countryField')), 'USA');

    // Continue to payment
    await tester.tap(find.byKey(const Key('continueToPaymentButton')));
    await tester.pumpAndSettle();

    // Select payment method
    await tester.tap(find.byKey(const Key('paymentMethodRadioButton')).first);
    await tester.pumpAndSettle();

    // Place order
    await tester.tap(find.byKey(const Key('placeOrderButton')));
    await tester.pumpAndSettle();
  }
}
