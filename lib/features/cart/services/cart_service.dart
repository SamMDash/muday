import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('CartService');

class CartService {
  final SupabaseClient _client;

  CartService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  /// Fetches the current user's cart from Supabase
  Future<Map<String, dynamic>?> getCart() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;

      final response = await _client
          .from('carts')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();
      
      return response;
    } catch (e) {
      logger.e('Error fetching cart from Supabase: $e');
      throw Exception('Error fetching cart');
    }
  }

  /// Adds or updates an item in the cart
  Future<void> addToCart(String productId, int quantity) async {
    if (quantity < 1 || quantity > 99) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be between 1 and 99.');
    }
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final cart = await getCart();
      List<dynamic> items = [];

      if (cart != null) {
        items = List<dynamic>.from(cart['cart_items'] ?? []);
        final index = items.indexWhere((item) => item['product_id'] == productId);
        
        if (index != -1) {
          items[index]['qty'] = (items[index]['qty'] ?? 0) + quantity;
        } else {
          items.add({'product_id': productId, 'qty': quantity});
        }

        await _client.from('carts').update({
          'cart_items': items,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('user_id', user.id);
      } else {
        items.add({'product_id': productId, 'qty': quantity});
        await _client.from('carts').insert({
          'user_id': user.id,
          'cart_items': items,
        });
      }
    } catch (e) {
      logger.e('Error adding to cart in Supabase: $e');
      throw Exception('Error adding to cart');
    }
  }

  /// Removes an item from the cart
  Future<void> removeFromCart(String productId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final cart = await getCart();
      if (cart == null) return;

      List<dynamic> items = List<dynamic>.from(cart['cart_items'] ?? []);
      items.removeWhere((item) => item['product_id'] == productId);

      await _client.from('carts').update({
        'cart_items': items,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', user.id);
    } catch (e) {
      logger.e('Error removing from cart in Supabase: $e');
      throw Exception('Error removing from cart');
    }
  }

  /// Updates the quantity of an item in the cart
  Future<void> updateQuantity(String productId, int quantity) async {
    if (quantity < 0 || quantity > 99) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be between 0 and 99.');
    }
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final cart = await getCart();
      if (cart == null) return;

      List<dynamic> items = List<dynamic>.from(cart['cart_items'] ?? []);
      final index = items.indexWhere((item) => item['product_id'] == productId);
      
      if (index != -1) {
        if (quantity <= 0) {
          items.removeAt(index);
        } else {
          items[index]['qty'] = quantity;
        }

        await _client.from('carts').update({
          'cart_items': items,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('user_id', user.id);
      }
    } catch (e) {
      logger.e('Error updating quantity in Supabase: $e');
      throw Exception('Error updating quantity');
    }
  }


  /// Set an exact cart quantity for an authenticated account.
  /// This is idempotent and safe to replay after an uncertain network result.
  Future<void> setQuantityForUser({
    required String expectedUserId,
    required String productId,
    required int quantity,
  }) async {
    if (productId.trim().isEmpty || quantity < 0 || quantity > 99) {
      throw ArgumentError('Invalid cart quantity operation.');
    }
    if (_client.auth.currentUser?.id != expectedUserId) {
      throw StateError('The active account changed before cart synchronization.');
    }

    final cart = await getCart();
    if (_client.auth.currentUser?.id != expectedUserId) {
      throw StateError('The active account changed during cart synchronization.');
    }

    final items = List<dynamic>.from(cart?['cart_items'] ?? const []);
    final index = items.indexWhere(
      (item) => item is Map && item['product_id'] == productId,
    );
    if (quantity == 0) {
      if (index >= 0) items.removeAt(index);
    } else if (index >= 0) {
      items[index] = Map<String, dynamic>.from(items[index] as Map)
        ..['qty'] = quantity;
    } else {
      items.add({'product_id': productId, 'qty': quantity});
    }

    if (_client.auth.currentUser?.id != expectedUserId) {
      throw StateError('The active account changed before cart update.');
    }
    if (cart == null) {
      if (items.isNotEmpty) {
        await _client.from('carts').insert({
          'user_id': expectedUserId,
          'cart_items': items,
        });
      }
    } else {
      await _client.from('carts').update({
        'cart_items': items,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', expectedUserId);
    }
  }

  Future<void> clearCartForUser(String expectedUserId) async {
    if (_client.auth.currentUser?.id != expectedUserId) {
      throw StateError('The active account changed before cart clearing.');
    }
    await _client.from('carts').update({
      'cart_items': [],
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('user_id', expectedUserId);
  }

  /// Clears the cart
  Future<void> clearCart() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;

      await _client.from('carts').update({
        'cart_items': [],
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', user.id);
    } catch (e) {
      logger.e('Error clearing cart in Supabase: $e');
      throw Exception('Error clearing cart');
    }
  }
}
