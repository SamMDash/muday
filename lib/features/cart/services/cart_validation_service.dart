import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import '../data/models/cart_item.dart';

final cartValidationServiceProvider = Provider<CartValidationService>((ref) {
  return CartValidationService();
});

final cartValidationProvider = FutureProvider<CartValidationResult>((ref) async {
  final cartState = ref.watch(cartProviderNotifier);
  final service = ref.watch(cartValidationServiceProvider);
  return service.validateCart(cartState.items);
});

final wishlistValidationProvider = FutureProvider<CartValidationResult>((ref) async {
  final wishlistState = ref.watch(wishlistProvider);
  final service = ref.watch(cartValidationServiceProvider);
  return service.validateCart(wishlistState.items);
});

final _logger = AppLogger.getModuleLogger('CartValidationService');

/// Result of validating a single cart item against current stock.
class CartItemValidationResult {
  /// The cart item that was validated.
  final CartItem item;

  /// Available stock at time of validation.
  final int availableStock;

  /// Listing is hidden from buyers or no longer exists.
  final bool isListingUnavailable;

  /// False when live validation failed and only cached inventory was available.
  final bool isVerified;

  /// Whether the requested quantity exceeds available stock.
  bool get isOutOfStock => availableStock == 0;

  /// Unknown quantity (-1) is still available; only positive counts are capped.
  bool get exceedsStock => availableStock > 0 && item.quantity > availableStock;

  /// True when the listing is available and any declared quantity is respected.
  bool get isValid => isVerified && !isListingUnavailable && availableStock != 0 &&
      (availableStock < 0 || item.quantity <= availableStock);

  bool get isUnavailable => isListingUnavailable || isOutOfStock;

  /// Suggested quantity uses the normal cart cap when exact stock is unknown.
  int get suggestedQuantity => availableStock < 0 ? 99 : availableStock;

  const CartItemValidationResult({
    required this.item,
    required this.availableStock,
    this.isListingUnavailable = false,
    this.isVerified = true,
  });
}

/// Aggregated result of validating an entire cart.
class CartValidationResult {
  /// Validation result per item.
  final List<CartItemValidationResult> itemResults;

  /// Whether ALL items are valid.
  bool get isValid => itemResults.every((r) => r.isValid);

  /// Items that are sold, out of stock, hidden, or deleted.
  List<CartItemValidationResult> get outOfStockItems =>
      itemResults.where((r) => r.isUnavailable).toList();

  /// Items where the requested quantity exceeds available stock.
  List<CartItemValidationResult> get exceededStockItems =>
      itemResults.where((r) => r.exceedsStock).toList();

  /// Items with warnings (either out-of-stock or exceed-stock).
  List<CartItemValidationResult> get invalidItems =>
      itemResults.where((r) => !r.isValid).toList();

  const CartValidationResult({required this.itemResults});
}

/// Service that validates cart items against current stock levels in Supabase.
///
/// Designed for dependency injection — provide a [SupabaseClient] in tests
/// to avoid real network calls.
class CartValidationService {
  final SupabaseClient _client;

  CartValidationService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Validates all [cartItems] against live stock data from the database.
  ///
  /// Returns a [CartValidationResult] describing every item's stock status.
  /// On network failure, falls back to the [CartItem.countInStock] cached on
  /// the item model so the cart is never completely broken by transient errors.
  Future<CartValidationResult> validateCart(List<CartItem> cartItems) async {
    if (cartItems.isEmpty) {
      return const CartValidationResult(itemResults: []);
    }

    try {
      // Fetch stock levels for all product IDs in a single query
      final productIds = cartItems.map((i) => i.productId).toList();

      final response = await _client
          .from('products')
          .select('id, status, listing_state, count_in_stock, availability_status')
          .inFilter('id', productIds);

      // Keep the full row so listing visibility and stock are validated
      // together. RLS hides paused/pending/rejected/deleted rows from buyers.
      final productMap = <String, Map<String, dynamic>>{};
      for (final row in (response as List<dynamic>)) {
        final id = row['id']?.toString() ?? '';
        if (id.isNotEmpty) productMap[id] = Map<String, dynamic>.from(row);
      }

      final itemResults = cartItems.map((item) {
        final row = productMap[item.productId];
        if (row == null) {
          return CartItemValidationResult(
            item: item,
            availableStock: 0,
            isListingUnavailable: true,
          );
        }
        final status = row['status']?.toString().toLowerCase();
        final listingState = row['listing_state']?.toString().toLowerCase();
        final hidden = status != 'approved' || listingState != 'active';
        final availability = row['availability_status']?.toString();
        final rawStock = row['count_in_stock'];
        final stock = availability == 'out_of_stock' || availability == 'sold'
            ? 0
            : rawStock == null
                ? (availability == 'limited' ? 0 : -1)
                : (rawStock as num).toInt();
        return CartItemValidationResult(
          item: item,
          availableStock: hidden ? 0 : stock,
          isListingUnavailable: hidden,
        );
      }).toList();

      return CartValidationResult(itemResults: itemResults);
    } catch (e) {
      _logger.e('CartValidationService: error fetching stock — using cached values: $e');

      // Graceful fallback: use the stock value cached on the CartItem model
      final itemResults = cartItems.map((item) {
        return CartItemValidationResult(
          item: item,
          availableStock: item.countInStock,
          isVerified: false,
        );
      }).toList();

      return CartValidationResult(itemResults: itemResults);
    }
  }

  /// Validates a single [cartItem].
  Future<CartItemValidationResult> validateItem(CartItem cartItem) async {
    final result = await validateCart([cartItem]);
    return result.itemResults.first;
  }

  /// Returns true when every saved listing is currently visible and its declared stock is respected.
  Future<bool> canUseAsAvailableSelection(List<CartItem> cartItems) async {
    final result = await validateCart(cartItems);
    return result.isValid;
  }

  @Deprecated('Use canUseAsAvailableSelection; MUDAY does not process checkout.')
  Future<bool> canCheckout(List<CartItem> cartItems) =>
      canUseAsAvailableSelection(cartItems);
}
