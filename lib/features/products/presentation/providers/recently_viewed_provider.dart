import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:zemen/features/products/data/models/product.dart';
import 'dart:developer' as developer;

/// State class to hold recently viewed products
class RecentlyViewedState {
  final List<Product> products;
  final bool isLoading;

  RecentlyViewedState({
    this.products = const [],
    this.isLoading = false,
  });

  RecentlyViewedState copyWith({
    List<Product>? products,
    bool? isLoading,
  }) {
    return RecentlyViewedState(
      products: products ?? this.products,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Notifier for managing recently viewed products
class RecentlyViewedNotifier extends StateNotifier<RecentlyViewedState> {
  static const String _storageKey = 'recently_viewed_products';
  static const int _maxItems = 10; // Maximum number of items to store
  
  RecentlyViewedNotifier() : super(RecentlyViewedState()) {
    loadRecentlyViewed();
  }

  /// Load recently viewed products from SharedPreferences
  Future<void> loadRecentlyViewed() async {
    try {
      state = state.copyWith(isLoading: true);
      
      final prefs = await SharedPreferences.getInstance();
      final String? storedData = prefs.getString(_storageKey);
      
      if (storedData != null) {
        final List<dynamic> jsonData = jsonDecode(storedData);
        final products = jsonData
            .map((item) => Product.fromJson(item))
            .toList();
        
        state = state.copyWith(products: products, isLoading: false);
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      developer.log('Error loading recently viewed products: $e', 
          name: 'RecentlyViewedNotifier');
      state = state.copyWith(isLoading: false);
    }
  }

  /// Add a product to recently viewed list
  Future<void> addProduct(Product product) async {
    try {
      // Get current list
      final currentList = List<Product>.from(state.products);
      
      // Remove the product if it already exists to avoid duplicates
      currentList.removeWhere((item) => item.id == product.id);
      
      // Add the new product at the beginning of the list
      currentList.insert(0, product);
      
      // Keep only the latest _maxItems
      final updatedList = currentList.length > _maxItems 
          ? currentList.sublist(0, _maxItems) 
          : currentList;
      
      // Update state
      state = state.copyWith(products: updatedList);
      
      // Save to persistent storage
      final jsonData = updatedList.map((item) => item.toJson()).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(jsonData));
    } catch (e) {
      developer.log('Error adding product to recently viewed: $e', 
          name: 'RecentlyViewedNotifier');
    }
  }
  
  /// Clear recently viewed products
  Future<void> clearRecentlyViewed() async {
    try {
      state = state.copyWith(products: []);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (e) {
      developer.log('Error clearing recently viewed products: $e', 
          name: 'RecentlyViewedNotifier');
    }
  }
}

/// Provider for recently viewed products
final recentlyViewedProvider = StateNotifierProvider<RecentlyViewedNotifier, RecentlyViewedState>((ref) {
  return RecentlyViewedNotifier();
});