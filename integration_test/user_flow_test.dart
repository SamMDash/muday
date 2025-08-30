import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zemen/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-end user flow test', () {
    testWidgets('User can login, browse, add to cart, and checkout', (
      WidgetTester tester,
    ) async {
      // Launch the app
      app.main();
      await tester.pumpAndSettle();

      // Login screen - Find email and password fields and submit button
      expect(find.byKey(const Key('loginEmailField')), findsOneWidget);
      expect(find.byKey(const Key('loginPasswordField')), findsOneWidget);
      expect(find.byKey(const Key('loginButton')), findsOneWidget);

      // Enter login credentials
      await tester.enterText(
        find.byKey(const Key('loginEmailField')),
        'test@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('loginPasswordField')),
        'password123',
      );

      // Tap the login button
      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.pumpAndSettle();

      // After successful login, we should be on the home screen
      expect(find.byKey(const Key('homeScreen')), findsOneWidget);

      // Browse products - Find and tap on a product
      expect(find.byKey(const Key('productsList')), findsOneWidget);
      final Finder productItem = find.byKey(const Key('productItem')).first;
      expect(productItem, findsOneWidget);

      // Tap on a product to view details
      await tester.tap(productItem);
      await tester.pumpAndSettle();

      // Product detail screen - Add product to cart
      expect(find.byKey(const Key('productDetailScreen')), findsOneWidget);
      expect(find.byKey(const Key('addToCartButton')), findsOneWidget);

      await tester.tap(find.byKey(const Key('addToCartButton')));
      await tester.pumpAndSettle();

      // Toast/snackbar confirmation
      expect(find.text('Added to cart'), findsOneWidget);

      // Navigate to cart
      await tester.tap(find.byKey(const Key('cartIcon')));
      await tester.pumpAndSettle();

      // Cart screen - Check if product is in cart
      expect(find.byKey(const Key('cartScreen')), findsOneWidget);
      expect(find.byKey(const Key('cartItem')), findsOneWidget);

      // Proceed to checkout
      expect(find.byKey(const Key('checkoutButton')), findsOneWidget);
      await tester.tap(find.byKey(const Key('checkoutButton')));
      await tester.pumpAndSettle();

      // Checkout screen - Verify shipping address form is visible
      expect(find.byKey(const Key('checkoutScreen')), findsOneWidget);
      expect(find.byKey(const Key('shippingAddressForm')), findsOneWidget);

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

      // Payment screen
      expect(find.byKey(const Key('paymentMethodForm')), findsOneWidget);

      // Select payment method
      await tester.tap(find.byKey(const Key('paymentMethodRadioButton')).first);
      await tester.pumpAndSettle();

      // Place order
      await tester.tap(find.byKey(const Key('placeOrderButton')));
      await tester.pumpAndSettle();

      // Order confirmation
      expect(find.byKey(const Key('orderConfirmationScreen')), findsOneWidget);
      expect(find.text('Thank you for your order!'), findsOneWidget);
      expect(find.byKey(const Key('orderNumber')), findsOneWidget);

      // Back to home
      await tester.tap(find.byKey(const Key('continueShoppingButton')));
      await tester.pumpAndSettle();

      // Verify we're back at home
      expect(find.byKey(const Key('homeScreen')), findsOneWidget);
    });
  });
}
