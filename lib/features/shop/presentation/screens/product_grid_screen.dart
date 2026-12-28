import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_glass_surface.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/shared/widgets/add_to_cart_sheet.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/shared/utils/app_snackbar.dart';

class ProductGridScreen extends ConsumerStatefulWidget {
  final String brand;
  final String category;
  final String? subcategory;
  final Map<String, dynamic> initialFilters;

  const ProductGridScreen({
    super.key,
    required this.brand,
    required this.category,
    this.subcategory,
    this.initialFilters = const {},
  });

  @override
  ConsumerState<ProductGridScreen> createState() => _ProductGridScreenState();
}

enum _BrowseView { all, onSale, topRated, newArrivals, inStock }

enum _ShopSort { newest, popular, rating, priceLow, priceHigh, nameAZ }

class _ProductGridScreenState extends ConsumerState<ProductGridScreen> {
  final ProductService _productService = ProductService();
  final TextEditingController _searchController = TextEditingController();

  List<Product> _allProducts = [];
  List<Product> _visibleProducts = [];
  bool _isLoading = true;
  String? _error;

  _BrowseView _browseView = _BrowseView.all;
  _ShopSort _sort = _ShopSort.newest;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _productService.fetchProducts(
        filter: ProductFilter(status: 'approved'),
        page: 1,
        limit: 250,
      );

      final fetched =
          (result['products'] as List<dynamic>? ?? [])
              .map((item) {
                if (item is Product) return item;
                return Product.fromJson(item as Map<String, dynamic>);
              })
              .toList();

      var effectiveProducts = fetched.where(_matchesScreenContext).toList();

      final authState = ref.read(authServiceProvider);
      if (authState.pendingRegistrationFee || authState.hasLimitedAccess) {
        if (effectiveProducts.length > 3) {
          effectiveProducts = effectiveProducts.sublist(0, 3);
        }
      }

      if (!mounted) return;
      setState(() {
        _allProducts = effectiveProducts;
        _applyLocalFilters();
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      LoggerService.logError(
        'ProductGridScreen: failed to load products',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _normalize(String value) => value.trim().toLowerCase();

  bool _matchesScreenContext(Product product) {
    return ProductFilter.matchesCategoryContext(
      product,
      brand: widget.brand,
      category: widget.category,
      subcategory: widget.subcategory,
    );
  }

  void _applyLocalFilters() {
    final query = _normalize(_searchController.text);
    var filtered = List<Product>.from(_allProducts);

    // Quick browse mode acts as table-of-contents shortcuts
    switch (_browseView) {
      case _BrowseView.all:
        break;
      case _BrowseView.onSale:
        filtered =
            filtered.where((p) => (p.discount ?? 0) > 0 || p.isOnSale).toList();
        break;
      case _BrowseView.topRated:
        filtered = filtered.where((p) => p.rating >= 4.0).toList();
        break;
      case _BrowseView.newArrivals:
        filtered = filtered.where((p) => p.isNewArrival).toList();
        break;
      case _BrowseView.inStock:
        filtered = filtered.where((p) => p.countInStock > 0).toList();
        break;
    }

    if (query.isNotEmpty) {
      filtered =
          filtered.where((p) {
            return _normalize(p.name).contains(query) ||
                _normalize(p.description).contains(query) ||
                _normalize(p.brand).contains(query) ||
                _normalize(p.category).contains(query) ||
                _normalize(p.section).contains(query) ||
                p.tags.any((t) => _normalize(t).contains(query));
          }).toList();
    }

    switch (_sort) {
      case _ShopSort.newest:
        filtered.sort((a, b) {
          final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bDate.compareTo(aDate);
        });
        break;
      case _ShopSort.popular:
        // Use the catalogue's demand/trust/recency score rather than review
        // count alone, which unfairly hides newer products with fewer reviews.
        filtered.sort((a, b) => b.trendingScore.compareTo(a.trendingScore));
        break;
      case _ShopSort.rating:
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case _ShopSort.priceLow:
        filtered.sort((a, b) => a.finalPrice.compareTo(b.finalPrice));
        break;
      case _ShopSort.priceHigh:
        filtered.sort((a, b) => b.finalPrice.compareTo(a.finalPrice));
        break;
      case _ShopSort.nameAZ:
        filtered.sort((a, b) => a.name.compareTo(b.name));
        break;
    }

    _visibleProducts = filtered;
  }

  CartItem _toCartItem(Product product) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: 1,
      imageUrl: product.images.isNotEmpty ? product.images.first : '',
      description: product.description,
      category: product.category,
      color: const <String>[],
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      manufacturer: product.manufacturer,
      discount: product.discount ?? 0.0,
      isNew: product.isNewArrival,
    );
  }

  void _toggleWishlist(Product product) {
    final authState = ref.read(authServiceProvider);
    if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
      showRegistrationFeeModalSheet(context);
      return;
    }

    final wishlistNotifier = ref.read(wishlistProvider.notifier);
    final isInWishlist = ref.read(wishlistProvider).isInWishlist(product.id);

    if (isInWishlist) {
      wishlistNotifier.removeFromWishlist(product.id);
      AppSnackBar.show(
        context,
        message: 'Removed from wishlist',
      );
      return;
    }

    wishlistNotifier.addToWishlist(_toCartItem(product));

    final postAddAuthState = ref.read(authServiceProvider);
    if (!postAddAuthState.isAuthenticated) {
      LoginPromotionalSheet.show(context);
    }

    AppSnackBar.show(
      context,
      message: 'Added to wishlist',
    );
  }

  void _addToCart(Product product) {
    final authState = ref.read(authServiceProvider);
    if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
      showRegistrationFeeModalSheet(context);
      return;
    }

    AddToCartBottomSheet.show(context, product, currency: product.currency);
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.subcategory?.isNotEmpty == true
            ? widget.subcategory!
            : widget.category;
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (isDesktop && !_isLoading && _error == null) {
      return Scaffold(
        backgroundColor: AppDesignSystem.background,
        body: _buildDesktopCatalogLayout(context, title),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppDesignSystem.headlineSmall.copyWith(
                color: AppDesignSystem.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${widget.brand} • ${_visibleProducts.length} items',
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          // ── Ethiopian pattern background ──────────────────────────────────


          // ── Main Content ──────────────────────────────────────────────────
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _buildErrorState()
                : Column(
                  children: [
                    _buildTableOfContentsHeader(),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _loadProducts,
                        child:
                            _visibleProducts.isEmpty
                                ? _buildEmptyState()
                                : _buildResponsiveProductGrid(),
                      ),
                    ),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopCatalogLayout(BuildContext context, String title) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Breadcrumbs & Title Toolbar
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WebLayout.contentMaxWidth,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(AppDesignSystem.getResponsivePadding(context).left, 16, AppDesignSystem.getResponsivePadding(context).left, 12),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      child: Row(
                        children: [
                          const Icon(Icons.arrow_back, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Back',
                            style: AppDesignSystem.labelMedium.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'SHOP / ${widget.brand.toUpperCase()} / ${title.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.0,
                        fontWeight: FontWeight.w600,
                        color: AppDesignSystem.heading.withValues(alpha: 0.7),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_visibleProducts.length} Products Found',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppDesignSystem.heading,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Divider(
            color: AppDesignSystem.outlineVariant,
            height: 1,
          ),
          // 2-Column Catalog
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WebLayout.contentMaxWidth,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left Filter Sidebar (260px)
                    SizedBox(
                      width: 260,
                      child: _buildDesktopFilterSidebar(),
                    ),
                    const SizedBox(width: 32),
                    // Right Product Grid
                    Expanded(
                      child: _visibleProducts.isEmpty
                          ? _buildEmptyState()
                          : GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount:
                                    (WebLayout.gridColumnCount(context) - 1).clamp(2, 4),
                                crossAxisSpacing: 18,
                                mainAxisSpacing: 24,
                                childAspectRatio: 0.66,
                              ),
                              itemCount: _visibleProducts.length,
                              itemBuilder: (context, index) {
                                final product = _visibleProducts[index];
                                final isFavorite = ref
                                    .watch(wishlistProvider)
                                    .isInWishlist(product.id);

                                return ProductCard.fromProduct(
                                  product: product,
                                  isFavorite: isFavorite,
                                  onPress: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ProductDetailScreen(
                                          productId: product.id,
                                        ),
                                      ),
                                    );
                                  },
                                  onFavorite: () => _toggleWishlist(product),
                                  onAddToCart: () => _addToCart(product),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),
          const WebFooter(),
        ],
      ),
    );
  }

  Widget _buildDesktopFilterSidebar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppDesignSystem.heading.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.tune, size: 18),
              const SizedBox(width: 8),
              Text(
                'FILTERS',
                style: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              if (_searchController.text.isNotEmpty ||
                  _browseView != _BrowseView.all ||
                  _sort != _ShopSort.newest)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _browseView = _BrowseView.all;
                      _sort = _ShopSort.newest;
                      _applyLocalFilters();
                    });
                  },
                  child: const Text('Reset', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // Search input
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(_applyLocalFilters),
            decoration: InputDecoration(
              hintText: 'Search in collection...',
              hintStyle: const TextStyle(fontSize: 12),
              prefixIcon: const Icon(Icons.search, size: 18),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: AppDesignSystem.heading.withValues(alpha: 0.2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'CATEGORIES & STATUS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppDesignSystem.heading.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          _desktopFilterChip('All Products', _BrowseView.all),
          _desktopFilterChip('On Sale', _BrowseView.onSale),
          _desktopFilterChip('Top Rated', _BrowseView.topRated),
          _desktopFilterChip('New Arrivals', _BrowseView.newArrivals),
          _desktopFilterChip('In Stock', _BrowseView.inStock),
          const SizedBox(height: 16),
          Text(
            'SORT BY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppDesignSystem.heading.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          ..._ShopSort.values.map(
            (s) => InkWell(
              onTap: () {
                setState(() {
                  _sort = s;
                  _applyLocalFilters();
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(
                      _sort == s
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 16,
                      color: _sort == s
                          ? AppDesignSystem.primary
                           : AppDesignSystem.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _sortLabel(s),
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.25,
                        fontWeight:
                            _sort == s ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _desktopFilterChip(String label, _BrowseView view) {
    final isSelected = _browseView == view;
    return InkWell(
      onTap: () {
        setState(() {
          _browseView = view;
          _applyLocalFilters();
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.check_box
                  : Icons.check_box_outline_blank,
              size: 16,
              color: isSelected
                  ? AppDesignSystem.primary
                  : AppDesignSystem.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                height: 1.25,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponsiveProductGrid() {
    final authState = ref.watch(authServiceProvider);
    final isRestricted =
        authState.hasLimitedAccess || authState.pendingRegistrationFee;
    final wishlistState = ref.watch(wishlistProvider);
    final crossAxisCount = WebLayout.gridColumnCount(context);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 14,
              mainAxisSpacing: 18,
              childAspectRatio: crossAxisCount >= 4 ? 0.67 : 0.62,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = _visibleProducts[index];
                final isFavorite = wishlistState.isInWishlist(product.id);

                return ProductCard.fromProduct(
                  product: product,
                  isFavorite: isFavorite,
                  onPress: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            ProductDetailScreen(productId: product.id),
                      ),
                    );
                  },
                  onFavorite: () => _toggleWishlist(product),
                  onAddToCart: () => _addToCart(product),
                );
              },
              childCount: _visibleProducts.length,
            ),
          ),
        ),
        if (isRestricted)
          SliverToBoxAdapter(child: _buildUnlockCatalogPrompt()),
      ],
    );
  }

  Widget _buildTableOfContentsHeader() {
    final hasActiveFilters =
        _searchController.text.isNotEmpty ||
        _browseView != _BrowseView.all ||
        _sort != _ShopSort.newest;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: MudayGlassSurface(
        borderRadius: 18,
        blur: 16,
        tintOpacity: Theme.of(context).brightness == Brightness.dark ? 0.30 : 0.46,
        borderOpacity: 0.22,
        shadow: false,
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            SizedBox(
              height: 42,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(_applyLocalFilters),
                decoration: InputDecoration(
                  hintText: 'Search this collection',
                  hintStyle: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant.withValues(alpha: 0.72),
                  ),
                  prefixIcon: Icon(Icons.search_rounded, size: 19, color: AppDesignSystem.onSurfaceVariant),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(_applyLocalFilters);
                          },
                          icon: Icon(Icons.close_rounded, size: 18, color: AppDesignSystem.onSurfaceVariant),
                        )
                      : null,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.045),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: AppDesignSystem.primary.withValues(alpha: 0.55)),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
                style: AppDesignSystem.bodySmall,
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: PopupMenuButton<_BrowseView>(
                    tooltip: 'Filter products',
                    onSelected: (value) => setState(() {
                      _browseView = value;
                      _applyLocalFilters();
                    }),
                    itemBuilder: (_) => [
                      _browseMenuItem(_BrowseView.all, 'All products'),
                      _browseMenuItem(_BrowseView.onSale, 'On sale'),
                      _browseMenuItem(_BrowseView.topRated, 'Top rated'),
                      _browseMenuItem(_BrowseView.newArrivals, 'New arrivals'),
                      _browseMenuItem(_BrowseView.inStock, 'In stock'),
                    ],
                    child: _catalogControl(
                      icon: Icons.tune_rounded,
                      label: _browseLabel(_browseView),
                      selected: _browseView != _BrowseView.all,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PopupMenuButton<_ShopSort>(
                    tooltip: 'Sort products',
                    onSelected: (value) => setState(() {
                      _sort = value;
                      _applyLocalFilters();
                    }),
                    itemBuilder: (_) => [
                      _sortMenuItem(_ShopSort.newest, 'Newest'),
                      _sortMenuItem(_ShopSort.popular, 'Most Popular'),
                      _sortMenuItem(_ShopSort.rating, 'Highest Rated'),
                      _sortMenuItem(_ShopSort.priceLow, 'Price: Low to High'),
                      _sortMenuItem(_ShopSort.priceHigh, 'Price: High to Low'),
                      _sortMenuItem(_ShopSort.nameAZ, 'Name A–Z'),
                    ],
                    child: _catalogControl(
                      icon: Icons.swap_vert_rounded,
                      label: _sortLabel(_sort),
                      selected: _sort != _ShopSort.newest,
                    ),
                  ),
                ),
                if (hasActiveFilters) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Reset filters',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _browseView = _BrowseView.all;
                        _sort = _ShopSort.newest;
                        _applyLocalFilters();
                      });
                    },
                    icon: Icon(Icons.restart_alt_rounded, color: AppDesignSystem.primary, size: 21),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Text(
                  '${_visibleProducts.length} items',
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (_browseView != _BrowseView.all)
                  Text(
                    _browseLabel(_browseView),
                    style: AppDesignSystem.labelSmall.copyWith(
                      color: AppDesignSystem.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _catalogControl({
    required IconData icon,
    required String label,
    required bool selected,
  }) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: selected
            ? AppDesignSystem.primary.withValues(alpha: 0.13)
            : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? AppDesignSystem.primary.withValues(alpha: 0.42)
              : AppDesignSystem.border.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: selected ? AppDesignSystem.primary : AppDesignSystem.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppDesignSystem.labelSmall.copyWith(
                color: selected ? AppDesignSystem.primary : AppDesignSystem.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 3),
          Icon(Icons.keyboard_arrow_down_rounded, size: 17, color: AppDesignSystem.onSurfaceVariant),
        ],
      ),
    );
  }

  String _browseLabel(_BrowseView value) {
    switch (value) {
      case _BrowseView.all:
        return 'All products';
      case _BrowseView.onSale:
        return 'On sale';
      case _BrowseView.topRated:
        return 'Top rated';
      case _BrowseView.newArrivals:
        return 'New arrivals';
      case _BrowseView.inStock:
        return 'In stock';
    }
  }

  PopupMenuItem<_BrowseView> _browseMenuItem(_BrowseView value, String label) {
    return PopupMenuItem(
      value: value,
      height: 42,
      child: Row(
        children: [
          Icon(
            _browseView == value ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 17,
            color: _browseView == value ? AppDesignSystem.primary : AppDesignSystem.onSurfaceVariant,
          ),
          const SizedBox(width: 9),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  PopupMenuItem<_ShopSort> _sortMenuItem(_ShopSort value, String label) {
    return PopupMenuItem(
      value: value,
      height: 40,
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _buildLimitedAccessBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceVariant,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppDesignSystem.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Browse mode active',
                  style: AppDesignSystem.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppDesignSystem.heading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You can explore products here, but wishlist and add-to-cart require payment.',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.heading.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _browseChip(String label, _BrowseView view) {
    final selected = _browseView == view;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _browseView = view;
          _applyLocalFilters();
        });
      },
      labelStyle: TextStyle(
        fontSize: 11.5,
        height: 1.1,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected
            ? AppDesignSystem.onPrimary
            : AppDesignSystem.onSurfaceVariant,
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      side: BorderSide(
        color: selected
            ? AppDesignSystem.primary.withValues(alpha: 0.45)
            : AppDesignSystem.outline.withValues(alpha: 0.55),
      ),
      shape: const StadiumBorder(),
    );
  }

  Widget _buildTextOnlyProductList() {
    final authState = ref.watch(authServiceProvider);
    final isRestricted = authState.hasLimitedAccess || authState.pendingRegistrationFee;

    return ListView.separated(
      itemCount: _visibleProducts.length + (isRestricted ? 1 : 0),
      separatorBuilder:
          (_, __) => Divider(
            height: 1,
            color: AppDesignSystem.outline.withValues(alpha: 0.35),
          ),
      itemBuilder: (context, index) {
        if (isRestricted && index == _visibleProducts.length) {
          return _buildUnlockCatalogPrompt();
        }

        final product = _visibleProducts[index];
        final isFavorite = ref.watch(wishlistProvider).isInWishlist(product.id);

        return ListTile(
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppDesignSystem.spaceMD,
            vertical: AppDesignSystem.spaceXS,
          ),
          title: Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppDesignSystem.titleSmall.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Padding(
            padding: EdgeInsets.only(top: AppDesignSystem.spaceXS),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${product.brand} • ${product.category}${product.section.isNotEmpty ? ' • ${product.section}' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceXS),
                Text(
                  'ETB ${product.finalPrice.toStringAsFixed(2)} • ★ ${product.rating.toStringAsFixed(1)} (${product.numReviews}) • Stock ${product.countInStock}',
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: AppDesignSystem.heading,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Add to cart',
                icon: const Icon(Icons.shopping_bag_outlined),
                onPressed: () {
                  final authState = ref.read(authServiceProvider);
                  if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                    showRegistrationFeeModalSheet(context);
                    return;
                  }
                  _addToCart(product);
                },
              ),
              IconButton(
                tooltip: 'Wishlist',
                icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
                color: isFavorite ? AppDesignSystem.error : null,
                onPressed: () {
                  final authState = ref.read(authServiceProvider);
                  if (authState.hasLimitedAccess || authState.pendingRegistrationFee) {
                    showRegistrationFeeModalSheet(context);
                    return;
                  }
                  _toggleWishlist(product);
                },
              ),
            ],
          ),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProductDetailScreen(productId: product.id),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUnlockCatalogPrompt() {
    return MudayGlassSurface(
      margin: EdgeInsets.all(AppDesignSystem.spaceMD),
      padding: EdgeInsets.all(AppDesignSystem.spaceLG),
      borderRadius: AppDesignSystem.radiusXL,
      blur: 0,
      tintColor: Theme.of(context).brightness == Brightness.dark
          ? MudayBrandTokens.champagne
          : MudayBrandTokens.antiqueGold,
      borderColor: Theme.of(context).brightness == Brightness.dark
          ? MudayBrandTokens.champagne
          : MudayBrandTokens.bronze,
      tintOpacity: Theme.of(context).brightness == Brightness.dark ? 0.13 : 0.12,
      borderOpacity: 0.20,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline, size: 40, color: AppDesignSystem.primary),
          SizedBox(height: AppDesignSystem.spaceSM),
          Text(
            'Unlock Full Catalog',
            style: AppDesignSystem.titleMedium.copyWith(
              fontWeight: FontWeight.w800,
              color: AppDesignSystem.primary,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceXS),
          Text(
            'Pay the registration fee to browse all products and continue shopping.',
            textAlign: TextAlign.center,
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceMD),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                showRegistrationFeeModalSheet(context);
              },
              child: const Text('Pay Registration Fee'),
            ),
          ),
        ],
      ),
    );
  }

  String _sortLabel(_ShopSort sort) {
    switch (sort) {
      case _ShopSort.newest:
        return 'Newest';
      case _ShopSort.popular:
        return 'Popular';
      case _ShopSort.rating:
        return 'Top Rated';
      case _ShopSort.priceLow:
        return 'Price Low';
      case _ShopSort.priceHigh:
        return 'Price High';
      case _ShopSort.nameAZ:
        return 'Name A-Z';
    }
  }

  Widget _buildEmptyState() {
    return ListView(
      children: [
        SizedBox(height: 150),
        Center(
          child: Padding(
            padding: EdgeInsets.all(AppDesignSystem.spaceLG),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  size: 56,
                  color: AppDesignSystem.onSurfaceVariant,
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
                Text(
                  'No items for this filter',
                  style: AppDesignSystem.titleMedium,
                ),
                SizedBox(height: AppDesignSystem.spaceXS),
                Text(
                  'Try switching browse mode or clearing your search.',
                  textAlign: TextAlign.center,
                  style: AppDesignSystem.bodyMedium.copyWith(
                    color: AppDesignSystem.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: AppDesignSystem.spaceMD),
                FilledButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _browseView = _BrowseView.all;
                      _sort = _ShopSort.newest;
                      _applyLocalFilters();
                    });
                  },
                  child: const Text('Reset View'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppDesignSystem.spaceLG),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: AppDesignSystem.error),
            SizedBox(height: AppDesignSystem.spaceMD),
            Text('Failed to load products', style: AppDesignSystem.titleMedium),
            SizedBox(height: AppDesignSystem.spaceSM),
            Text(
              _error ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: AppDesignSystem.bodySmall.copyWith(
                color: AppDesignSystem.onSurfaceVariant,
              ),
            ),
            SizedBox(height: AppDesignSystem.spaceMD),
            FilledButton(onPressed: _loadProducts, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
