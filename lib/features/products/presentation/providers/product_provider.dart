import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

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
  final productService = ProductService();
  return ProductNotifier(productService, ref);
});

class ProductNotifier extends StateNotifier<ProductState> {
  final ProductService _productService;
  final StateNotifierProviderRef<ProductNotifier, ProductState> _ref;
  
  ProductNotifier(this._productService, this._ref) : super(ProductState());

  Future<void> fetchProducts({ProductFilter? filter}) async {
    state = ProductState(isLoading: true);

    try {
      // Get the current user to determine what products to show
      final authState = _ref.read(authServiceProvider);
      final user = authState.user;
      
      // Create filter for approved products only (unless user is admin)
      ProductFilter effectiveFilter = filter ?? ProductFilter();
      
      // If user is not an admin, only show approved products
      if (user == null || !user.isAdmin) {
        effectiveFilter = effectiveFilter.copyWith(status: 'approved');
      }
      
      final result = await _productService.fetchProducts(filter: effectiveFilter, limit: 50);
      final productsList = (result['products'] as List<dynamic>?)
          ?.map((item) => Product.fromJson(item))
          .toList() ?? [];
      
      state = ProductState(products: productsList);
    } catch (e) {
      state = ProductState(error: e.toString());
    }
  }
}