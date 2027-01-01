import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/cart/presentation/screens/cart_screen.dart';
import 'package:zemen/features/cart/presentation/widgets/cart_validation_widgets.dart';
import 'package:zemen/features/cart/services/cart_validation_service.dart';
import 'package:zemen/features/cart/services/cart_service.dart';
import 'package:zemen/features/cart/services/recommendations_service.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/profile/data/models/user.dart';
import 'package:zemen/core/services/api/api_service.dart';
import 'package:zemen/shared/providers/currency_provider.dart';
import '../helpers/mock_supabase.dart';

class FakeAuthService extends AuthService {
  /// Delegates to [AuthService.forTesting] which skips the Supabase
  /// WebSocket listener and the 7-second fallback timer.
  FakeAuthService(super.initialState) : super.forTesting();
}

/// A no-op [RecommendationsService] that returns empty lists for all calls.
/// Used in tests to prevent real network calls from [apiServiceProvider].
class FakeRecommendationsService extends RecommendationsService {
  FakeRecommendationsService() : super(ApiService());

  @override
  Future<List<Product>> getRecommendationsForCart(List<CartItem> cartItems) async => [];

  @override
  Future<List<Product>> getAddOns(List<CartItem> cartItems) async => [];
}

class FakeCartNotifier extends CartNotifier {
  FakeCartNotifier(super.ref, super.cartService, List<CartItem> initialItems) {
    state = CartState(items: initialItems);
  }

  @override
  Future<void> fetchCart() async {
    // Do nothing in tests to prevent clearing pre-populated items.
  }

  @override
  Future<void> removeFromCart(String productId) async {
    state = state.copyWith(
      items: state.items.where((item) => item.productId != productId).toList(),
    );
  }

  @override
  Future<void> updateQuantity(String productId, int quantity) async {
    state = state.copyWith(
      items: state.items
          .map((item) => item.productId == productId
              ? item.copyWith(quantity: quantity)
              : item)
          .where((item) => item.quantity > 0)
          .toList(),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUpAll(() async {
    await initializeTestSupabase();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('Cart item inventory parsing', () {
    test('keeps an unspecified available quantity as unknown', () {
      final item = CartItem.fromJson({
        '_id': 'cart-unknown',
        'product': {
          'id': 'prod-unknown',
          'name': 'Unknown stock listing',
          'price': 100,
          'availability_status': 'available',
        },
        'qty': 1,
      });

      expect(item.productId, 'prod-unknown');
      expect(item.countInStock, -1);
    });

    test('preserves explicit unavailable and limited quantities', () {
      final sold = CartItem.fromJson({
        '_id': 'cart-sold',
        'product': {
          'id': 'prod-sold',
          'name': 'Sold listing',
          'availability_status': 'sold',
        },
        'qty': 1,
      });
      final limited = CartItem.fromJson({
        '_id': 'cart-limited',
        'product': {
          'id': 'prod-limited',
          'name': 'Limited listing',
          'availability_status': 'limited',
          'count_in_stock': 4,
        },
        'qty': 1,
      });

      expect(sold.countInStock, 0);
      expect(limited.countInStock, 4);
    });
  });

  group('Cart Validation Workflow Integration Tests', () {
    // Setup test items:
    // prod-sufficient: quantity = 2, stock = 10 (Sufficient)
    // prod-exceeded: quantity = 5, stock = 3 (Exceeds stock)
    // prod-outofstock: quantity = 1, stock = 0 (Out of stock)
    final itemSufficient = CartItem(
      id: 'item-sufficient',
      productId: 'prod-sufficient',
      name: 'Curated Item A',
      price: 1000,
      quantity: 2,
      imageUrl: '',
      description: 'Test A',
      category: 'Test',
      color: const ['Gold'],
      images: const [],
      brand: 'Zemen',
      countInStock: 10,
      numReviews: 0,
      rating: 0,
    );

    final itemExceeded = CartItem(
      id: 'item-exceeded',
      productId: 'prod-exceeded',
      name: 'Curated Item B',
      price: 2000,
      quantity: 5,
      imageUrl: '',
      description: 'Test B',
      category: 'Test',
      color: const ['Green'],
      images: const [],
      brand: 'Zemen',
      countInStock: 3,
      numReviews: 0,
      rating: 0,
    );

    final itemOutOfStock = CartItem(
      id: 'item-outofstock',
      productId: 'prod-outofstock',
      name: 'Curated Item C',
      price: 3000,
      quantity: 1,
      imageUrl: '',
      description: 'Test C',
      category: 'Test',
      color: const ['Red'],
      images: const [],
      brand: 'Zemen',
      countInStock: 0,
      numReviews: 0,
      rating: 0,
    );

    Widget buildTestWidget({
      required List<CartItem> initialItems,
      required Map<String, dynamic> dbStockResponses,
      required GoRouter router,
    }) {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          // Pre-populate the cart notifier's state with initial items using FakeCartNotifier
          cartProviderNotifier.overrideWith((ref) {
            return FakeCartNotifier(ref, CartService(), initialItems);
          }),
          // Override the validation service with a mock client
          cartValidationServiceProvider.overrideWithValue(
            CartValidationService(client: FakeSupabaseClient(dbStockResponses)),
          ),
          // Override auth state to simulate authenticated user who has paid
          authServiceProvider.overrideWith((ref) {
            return FakeAuthService(
              AuthState(
                isAuthenticated: true,
                user: User(
                  id: 'test-user',
                  name: 'Test User',
                  email: 'test@example.com',
                  displayName: 'Test',
                  role: 'buyer',
                  registrationFeePaid: true,
                ),
              ),
            );
          }),
          // Override recommendations to avoid apiServiceProvider initialization
          // (which requires native network plugins unavailable in tests)
          recommendationsServiceProvider.overrideWithValue(
            FakeRecommendationsService(),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
        ),
      );
    }

    testWidgets('Cart displays warning banner and inline warnings when stock is insufficient', (
      WidgetTester tester,
    ) async {
      // Mock db response:
      // prod-sufficient has 10 stock
      // prod-exceeded has 3 stock (requested is 5)
      // prod-outofstock has 0 stock (requested is 1)
      final dbResponses = {
        'products': [
          {'id': 'prod-sufficient', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 10},
          {'id': 'prod-exceeded', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 3},
          {'id': 'prod-outofstock', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 0},
        ]
      };

      final router = GoRouter(
        initialLocation: '/cart',
        routes: [
          GoRoute(
            path: '/cart',
            builder: (context, state) => const CartScreen(),
          ),
          GoRoute(
            path: '/checkout/payment',
            builder: (context, state) => const Scaffold(body: Text('Payment Screen')),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestWidget(
          initialItems: [itemSufficient, itemExceeded, itemOutOfStock],
          dbStockResponses: dbResponses,
          router: router,
        ),
      );

      // Let the future validation resolve
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byWidgetPredicate((widget) => widget is Text && widget.data?.toUpperCase() == 'CURATED BAG (3)'), findsOneWidget);
      expect(find.text('CURATED ITEM A'), findsOneWidget);
      expect(find.text('CURATED ITEM B'), findsOneWidget);
      // The item list is lazy: scroll the last item into the viewport first.
      await tester.scrollUntilVisible(
        find.text('CURATED ITEM C'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CURATED ITEM C'), findsOneWidget);

      // Verify validation banner is displayed
      expect(find.byType(CartValidationBanner), findsOneWidget);
      expect(
        find.textContaining('Some saved listings exceed their currently reported stock'),
        findsOneWidget,
      );

      // Verify individual stock warning messages
      expect(find.byType(CartItemStockWarning), findsNWidgets(3));
      expect(find.text('SOLD OR OUT OF STOCK'), findsOneWidget);
      expect(find.text('ONLY 3 LEFT IN STOCK (SAVED: 5)'), findsOneWidget);
    });

    testWidgets('Cart remains a shortlist without a checkout action when warnings exist', (
      WidgetTester tester,
    ) async {
      final dbResponses = {
        'products': [
          {'id': 'prod-sufficient', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 10},
          {'id': 'prod-exceeded', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 3},
        ]
      };

      final router = GoRouter(
        initialLocation: '/cart',
        routes: [
          GoRoute(
            path: '/cart',
            builder: (context, state) => const CartScreen(),
          ),
          GoRoute(
            path: '/checkout/payment',
            builder: (context, state) => const Scaffold(body: Text('Payment Screen')),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestWidget(
          initialItems: [itemSufficient, itemExceeded],
          dbStockResponses: dbResponses,
          router: router,
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Ensure warn banner exists
      expect(find.byType(CartValidationBanner), findsOneWidget);

      // In-app checkout was removed: the sticky bar explains that buyers
      // contact each seller directly instead of offering a checkout button.
      expect(
        find.textContaining('Your shortlist is not an order'),
        findsOneWidget,
      );
      expect(find.text('Proceed to Checkout'), findsNothing);
    });

    testWidgets('Auto-Adjust Quantities resolves stale stock warnings in the shortlist', (
      WidgetTester tester,
    ) async {
      final dbResponses = {
        'products': [
          {'id': 'prod-sufficient', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 10},
          {'id': 'prod-exceeded', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 3},
          {'id': 'prod-outofstock', 'status': 'approved', 'listing_state': 'active', 'count_in_stock': 0},
        ]
      };

      final router = GoRouter(
        initialLocation: '/cart',
        routes: [
          GoRoute(
            path: '/cart',
            builder: (context, state) => const CartScreen(),
          ),
          GoRoute(
            path: '/checkout/payment',
            builder: (context, state) => const Scaffold(body: Text('Payment Screen')),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestWidget(
          initialItems: [itemSufficient, itemExceeded, itemOutOfStock],
          dbStockResponses: dbResponses,
          router: router,
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Warnings are present
      expect(find.byType(CartValidationBanner), findsOneWidget);
      expect(find.byWidgetPredicate((widget) => widget is Text && widget.data?.toUpperCase() == 'CURATED BAG (3)'), findsOneWidget);

      // Find "Auto-Adjust Quantities" button and click it
      final adjustButton = find.text('Auto-Adjust Quantities');
      expect(adjustButton, findsOneWidget);
      await tester.tap(adjustButton);
      
      // Let cart updates and validation re-resolve
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Out of stock item should be removed: quantity of bag items becomes 2
      expect(find.byWidgetPredicate((widget) => widget is Text && widget.data?.toUpperCase() == 'CURATED BAG (2)'), findsOneWidget);
      expect(find.text('CURATED ITEM C'), findsNothing); // Removed

      // Exceeded item should be capped at stock (requested 5 -> capped to 3)
      // Check the quantity display of item-exceeded
      expect(find.text('3'), findsOneWidget); // quantity indicator

      // Validation banner should disappear because all stock errors are fixed
      expect(find.byType(CartValidationBanner), findsNothing);

      // With in-app checkout removed, the sticky contact-sellers bar remains
      // and no checkout navigation happens.
      expect(find.textContaining('Your shortlist is not an order'), findsOneWidget);
      expect(find.text('Payment Screen'), findsNothing);
    });
  });
}
