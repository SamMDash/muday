import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/models/product.dart';
import 'package:zemen/services/api/api_service.dart';

class ProductState {
  final bool isLoading;
  final List<Product> products;
  final String? error;

  ProductState({
    this.isLoading = false,
    this.products = const [],
    this.error,
  });
}

final productProvider = StateNotifierProvider<ProductNotifier, ProductState>((ref) {
  return ProductNotifier();
});

class ProductNotifier extends StateNotifier<ProductState> {
  ProductNotifier() : super(ProductState());

  Future<void> fetchProducts() async {
    state = ProductState(isLoading: true);

    try {
      final products = await ApiService.getProducts();
      state = ProductState(products: products);
    } catch (e) {
      state = ProductState(error: e.toString());
    }
  }
}