import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cart_item.dart';

class WishlistState {
  final List<CartItem> items;

  WishlistState({this.items = const []});

  bool isInWishlist(String itemId) {
    return items.any((item) => item.id == itemId);
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, WishlistState>((ref) {
  return WishlistNotifier();
});

class WishlistNotifier extends StateNotifier<WishlistState> {
  WishlistNotifier() : super(WishlistState());

  void addToWishlist(CartItem item) {
    state = WishlistState(items: [...state.items, item]);
  }

  void removeFromWishlist(String itemId) {
    state = WishlistState(items: state.items.where((item) => item.id != itemId).toList());
  }
}