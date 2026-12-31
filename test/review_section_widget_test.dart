import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/shared/providers/currency_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
      expect(find.text('View all reviews'), findsOneWidget);
    },
  );

  _registerProductDetailLayoutTests();
}

/// Renders the redesigned product detail screen itself (not just one widget)
/// at phone and desktop widths, so layout overflow in either composition fails
/// the build.
class _StubProductService extends ProductService {
  _StubProductService(this.product);

  final Product product;

  @override
  Future<Product> fetchProductById(String id, {bool useCache = true}) async =>
      product;

  @override
  Future<List<Product>> fetchProductsByCategory(
    String categoryId, {
    int page = 1,
    int limit = 20,
  }) async => const <Product>[];
}

void _registerProductDetailLayoutTests() {
  final product = Product(
    id: 'product-layout',
    name: 'Handwoven Gabi Blanket',
    description:
        'A warm handwoven gabi made by weavers in Bahir Dar. '
        'The double-layer cotton weave keeps its shape after washing and the '
        'natural dyes soften with every season, so it stays comfortable for '
        'years of everyday use in the highlands.',
    price: 2400,
    category: 'Home & Living',
    brand: 'Bahir Dar Weavers',
    images: const [],
    countInStock: 4,
    rating: 4.6,
    numReviews: 28,
    reviews: const [],
    status: 'active',
    specifications: const ['Material: Cotton', 'Size: 200 x 150 cm'],
    features: const ['Handwoven by local artisans', 'Colourfast natural dyes'],
    sellerName: 'Bahir Dar Weavers',
    isVerifiedSeller: true,
  );

  Future<void> pumpScreen(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          productServiceProvider.overrideWithValue(_StubProductService(product)),
          authServiceProvider.overrideWith(
            (ref) => AuthService.forTesting(AuthState.initial),
          ),
        ],
        child: MaterialApp(
          home: ProductDetailScreen(
            productId: product.id,
            allowInLimitedAccess: true,
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('product detail renders the phone layout without overflow', (
    tester,
  ) async {
    await pumpScreen(tester, const Size(390, 844));

    // Product names are intentionally hidden on detail pages; the seller
    // identity is the primary profile entry point instead.
    expect(find.text('Bahir Dar Weavers'), findsWidgets);
    expect(find.text('Handwoven Gabi Blanket'), findsNothing);
    expect(find.text('Add to cart'), findsOneWidget);

    final pageScrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;

    // Seller contact actions live in the fixed bottom bar, outside the
    // product page scrollable. Assert them directly rather than trying to
    // scroll the page to reveal a non-scrollable widget.
    expect(find.text('Call seller'), findsOneWidget);
    expect(find.text('Chat seller'), findsOneWidget);

    // Wishlist and Add to cart belong to the scrolling product content,
    // not the fixed seller-contact dock.
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('Wishlist'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('Add to cart'),
      ),
      findsOneWidget,
    );

    // Delivery information was intentionally removed from product detail.
    expect(find.text('Getting it to you'), findsNothing);

    for (final label in [
      'About this product',
      'Not sure about your size?',
      'View all reviews',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        300,
        scrollable: pageScrollable,
      );
      expect(find.text(label), findsOneWidget);
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('product detail renders the desktop layout without overflow', (
    tester,
  ) async {
    await pumpScreen(tester, const Size(1280, 900));

    expect(tester.takeException(), isNull);
    expect(find.text('Bahir Dar Weavers'), findsWidgets);
    expect(find.text('Handwoven Gabi Blanket'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Add to cart'), findsOneWidget);
    expect(find.text('Product details'), findsOneWidget);
    expect(find.text('MATERIAL: Cotton'), findsNothing);
    expect(find.text('Material'), findsOneWidget);
    expect(find.text('Cotton'), findsOneWidget);
  });
}
