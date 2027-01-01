import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';

class SearchState {
  final List<Product> allProducts;
  final List<Product> searchResults;
  final ProductFilter activeFilters;
  final String query;
  final bool isLoading;
  final String? errorMessage;
  final bool hasError;
  final Map<String, List<String>> availableFilters;

  SearchState({
    required this.allProducts,
    required this.searchResults,
    required this.activeFilters,
    required this.query,
    required this.isLoading,
    this.errorMessage,
    required this.hasError,
    required this.availableFilters,
  });

  factory SearchState.initial() {
    return SearchState(
      allProducts: [],
      searchResults: [],
      activeFilters: ProductFilter.empty(),
      query: '',
      isLoading: false,
      hasError: false,
      availableFilters: {'categories': [], 'brands': [], 'colors': []},
    );
  }

  SearchState copyWith({
    List<Product>? allProducts,
    List<Product>? searchResults,
    ProductFilter? activeFilters,
    String? query,
    bool? isLoading,
    String? errorMessage,
    bool? hasError,
    Map<String, List<String>>? availableFilters,
  }) {
    return SearchState(
      allProducts: allProducts ?? this.allProducts,
      searchResults: searchResults ?? this.searchResults,
      activeFilters: activeFilters ?? this.activeFilters,
      query: query ?? this.query,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      hasError: hasError ?? this.hasError,
      availableFilters: availableFilters ?? this.availableFilters,
    );
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  final ProductService _productService;
  StreamSubscription<List<Product>>? _localCatalogueSubscription;

  SearchNotifier({required ProductService productService})
    : _productService = productService,
      super(SearchState.initial());

  int _loadGeneration = 0;

  bool _isCurrent(int generation) =>
      mounted && generation == _loadGeneration;

  void resetForAccountChange() {
    _loadGeneration++;
    unawaited(_localCatalogueSubscription?.cancel() ?? Future<void>.value());
    _localCatalogueSubscription = null;
    state = SearchState.initial();
  }

  @override
  void dispose() {
    _loadGeneration++;
    unawaited(_localCatalogueSubscription?.cancel() ?? Future<void>.value());
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final generation = ++_loadGeneration;
    state = state.copyWith(isLoading: true, hasError: false);

    try {
      final localStream = await _productService.watchCachedProducts();
      if (!_isCurrent(generation)) return;
      await _localCatalogueSubscription?.cancel();
      _localCatalogueSubscription = localStream.listen((products) {
        if (!_isCurrent(generation) || products.isEmpty) return;
        final approved = products
            .where((product) =>
                product.status.toLowerCase() == 'approved' &&
                product.listingState.toLowerCase() == 'active')
            .toList(growable: false);
        // Publish empty results too: if every cached listing was paused or
        // rejected, retaining the previous result set would leak stale cards.
        _setProducts(approved, isLoading: state.isLoading);
      });
    } catch (_) {
      // The one-shot cache read below remains the fallback if streams fail.
    }

    List<Product> cached = const [];
    try {
      // Hydrate the signed-in account's local catalogue before waiting for
      // Supabase. The service rejects reads without a valid session.
      cached = await _productService.getCachedProducts(
        filter: ProductFilter(status: 'approved'),
        limit: 5000,
      );
      if (!_isCurrent(generation)) return;
      _setProducts(cached, isLoading: true);
    } catch (_) {
      // Continue to remote reconciliation; a cold local cache is expected.
    }

    try {
      final products = await _productService.getApprovedProducts();
      if (!_isCurrent(generation)) return;
      _setProducts(products, isLoading: false);
    } catch (e) {
      if (!_isCurrent(generation)) return;
      if (cached.isNotEmpty) {
        // Keep usable cached results when refresh fails; don't replace them
        // with an error/empty screen just because the network is unavailable.
        state = state.copyWith(isLoading: false, hasError: false);
      } else {
        state = state.copyWith(
          isLoading: false,
          hasError: true,
          errorMessage: e.toString(),
        );
      }
    }
  }

  void _setProducts(List<Product> products, {required bool isLoading}) {
    products = products.where((product) =>
        product.status.toLowerCase() == 'approved' &&
        product.listingState.toLowerCase() == 'active').toList(growable: false);
    final availableFilters = {
      'categories': ProductFilter.getUniqueCategories(products),
      'brands': ProductFilter.getUniqueBrands(products),
      'colors': ProductFilter.getUniqueColors(products),
    };
    state = SearchState(
      allProducts: products,
      searchResults: products,
      activeFilters: state.activeFilters,
      query: state.query,
      isLoading: isLoading,
      hasError: false,
      availableFilters: availableFilters,
    );
    _applyFilters(state.activeFilters);
  }

  void updateQuery(String query) {
    // Update the search query in state
    state = state.copyWith(query: query);

    // Apply the search query to our filters
    final updatedFilter = state.activeFilters.copyWith(searchQuery: query);

    // Apply the updated filters
    _applyFilters(updatedFilter);
  }

  void resetFilters() {
    // Reset to empty filter but keep the current query
    final query = state.query;
    final resetFilter = ProductFilter.empty().copyWith(searchQuery: query);

    // Update state
    state = state.copyWith(activeFilters: resetFilter);

    // Apply the reset filters
    _applyFilters(resetFilter);
  }

  void updateFilters(ProductFilter filter) {
    // Update the filters in state
    state = state.copyWith(activeFilters: filter);

    // Apply the updated filters
    _applyFilters(filter);
  }

  void _applyFilters(ProductFilter filter) {
    // Start with all products
    List<Product> filteredProducts = state.allProducts;

    // Apply search query if present
    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final query = filter.searchQuery!.toLowerCase();
      filteredProducts =
          filteredProducts.where((product) {
            return product.name.toLowerCase().contains(query) ||
                product.description.toLowerCase().contains(query) ||
                product.brand.toLowerCase().contains(query) ||
                product.category.toLowerCase().contains(query) ||
                product.section.toLowerCase().contains(query) ||
                product.tags.any((tag) => tag.toLowerCase().contains(query));
          }).toList();
    }

    // Apply category filter
    if (filter.categoryIds != null && filter.categoryIds!.isNotEmpty) {
      filteredProducts = filteredProducts
          .where((product) => filter.categoryIds!.any((category) =>
              product.category.toLowerCase() == category.toLowerCase() ||
              product.section.toLowerCase() == category.toLowerCase()))
          .toList();
    }

    // Apply brand, seller, tag and approval filters to the local catalogue.
    if (filter.brandIds?.isNotEmpty == true) {
      filteredProducts = filteredProducts
          .where((product) => filter.brandIds!.any(
              (brand) => product.brand.toLowerCase() == brand.toLowerCase()))
          .toList();
    }
    if (filter.sellerId != null && filter.sellerId!.isNotEmpty) {
      filteredProducts = filteredProducts
          .where((product) => product.sellerId == filter.sellerId)
          .toList();
    }
    if (filter.tags?.isNotEmpty == true) {
      filteredProducts = filteredProducts
          .where((product) => filter.tags!.any((tag) => product.tags.any(
              (productTag) => productTag.toLowerCase() == tag.toLowerCase())))
          .toList();
    }
    if (filter.status != null && filter.status!.isNotEmpty) {
      filteredProducts = filteredProducts
          .where((product) => product.status.toLowerCase() == filter.status!.toLowerCase())
          .toList();
    }

    // Apply price filter
    if (filter.priceRange != null) {
      filteredProducts = ProductFilter.filterByPriceRange(
        filteredProducts,
        filter.priceRange!.start,
        filter.priceRange!.end,
      );
    }

    // Apply rating filter
    if (filter.minRating != null && filter.minRating! > 0) {
      filteredProducts = ProductFilter.filterByRating(
        filteredProducts,
        filter.minRating!,
      );
    }

    // Apply in-stock filter
    if (filter.inStockOnly == true) {
      filteredProducts = ProductFilter.filterByAvailability(filteredProducts);
    } // Apply on-sale filter
    if (filter.onSaleOnly == true) {
      filteredProducts = ProductFilter.filterByDiscount(filteredProducts);
    }

    // Apply sorting
    if (filter.sortBy != null) {
      filteredProducts = ProductFilter.sortProducts(
        filteredProducts,
        filter.sortBy!,
      );
    }

    // Update state with filtered products
    state = state.copyWith(searchResults: filteredProducts);
  }

  void setProducts(List<Product> products) {
    products = products.where((product) =>
        product.status.toLowerCase() == 'approved' &&
        product.listingState.toLowerCase() == 'active').toList(growable: false);
    // Calculate available filter options
    final availableFilters = {
      'categories': ProductFilter.getUniqueCategories(products),
      'brands': ProductFilter.getUniqueBrands(products),
      'colors': ProductFilter.getUniqueColors(products),
    };

    // Update state with new products
    state = state.copyWith(
      allProducts: products,
      searchResults: products,
      availableFilters: availableFilters,
    );

    // Re-apply current filters to the new products
    _applyFilters(state.activeFilters);
  }

  void refreshProducts() {
    unawaited(_loadProducts());
  }
}

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((
  ref,
) {
  final notifier = SearchNotifier(
    productService: ref.watch(productServiceProvider),
  );
  ref.listen<AuthState>(authServiceProvider, (previous, next) {
    if (!next.isAuthenticated || previous?.user?.id != next.user?.id) {
      notifier.resetForAccountChange();
    }
    if (next.isAuthenticated &&
        (previous?.isAuthenticated != true || previous?.user?.id != next.user?.id)) {
      notifier.refreshProducts();
    }
  });
  if (ref.read(authServiceProvider).isAuthenticated) {
    notifier.refreshProducts();
  }
  return notifier;
});