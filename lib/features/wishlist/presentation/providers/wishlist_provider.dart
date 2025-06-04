import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../cart/data/models/cart_item.dart';
import '../../../auth/utils/token_storage.dart';
import '../../../../app/config/config.dart';

class WishlistState {
  final bool isLoading;
  final List<CartItem> items;
  final String? error;

  WishlistState({
    this.isLoading = false,
    this.items = const [],
    this.error,
  });

  int get itemCount => items.length; // Added itemCount getter

  bool isInWishlist(String? itemId) {
    if (itemId == null) return false;
    return items.any((item) => item.id == itemId);
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, WishlistState>((ref) {
  return WishlistNotifier();
});

class WishlistNotifier extends StateNotifier<WishlistState> {
  static const String _localWishlistKey = 'local_wishlist_items';
  
  WishlistNotifier() : super(WishlistState());

  /// Fetch wishlist from both local storage and server
  Future<void> fetchWishlist() async {
    // Don't set isLoading if we already have items to prevent UI flicker
    if (state.items.isEmpty) {
      state = WishlistState(isLoading: true, items: state.items);
    }
    
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        // User is not authenticated, load from local storage only
        await _loadLocalWishlist();
      } else {
        // User is authenticated, try to load from server first, then merge with local
        await _loadServerWishlist(token);
      }
    } catch (e) {
      // If server fails, fall back to local storage
      await _loadLocalWishlist();
    }
  }

  /// Load wishlist from local storage
  Future<void> _loadLocalWishlist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localWishlistJson = prefs.getString(_localWishlistKey);
      
      if (localWishlistJson != null) {
        final List<dynamic> localWishlistData = json.decode(localWishlistJson);
        final localItems = localWishlistData.map((json) {
          try {
            return CartItem.fromJson(json);
          } catch (e) {
            return null;
          }
        }).whereType<CartItem>().toList();
        
        state = WishlistState(items: localItems);
      } else {
        state = WishlistState(items: []);
      }
    } catch (e) {
      state = WishlistState(
        error: 'Failed to load wishlist',
        items: state.items
      );
    }
  }

  /// Load wishlist from server and merge with local
  Future<void> _loadServerWishlist(String token) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.wishlistUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<CartItem> serverItems = [];
        
        // Check the structure of the response
        if (data['wishlistItems'] != null) {
          final wishlistItems = data['wishlistItems'] as List;
          
          serverItems = wishlistItems.map((json) {
            try {
              return CartItem.fromJson(json);
            } catch (e) {
              return null;
            }
          }).whereType<CartItem>().toList();
        }
        
        // Load local items and merge
        final prefs = await SharedPreferences.getInstance();
        final localWishlistJson = prefs.getString(_localWishlistKey);
        List<CartItem> localItems = [];
        
        if (localWishlistJson != null) {
          final List<dynamic> localWishlistData = json.decode(localWishlistJson);
          localItems = localWishlistData.map((json) {
            try {
              return CartItem.fromJson(json);
            } catch (e) {
              return null;
            }
          }).whereType<CartItem>().toList();
        }
        
        // Merge items (server items take precedence, add local items not on server)
        final mergedItems = <CartItem>[...serverItems];
        for (final localItem in localItems) {
          if (!mergedItems.any((item) => item.productId == localItem.productId)) {
            mergedItems.add(localItem);
          }
        }
        
        state = WishlistState(items: mergedItems);
        
        // Sync local items to server if any
        if (localItems.isNotEmpty) {
          _syncLocalToServer(localItems, token);
        }
        
      } else if (response.statusCode == 401) {
        // Handle unauthorized - likely token expired
        await TokenStorage.deleteTokens();
        await _loadLocalWishlist(); // Fall back to local storage
      } else {
        // Server error, fall back to local storage
        await _loadLocalWishlist();
      }
    } catch (e) {
      // Network error, fall back to local storage
      await _loadLocalWishlist();
    }
  }

  /// Sync local wishlist items to server
  Future<void> _syncLocalToServer(List<CartItem> localItems, String token) async {
    for (final item in localItems) {
      try {
        await _addToServerWishlist(item, token);
      } catch (e) {
        // Continue with other items if one fails
        continue;
      }
    }
    
    // Clear local storage after successful sync
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localWishlistKey);
    } catch (e) {
      // If clearing fails, it's not critical
    }
  }

  /// Add item to server wishlist
  Future<void> _addToServerWishlist(CartItem item, String token) async {
    final requestBody = {
      'productId': item.productId
    };
    
    final response = await http.post(
      Uri.parse(ApiConfig.wishlistUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token'
      },
      body: json.encode(requestBody),
    );
    
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Failed to add item to server wishlist: ${response.body}');
    }
  }

  /// Save wishlist to local storage
  Future<void> _saveLocalWishlist(List<CartItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final itemsJson = items.map((item) => item.toJson()).toList();
      await prefs.setString(_localWishlistKey, json.encode(itemsJson));
    } catch (e) {
      // Local storage save failed, not critical
    }
  }

  Future<void> addToWishlist(CartItem item) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        // User not authenticated, save to local storage
        await _addToLocalWishlist(item);
        return;
      }
      
      // User authenticated, save to server
      final requestBody = {
        'productId': item.productId
      };
      
      final response = await http.post(
        Uri.parse(ApiConfig.wishlistUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode(requestBody),
      );
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        await fetchWishlist();  // Refresh the wishlist after adding
      } else {
        throw Exception('Failed to add item to wishlist: ${response.body}');
      }
    } catch (e) {
      state = WishlistState(error: e.toString(), items: state.items);
    }
  }

  /// Add item to local wishlist
  Future<void> _addToLocalWishlist(CartItem item) async {
    try {
      // Check if item already exists
      final existingItems = List<CartItem>.from(state.items);
      if (existingItems.any((existingItem) => existingItem.productId == item.productId)) {
        return; // Item already in wishlist
      }
      
      existingItems.add(item);
      await _saveLocalWishlist(existingItems);
      state = WishlistState(items: existingItems);
    } catch (e) {
      state = WishlistState(error: 'Failed to add item to wishlist', items: state.items);
    }
  }

  Future<void> removeFromWishlist(String itemId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        // User not authenticated, remove from local storage
        await _removeFromLocalWishlist(itemId);
        return;
      }
      
      // Find the product ID from the item ID
      final item = state.items.firstWhere(
        (item) => item.id == itemId,
        orElse: () => CartItem(
          id: '', 
          productId: '', 
          name: '', 
          price: 0, 
          quantity: 0, 
          imageUrl: '',
          description: '',
          category: '',
          color: [],
          images: [],
          brand: '',
          countInStock: 0,
          numReviews: 0,
          rating: 0.0,
          material: '',
        ),
      );
      
      if (item.productId.isEmpty) {
        throw Exception('Item not found in wishlist');
      }
      
      final response = await http.delete(
        Uri.parse('${ApiConfig.wishlistUrl}/${item.productId}'),
        headers: {
          'Authorization': 'Bearer $token'
        },
      );
      
      if (response.statusCode == 200) {
        await fetchWishlist();
      } else {
        throw Exception('Failed to remove item from wishlist: ${response.body}');
      }
    } catch (e) {
      state = WishlistState(error: e.toString(), items: state.items);
    }
  }

  /// Remove item from local wishlist
  Future<void> _removeFromLocalWishlist(String itemId) async {
    try {
      final existingItems = List<CartItem>.from(state.items);
      existingItems.removeWhere((item) => item.id == itemId);
      await _saveLocalWishlist(existingItems);
      state = WishlistState(items: existingItems);
    } catch (e) {
      state = WishlistState(error: 'Failed to remove item from wishlist', items: state.items);
    }
  }

  Future<void> moveToCart(String itemId) async {
    try {
      final token = await TokenStorage.getToken();
      
      if (token == null) {
        state = WishlistState(error: 'Please sign in to move items to cart', items: state.items);
        return;
      }
      
      // Find the item in the wishlist
      final item = state.items.firstWhere((item) => item.id == itemId);
      
      // Create request body for the cart API
      final requestBody = {
        'productId': item.productId,
        'qty': 1 // Default quantity when adding to cart
      };
      
      final response = await http.post(
        Uri.parse(ApiConfig.cartUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
        body: json.encode(requestBody),
      );
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        // After successfully adding to cart, remove from wishlist
        await removeFromWishlist(itemId);
      } else {
        throw Exception('Failed to move item to cart');
      }
    } catch (e) {
      state = WishlistState(error: e.toString(), items: state.items);
    }
  }
}