import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      availableFilters: {
        'categories': [],
        'brands': [],
        'colors': [],
      },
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

  SearchNotifier({
    required ProductService productService,
  })  : _productService = productService,
        super(SearchState.initial()) {
    // Initialize data when created
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    state = state.copyWith(isLoading: true, hasError: false);
    
    try {
      final products = await _productService.getProducts();
      
      final availableFilters = {
        'categories': ProductFilter.getUniqueCategories(products),
        'brands': ProductFilter.getUniqueBrands(products),
        'colors': ProductFilter.getUniqueColors(products),
      };
      
      state = state.copyWith(
        allProducts: products,
        searchResults: products,
        isLoading: false,
        availableFilters: availableFilters,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        hasError: true,
        errorMessage: e.toString(),
      );
    }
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
      filteredProducts = filteredProducts.where((product) {
        return product.name.toLowerCase().contains(query) ||
            product.description.toLowerCase().contains(query) ||
            product.brand.toLowerCase().contains(query) ||
            product.category.toLowerCase().contains(query);
      }).toList();
    }

    // Apply category filter
    if (filter.categoryIds != null && filter.categoryIds!.isNotEmpty) {
      filteredProducts = filteredProducts.where(
        (product) => filter.categoryIds!.contains(product.category)
      ).toList();
    }

    // Apply price filter
    if (filter.priceRange != null) {
      filteredProducts = ProductFilter.filterByPriceRange(
        filteredProducts, 
        filter.priceRange!.start, 
        filter.priceRange!.end
      );
    }

    // Apply rating filter
    if (filter.minRating != null && filter.minRating! > 0) {
      filteredProducts = ProductFilter.filterByRating(filteredProducts, filter.minRating!);
    }

    // Apply in-stock filter
    if (filter.inStockOnly == true) {
      filteredProducts = ProductFilter.filterByAvailability(filteredProducts);
    }

    // Apply on-sale filter
    if (filter.onSaleOnly == true) {
      filteredProducts = ProductFilter.filterByDiscount(filteredProducts);
    }

    // Apply featured filter
    if (filter.featuredOnly == true) {
      filteredProducts = filteredProducts.where((product) => product.isFeatured).toList();
    }

    // Apply sorting
    if (filter.sortBy != null) {
      filteredProducts = ProductFilter.sortProducts(filteredProducts, filter.sortBy!);
    }

    // Update state with filtered products
    state = state.copyWith(searchResults: filteredProducts);
  }

  void setProducts(List<Product> products) {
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
    _loadProducts();
  }
}

final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(
    productService: ProductService(),
  );
});