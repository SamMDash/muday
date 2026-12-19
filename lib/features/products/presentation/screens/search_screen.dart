import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/providers/search_provider.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/core/utils/logger.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/shared/constants/catalog_taxonomy.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/shared/widgets/network_retry.dart';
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
  bool _showSearchPreview = false;
  Timer? _debounceTimer;

  String? _loadError;
  int _suggestionRequestVersion = 0;

  // Tab controller for category tabs - will be initialized dynamically
  TabController? _tabController;
  List<String> _brandNames = [];

  static const List<String> _preferredTabsOrder = [
    'ALL',
    ...CatalogTaxonomy.primaryCategories,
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

    try {
      final rawCategories = await _productService.getCategories();
      final brands = _buildTabsFromServerCategories(rawCategories);
      if (!mounted) return;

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
                  : 0, // Default to 'ALL' (index 0)
        );

        _tabController!.addListener(_onTabChanged);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
      });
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
                  : 0, // Default to 'ALL' (index 0)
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
    if (selectedCategory != 'ALL') {
      ref
          .read(selectedPrimaryCategoryProvider.notifier)
          .selectPrimaryCategory(selectedCategory);
    }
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
      return 'HABESHA DRESS';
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
      return 'JEWELRIES';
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
      final products = await _productService.getApprovedProducts();
      ref.read(searchProvider.notifier).setProducts(products);

      // If initial query was provided, perform search
      if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
        ref.read(searchProvider.notifier).updateQuery(widget.initialQuery!);
      }
    } catch (e) {
      AppLogger.error('Error loading products', e);
      if (mounted) {
        setState(() {
          _loadError = e.toString();
        });
      }
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text;

    // Cancel previous debounce timer
    _debounceTimer?.cancel();

    // Invalidate any in-flight suggestion request immediately. Otherwise,
    // a slower response for the previous query can replace newer suggestions.
    _suggestionRequestVersion++;

    if (query.isNotEmpty) {
      setState(() {
        _showSearchPreview = true;
      });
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
        _isLoadingSuggestions = false;
      });
    }
  }

  Future<void> _fetchSearchSuggestions(String query) async {
    final requestVersion = ++_suggestionRequestVersion;
    if (query.isEmpty) return;

    // Don't fetch for very short queries
    if (query.length < 2) {
      if (mounted && requestVersion == _suggestionRequestVersion) {
        setState(() {
          _searchSuggestions = [];
          _isLoadingSuggestions = false;
        });
      }
      return;
    }

    setState(() {
      _isLoadingSuggestions = true;
    });

    try {
      final suggestions = await _productService.getSearchSuggestions(query);
      if (mounted && requestVersion == _suggestionRequestVersion) {
        setState(() {
          _searchSuggestions = suggestions;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      AppLogger.error('Error fetching search suggestions', e);
      if (mounted && requestVersion == _suggestionRequestVersion) {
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
    setState(() {
      _showSearchPreview = false;
    });

    // Update search query in provider
    final searchNotifier = ref.read(searchProvider.notifier);
    searchNotifier.updateQuery(query);
  }

  void _onSuggestionTapped(String suggestion) {
    _searchController.text = suggestion;
    _onSearchSubmitted(suggestion);
  }

  void _openProduct(Product product) {
    _searchFocusNode.unfocus();
    setState(() {
      _showSearchPreview = false;
    });
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(productId: product.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchProvider);
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: Column(
            children: [
              _buildModernHeader(context),
              Expanded(
                child: _showSearchPreview && _searchController.text.isNotEmpty
                    ? _buildSuggestionsList()
                    : _tabController == null
                        ? (_brandNames.isEmpty && _loadError != null
                            ? NetworkRetry(
                                title: 'Failed to load products',
                                message: _loadError,
                                onRetry: () {
                                  setState(() {
                                    _loadError = null;
                                  });
                                  _initializeTabController();
                                  _loadProducts();
                                },
                              )
                            : Center(child: CircularProgressIndicator(color: AppDesignSystem.warmGold)))
                        : TabBarView(
                            controller: _tabController!,
                            children: _brandNames.map((brand) => _buildBrandTab(brand, searchState)).toList(),
                          ),
              ),
            ],
          ),
    );
  }
  Widget _buildModernHeader(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 8),
          decoration: const BoxDecoration(
            color: Colors.transparent,
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: WebLayout.isDesktopWeb(context)
                      ? ((MediaQuery.sizeOf(context).width -
                                WebLayout.contentMaxWidth) /
                            2)
                          .clamp(24.0, 600.0)
                          .toDouble()
                      : 16,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppDesignSystem.onSurface.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
                        ),
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.heading),
                          decoration: InputDecoration(
                            hintText: 'Search Designs...',
                            hintStyle: AppDesignSystem.bodySmall.copyWith(color: AppDesignSystem.onSurfaceVariant.withValues(alpha: 0.7)),
                            prefixIcon: Icon(Icons.search_rounded, color: AppDesignSystem.onSurfaceVariant),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.close_rounded, size: 20, color: AppDesignSystem.onSurfaceVariant),
                                    onPressed: () {
                                      _searchController.clear();
                                      _searchSuggestions.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onSubmitted: _onSearchSubmitted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Cancel',
                        style: AppDesignSystem.labelLarge.copyWith(color: AppDesignSystem.heading),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_tabController != null)
                Theme(
                  data: ThemeData(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                  ),
                  child: TabBar(
                    controller: _tabController!,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    tabs: _brandNames.map((brand) => Tab(text: brand.toUpperCase())).toList(),
                    labelColor: AppDesignSystem.heading,
                    unselectedLabelColor: AppDesignSystem.heading.withValues(alpha: 0.5),
                    indicatorColor: AppDesignSystem.warmGold,
                    indicatorWeight: 3,
                    dividerColor: Colors.transparent,
                    labelStyle: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1),
                    unselectedLabelStyle: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestionsList() {
    final query = _searchController.text.trim().toLowerCase();
    final previewProducts = ref
        .read(searchProvider)
        .allProducts
        .where((product) {
          return product.name.toLowerCase().contains(query) ||
              product.description.toLowerCase().contains(query) ||
              product.brand.toLowerCase().contains(query) ||
              product.category.toLowerCase().contains(query);
        })
        .take(8)
        .toList();

    if (_isLoadingSuggestions && previewProducts.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: AppDesignSystem.warmGold),
      );
    }

    if (previewProducts.isNotEmpty) {
      return ListView.builder(
        itemCount: previewProducts.length,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        itemBuilder: (context, index) {
          final product = previewProducts[index];
          return _buildSearchPreviewTile(product);
        },
      );
    }

    if (_searchSuggestions.isEmpty) {
      return Center(
        child: Text(
          query.length < 2 ? 'Keep typing to search products' : 'No matching products yet',
          style: AppDesignSystem.bodyMedium.copyWith(
            color: AppDesignSystem.onSurfaceVariant,
          ),
        ),
      );
    }

    return ListView.builder(
            itemCount: _searchSuggestions.length,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            itemBuilder: (context, index) {
              final suggestion = _searchSuggestions[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(color: AppDesignSystem.warmGold.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppDesignSystem.surface.withValues(alpha: 0.94),
                        border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.15)),
                      ),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.history_rounded, color: AppDesignSystem.warmGold, size: 20),
                        ),
                        title: Text(
                          suggestion,
                          style: AppDesignSystem.bodyMedium.copyWith(fontWeight: FontWeight.bold, color: AppDesignSystem.heading),
                        ),
                        trailing: Icon(Icons.arrow_outward_rounded, color: AppDesignSystem.warmGold, size: 18),
                        onTap: () => _onSuggestionTapped(suggestion),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
  }

  Widget _buildSearchPreviewTile(Product product) {
    final imageUrl = product.images.isNotEmpty ? product.images.first : '';
    final category = product.category.trim().isNotEmpty
        ? product.category
        : product.brand;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppDesignSystem.warmGold.withValues(alpha: 0.18),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openProduct(product),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: imageUrl.isEmpty
                        ? ColoredBox(
                            color: AppDesignSystem.surfaceVariant,
                            child: Icon(Icons.shopping_bag_outlined),
                          )
                        : CachedNetworkImage(
                            imageUrl: normalizeImageUrlForDisplay(imageUrl),
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) =>
                                ColoredBox(
                                  color: AppDesignSystem.surfaceVariant,
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesignSystem.titleSmall.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppDesignSystem.heading,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesignSystem.labelSmall.copyWith(
                          color: AppDesignSystem.warmGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        product.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesignSystem.bodySmall.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${AppDesignSystem.getCurrencySymbol(context)}${product.price.toStringAsFixed(2)}',
                        style: AppDesignSystem.labelLarge.copyWith(
                          color: AppDesignSystem.heading,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppDesignSystem.warmGold,
                ),
              ],
            ),
          ),
        ),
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
      final isDesktop = WebLayout.isDesktopWeb(context);
      final contentWidth = MediaQuery.sizeOf(context).width;
      final sidePadding = isDesktop
          ? ((contentWidth - WebLayout.contentMaxWidth) / 2)
                .clamp(24.0, 600.0)
              .toDouble()
          : AppDesignSystem.getResponsivePadding(context).left;

      return CustomScrollView(
        slivers: [
          // Products section header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: sidePadding, vertical: 8),
              color: Colors.white,
              child: Row(
                children: [
                  Text(
                    'Products',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppDesignSystem.onSurfaceVariant,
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
          // Product grid (list rows on mobile, multi-column on desktop)
          if (isDesktop)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: sidePadding),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      (contentWidth ~/ 320).clamp(3, WebLayout.gridColumnCount(context)),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final product = filteredProducts[index];
                  return _buildProductCard(product);
                }, childCount: filteredProducts.length),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final product = filteredProducts[index];
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left),
                  child: _buildProductCard(product),
                );
              }, childCount: filteredProducts.length),
            ),
        ],
      );
    }

    // Products section header
    return CustomScrollView(
      slivers: [
        if (!isSearching) ...[
          // Popular searches section
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 20, AppDesignSystem.getResponsivePadding(context).left, 10),
              child: Text(
                'POPULAR CURATIONS',
                style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading, letterSpacing: 1.5),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left),
              child: _buildPopularSearches(tabName),
            ),
          ),
        ],

        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 20, AppDesignSystem.getResponsivePadding(context).left, 8),
            child: Row(
              children: [
                Text(
                  'COLLECTION HIGHLIGHTS',
                  style: AppDesignSystem.labelLarge.copyWith(fontWeight: FontWeight.w900, color: AppDesignSystem.heading, letterSpacing: 1.5),
                ),
                const Spacer(),
                Text(
                  '${filteredProducts.length} Items',
                  style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.warmGold, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),

        // Product list
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 8),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final product = filteredProducts[index];
              return _buildProductCard(product);
            }, childCount: filteredProducts.length),
          ),
        ),
      ],
    );
  }

  // Extract product card building to reuse
  Widget _buildProductCard(Product product) {
    final imageUrl = product.images.isNotEmpty ? product.images.first : null;
    final hasDiscount = (product.discount ?? 0) > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.15)),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProductDetailScreen(productId: product.id),
                    ),
                  );
                },
                child: Row(
                  children: [
                    // Image Section
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 90,
                        height: 90,
                        color: AppDesignSystem.surfaceVariant,
                        child: imageUrl != null && imageUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: normalizeImageUrlForDisplay(imageUrl),
                                fit: BoxFit.cover,
                                errorWidget: (context, url, error) => Icon(Icons.shopping_bag_rounded, color: AppDesignSystem.warmGold),
                              )
                            : Icon(Icons.shopping_bag_rounded, color: AppDesignSystem.warmGold),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Info Section
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name.toUpperCase(),
                            style: AppDesignSystem.labelMedium.copyWith(
                              fontWeight: FontWeight.w900,
                              color: AppDesignSystem.heading,
                              fontSize: 13,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            product.brand,
                            style: AppDesignSystem.labelSmall.copyWith(
                              color: AppDesignSystem.warmGold,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (product.isHot) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.warning.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.trending_up,
                                    size: 10,
                                    color: AppDesignSystem.warning,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'HOT',
                                    style: AppDesignSystem.labelSmall.copyWith(
                                      color: AppDesignSystem.warning,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                '${AppDesignSystem.getCurrencySymbol(context)}${product.price.toStringAsFixed(2)}',
                                style: AppDesignSystem.titleSmall.copyWith(
                                  color: AppDesignSystem.heading,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (hasDiscount) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppDesignSystem.error.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${product.discount}% OFF',
                                    style: AppDesignSystem.labelSmall.copyWith(
                                      color: AppDesignSystem.error,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppDesignSystem.warmGold),
                  ],
                ),
              ),
            ),
          ),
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
                        style: TextStyle(fontSize: 14, color: AppDesignSystem.heading),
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


  List<Product> _filterProductsForTab(List<Product> products, String tabName) {
    if (products.isEmpty) return const [];
    if (tabName == 'ALL') return products;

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
