import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/features/products/services/product_service.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/shared/widgets/login_promotional_sheet.dart';
import 'package:zemen/shared/widgets/add_to_cart_sheet.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';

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
  bool _usingFallbackScope = false;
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
      _usingFallbackScope = false;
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

      final scoped = fetched.where(_matchesScreenContext).toList();

      // If strict scope gives zero results, fallback to all approved products
      // so this page remains useful as a browsing TOC.
      var effectiveProducts = scoped.isNotEmpty ? scoped : fetched;

      final authState = ref.read(authServiceProvider);
      if (authState.pendingRegistrationFee || authState.hasLimitedAccess) {
        if (effectiveProducts.length > 3) {
          effectiveProducts = effectiveProducts.sublist(0, 3);
        }
      }

      if (!mounted) return;
      setState(() {
        _allProducts = effectiveProducts;
        _usingFallbackScope = scoped.isEmpty;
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
    final brand = _normalize(widget.brand);
    final category = _normalize(widget.category);
    final subcategory = _normalize(widget.subcategory ?? '');

    final pBrand = _normalize(product.brand);
    final pCategory = _normalize(product.category);
    final pSection = _normalize(product.section);

    final matchesBrand =
        brand.isEmpty ||
        pBrand.contains(brand) ||
        pCategory.contains(brand) ||
        pSection.contains(brand);

    final matchesCategory =
        category.isEmpty ||
        pCategory.contains(category) ||
        pSection.contains(category);

    final matchesSubcategory =
        subcategory.isEmpty ||
        pSection.contains(subcategory) ||
        pCategory.contains(subcategory) ||
        product.tags.any((t) => _normalize(t).contains(subcategory));

    return matchesBrand && matchesCategory && matchesSubcategory;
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
        filtered.sort((a, b) => b.numReviews.compareTo(a.numReviews));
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Removed from wishlist')));
      return;
    }

    wishlistNotifier.addToWishlist(_toCartItem(product));

    final postAddAuthState = ref.read(authServiceProvider);
    if (!postAddAuthState.isAuthenticated) {
      LoginPromotionalSheet.show(context);
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Added to wishlist')));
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
    final authState = ref.watch(authServiceProvider);
    final title =
        widget.subcategory?.isNotEmpty == true
            ? widget.subcategory!
            : widget.category;

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            Text(
              '${widget.brand} • ${_visibleProducts.length} items',
              style: AppDesignSystem.bodySmall,
            ),
          ],
        ),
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

          // ── Main Content ──────────────────────────────────────────────────
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _buildErrorState()
                : Column(
                  children: [
                    if (authState.hasLimitedAccess || authState.pendingRegistrationFee)
                      // _buildLimitedAccessBanner(),
                    _buildTableOfContentsHeader(),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _loadProducts,
                        child:
                            _visibleProducts.isEmpty
                                ? _buildEmptyState()
                                : _buildTextOnlyProductList(),
                      ),
                    ),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableOfContentsHeader() {
    return Container(
      color: AppDesignSystem.surface,
      padding: EdgeInsets.all(AppDesignSystem.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_usingFallbackScope)
            Container(
              margin: EdgeInsets.only(bottom: AppDesignSystem.spaceSM),
              padding: EdgeInsets.symmetric(
                horizontal: AppDesignSystem.spaceSM,
                vertical: AppDesignSystem.spaceXS,
              ),
              decoration: BoxDecoration(
                color: AppDesignSystem.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              ),
              // child: Text(
              //   'Showing broader catalog so you can navigate easily from here.',
              //   style: AppDesignSystem.bodySmall.copyWith(
              //     color: AppDesignSystem.info,
              //   ),
              // ),
            ),
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: AppDesignSystem.onSurface.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(_applyLocalFilters),
              decoration: InputDecoration(
                hintText: 'Find by name, brand, category, section, tag',
                hintStyle: AppDesignSystem.bodyMedium.copyWith(
                  color: AppDesignSystem.onSurfaceVariant.withValues(alpha: 0.6),
                ),
                prefixIcon: const Icon(Icons.search, color: AppDesignSystem.onSurfaceVariant),
                suffixIcon:
                    _searchController.text.isNotEmpty
                        ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(_applyLocalFilters);
                          },
                          icon: const Icon(Icons.clear, color: AppDesignSystem.onSurfaceVariant),
                        )
                        : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              style: AppDesignSystem.bodyMedium,
            ),
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Wrap(
            spacing: AppDesignSystem.spaceSM,
            runSpacing: AppDesignSystem.spaceXS,
            children: [
              _browseChip('All', _BrowseView.all),
              _browseChip('On Sale', _BrowseView.onSale),
              _browseChip('Top Rated', _BrowseView.topRated),
              _browseChip('New Arrivals', _BrowseView.newArrivals),
              _browseChip('In Stock', _BrowseView.inStock),
            ],
          ),
          SizedBox(height: AppDesignSystem.spaceSM),
          Row(
            children: [
              Text(
                'Sort',
                style: AppDesignSystem.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: AppDesignSystem.spaceSM),
              PopupMenuButton<_ShopSort>(
                onSelected:
                    (value) => setState(() {
                      _sort = value;
                      _applyLocalFilters();
                    }),
                itemBuilder:
                    (_) => const [
                      PopupMenuItem(
                        value: _ShopSort.newest,
                        child: Text('Newest'),
                      ),
                      PopupMenuItem(
                        value: _ShopSort.popular,
                        child: Text('Most Popular'),
                      ),
                      PopupMenuItem(
                        value: _ShopSort.rating,
                        child: Text('Highest Rated'),
                      ),
                      PopupMenuItem(
                        value: _ShopSort.priceLow,
                        child: Text('Price: Low to High'),
                      ),
                      PopupMenuItem(
                        value: _ShopSort.priceHigh,
                        child: Text('Price: High to Low'),
                      ),
                      PopupMenuItem(
                        value: _ShopSort.nameAZ,
                        child: Text('Name A-Z'),
                      ),
                    ],
                child: Chip(
                  avatar: const Icon(Icons.sort, size: 16),
                  label: Text(_sortLabel(_sort)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLimitedAccessBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.85),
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
                    color: AppDesignSystem.warmBrown,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You can explore products here, but wishlist and add-to-cart require payment.',
                  style: AppDesignSystem.bodySmall.copyWith(
                    color: AppDesignSystem.warmBrown.withValues(alpha: 0.75),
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
    return ChoiceChip(
      label: Text(label),
      selected: _browseView == view,
      onSelected: (_) {
        setState(() {
          _browseView = view;
          _applyLocalFilters();
        });
      },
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
                    color: AppDesignSystem.warmBrown,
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
    return Container(
      margin: EdgeInsets.all(AppDesignSystem.spaceMD),
      padding: EdgeInsets.all(AppDesignSystem.spaceLG),
      decoration: BoxDecoration(
        color: AppDesignSystem.warmCream,
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusXL),
        border: Border.all(color: AppDesignSystem.primary.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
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
