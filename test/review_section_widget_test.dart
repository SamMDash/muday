import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ReviewSection renders review UI even when a product has no reviews yet', (
    WidgetTester tester,
  ) async {
    final product = Product(
      id: 'product-1',
      name: 'Test Product',
      description: 'A test product',
      price: 12.0,
      category: 'Fashion',
      brand: 'Test Brand',
      images: const [],
      countInStock: 5,
      rating: 0.0,
      numReviews: 0,
      reviews: const [],
      status: 'active',
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: ReviewSection(product: product)),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Reviews'), findsOneWidget);
    expect(find.text('Write a review'), findsOneWidget);
  });
}
