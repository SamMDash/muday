import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design/app_design_system.dart';
import '../../services/search_service.dart';
import '../../models/search_filters.dart';
import '../../../products/data/models/product.dart';
import '../../../products/presentation/widgets/product_card.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/sort_bottom_sheet.dart';
import '../../../cart/data/models/cart_item.dart';
import '../../../../shared/services/logger_service.dart';

/// Professional search screen with comprehensive filtering and sorting
class SearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;
  final SearchFilters? initialFilters;

  const SearchScreen({
    super.key,
    this.initialQuery,
    this.initialFilters,
  });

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

  @override
  void initState() {
    super.initState();
    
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
        query: _query,
        filters: _filters,
        sortBy: _sortBy,
        page: _currentPage,
        limit: 20,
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
        query: _query,
        filters: _filters,
        sortBy: _sortBy,
        page: _currentPage,
        limit: 20,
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

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FilterBottomSheet(
        currentFilters: _filters,
        onFiltersApplied: _onFiltersChanged,
      ),
    );
  }

  void _showSort() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SortBottomSheet(
        currentSort: _sortBy,
        onSortChanged: _onSortChanged,
      ),
    );
  }

  CartItem _createCartItem(Product product) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: 1,
      imageUrl: product.imageUrl,
      description: product.description,
      category: product.category,
      color: product.colors,
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      material: product.material,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: AppDesignSystem.surface,
        elevation: 0,
        title: Text(
          'Search Products',
          style: AppDesignSystem.titleLarge,
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search bar and controls
          Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceMD),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.shadow.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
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
                
                // Filter and sort controls
                Row(
                  children: [
                    // Results count
                    Expanded(
                      child: Text(
                        _currentResult != null
                            ? '${_currentResult!.totalCount} results'
                            : _query.isEmpty ? 'Enter search query' : 'Search products',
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
                        foregroundColor: _filters.hasActiveFilters
                            ? AppDesignSystem.primary
                            : AppDesignSystem.onSurfaceVariant,
                        side: BorderSide(
                          color: _filters.hasActiveFilters
                              ? AppDesignSystem.primary
                              : AppDesignSystem.outline,
                        ),
                      ),
                    ),
                    
                    SizedBox(width: AppDesignSystem.spaceSM),
                    
                    // Sort button
                    OutlinedButton.icon(
                      onPressed: _showSort,
                      icon: Icon(
                        Icons.sort,
                        size: AppDesignSystem.iconSizeSM,
                      ),
                      label: const Text('Sort'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppDesignSystem.onSurfaceVariant,
                        side: BorderSide(color: AppDesignSystem.outline),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Search results
          Expanded(
            child: _buildSearchResults(),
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
            CircularProgressIndicator(
              color: AppDesignSystem.primary,
            ),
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
        icon: Icons.search,
        title: 'Search Products',
        message: 'Enter a search term to find products',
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

    return GridView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppDesignSystem.spaceMD,
        mainAxisSpacing: AppDesignSystem.spaceMD,
        childAspectRatio: 0.75,
      ),
      itemCount: _currentResult!.products.length + (_isLoadingMore ? 2 : 0),
      itemBuilder: (context, index) {
        if (index >= _currentResult!.products.length) {
          // Loading indicator for pagination
          return Center(
            child: CircularProgressIndicator(
              color: AppDesignSystem.primary,
              strokeWidth: 2,
            ),
          );
        }

        final product = _currentResult!.products[index];
        return ProductCard(
          id: product.id,
          name: product.name,
          description: product.description,
          price: product.price,
          imageUrl: product.imageUrl,
          category: product.category,
          color: product.colors,
          images: product.images,
          brand: product.brand,
          countInStock: product.countInStock,
          rating: product.rating,
          numReviews: product.numReviews,
          material: product.material,
          discount: product.discount,
          onPress: () {
            // Navigate to product detail
            // TODO: Implement navigation to product detail screen
          },
        );
      },
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    bool showClearFilters = false,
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
          ],
        ),
      ),
    );
  }
}