import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/features/home/presentation/widgets/cards/fashion_product_card.dart';

void main() {
  testWidgets('FashionProductCard renders and responds to taps', (
    WidgetTester tester,
  ) async {
    var tapped = false;
    var favorited = false;
    var addedToCart = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FashionProductCard(
            id: 'p1',
            name: 'Test Product',
            price: 19.99,
            imageUrl: '',
            onTap: () => tapped = true,
            onFavorite: () => favorited = true,
            onAddToCart: () => addedToCart = true,
          ),
        ),
      ),
    );

    // Verify product name is visible
    expect(find.text('Test Product'), findsOneWidget);

    // Tap the card
    await tester.tap(find.text('Test Product'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);

    // Tap favorite icon (mobile layout may show small favorite icon)
    final fav = find.byIcon(Icons.favorite_border_rounded);
    if (fav.evaluate().isNotEmpty) {
      await tester.tap(fav);
      await tester.pumpAndSettle();
      expect(favorited, isTrue);
    }

    // Tap add to cart icon/button if present
    final cartIcon = find.byIcon(Icons.shopping_bag_outlined);
    if (cartIcon.evaluate().isNotEmpty) {
      await tester.tap(cartIcon);
      await tester.pumpAndSettle();
      expect(addedToCart, isTrue);
    }
  });
}
