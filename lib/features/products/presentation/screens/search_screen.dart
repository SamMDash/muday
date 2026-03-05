import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/search_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/core/utils/logger.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/shared/services/navigation_service.dart';
// ...existing code...

class SearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;

  const SearchScreen({this.initialQuery, super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ProductService _productService = ProductService();
  List<String> _searchSuggestions = [];
  bool _isLoadingSuggestions = false;
  Timer? _debounceTimer;

  // Tab controller for category tabs - will be initialized dynamically
  TabController? _tabController;
  List<String> _brandNames = [];

  // Mock data for hot searches and trending
  final List<String> _hotSearches = [
    'Graduation',
    'Resort',
    '2 Piece Set',
    'Business Casual',
    'Summer Dress',
    'Wedding Guest Dress',
    'Formal Dress',
    'Skirt Sets',
    'One Piece Swimsuit',
  ];

  // Mock data for top searches and trending items
  final List<Map<String, dynamic>> _topSearches = [
    {'rank': 1, 'title': 'Graduation', 'image': 'images/graduation.jpg'},
    {'rank': 2, 'title': 'Spring Dresses', 'image': 'images/spring-dress.jpg'},
    {'rank': 3, 'title': '2 piece set', 'image': 'images/two-piece.jpg'},
    {'rank': 4, 'title': 'Swimwear', 'image': 'images/swimwear.jpg'},
  ];

  final List<Map<String, dynamic>> _trendingItems = [
    {'rank': 1, 'title': 'Resort', 'image': 'images/resort.jpg'},
    {'rank': 2, 'title': 'Florals', 'image': 'images/florals.jpg'},
    {'rank': 3, 'title': 'Linen', 'image': 'images/linen.jpg'},
    {'rank': 4, 'title': 'Crochet', 'image': 'images/crochet.jpg'},
  ];
  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery ?? '';

    // Initialize tab controller dynamically after getting brands
    _initializeTabController();

    // Add listener to search field to update query in provider
    // Remove unnecessary setState - use ValueListenableBuilder in UI instead
    _searchController.addListener(_onSearchChanged);

    // Load initial products
    _loadProducts(); // Set up focus listener for additional suggestions when focused
    _searchFocusNode.addListener(() {
      if (_searchFocusNode.hasFocus && _searchController.text.isNotEmpty) {
        _fetchSearchSuggestions(_searchController.text);
      }
    });

    // Always auto-focus when page opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusNode.requestFocus();
    });
  }

  Future<void> _initializeTabController() async {
    try {
      final brands = await NavigationService.getAllPrimaryCategories();
      setState(() {
        _brandNames = brands;
        _tabController = TabController(length: brands.length, vsync: this);
      });
    } catch (e) {
      // Fallback to default brands if server fails
      setState(() {
        _brandNames = ['HABESHA KEMIS', 'CHIFFON', 'LEATHER', 'JEWELLERY'];
        _tabController = TabController(length: 4, vsync: this);
      });
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _tabController?.dispose();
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

    // Cancel previous debounce timer
    _debounceTimer?.cancel();

    if (query.isNotEmpty) {
      // Debounce search query updates - wait 300ms before processing
      _debounceTimer = Timer(const Duration(milliseconds: 300), () {
        ref.read(searchProvider.notifier).updateQuery(query);
        _fetchSearchSuggestions(query);
      });
    } else {
      // Clear search query immediately if field is empty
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

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchProvider);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Custom app bar with search
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey[200]!, width: 1),
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  children: [
                    // Search bar
                    Row(
                      children: [
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(25),
                              color: Colors.grey[100],
                            ),
                            child: TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.black87,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Type to search...',
                                hintStyle: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                ),
                                prefixIcon: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(
                                    Icons.search_rounded,
                                    color: Colors.grey[600],
                                    size: 24,
                                  ),
                                ),
                                suffixIcon:
                                    _searchController.text.isNotEmpty
                                        ? AnimatedScale(
                                          scale: 1.0,
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          child: IconButton(
                                            onPressed: () {
                                              _searchController.clear();
                                              _searchSuggestions.clear();
                                              setState(() {});
                                            },
                                            icon: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: Colors.grey[300],
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.clear_rounded,
                                                color: Colors.grey[700],
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        )
                                        : null,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 20,
                                ),
                              ),
                              onSubmitted: _onSearchSubmitted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          child: TextButton(
                            onPressed: () {
                              // Function as a back button - goes to previous screen
                              Navigator.pop(context);
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              backgroundColor: Colors.transparent,
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.black87,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ), // Tab bar (show both when searching and not searching)
                    const SizedBox(height: 16),
                    if (_tabController != null)
                      TabBar(
                        controller: _tabController!,
                        tabs:
                            _brandNames
                                .map((brand) => Tab(text: brand.toUpperCase()))
                                .toList(),
                        labelColor: Colors.black87,
                        unselectedLabelColor: Colors.grey[600],
                        indicatorColor: Colors.black87,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ), // Content area
          Expanded(
            child:
                _searchController.text.isNotEmpty &&
                        _searchSuggestions.isNotEmpty
                    ? _buildSuggestionsList()
                    : _searchController.text.isNotEmpty
                    ? _buildSearchResultsWithTabs(searchState)
                    : _tabController == null
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                      controller: _tabController!,
                      children:
                          _brandNames
                              .map((brand) => _buildBrandTab(brand))
                              .toList(),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionsList() {
    return _isLoadingSuggestions
        ? Center(
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: Colors.black87,
          ),
        )
        : Container(
          color: Colors.white,
          child: ListView.builder(
            itemCount: _searchSuggestions.length,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            itemBuilder: (context, index) {
              final suggestion = _searchSuggestions[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!, width: 1),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.search_rounded,
                      color: Colors.grey[600],
                      size: 20,
                    ),
                  ),
                  title: Text(
                    suggestion,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: Icon(
                    Icons.arrow_outward_rounded,
                    color: Colors.grey[400],
                    size: 18,
                  ),
                  onTap: () => _onSuggestionTapped(suggestion),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
          ),
        );
  }

  Widget _buildSearchResultsWithTabs(SearchState searchState) {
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
    // Show search results organized by tabs with brand/category filtering
    if (_tabController == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return TabBarView(
      controller: _tabController!,
      children:
          _brandNames
              .map(
                (brand) =>
                    _buildSearchResultsForTab(searchState, brand.toUpperCase()),
              )
              .toList(),
    );
  }

  Widget _buildSearchResultsForTab(SearchState searchState, String tabName) {
    return FutureBuilder<List<Product>>(
      future: _filterProductsForTab(searchState.searchResults, tabName),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          // On error, show all products for this tab without filtering
          return _buildProductGrid(searchState.searchResults);
        }
        final filteredProducts = snapshot.data ?? [];

        return _buildTabContent(filteredProducts, tabName);
      },
    );
  }

  Widget _buildTabContent(List<Product> filteredProducts, String tabName) {
    if (filteredProducts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No ${tabName.toLowerCase()} products found',
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Try different search terms',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Search categories section (like in the image)
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.grey[50],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Categories',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 12),
              _buildCategoryChips(filteredProducts, tabName),
            ],
          ),
        ),

        // Popular searches section
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Popular',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 12),
              _buildPopularSearches(tabName),
            ],
          ),
        ),

        // Pages section (like in the screenshot)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pages',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 12),
              _buildPagesSection(tabName),
            ],
          ),
        ),
        // Products section header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Row(
            children: [
              Text(
                'Products',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              const Spacer(),
              Text(
                '${filteredProducts.length} items',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
        ),

        // Product list (like in the image)
        Expanded(
          child:
              filteredProducts.isEmpty
                  ? _buildExampleProducts(tabName)
                  : _buildProductGrid(filteredProducts),
        ),
      ],
    );
  }

  Widget _buildCategoryChips(List<Product> products, String tabName) {
    // Get unique categories from filtered products
    Set<String> categories = products.map((p) => p.category).toSet();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children:
          categories.map((category) {
            return GestureDetector(
              onTap: () => _performSearch(category),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Text(
                  category,
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
              ),
            );
          }).toList(),
    );
  }

  Widget _buildPopularSearches(String tabName) {
    List<String> popularSearches = _getPopularSearchesForTab(tabName);

    return Column(
      children:
          popularSearches.map((search) {
            int count = _getSearchCount(search, tabName);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(Icons.search, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _performSearch(search),
                      child: Text(
                        search,
                        style: TextStyle(fontSize: 14, color: Colors.grey[800]),
                      ),
                    ),
                  ),
                  Text(
                    count.toString(),
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }).toList(),
    );
  }

  Widget _buildPagesSection(String tabName) {
    List<Map<String, String>> pages = _getPagesForTab(tabName);

    return Column(
      children:
          pages.map((page) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _performSearch(page['title']!),
                      child: Text(
                        page['title']!,
                        style: TextStyle(fontSize: 14, color: Colors.grey[800]),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
    );
  }

  Future<List<Product>> _filterProductsForTab(
    List<Product> products,
    String tabName,
  ) async {
    try {
      // Get categories from server for the specified brand/tab
      final categories = await NavigationService.getSecondaryCategories(
        tabName.toLowerCase(),
      );

      // Extract category names and keywords from server data
      List<String> categoryKeywords = [];
      List<String> brandKeywords = [];

      for (var category in categories) {
        categoryKeywords.add(category.name.toLowerCase());
        categoryKeywords.addAll(category.tags.map((tag) => tag.toLowerCase()));

        // Extract brand information if available
        if (category.brand != null) {
          brandKeywords.add(category.brand!.toLowerCase());
        }

        // Add subcategory names
        for (var subcategory in category.subcategories) {
          categoryKeywords.add(subcategory.name.toLowerCase());
          categoryKeywords.addAll(
            subcategory.tags.map((tag) => tag.toLowerCase()),
          );
        }
      }

      // Fallback to hardcoded mappings if server data is unavailable
      if (categoryKeywords.isEmpty) {
        Map<String, List<String>> fallbackCategories = {
          'HABESHA KEMIS': [
            'dresses',
            'tops',
            'bottoms',
            'jeans',
            'skirts',
            'blouses',
            'habesha',
            'kemis',
          ],
          'CHIFFON': [
            'shirts',
            'pants',
            'jeans',
            'suits',
            'jackets',
            'chiffon',
          ],
          'LEATHER': ['leather', 'children', 'boys', 'girls', 'baby'],
          'JEWELLERY': [
            'makeup',
            'skincare',
            'fragrance',
            'cosmetics',
            'jewellery',
            'jewelry',
          ],
        };
        categoryKeywords = fallbackCategories[tabName] ?? [];
      }

      if (brandKeywords.isEmpty) {
        Map<String, List<String>> fallbackBrands = {
          'HABESHA KEMIS': [
            'habesha',
            'kemis',
            'traditional',
            'ethiopian',
            'cultural',
          ],
          'CHIFFON': ['chiffon', 'fabric', 'lightweight', 'flowing'],
          'LEATHER': ['leather', 'durable', 'classic', 'genuine'],
          'JEWELLERY': [
            'jewellery',
            'jewelry',
            'accessories',
            'precious',
            'gems',
          ],
        };
        brandKeywords = fallbackBrands[tabName] ?? [];
      }

      return products.where((product) {
        // Check if product brand matches the tab
        bool brandMatch = brandKeywords.any(
          (brand) => product.brand.toLowerCase().contains(brand.toLowerCase()),
        );

        // Check if product category matches the tab
        bool categoryMatch = categoryKeywords.any(
          (category) =>
              product.category.toLowerCase().contains(category.toLowerCase()),
        );

        return brandMatch || categoryMatch;
      }).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Error filtering products for tab $tabName', e, stackTrace);
      // Return all products on error to avoid empty results
      return products;
    }
  }

  List<String> _getPopularSearchesForTab(String tabName) {
    Map<String, List<String>> popularSearches = {
      'HABESHA KEMIS': [
        'jeans',
        'black jeans',
        'tall jeans',
        'cargo jeans',
        'high waisted jeans',
      ],
      'CHIFFON': [
        'jeans',
        'mens jeans',
        'slim jeans',
        'straight jeans',
        'denim',
      ],
      'LEATHER': ['kids jeans', 'boys jeans', 'girls jeans', 'denim shorts'],
      'JEWELLERY': [
        'lipstick',
        'foundation',
        'mascara',
        'skincare',
        'fragrance',
      ],
    };

    return popularSearches[tabName] ?? [];
  }

  int _getSearchCount(String search, String tabName) {
    // Mock search counts based on the image - these would normally come from analytics
    Map<String, Map<String, int>> searchCounts = {
      'HABESHA KEMIS': {
        'jeans': 7703,
        'black jeans': 2838,
        'tall jeans': 354,
        'cargo jeans': 286,
        'high waisted jeans': 1489,
      },
      'CHIFFON': {
        'jeans': 5432,
        'mens jeans': 3421,
        'slim jeans': 2107,
        'straight jeans': 1876,
        'denim': 987,
      },
      'LEATHER': {
        'kids jeans': 1234,
        'boys jeans': 876,
        'girls jeans': 654,
        'denim shorts': 432,
      },
      'JEWELLERY': {
        'lipstick': 2345,
        'foundation': 1876,
        'mascara': 1543,
        'skincare': 2187,
        'fragrance': 987,
      },
    };

    return searchCounts[tabName]?[search] ?? 0;
  }

  List<Map<String, String>> _getPagesForTab(String tabName) {
    Map<String, List<Map<String, String>>> pages = {
      'HABESHA KEMIS': [
        {'title': 'Curve Jeans Fit Guide'},
        {'title': 'Mens Jeans Fit Guide'},
        {'title': 'Womens Jeans Fit Guide'},
      ],
      'CHIFFON': [
        {'title': 'Mens Jeans Fit Guide'},
        {'title': 'Size Guide'},
        {'title': 'Style Tips'},
      ],
      'LEATHER': [
        {'title': 'Kids Size Guide'},
        {'title': 'Boys Fit Guide'},
        {'title': 'Girls Fit Guide'},
      ],
      'JEWELLERY': [
        {'title': 'Beauty Tips'},
        {'title': 'Skincare Guide'},
        {'title': 'Makeup Tutorials'},
      ],
    };
    return pages[tabName] ?? [];
  }

  Widget _buildExampleProducts(String tabName) {
    List<Map<String, dynamic>> exampleProducts = _getExampleProductsForTab(
      tabName,
    );

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: exampleProducts.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final product = exampleProducts[index];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Product image
              Container(
                width: 80,
                height: 80,
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child:
                      product['image'] != null
                          ? Image.network(
                            product['image'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey[200],
                                child: Icon(
                                  Icons.image,
                                  color: Colors.grey[400],
                                  size: 32,
                                ),
                              );
                            },
                          )
                          : Icon(
                            Icons.image,
                            color: Colors.grey[400],
                            size: 32,
                          ),
                ),
              ),

              // Product details
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product['title'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      if (product['subtitle'] != null)
                        Text(
                          product['subtitle'],
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Map<String, dynamic>> _getExampleProductsForTab(String tabName) {
    Map<String, List<Map<String, dynamic>>> examples = {
      'HABESHA KEMIS': [
        {
          'title':
              'Only One Non Stretch Ripped Straight Leg Jean - Medium Wash',
          'subtitle': null,
          'image': null,
        },
        {
          'title': 'Enough Said High Stretch Skinny Jean - Medium Wash',
          'subtitle': null,
          'image': null,
        },
        {
          'title': "Can't Deny You Sculpting Skinny Jeans - Dark Wash",
          'subtitle': null,
          'image': null,
        },
        {
          'title': "Can't Miss Cropped Stretch Straight Leg Jeans - Medium",
          'subtitle': null,
          'image': null,
        },
        {
          'title': 'Playing Games Ripped Straight Leg Jeans - Medium Wash',
          'subtitle': null,
          'image': null,
        },
      ],
      'CHIFFON': [
        {
          'title': 'Classic Straight Leg Jeans - Dark Wash',
          'subtitle': null,
          'image': null,
        },
        {
          'title': 'Slim Fit Stretch Jeans - Medium Wash',
          'subtitle': null,
          'image': null,
        },
        {
          'title': 'Relaxed Fit Carpenter Jeans - Light Wash',
          'subtitle': null,
          'image': null,
        },
      ],
      'LEATHER': [
        {
          'title': 'Kids Stretch Skinny Jeans - Medium Wash',
          'subtitle': null,
          'image': null,
        },
        {
          'title': 'Boys Regular Fit Jeans - Dark Wash',
          'subtitle': null,
          'image': null,
        },
      ],
      'JEWELLERY': [
        {
          'title': 'Matte Liquid Lipstick - Ruby Red',
          'subtitle': null,
          'image': null,
        },
        {
          'title': 'Full Coverage Foundation - Natural',
          'subtitle': null,
          'image': null,
        },
      ],
    };

    return examples[tabName] ?? [];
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
          color: product.colors,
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
                builder:
                    (context) => ProductDetailScreen(productId: product.id),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBrandTab(String brandName) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hot Searches Section
          Row(
            children: [
              Icon(Icons.local_fire_department, color: Colors.red, size: 20),
              SizedBox(width: 8),
              Text(
                'Hot Searches',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                _hotSearches.map((search) {
                  return GestureDetector(
                    onTap: () => _performSearch(search),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Text(
                        search,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),

          const SizedBox(height: 32),

          // Top Searches and Trending Section
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Top Searches',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._topSearches.map((item) => _buildRankedItem(item)),
                  ],
                ),
              ),

              const SizedBox(width: 32),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Trending',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._trendingItems.map((item) => _buildRankedItem(item)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRankedItem(Map<String, dynamic> item) {
    return GestureDetector(
      onTap: () => _performSearch(item['title']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Rank number
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${item['rank']}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Product image placeholder
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.image, color: Colors.grey, size: 20),
            ),

            const SizedBox(width: 12),

            // Title
            Expanded(
              child: Text(
                item['title'],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _performSearch(String query) {
    _searchController.text = query;
    _onSearchSubmitted(query);
  }
}
