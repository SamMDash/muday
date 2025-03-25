import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/material.dart';

class WishlistItem {
  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String description;
  final String category;
  final List<String> color;
  final List<String> images;
  final String brand;
  final int countInStock;
  final int numReviews;
  final double rating;
  final String material;

  WishlistItem({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.description,
    required this.category,
    required this.color,
    required this.images,
    required this.brand,
    required this.countInStock,
    required this.numReviews,
    required this.rating,
    required this.material,
  });

  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'imageUrl': imageUrl,
      'description': description,
      'category': category,
      'color': color,
      'images': images,
      'brand': brand,
      'countInStock': countInStock,
      'numReviews': numReviews,
      'rating': rating,
      'material': material,
    };
  }

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    return WishlistItem(
      id: json['id'],
      name: json['name'],
      price: json['price'].toDouble(),
      imageUrl: json['imageUrl'],
      description: json['description'],
      category: json['category'],
      color: List<String>.from(json['color']),
      images: List<String>.from(json['images']),
      brand: json['brand'],
      countInStock: json['countInStock'],
      numReviews: json['numReviews'],
      rating: json['rating'].toDouble(),
      material: json['material'],
    );
  }
}

class WishlistState {
  final List<WishlistItem> items;
  final bool isLoading;
  final String? error;

  WishlistState({this.items = const [], this.isLoading = false, this.error});

  WishlistState copyWith({
    List<WishlistItem>? items,
    bool? isLoading,
    String? error,
  }) {
    return WishlistState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class WishlistNotifier extends StateNotifier<WishlistState> {
  WishlistNotifier() : super(WishlistState()) {
    _loadWishlist();
  }

  Future<void> _loadWishlist() async {
    try {
      state = state.copyWith(isLoading: true);
      final prefs = await SharedPreferences.getInstance();
      final wishlistData = prefs.getString('wishlist');
      
      if (wishlistData != null) {
        final List<dynamic> decodedData = jsonDecode(wishlistData);
        final List<WishlistItem> loadedItems = decodedData
            .map((item) => WishlistItem.fromJson(item))
            .toList();
        
        state = state.copyWith(items: loadedItems, isLoading: false);
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> _saveWishlist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wishlistData = jsonEncode(state.items.map((item) => item.toJson()).toList());
      await prefs.setString('wishlist', wishlistData);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void addToWishlist(WishlistItem item) {
    try {
      // Check if item already exists
      final exists = state.items.any((i) => i.id == item.id);
      
      if (!exists) {
        final updatedItems = [...state.items, item];
        state = state.copyWith(items: updatedItems);
        _saveWishlist();
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  void removeFromWishlist(String id) {
    try {
      final updatedItems = state.items.where((item) => item.id != id).toList();
      state = state.copyWith(items: updatedItems);
      _saveWishlist();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  bool isInWishlist(String id) {
    return state.items.any((item) => item.id == id);
  }

  void toggleWishlist(WishlistItem item) {
    if (isInWishlist(item.id)) {
      removeFromWishlist(item.id);
    } else {
      addToWishlist(item);
    }
  }

  void clearWishlist() {
    state = state.copyWith(items: []);
    _saveWishlist();
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, WishlistState>((ref) {
  return WishlistNotifier();
});

class WishlistProvider extends ChangeNotifier {
  final List<Map<String, dynamic>> _wishlist = [];

  List<Map<String, dynamic>> get wishlist => _wishlist;

  void addToWishlist(Map<String, dynamic> item) {
    if (!_wishlist.any((wishlistItem) => wishlistItem['id'] == item['id'])) {
      _wishlist.add(item);
      notifyListeners();
    }
  }

  void removeFromWishlist(int id) {
    _wishlist.removeWhere((wishlistItem) => wishlistItem['id'] == id);
    notifyListeners();
  }
}