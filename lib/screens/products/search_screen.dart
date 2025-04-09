import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/constants/app_sizes.dart';
import 'package:zemen/models/product.dart';
import 'package:zemen/providers/search_provider.dart';
import 'package:zemen/services/products/product_service.dart';
import 'package:zemen/utils/logger.dart';
import 'package:zemen/utils/product_filter.dart';
import 'package:zemen/widgets/filters/filter_bottom_sheet.dart';
import 'package:zemen/widgets/filters/sort_options_widget.dart';
import 'package:zemen/widgets/filters/toggle_filter_widget.dart';
import 'package:zemen/widgets/header_widget.dart';
import 'package:zemen/widgets/product_card.dart';
import 'package:zemen/screens/shared/product_detail_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;

  const SearchScreen({
    this.initialQuery,
    super.key,
  });

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ProductService _productService = ProductService();
  bool _isSearchFocused = false;
  List<String> _searchSuggestions = [];
  bool _isLoadingSuggestions = false;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery ?? '';

    // Add listener to search field to update query in provider
    _searchController.addListener(_onSearchChanged);

    // Load initial products
    _loadProducts();

    // Set up focus listener
    _searchFocusNode.addListener(() {
      setState(() {
        _isSearchFocused = _searchFocusNode.hasFocus;
      });

      if (_searchFocusNode.hasFocus && _searchController.text.isNotEmpty) {
        _fetchSearchSuggestions(_searchController.text);
      }
    });
    
    // Auto focus the search field when screen is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await _productService.getProducts();
      ref.read(searchProvider.notifier).setProducts(products);
      
      // If initial query was provided, perform search
      if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
        ref.read(searchProvider.notifier).updateQuery(widget.initialQuery!);
      }
    } catch (e) {
      AppLogger.error('Error loading products', e);
      // Show error to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load products: ${e.toString()}')),
        );
      }
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text;
    
    if (query.isNotEmpty) {
      ref.read(searchProvider.notifier).updateQuery(query);
      
      // Only fetch suggestions if focused
      if (_searchFocusNode.hasFocus) {
        _fetchSearchSuggestions(query);
      }
    } else {
      // Clear search query if field is empty
      ref.read(searchProvider.notifier).updateQuery('');
      setState(() {
        _searchSuggestions = [];
      });
    }
  }

  Future<void> _fetchSearchSuggestions(String query) async {
    if (query.isEmpty) return;
    
    // Don't fetch for very short queries
    if (query.length < 2) {
      setState(() {
        _searchSuggestions = [];
      });
      return;
    }

    setState(() {
      _isLoadingSuggestions = true;
    });

    try {
      final suggestions = await _productService.getSearchSuggestions(query);
      if (mounted) {
        setState(() {
          _searchSuggestions = suggestions;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      AppLogger.error('Error fetching search suggestions', e);
      if (mounted) {
        setState(() {
          _isLoadingSuggestions = false;
        });
      }
    }
  }

  void _onSearchSubmitted(String query) {
    if (query.isEmpty) return;

    // Remove focus from search field
    _searchFocusNode.unfocus();
    
    // Update search query in provider
    final searchNotifier = ref.read(searchProvider.notifier);
    searchNotifier.updateQuery(query);
  }

  void _onSuggestionTapped(String suggestion) {
    _searchController.text = suggestion;
    _onSearchSubmitted(suggestion);
  }

  void _openFilterBottomSheet() {
    showFilterBottomSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searchState = ref.watch(searchProvider);
    
    // Define quick filter options
    final List<ToggleFilterOption> quickFilterOptions = [
      const ToggleFilterOption(
        id: 'inStockOnly',
        label: 'In Stock',
        icon: Icons.inventory_2,
        description: 'Show only items that are currently in stock',
      ),
      const ToggleFilterOption(
        id: 'onSaleOnly',
        label: 'On Sale',
        icon: Icons.local_offer,
        description: 'Show only items with active discounts',
      ),
      const ToggleFilterOption(
        id: 'featuredOnly',
        label: 'Featured',
        icon: Icons.star,
        description: 'Show only featured products',
      ),
    ];

    final Map<String, bool> currentToggleValues = {
      'inStockOnly': searchState.activeFilters.inStockOnly ?? false,
      'onSaleOnly': searchState.activeFilters.onSaleOnly ?? false,
      'featuredOnly': searchState.activeFilters.featuredOnly ?? false,
    };

    // Build search results or suggestions UI
    Widget buildSearchContent() {
      if (_isSearchFocused && _searchController.text.isNotEmpty) {
        // Show suggestions when focused with input
        return _buildSuggestionsList();
      } else {
        // Show product search results
        return _buildSearchResults(searchState);
      }
    }
    
    return Scaffold(
      body: Column(
        children: [
          // Custom header with search field
          HeaderWidget(
            onSearchFocus: (isFocused) {
              setState(() {
                _isSearchFocused = isFocused;
              });
            },
          ),
          
          // Main content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Enhanced Search Field
                Padding(
                  padding: AppSizes.padding16.copyWith(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          decoration: InputDecoration(
                            hintText: 'Search products...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                              horizontal: 16,
                            ),
                            filled: true,
                            fillColor: theme.colorScheme.surfaceContainerHighest.withAlpha((0.3 * 255).round()),
                          ),
                          onSubmitted: _onSearchSubmitted,
                        ),
                      ),
                      AppSizes.gapW8,
                      InkWell(
                        onTap: _openFilterBottomSheet,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Badge(
                            isLabelVisible: _getActiveFilterCount(searchState) > 0,
                            label: Text(_getActiveFilterCount(searchState).toString()),
                            child: const Icon(Icons.tune),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Quick Filters - Horizontal scrolling chips
                if (!_isSearchFocused)
                  Padding(
                    padding: AppSizes.paddingH16,
                    child: QuickFilterChips(
                      options: quickFilterOptions,
                      currentValues: currentToggleValues,
                      onToggleChanged: (optionId, isActive) {
                        final searchNotifier = ref.read(searchProvider.notifier);
                        ProductFilter updatedFilter;
                        
                        switch (optionId) {
                          case 'inStockOnly':
                            updatedFilter = searchState.activeFilters.copyWith(
                              inStockOnly: isActive,
                            );
                            break;
                          case 'onSaleOnly':
                            updatedFilter = searchState.activeFilters.copyWith(
                              onSaleOnly: isActive,
                            );
                            break;
                          case 'featuredOnly':
                            updatedFilter = searchState.activeFilters.copyWith(
                              featuredOnly: isActive,
                            );
                            break;
                          default:
                            return;
                        }
                        
                        searchNotifier.updateFilters(updatedFilter);
                      },
                    ),
                  ),
                
                AppSizes.gapH8,
                
                // Sort and Active Filter Count
                if (!_isSearchFocused && searchState.searchResults.isNotEmpty)
                  Padding(
                    padding: AppSizes.paddingH16.copyWith(bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${searchState.searchResults.length} Products',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SortOptionsWidget(
                          showAsPopup: true,
                          onSortOptionSelected: (sortOption) {
                            final searchNotifier = ref.read(searchProvider.notifier);
                            final updatedFilter = searchState.activeFilters.copyWith(
                              sortBy: sortOption,
                            );
                            searchNotifier.updateFilters(updatedFilter);
                          },
                        ),
                      ],
                    ),
                  ),
                
                // Main content - Either product grid or suggestions
                Expanded(
                  child: buildSearchContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSuggestionsList() {
    return _isLoadingSuggestions
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: _searchSuggestions.length,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemBuilder: (context, index) {
              final suggestion = _searchSuggestions[index];
              return ListTile(
                leading: const Icon(Icons.search),
                title: Text(suggestion),
                onTap: () => _onSuggestionTapped(suggestion),
              );
            },
          );
  }

  Widget _buildSearchResults(SearchState searchState) {
    if (searchState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    
    if (searchState.hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              searchState.errorMessage ?? 'An error occurred',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadProducts,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    // When no query is entered, show search prompt instead of all products
    if (searchState.query.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 72, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'Search for products',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Type in the search bar to find products',
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    
    // When query is entered but no results found
    if (searchState.searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No products found',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Try different search terms or filters',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }
    
    // Otherwise, show grid of products
    return _buildProductGrid(searchState.searchResults);
  }

  Widget _buildProductGrid(List<Product> products) {
    final isSmallScreen = MediaQuery.of(context).size.width < 768;
    final crossAxisCount = isSmallScreen ? 2 : 3;
    
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: 0.65,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductCard(
          id: product.id,
          name: product.name,
          description: product.description,
          price: product.price,
          category: product.category,
          color: product.color,
          images: product.images,
          brand: product.brand,
          countInStock: product.countInStock,
          rating: product.rating,
          numReviews: product.numReviews,
          material: product.material,
          discount: product.discount,
          imageUrl: product.imageUrl,
          onPress: () {
            // Navigate to product details using MaterialPageRoute like in the home screen
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProductDetailScreen(productId: product.id),
              ),
            );
          },
        );
      },
    );
  }

  int _getActiveFilterCount(SearchState state) {
    int count = 0;
    
    // Count category filters
    if (state.activeFilters.categoryIds != null && 
        state.activeFilters.categoryIds!.isNotEmpty) {
      count += state.activeFilters.categoryIds!.length;
    }
    
    // Count price filter if not at default range
    if (state.allProducts.isNotEmpty && state.activeFilters.priceRange != null) {
      final defaultPriceRange = ProductFilter.getPriceRange(state.allProducts);
      if (state.activeFilters.priceRange!.start > defaultPriceRange['min']! ||
          state.activeFilters.priceRange!.end < defaultPriceRange['max']!) {
        count += 1;
      }
    }
    
    // Count rating filter
    if (state.activeFilters.minRating != null && state.activeFilters.minRating! > 0) {
      count += 1;
    }
    
    // Count toggle filters
    if (state.activeFilters.inStockOnly == true) count += 1;
    if (state.activeFilters.onSaleOnly == true) count += 1;
    if (state.activeFilters.featuredOnly == true) count += 1;
    
    return count;
  }
}