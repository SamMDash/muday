import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/search_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/core/utils/logger.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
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

  static const List<String> _preferredTabsOrder = [
    'HABESHA KEMIS',
    'CHIFFON',
    'LEATHER',
    'JEWELLERY',
    'OTHERS',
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
    final selectedPrimaryCategory = ref.read(selectedPrimaryCategoryProvider);
    final previousIndex = _tabController?.index ?? 0;

    try {
      final rawCategories = await _productService.getCategories();
      final brands = _buildTabsFromServerCategories(rawCategories);

      setState(() {
        _brandNames = brands;

        final selectedIndex = _brandNames.indexWhere(
          (name) => name.toLowerCase() == selectedPrimaryCategory.toLowerCase(),
        );

        _tabController?.removeListener(_onTabChanged);
        _tabController?.dispose();
        _tabController = TabController(
          length: brands.length,
          vsync: this,
          initialIndex:
              selectedIndex >= 0
                  ? selectedIndex
                  : (previousIndex < brands.length ? previousIndex : 0),
        );

        _tabController!.addListener(_onTabChanged);
      });
    } catch (e) {
      final products = ref.read(searchProvider).allProducts;
      final brandsFromProducts = _buildTabsFromProducts(products);

      setState(() {
        _brandNames =
            brandsFromProducts.isNotEmpty
                ? brandsFromProducts
                : [..._preferredTabsOrder];

        final selectedIndex = _brandNames.indexWhere(
          (name) => name.toLowerCase() == selectedPrimaryCategory.toLowerCase(),
        );

        _tabController?.removeListener(_onTabChanged);
        _tabController?.dispose();
        _tabController = TabController(
          length: _brandNames.length,
          vsync: this,
          initialIndex:
              selectedIndex >= 0
                  ? selectedIndex
                  : (previousIndex < _brandNames.length ? previousIndex : 0),
        );

        _tabController!.addListener(_onTabChanged);
      });
    }
  }

  void _onTabChanged() {
    final controller = _tabController;
    if (controller == null || controller.indexIsChanging) {
      return;
    }

    final index = controller.index;
    if (index < 0 || index >= _brandNames.length) {
      return;
    }

    final selectedCategory = _brandNames[index];
    ref
        .read(selectedPrimaryCategoryProvider.notifier)
        .selectPrimaryCategory(selectedCategory);
  }

  List<String> _buildTabsFromServerCategories(List<String> rawCategories) {
    // Always show all preferred tabs like home screen does
    return [..._preferredTabsOrder];
  }

  List<String> _buildTabsFromProducts(List<Product> products) {
    // Always show all preferred tabs like home screen does
    return [..._preferredTabsOrder];
  }

  String? _normalizeToPrimaryTab(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final value = raw.toLowerCase();

    if (value.contains('habesha') || value.contains('kemis')) {
      return 'HABESHA KEMIS';
    }
    if (value.contains('chiffon')) {
      return 'CHIFFON';
    }
    if (value.contains('leather')) {
      return 'LEATHER';
    }
    if (value.contains('jewell') ||
        value.contains('jewel') ||
        value.contains('jewelry')) {
      return 'JEWELLERY';
    }
    if (value.contains('other') || value.contains('misc')) {
      return 'OTHERS';
    }

    return 'OTHERS';
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _tabController?.removeListener(_onTabChanged);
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
                    : _tabController == null
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                      controller: _tabController!,
                      children:
                          _brandNames
                              .map(
                                (brand) => _buildBrandTab(brand, searchState),
                              )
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

  Widget _buildTabContent(
    List<Product> filteredProducts,
    String tabName, {
    bool isSearching = false,
  }) {
    if (filteredProducts.isEmpty) {
      // Wrap in ListView to make it scrollable for RefreshIndicator
      return ListView(
        children: [
          SizedBox(height: 200),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isSearching ? Icons.search_off : Icons.shopping_bag_outlined,
                  size: 48,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                Text(
                  isSearching
                      ? 'No ${tabName.toLowerCase()} products found'
                      : 'No ${tabName.toLowerCase()} products available',
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 8),
                Text(
                  isSearching
                      ? 'Try different search terms'
                      : 'Check back later for new arrivals',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // When searching, show only products without popular/pages sections
    if (isSearching) {
      return CustomScrollView(
        slivers: [
          // Products section header
          SliverToBoxAdapter(
            child: Container(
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
          ),
          // Product list
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final product = filteredProducts[index];
              return _buildProductCard(product);
            }, childCount: filteredProducts.length),
          ),
        ],
      );
    }

    // When not searching, show full layout with popular/pages/products
    return CustomScrollView(
      slivers: [
        // Popular searches section
        SliverToBoxAdapter(
          child: Container(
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
        ),

        // Pages section
        SliverToBoxAdapter(
          child: Container(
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
        ),
        // Products section header
        SliverToBoxAdapter(
          child: Container(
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
        ),

        // Product list
        SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final product = filteredProducts[index];
            return _buildProductCard(product);
          }, childCount: filteredProducts.length),
        ),
      ],
    );
  }

  // Extract product card building to reuse
  Widget _buildProductCard(Product product) {
    final imageUrl = product.images.isNotEmpty ? product.images.first : null;
    final hasDiscount = (product.discount ?? 0) > 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(productId: product.id),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[200]!, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image on the left
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 100,
                height: 100,
                color: Colors.grey[100],
                child:
                    imageUrl != null && imageUrl.isNotEmpty
                        ? imageUrl.startsWith('assets/')
                            ? Image.asset(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (_, __, ___) => Icon(
                                    Icons.shopping_bag_outlined,
                                    color: Colors.grey[400],
                                  ),
                            )
                            : Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (_, __, ___) => Icon(
                                    Icons.shopping_bag_outlined,
                                    color: Colors.grey[400],
                                  ),
                            )
                        : Icon(
                          Icons.shopping_bag_outlined,
                          color: Colors.grey[400],
                        ),
              ),
            ),
            const SizedBox(width: 12),
            // Product data on the right
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product name
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Brand
                  if (product.brand.isNotEmpty)
                    Text(
                      product.brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  const SizedBox(height: 6),
                  // Price and discount
                  Row(
                    children: [
                      Text(
                        '\$${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      if (hasDiscount) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${product.discount}% OFF',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Rating
                  Row(
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: Colors.amber[700],
                      ),
                      const SizedBox(width: 2),
                      Text(
                        product.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '(${product.numReviews})',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularSearches(String tabName) {
    final products = _filterProductsForTab(
      ref.read(searchProvider).allProducts,
      tabName,
    );
    final popularSearches = _getPopularSearchesFromProducts(products);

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
    final products = _filterProductsForTab(
      ref.read(searchProvider).allProducts,
      tabName,
    );
    final pages = _getPagesFromProducts(products, tabName);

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

  List<Product> _filterProductsForTab(List<Product> products, String tabName) {
    if (products.isEmpty) return const [];

    return products.where((product) {
      // Check both category and brand like home screen does
      final categoryMatch = _normalizeToPrimaryTab(product.category);
      if (categoryMatch == tabName) {
        return true;
      }

      final brandMatch = _normalizeToPrimaryTab(product.brand);
      return brandMatch == tabName;
    }).toList();
  }

  List<String> _getPopularSearchesFromProducts(List<Product> products) {
    final terms = <String, int>{};

    for (final product in products) {
      final words =
          product.name
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
              .split(RegExp(r'\s+'))
              .where((w) => w.length > 2)
              .toSet();

      for (final word in words) {
        terms[word] = (terms[word] ?? 0) + 1;
      }
    }

    final sorted =
        terms.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(5).map((entry) => entry.key).toList();
  }

  int _getSearchCount(String search, String tabName) {
    final products = _filterProductsForTab(
      ref.read(searchProvider).allProducts,
      tabName,
    );
    return products
        .where((p) => p.name.toLowerCase().contains(search.toLowerCase()))
        .length;
  }

  List<Map<String, String>> _getPagesFromProducts(
    List<Product> products,
    String tabName,
  ) {
    final brands =
        products
            .map((p) => p.brand)
            .where((b) => b.trim().isNotEmpty)
            .toSet()
            .take(3)
            .toList();
    if (brands.isEmpty) {
      return [
        {'title': '$tabName Collection'},
        {'title': '$tabName New Arrivals'},
        {'title': '$tabName Best Sellers'},
      ];
    }

    return brands.map((brand) => {'title': '$brand Collection'}).toList();
  }

  // ignore: unused_element
  Widget _buildProductGrid(List<Product> products) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final imageUrl =
            product.images.isNotEmpty ? product.images.first : null;
        final hasDiscount = (product.discount ?? 0) > 0;

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (context) => ProductDetailScreen(productId: product.id),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!, width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product image on the left
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    width: 100,
                    height: 100,
                    color: Colors.grey[100],
                    child:
                        imageUrl != null && imageUrl.isNotEmpty
                            ? imageUrl.startsWith('assets/')
                                ? Image.asset(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (_, __, ___) => Icon(
                                        Icons.shopping_bag_outlined,
                                        color: Colors.grey[400],
                                      ),
                                )
                                : Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (_, __, ___) => Icon(
                                        Icons.shopping_bag_outlined,
                                        color: Colors.grey[400],
                                      ),
                                )
                            : Icon(
                              Icons.shopping_bag_outlined,
                              color: Colors.grey[400],
                            ),
                  ),
                ),
                const SizedBox(width: 12),
                // Product data on the right
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product name
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Brand
                      if (product.brand.isNotEmpty)
                        Text(
                          product.brand,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      const SizedBox(height: 6),
                      // Price and discount
                      Row(
                        children: [
                          Text(
                            '\$${product.price.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                          if (hasDiscount) ...[
                            const SizedBox(width: 8),
                            Text(
                              '${product.discount}% OFF',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.red,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Rating
                      Row(
                        children: [
                          Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: Colors.amber[700],
                          ),
                          const SizedBox(width: 2),
                          Text(
                            product.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${product.numReviews})',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBrandTab(String brandName, SearchState searchState) {
    // Determine if user is actively searching
    final isSearching = searchState.query.isNotEmpty;

    // Use search results if searching, otherwise use all products
    final productsToFilter =
        isSearching ? searchState.searchResults : searchState.allProducts;

    // Filter products for this brand/tab
    final filteredProducts = _filterProductsForTab(productsToFilter, brandName);

    // Wrap with RefreshIndicator for pull-to-refresh functionality
    return RefreshIndicator(
      onRefresh: () async {
        // Reload products from server
        await _loadProducts();
        // Refresh search if there's an active query
        if (searchState.query.isNotEmpty) {
          ref.read(searchProvider.notifier).updateQuery(searchState.query);
        }
      },
      child: _buildTabContent(
        filteredProducts,
        brandName,
        isSearching: isSearching,
      ),
    );
  }

  void _performSearch(String query) {
    _searchController.text = query;
    _onSearchSubmitted(query);
  }
}
