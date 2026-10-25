import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design/app_design_system.dart';
import '../../services/search_service.dart';
import '../../models/search_filters.dart';
import '../../../products/services/product_service.dart';
import '../../../cart/data/models/cart_item.dart';
import '../../../shell/presentation/screens/tabs_screen.dart';
import '../../../home/presentation/widgets/product_grid.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/sort_bottom_sheet.dart';
import '../../../../shared/services/logger_service.dart';

/// Professional search screen with comprehensive filtering and sorting
class SearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;
  final SearchFilters? initialFilters;

  const SearchScreen({super.key, this.initialQuery, this.initialFilters});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  SearchResult? _currentResult;
  SearchFilters _filters = const SearchFilters();
  SortOption _sortBy = SortOption.relevance;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String _query = '';
  int _currentPage = 1;
  bool _isLoadingBrandCategory = false;
  List<String> _brands = const [];
  List<String> _categoriesForBrand = const [];
  Map<String, List<String>> _brandCategoryMap = const {};
  String? _selectedBrand;
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();

    // Always reset to "all" category when search screen opens
    _selectedBrand = null;
    _selectedCategory = null;
    _filters = const SearchFilters(); // Reset all filters

    // Initialize with provided values
    if (widget.initialQuery != null) {
      _query = widget.initialQuery!;
      _searchController.text = _query;
    }
    if (widget.initialFilters != null) {
      _filters = widget.initialFilters!;
    }

    // Setup scroll listener for pagination
    _scrollController.addListener(_onScroll);

    // Perform initial search if query provided
    if (_query.isNotEmpty) {
      _performSearch();
    }

    _loadBrandCategoryOptions();
  }

  Future<void> _loadBrandCategoryOptions() async {
    setState(() {
      _isLoadingBrandCategory = true;
    });

    try {
      final service = ref.read(productServiceProvider);
      final brands = await service.getMainCategories(useCache: false);
      final map = await service.getBrandCategoryMap(useCache: false);

      if (!mounted) return;

      setState(() {
        _brands = brands;
        _brandCategoryMap = map;
      });

      if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
        await _loadCategoriesForBrand(_selectedBrand!);
      }
    } catch (e) {
      LoggerService.logError(
        'SearchScreen: Failed to load brand/category options',
        error: e,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingBrandCategory = false;
        });
      }
    }
  }

  Future<void> _loadCategoriesForBrand(String brand) async {
    try {
      final categories = _brandCategoryMap[brand] ?? const <String>[];

      if (!mounted) return;

      setState(() {
        _categoriesForBrand = categories;
        if (_selectedCategory != null &&
            !_categoriesForBrand.contains(_selectedCategory)) {
          _selectedCategory = null;
        }
      });
    } catch (e) {
      LoggerService.logError(
        'SearchScreen: Failed to load categories for brand',
        error: e,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _performSearch() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _currentPage = 1;
    });

    try {
      final searchService = ref.read(searchServiceProvider);
      final result = await searchService.searchProducts(
        SearchParams(
          query: _query,
          filters: _filters,
          sortBy: _sortBy,
          page: _currentPage,
          limit: 20,
        ),
      );

      setState(() {
        _currentResult = result;
        _isLoading = false;
      });
    } catch (e) {
      LoggerService.logError('SearchScreen: Search failed', error: e);
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search failed: ${e.toString()}'),
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _currentResult?.hasMore != true) return;

    setState(() {
      _isLoadingMore = true;
      _currentPage++;
    });

    try {
      final searchService = ref.read(searchServiceProvider);
      final result = await searchService.searchProducts(
        SearchParams(
          query: _query,
          filters: _filters,
          sortBy: _sortBy,
          page: _currentPage,
          limit: 20,
        ),
      );

      setState(() {
        _currentResult = SearchResult(
          products: [..._currentResult!.products, ...result.products],
          totalCount: result.totalCount,
          hasMore: result.hasMore,
          currentPage: _currentPage,
          query: _query,
          filters: _filters,
        );
        _isLoadingMore = false;
      });
    } catch (e) {
      LoggerService.logError('SearchScreen: Load more failed', error: e);
      setState(() {
        _isLoadingMore = false;
        _currentPage--; // Revert page increment
      });
    }
  }

  void _onSearchSubmitted(String query) {
    setState(() {
      _query = query;
    });
    _performSearch();
  }

  void _onFiltersChanged(SearchFilters newFilters) {
    setState(() {
      _filters = newFilters;
    });
    _performSearch();
  }

  void _onSortChanged(SortOption sortOption) {
    setState(() {
      _sortBy = sortOption;
    });
    _performSearch();
  }

  // Helper method to convert search result product to CartItem for standardized handling
  CartItem _createCartItemFromProduct(dynamic product) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: 1,
      imageUrl: product.imageUrl,
      description: product.description ?? '',
      category: product.category ?? '',
      color: const <String>[],
      images: product.images ?? [],
      brand: product.brand ?? '',
      countInStock: product.countInStock ?? 0,
      numReviews: product.numReviews ?? 0,
      rating: product.rating ?? 0.0,
      manufacturer: product.manufacturer,
      discount: product.discount ?? 0.0,
      isNew: false,
    );
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 540),
      backgroundColor: Colors.transparent,
      builder:
          (context) => FilterBottomSheet(
            currentFilters: _filters,
            availableBrands: _brands,
            availableCategories:
                _selectedBrand != null
                    ? (_brandCategoryMap[_selectedBrand!] ?? const <String>[])
                    : _brandCategoryMap.values
                        .expand((e) => e)
                        .toSet()
                        .toList(),
            onFiltersApplied: _onFiltersChanged,
          ),
    );
  }

  void _showSort() {
    showModalBottomSheet(
      context: context,
      constraints: const BoxConstraints(maxWidth: 480),
      backgroundColor: Colors.transparent,
      builder:
          (context) => SortBottomSheet(
            currentSort: _sortBy,
            onSortChanged: _onSortChanged,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Search Products', style: AppDesignSystem.titleLarge),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // ── Ethiopian pattern background ──────────────────────────────────
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
              color: Colors.white.withValues(alpha: 0.85),
              colorBlendMode: BlendMode.lighten,
            ),
          ),
          SafeArea(
            child: kIsWeb && MediaQuery.sizeOf(context).width >= 1024
                ? Column(
                    children: [
                      // Top centered search bar
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesignSystem.spaceXL,
                          vertical: AppDesignSystem.spaceMD,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: SearchBarWidget(
                              controller: _searchController,
                              onSubmitted: _onSearchSubmitted,
                              hintText: 'Search for products...',
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left desktop filter panel
                            SizedBox(
                              width: 260,
                              child: SingleChildScrollView(
                                padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildBrandCategorySelectors(),
                                    SizedBox(height: AppDesignSystem.spaceMD),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: _showFilters,
                                            icon: Icon(
                                              Icons.filter_list,
                                              size: AppDesignSystem.iconSizeSM,
                                            ),
                                            label: Text(
                                              _filters.hasActiveFilters
                                                  ? 'Filters (${_filters.activeFilterCount})'
                                                  : 'Filters',
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  _filters.hasActiveFilters
                                                      ? AppDesignSystem.primary
                                                      : AppDesignSystem.onSurfaceVariant,
                                              side: BorderSide(
                                                color:
                                                    _filters.hasActiveFilters
                                                        ? AppDesignSystem.primary
                                                        : AppDesignSystem.outline,
                                              ),
                                              backgroundColor: Colors.white.withValues(alpha: 0.3),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: AppDesignSystem.spaceSM),
                                        OutlinedButton.icon(
                                          onPressed: _showSort,
                                          icon: Icon(Icons.sort, size: AppDesignSystem.iconSizeSM),
                                          label: const Text('Sort'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppDesignSystem.onSurfaceVariant,
                                            side: BorderSide(color: AppDesignSystem.outline),
                                            backgroundColor: Colors.white.withValues(alpha: 0.3),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              color: AppDesignSystem.outline.withValues(alpha: 0.4),
                            ),
                            // Right: search results
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      AppDesignSystem.spaceMD,
                                      AppDesignSystem.spaceSM,
                                      AppDesignSystem.spaceMD,
                                      0,
                                    ),
                                    child: Text(
                                      _currentResult != null
                                          ? '${_currentResult!.totalCount} results'
                                          : _query.isEmpty
                                          ? 'Enter search query'
                                          : 'Search products',
                                      style: AppDesignSystem.bodyMedium.copyWith(
                                        color: AppDesignSystem.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Expanded(child: _buildSearchResults()),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      // Search bar and controls
                      Container(
                        padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                        ),
                        child: Column(
                          children: [
                            // Search input
                            SearchBarWidget(
                              controller: _searchController,
                              onSubmitted: _onSearchSubmitted,
                              hintText: 'Search for products...',
                            ),

                            SizedBox(height: AppDesignSystem.spaceSM),

                            _buildBrandCategorySelectors(),

                            SizedBox(height: AppDesignSystem.spaceSM),

                            // Filter and sort controls
                            Row(
                              children: [
                                // Results count
                                Expanded(
                                  child: Text(
                                    _currentResult != null
                                        ? '${_currentResult!.totalCount} results'
                                        : _query.isEmpty
                                        ? 'Enter search query'
                                        : 'Search products',
                                    style: AppDesignSystem.bodyMedium.copyWith(
                                      color: AppDesignSystem.onSurfaceVariant,
                                    ),
                                  ),
                                ),

                                // Filter button
                                OutlinedButton.icon(
                                  onPressed: _showFilters,
                                  icon: Icon(
                                    Icons.filter_list,
                                    size: AppDesignSystem.iconSizeSM,
                                  ),
                                  label: Text(
                                    _filters.hasActiveFilters
                                        ? 'Filters (${_filters.activeFilterCount})'
                                        : 'Filters',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor:
                                        _filters.hasActiveFilters
                                            ? AppDesignSystem.primary
                                            : AppDesignSystem.onSurfaceVariant,
                                    side: BorderSide(
                                      color:
                                          _filters.hasActiveFilters
                                              ? AppDesignSystem.primary
                                              : AppDesignSystem.outline,
                                    ),
                                    backgroundColor: Colors.white.withValues(alpha: 0.3),
                                  ),
                                ),

                                SizedBox(width: AppDesignSystem.spaceSM),

                                // Sort button
                                OutlinedButton.icon(
                                  onPressed: _showSort,
                                  icon: Icon(Icons.sort, size: AppDesignSystem.iconSizeSM),
                                  label: const Text('Sort'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppDesignSystem.onSurfaceVariant,
                                    side: BorderSide(color: AppDesignSystem.outline),
                                    backgroundColor: Colors.white.withValues(alpha: 0.3),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Search results
                      Expanded(child: _buildSearchResults()),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppDesignSystem.primary),
            SizedBox(height: AppDesignSystem.spaceMD),
            Text(
              'Searching products...',
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (_currentResult == null && _query.isEmpty) {
      return _buildEmptyState(
        icon: Icons.menu_book_outlined,
        title: 'Browse Catalog Or Search',
        message:
            'Use the Shop tab to browse the full category tree, or enter a search term here.',
        showBrowseCatalogAction: true,
      );
    }

    if (_currentResult?.products.isEmpty == true) {
      return _buildEmptyState(
        icon: Icons.search_off,
        title: 'No Results Found',
        message: 'Try adjusting your search terms or filters',
        showClearFilters: _filters.hasActiveFilters,
      );
    }

    return Padding(
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      child: ProductGrid(
        products: _currentResult!.products,
        isLoading: false,
        createCartItemCallback: _createCartItemFromProduct,
        heroTagPrefix: 'search',
      ),
    );
  }

  Widget _buildBrandCategorySelectors() {
    if (_isLoadingBrandCategory) {
      return const LinearProgressIndicator(minHeight: 2);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_brands.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children:
                  _brands.map((brand) {
                    final selected = _selectedBrand == brand;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(brand),
                        selected: selected,
                        onSelected: (value) async {
                          setState(() {
                            _selectedBrand = value ? brand : null;
                            _selectedCategory = null;
                            _categoriesForBrand = const [];
                            _filters = _filters.copyWith(
                              brands: value ? [brand] : const [],
                              categories: const [],
                            );
                          });

                          if (value) {
                            await _loadCategoriesForBrand(brand);
                          }
                          _performSearch();
                        },
                      ),
                    );
                  }).toList(),
            ),
          ),
        if (_selectedBrand != null && _categoriesForBrand.isNotEmpty) ...[
          SizedBox(height: AppDesignSystem.spaceSM),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children:
                  _categoriesForBrand.map((category) {
                    final selected = _selectedCategory == category;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: selected,
                        onSelected: (value) {
                          setState(() {
                            _selectedCategory = value ? category : null;
                            _filters = _filters.copyWith(
                              categories: value ? [category] : const [],
                            );
                          });
                          _performSearch();
                        },
                      ),
                    );
                  }).toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    bool showClearFilters = false,
    bool showBrowseCatalogAction = false,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: AppDesignSystem.iconSizeLG * 2,
              color: AppDesignSystem.onSurfaceVariant,
            ),
            SizedBox(height: AppDesignSystem.spaceLG),
            Text(
              title,
              style: AppDesignSystem.headlineSmall,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
            Text(
              message,
              style: AppDesignSystem.bodyMedium.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (showClearFilters) ...[
              SizedBox(height: AppDesignSystem.spaceLG),
              FilledButton(
                onPressed: () {
                  setState(() {
                    _filters = const SearchFilters();
                  });
                  _performSearch();
                },
                child: const Text('Clear Filters'),
              ),
            ],
            if (showBrowseCatalogAction) ...[
              SizedBox(height: AppDesignSystem.spaceMD),
              OutlinedButton.icon(
                onPressed: () {
                  TabsScreen.navigateToTab(context, 1);
                  Navigator.of(context).maybePop();
                },
                icon: const Icon(Icons.storefront_outlined),
                label: const Text('Browse Shop Catalog'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
