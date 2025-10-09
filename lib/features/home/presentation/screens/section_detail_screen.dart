import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/shared/services/logger_service.dart';
import '../../../../core/design/app_design_system.dart';

/// SectionDetailScreen displays a product section with search, filtering, and cart integration.
/// Uses Riverpod for state management and AppDesignSystem for design consistency.
class SectionDetailScreen extends ConsumerStatefulWidget {
  final String title;
  final String? subtitle;
  final List<dynamic> products;
  final String? backgroundImageUrl;
  final Color? backgroundColor;
  final CartItem Function(dynamic)? createCartItemCallback;

  const SectionDetailScreen({
    super.key,
    required this.title,
    this.subtitle,
    required this.products,
    this.backgroundImageUrl,
    this.backgroundColor,
    this.createCartItemCallback,
  });

  @override
  ConsumerState<SectionDetailScreen> createState() =>
      _SectionDetailScreenState();
}

class _SectionDetailScreenState extends ConsumerState<SectionDetailScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<dynamic> _filteredProducts = [];
  final bool _isLoading = false;
  bool _showSearchBar = true;
  double _lastScrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _filteredProducts = widget.products;
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Handles scroll events to show/hide search bar
  void _onScroll() {
    final currentScrollOffset = _scrollController.offset;
    final scrollingDown = currentScrollOffset > _lastScrollOffset;
    final scrollingUp = currentScrollOffset < _lastScrollOffset;

    // Only toggle if scrolled more than 10 pixels
    if ((currentScrollOffset - _lastScrollOffset).abs() > 10) {
      if (scrollingDown && _showSearchBar && currentScrollOffset > 60) {
        setState(() {
          _showSearchBar = false;
        });
      } else if (scrollingUp && !_showSearchBar) {
        setState(() {
          _showSearchBar = true;
        });
      }
      _lastScrollOffset = currentScrollOffset;
    }
  }

  /// Filters products by search query.
  void _filterProducts(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = widget.products;
      } else {
        try {
          _filteredProducts =
              widget.products
                  .where(
                    (product) =>
                        product.name.toLowerCase().contains(
                          query.toLowerCase(),
                        ) ||
                        (product.description?.toLowerCase() ?? "").contains(
                          query.toLowerCase(),
                        ) ||
                        (product.brand?.toLowerCase() ?? "").contains(
                          query.toLowerCase(),
                        ),
                  )
                  .toList();
        } catch (e, stack) {
          LoggerService.logError(
            'SectionDetailScreen: Error filtering products',
            error: e,
            stackTrace: stack,
          );
          _filteredProducts = widget.products;
        }
      }
    });
  }

  @override
  @override
  Widget build(BuildContext context) {
    // Use static members directly from AppDesignSystem
    // Use static members directly from AppDesignSystem
    final cartState = ref.watch(cartProviderNotifier);
    final cartItemCount = cartState.items.length;
    final wishlistState = ref.watch(wishlistProvider);

    return Scaffold(
      backgroundColor: widget.backgroundColor ?? AppDesignSystem.background,
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              pinned: true,
              automaticallyImplyLeading: false,
              backgroundColor: AppDesignSystem.surface,
              elevation: 0,
              shadowColor: AppDesignSystem.outline.withValues(alpha: 0.1),
              surfaceTintColor: AppDesignSystem.surface,
              toolbarHeight: 60.0,
              title: Row(
                children: [
                  // Back button
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back,
                      size: 24.0,
                      color: AppDesignSystem.onSurface,
                    ),
                    onPressed: () {
                      try {
                        Navigator.of(context).pop();
                      } catch (e, stack) {
                        LoggerService.logError(
                          'SectionDetailScreen: Error on back navigation',
                          error: e,
                          stackTrace: stack,
                        );
                      }
                    },
                  ),

                  // Title
                  Expanded(
                    child: Text(
                      widget.title.toUpperCase(),
                      style: AppDesignSystem.titleLarge.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppDesignSystem.onSurface,
                      ),
                      textAlign: TextAlign.left,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Item count
                  Text(
                    '${_filteredProducts.length} items',
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  SizedBox(width: AppDesignSystem.spaceSM),

                  // Search icon
                  IconButton(
                    icon: Icon(
                      Icons.search,
                      size: 24.0,
                      color: AppDesignSystem.onSurface,
                    ),
                    onPressed: () {
                      // Handle search
                    },
                  ),

                  // Cart icon with badge
                  Stack(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.shopping_bag_outlined,
                          size: 24.0,
                          color: AppDesignSystem.onSurface,
                        ),
                        onPressed: () {
                          try {
                            Navigator.of(context).pushNamed('/cart');
                          } catch (e, stack) {
                            LoggerService.logError(
                              'SectionDetailScreen: Error navigating to cart',
                              error: e,
                              stackTrace: stack,
                            );
                          }
                        },
                      ),
                      if (cartItemCount > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '$cartItemCount',
                              style: AppDesignSystem.labelSmall.copyWith(
                                color: AppDesignSystem.onPrimary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Search bar and filter section
            SliverToBoxAdapter(
              child: AnimatedContainer(
                duration: Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                height: _showSearchBar ? 60 : 0,
                color: AppDesignSystem.surface,
                child: AnimatedOpacity(
                  duration: Duration(milliseconds: 150),
                  opacity: _showSearchBar ? 1.0 : 0.0,
                  child:
                      _showSearchBar
                          ? Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppDesignSystem.spaceMD,
                              vertical: AppDesignSystem.spaceSM,
                            ),
                            child: Row(
                              children: [
                                // Search bar
                                Expanded(
                                  child: Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                    child: TextField(
                                      controller: _searchController,
                                      onChanged: _filterProducts,
                                      decoration: InputDecoration(
                                        hintText:
                                            'Search within ${widget.title}',
                                        hintStyle: AppDesignSystem.bodyMedium
                                            .copyWith(
                                              color:
                                                  AppDesignSystem
                                                      .onSurfaceVariant,
                                            ),
                                        prefixIcon: Icon(
                                          Icons.search,
                                          color:
                                              AppDesignSystem.onSurfaceVariant,
                                          size: 20,
                                        ),
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: AppDesignSystem.spaceSM,
                                          vertical: AppDesignSystem.spaceSM,
                                        ),
                                      ),
                                      style: AppDesignSystem.bodyMedium,
                                    ),
                                  ),
                                ),

                                SizedBox(width: AppDesignSystem.spaceSM),

                                // Filter button
                                Container(
                                  height: 44,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppDesignSystem.spaceMD,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppDesignSystem.surfaceVariant
                                        .withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.tune,
                                        size: 18,
                                        color: AppDesignSystem.onSurfaceVariant,
                                      ),
                                      SizedBox(width: AppDesignSystem.spaceXS),
                                      Text(
                                        'Filter',
                                        style: AppDesignSystem.labelMedium
                                            .copyWith(
                                              color:
                                                  AppDesignSystem
                                                      .onSurfaceVariant,
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                          : SizedBox.shrink(),
                ),
              ),
            ),

            // Product grid
            if (_isLoading)
              SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppDesignSystem.primary,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.65, // Taller cards for product images
                    crossAxisSpacing: AppDesignSystem.spaceSM,
                    mainAxisSpacing: AppDesignSystem.spaceMD,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    if (index >= _filteredProducts.length) return null;
                    final product = _filteredProducts[index];

                    return ProductCard(
                      id: product.id?.toString() ?? '',
                      name: product.name ?? 'Unknown Product',
                      description: product.description ?? '',
                      price: (product.price ?? 0.0).toDouble(),
                      imageUrl:
                          (product.images != null && product.images.isNotEmpty)
                              ? product.images.first
                              : '',
                      category: product.category ?? '',
                      color: product.colors?.cast<String>() ?? [],
                      images: product.images ?? [],
                      brand: product.brand ?? '',
                      countInStock: product.countInStock ?? 0,
                      rating: (product.rating ?? 0.0).toDouble(),
                      numReviews: product.numReviews ?? 0,
                      material: product.material ?? '',
                      discount: (product.discount ?? 0.0).toDouble(),
                      isNew: product.isNew ?? false,
                      isFavorite: wishlistState.isInWishlist(product.id),
                      heroTag: 'section_detail_$index',
                      onPress: () {
                        // Navigate to product detail
                      },
                      onFavorite: () {
                        // Handle favorite toggle
                        final wishlistNotifier = ref.read(
                          wishlistProvider.notifier,
                        );
                        if (wishlistState.isInWishlist(product.id)) {
                          wishlistNotifier.removeFromWishlist(product.id);
                        } else {
                          // Create CartItem from product for wishlist
                          final cartItem = CartItem(
                            id: product.id ?? '',
                            productId: product.id ?? '',
                            name: product.name ?? '',
                            price: (product.price ?? 0.0).toDouble(),
                            quantity: 1,
                            imageUrl:
                                (product.images != null &&
                                        product.images.isNotEmpty)
                                    ? product.images.first
                                    : '',
                            description: product.description ?? '',
                            category: product.category ?? '',
                            color: product.colors?.cast<String>() ?? [],
                            images: product.images ?? [],
                            brand: product.brand ?? '',
                            countInStock: product.countInStock ?? 0,
                            numReviews: product.numReviews ?? 0,
                            rating: (product.rating ?? 0.0).toDouble(),
                            material: product.material ?? '',
                            discount: (product.discount ?? 0.0).toDouble(),
                            isNew: product.isNew ?? false,
                          );
                          wishlistNotifier.addToWishlist(cartItem);
                        }
                      },
                      onAddToCart: () {
                        // Handle add to cart
                        ref
                            .read(cartProviderNotifier.notifier)
                            .addItem(product, 1);
                      },
                    );
                  }, childCount: _filteredProducts.length),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
