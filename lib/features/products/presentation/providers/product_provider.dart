import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

class ProductState {
  final bool isLoading;
  final List<Product> products;
  final String? error;

  /// Current page in pagination (1-based)
  final int currentPage;

  /// Whether more pages are available
  final bool hasMore;

  ProductState({
    this.isLoading = false,
    this.products = const [],
    this.error,
    this.currentPage = 1,
    this.hasMore = true,
  });
}

final productProvider = StateNotifierProvider<ProductNotifier, ProductState>((
  ref,
) {
  final productService = ProductService();
  return ProductNotifier(productService, ref);
});

class ProductNotifier extends StateNotifier<ProductState> {
  final ProductService _productService;
  final Ref _ref;

  // Track internal page for pagination
  int _currentPage = 1;

  ProductNotifier(this._productService, this._ref) : super(ProductState());

  /// Fetch products. Supports pagination via [page] and [append].
  /// If [append] is true, fetched products are appended to existing list.
  Future<void> fetchProducts({
    ProductFilter? filter,
    int page = 1,
    int limit = 20,
    bool append = false,
  }) async {
    // If appending, use next page by default
    final fetchPage = append ? (_currentPage + 1) : page;

    final previousProducts = state.products;

    // Local-first: show cached products immediately on initial page load.
    if (!append && fetchPage == 1) {
      final cachedProducts = await _productService.getCachedProducts();
      if (cachedProducts.isNotEmpty) {
        state = ProductState(
          isLoading: true,
          products: cachedProducts,
          currentPage: state.currentPage,
          hasMore: state.hasMore,
        );
      } else {
        state = ProductState(
          isLoading: true,
          products: const [],
          currentPage: state.currentPage,
          hasMore: state.hasMore,
        );
      }
    } else {
      // Update loading state while preserving current products when appending
      state = ProductState(
        isLoading: true,
        products: append ? state.products : const [],
        currentPage: state.currentPage,
        hasMore: state.hasMore,
      );
    }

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

      final result = await _productService.fetchProducts(
        filter: effectiveFilter,
        page: fetchPage,
        limit: limit,
      );

      final productsList =
          (result['products'] as List<dynamic>?)
              ?.map((item) => Product.fromJson(item))
              .toList() ??
          [];

      // Determine whether more pages are available
      bool hasMore = true;
      try {
        final total = result['total'] as int?;
        if (total != null) {
          final fetchedSoFar =
              (append ? state.products.length : 0) + productsList.length;
          hasMore = fetchedSoFar < total;
        } else {
          // If server didn't return total, infer from result length
          hasMore = productsList.length >= limit;
        }
      } catch (_) {
        hasMore = productsList.length >= limit;
      }

      final newProducts =
          append ? [...state.products, ...productsList] : productsList;

      _currentPage = fetchPage;

      state = ProductState(
        isLoading: false,
        products: newProducts,
        currentPage: _currentPage,
        hasMore: hasMore,
      );
    } catch (e) {
      state = ProductState(
        isLoading: false,
        products: state.products.isNotEmpty ? state.products : previousProducts,
        error: e.toString(),
        currentPage: state.currentPage,
        hasMore: state.hasMore,
      );
    }
  }
}
