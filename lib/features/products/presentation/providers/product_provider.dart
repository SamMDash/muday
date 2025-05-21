import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/core/services/api/api_service.dart';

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
  final apiService = ref.watch(apiServiceProvider);
  return ProductNotifier(apiService);
});

class ProductNotifier extends StateNotifier<ProductState> {
  final ApiService _apiService;
  
  ProductNotifier(this._apiService) : super(ProductState());

  Future<void> fetchProducts() async {
    state = ProductState(isLoading: true);

    try {
      final products = await _apiService.getProducts();
      state = ProductState(products: products);
    } catch (e) {
      state = ProductState(error: e.toString());
    }
  }
}