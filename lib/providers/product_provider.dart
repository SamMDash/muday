import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/models/product.dart';
import 'package:zemen/services/api_service.dart';
import 'dart:developer';

class ProductState {
  final List<Product> products;
  final bool isLoading;
  final String? error;

  ProductState({
    required this.products,
    required this.isLoading,
    this.error,
  });

  ProductState copyWith({
    List<Product>? products,
    bool? isLoading,
    String? error,
  }) {
    return ProductState(
      products: products ?? this.products,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class ProductNotifier extends StateNotifier<ProductState> {
  ProductNotifier() : super(ProductState(products: [], isLoading: false));

  Future<void> fetchProducts() async {
    state = state.copyWith(isLoading: true);
    try {
      final products = await ApiService.getProducts();
      log('Fetched products: ${products.length}');
      state = state.copyWith(products: products, isLoading: false);
    } catch (e) {
      log('Error fetching products: ${e.toString()}');
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }
}

final productProvider = StateNotifierProvider<ProductNotifier, ProductState>((ref) {
  return ProductNotifier();
});