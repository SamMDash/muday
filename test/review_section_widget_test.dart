import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'helpers/mock_supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(initializeTestSupabase);

  testWidgets(
    'ReviewSection renders review UI even when a product has no reviews yet',
    (WidgetTester tester) async {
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
          overrides: [
            authServiceProvider.overrideWith(
              (ref) => AuthService.forTesting(AuthState.initial),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ReviewSection(product: product),
              ),
            ),
          ),
        ),
      );

      // The review summary renders immediately. Do not wait for Supabase's
      // background auth stream, which intentionally remains active in tests.
      await tester.pump();

      // The section now renders an entry point that opens the full reviews
      // page instead of an inline header and write button.
      expect(find.text('View All Reviews'), findsOneWidget);
    },
  );
}
