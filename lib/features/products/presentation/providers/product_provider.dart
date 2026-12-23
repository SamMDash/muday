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

  ProductState copyWith({
    bool? isLoading,
    List<Product>? products,
    String? error,
    int? currentPage,
    bool? hasMore,
  }) {
    return ProductState(
      isLoading: isLoading ?? this.isLoading,
      products: products ?? this.products,
      error: error,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

final productProvider = StateNotifierProvider<ProductNotifier, ProductState>((
  ref,
) {
  final productService = ref.watch(productServiceProvider);
  final notifier = ProductNotifier(productService, ref);
  ref.listen<AuthState>(authServiceProvider, (previous, next) {
    if (!next.isAuthenticated || previous?.user?.id != next.user?.id) {
      notifier.reset();
    }
  });
  return notifier;
});

class ProductNotifier extends StateNotifier<ProductState> {
  final ProductService _productService;
  final Ref _ref;

  // Track internal page for pagination
  int _currentPage = 1;
  int _fetchGeneration = 0;

  ProductNotifier(this._productService, this._ref) : super(ProductState());

  /// Fetch products. Supports pagination via [page] and [append].
  /// If [append] is true, fetched products are appended to existing list.
  /// If [useCache] is false, cached products are ignored and fresh data is fetched.
  Future<void> fetchProducts({
    ProductFilter? filter,
    int page = 1,
    int limit = 20,
    bool append = false,
    bool useCache = true,
  }) async {
    final generation = ++_fetchGeneration;
    final ownerId = _ref.read(authServiceProvider).user?.id;
    if (!_ref.read(authServiceProvider).isAuthenticated || ownerId == null) {
      reset();
      return;
    }
    bool isCurrentRequest() =>
        mounted &&
        generation == _fetchGeneration &&
        _ref.read(authServiceProvider).isAuthenticated &&
        _ref.read(authServiceProvider).user?.id == ownerId;

    // If appending, use next page by default
    final fetchPage = append ? (_currentPage + 1) : page;

    // Local-first: show cached products immediately on initial page load (if useCache is true).
    if (!append && fetchPage == 1 && useCache) {
      final cachedProducts = await _productService.getCachedProducts();
      if (!isCurrentRequest()) return;
      if (cachedProducts.isNotEmpty) {
        state = state.copyWith(
          isLoading: true,
          products: cachedProducts,
        );
      } else {
        state = state.copyWith(
          isLoading: true,
          products: const [],
        );
      }
    } else {
      // Update loading state while preserving current products when appending
      state = state.copyWith(
        isLoading: true,
        products: append ? state.products : const [],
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
        useCache: useCache,
      );

      if (!isCurrentRequest()) return;
      final List<Product> newProducts = result['products'] as List<Product>;

      _currentPage = fetchPage;

      // If appending, merge while removing duplicates by `id` to avoid
      // showing already-seen products when pages overlap or API returns
      // duplicates. Preserve order: existing items first, then new ones.
      final merged = append ? [...state.products, ...newProducts] : newProducts;
      final Map<String, Product> uniqueById = {};
      for (final p in merged) {
        final key = p.id.toString();
        if (!uniqueById.containsKey(key)) uniqueById[key] = p;
      }
      final deduped = uniqueById.values.toList();

      state = state.copyWith(
        isLoading: false,
        products: deduped,
        currentPage: _currentPage,
        hasMore: newProducts.length == limit,
        error: null,
      );
    } catch (e) {
      if (!isCurrentRequest()) return;
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Search products with a keyword
  Future<void> searchProducts(String keyword) async {
    await fetchProducts(filter: ProductFilter(searchQuery: keyword));
  }

  /// Filter products by category
  Future<void> filterByCategory(String categoryId) async {
    await fetchProducts(filter: ProductFilter(categoryIds: [categoryId]));
  }

  /// Reset products list
  void reset() {
    _fetchGeneration++;
    _currentPage = 1;
    state = ProductState();
  }
}
