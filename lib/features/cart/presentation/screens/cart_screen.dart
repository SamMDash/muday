import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:go_router/go_router.dart';
import '../providers/cart_provider.dart';
import '../widgets/cart_item_widget.dart';
import '../widgets/sticky_checkout_bar.dart';
import '../../../auth/services/auth_service.dart';
import '../../../auth/presentation/widgets/registration_fee_modal_sheet.dart';
import '../../data/models/cart_item.dart';
import '../../../wishlist/presentation/providers/wishlist_provider.dart';
import '../../../shell/presentation/screens/tabs_screen.dart';
import '../../services/recommendations_service.dart';
import '../widgets/coupon_input_widget.dart';
import '../widgets/loading_widgets.dart';
import '../../../products/data/models/product.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/widgets/product_section.dart';
import 'package:zemen/features/subscription/presentation/widgets/subscription_banner.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(cartProviderNotifier.notifier).fetchCart();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProviderNotifier);
    final cartNotifier = ref.read(cartProviderNotifier.notifier);
    final recommendationPanelHeight = _getRecommendationPanelHeight(context);

    // Check preview mode
    final authState = ref.watch(authServiceProvider);
    final isPreview =
        !authState.isAuthenticated ||
        authState.pendingRegistrationFee ||
        authState.hasLimitedAccess;

    return Scaffold(
      body: Stack(
        children: [
          // Background Pattern Layer
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Gradient Veil for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          // Main scrollable content with pull-to-refresh
          RefreshIndicator(
            onRefresh: () async {
              await cartNotifier.fetchCart();
            },
            child: CustomScrollView(
              slivers: [
                // App Bar with Glassmorphism
                SliverAppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  floating: true,
                  pinned: true,
                  automaticallyImplyLeading: false,
                  flexibleSpace: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.4),
                          border: Border(
                            bottom: BorderSide(
                              color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    cartState.items.isEmpty
                        ? 'CURATED BAG'
                        : 'CURATED BAG (${cartState.items.length})',
                    style: AppDesignSystem.titleMedium.copyWith(
                      color: AppDesignSystem.warmBrown,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      fontSize: 18,
                    ),
                  ),
                  centerTitle: true,
                  actions: [
                    // Clean cart button redesigned
                    if (cartState.items.isNotEmpty)
                      IconButton(
                        onPressed: () async {
                          final shouldClear = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              backgroundColor: AppDesignSystem.warmCream,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              title: Text('Clear Selection', style: AppDesignSystem.titleMedium),
                              content: Text('Would you like to empty your curated selection?', style: AppDesignSystem.bodyMedium),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(false),
                                  child: Text('Keep', style: TextStyle(color: AppDesignSystem.warmBrown)),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(true),
                                  child: const Text('Clear', style: TextStyle(color: AppDesignSystem.error)),
                                ),
                              ],
                            ),
                          );
                          if (shouldClear == true) {
                            await cartNotifier.clearCart();
                          }
                        },
                        icon: const Icon(Icons.delete_sweep_rounded, color: AppDesignSystem.warmBrown),
                        tooltip: 'Clear Cart',
                      ),
                    const SizedBox(width: 8),
                  ],
                ),
                // Cart content
                cartState.items.isEmpty
                    ? _buildEmptyCartSliver()
                    : _buildCartContentSliver(cartState, cartNotifier),

                // Show error widget if there's an error, regardless of cart state
                if (cartState.error != null)
                  SliverToBoxAdapter(
                    child: CartErrorWidget(
                      error: cartState.error!,
                      onRetry: () => cartNotifier.fetchCart(),
                    ),
                  ),

                // Always show tabbed recommendations section
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarDelegate(
                    tabController: _tabController,
                    minHeight: 56,
                    maxHeight: 56,
                  ),
                ),

                // Tab content using consistent approach like wishlist
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: recommendationPanelHeight,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildFavoritesTab(),
                        _buildAddOnsTab(),
                        _buildRecommendedTab(),
                      ],
                    ),
                  ),
                ),

                // Subscription Banner for Preview Mode
                if (isPreview)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: const SubscriptionBanner(
                        title: 'Subscribe to Checkout',
                        message:
                            'Create an account and subscribe to complete your purchase and enjoy exclusive benefits.',
                      ),
                    ),
                  ),

                // Bottom padding for checkout bar (only when cart has items)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height:
                        cartState.items.isNotEmpty
                            ? 100
                            : 20, // Reduced from 120 to 100 since checkout bar is now shorter
                  ), // Space for sticky checkout bar or just padding
                ),
              ],
            ),
          ),

          // Sticky checkout bar at bottom
          if (cartState.items.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: StickyCheckoutBar(
                total: cartState.total,
                subtotal: cartState.subtotal,
                discountAmount: cartState.discountAmount,
                onCheckout: () {
                  // Navigate to checkout shipping screen
                  GoRouter.of(context).push('/checkout/shipping');
                },
              ),
            ),
        ],
      ),
    );
  }

  double _getRecommendationPanelHeight(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;

    if (isMobile) {
      return screenHeight * 0.62;
    }
    return screenHeight * 0.58;
  }

  Widget _buildEmptyCartSliver() {
    return SliverToBoxAdapter(
      child: Consumer(
        builder: (context, ref, child) {
          final authState = ref.watch(authServiceProvider);

          return Container(
            height: MediaQuery.of(context).size.height * 0.6,
            padding: const EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXL),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.all(AppDesignSystem.space2XL),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(AppDesignSystem.radiusLG),
                        border: Border.all(
                          color: Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppDesignSystem.spaceLG),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.warmGold.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              size: 64,
                              color: AppDesignSystem.warmGold,
                            ),
                          ),
                          const SizedBox(height: AppDesignSystem.spaceXL),
                          Text(
                            'Your bag is feeling lonely',
                            style: AppDesignSystem.titleLarge.copyWith(
                              color: AppDesignSystem.warmBrown,
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppDesignSystem.spaceSM),
                          Text(
                            authState.isAuthenticated
                                ? 'Ready to add some cultural elegance to your collection?'
                                : 'Sign in to sync your curated items across devices',
                            style: AppDesignSystem.bodyMedium.copyWith(
                              color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                            ),
                            textAlign: TextAlign.center,
                          ),
                            if (authState.hasLimitedAccess) ...[
                              const SizedBox(height: AppDesignSystem.spaceLG),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.black.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.lock_outline,
                                          size: 18,
                                          color: Colors.black,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Checkout is locked',
                                          style: AppDesignSystem.labelLarge.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'You can keep browsing, but payment is required to place orders.',
                                      style: AppDesignSystem.bodySmall.copyWith(
                                        color: AppDesignSystem.warmBrown.withValues(alpha: 0.75),
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton(
                                        onPressed: () async {
                                          await showRegistrationFeeModalSheet(context);
                                        },
                                        child: const Text('Unlock Checkout'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          const SizedBox(height: AppDesignSystem.space2XL),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppDesignSystem.warmGold, Color(0xFFE5C158)],
                                ),
                                borderRadius: BorderRadius.circular(27),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: () => TabsScreen.navigateToTab(context, 0),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                                ),
                                child: Text(
                                  'Explore Collection',
                                  style: AppDesignSystem.labelLarge.copyWith(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (!authState.isAuthenticated) ...[
                            const SizedBox(height: AppDesignSystem.spaceMD),
                            TextButton(
                              onPressed: () => context.goNamed('login'),
                              child: Text(
                                'Sign In to Continue',
                                style: AppDesignSystem.labelMedium.copyWith(
                                  color: AppDesignSystem.warmBrown,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Cart content as sliver
  Widget _buildCartContentSliver(
    CartState cartState,
    CartNotifier cartNotifier,
  ) {
    final authState = ref.watch(authServiceProvider);

    return SliverList(
      delegate: SliverChildListDelegate([
        // Loading indicator
        if (cartState.isLoading)
          ...List.generate(3, (index) => const CartItemShimmer()),

        // Sync notification - only show if user is not authenticated
        if (!authState.isAuthenticated &&
            !cartState.isLoading &&
            cartState.error == null)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue[100]!),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue[700]),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.start,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        "Don't lose your bag! ",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue[800],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          GoRouter.of(context).goNamed('login');
                        },
                        child: Text(
                          'Sign in',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      Text(
                        ' to sync it to your account.',
                        style: TextStyle(fontSize: 14, color: Colors.blue[800]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Cart items
        ...cartState.items.map<Widget>((item) => CartItemWidget(item: item)),

        // Coupon input widget
        if (cartState.items.isNotEmpty) const CouponInputWidget(),

        // Cart summary redesigned with glassmorphism
        if (cartState.items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    children: [
                      _buildSummaryRow(
                        'Subtotal',
                        cartState.subtotal,
                        isBold: false,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Shipping',
                            style: AppDesignSystem.bodyMedium.copyWith(
                              color: AppDesignSystem.warmBrown.withValues(alpha: 0.7),
                            ),
                          ),
                          Text(
                            'Calculated at checkout',
                            style: AppDesignSystem.labelSmall.copyWith(
                              color: AppDesignSystem.warmGold,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      if (cartState.appliedDiscount != null) ...[
                        const Divider(height: 24, color: AppDesignSystem.warmGold),
                        _buildSummaryRow(
                          'Discount (${cartState.appliedDiscount!.discount.code})',
                          -cartState.discountAmount,
                          isDiscount: true,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

        const SizedBox(height: 16),
      ]),
    );
  }

  /// Build favorites tab using wishlist data (same pattern as wishlist screen)
  Widget _buildFavoritesTab() {
    final wishlistState = ref.watch(wishlistProvider);

    if (wishlistState.error != null) {
      return CartErrorWidget(
        error: wishlistState.error!,
        onRetry: () {
          // Retry wishlist fetch
        },
      );
    }

    if (wishlistState.items.isEmpty) {
      return const EmptyRecommendationsWidget(
        message:
            'No favorites yet\nAdd items to your wishlist to see them here',
        icon: Icons.favorite_border,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProductSection(
        products: wishlistState.items,
        isLoading: wishlistState.isLoading,
        heroTagPrefix: 'cart_favorites',
        createCartItemCallback: _createCartItemFromProduct,
      ),
    );
  }

  /// Build add-ons tab using smart recommendations
  Widget _buildAddOnsTab() {
    final cartState = ref.watch(cartProviderNotifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProductSection(
        futureProducts: ref
            .read(recommendationsServiceProvider)
            .getAddOns(cartState.items),
        heroTagPrefix: 'cart_addons',
        createCartItemCallback: _createCartItemFromProduct,
        emptyMessage: 'No add-ons available for your cart',
      ),
    );
  }

  /// Build recommended tab using smart recommendations
  Widget _buildRecommendedTab() {
    final cartState = ref.watch(cartProviderNotifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProductSection(
        futureProducts: ref
            .read(recommendationsServiceProvider)
            .getRecommendationsForCart(cartState.items),
        heroTagPrefix: 'cart_recommended',
        createCartItemCallback: _createCartItemFromProduct,
        emptyMessage: 'No recommendations available',
      ),
    );
  }

  Widget _buildSummaryRow(String label, double value, {bool isBold = false, bool isDiscount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: (isBold ? AppDesignSystem.titleSmall : AppDesignSystem.bodyMedium).copyWith(
            color: AppDesignSystem.warmBrown.withValues(alpha: 0.8),
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w600,
          ),
        ),
        PriceDisplay(
          value,
          sourceCurrency: 'ETB',
          style: (isBold ? AppDesignSystem.titleSmall : AppDesignSystem.bodyMedium).copyWith(
            color: isDiscount ? AppDesignSystem.error : AppDesignSystem.warmBrown,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  /// Convert Product to CartItem for adding to cart
  CartItem _createCartItemFromProduct(dynamic product) {
    // If it's already a CartItem, return it as-is
    if (product is CartItem) {
      return product;
    }

    // Otherwise, convert Product to CartItem
    final realProduct = product as Product;

    return CartItem(
      id: realProduct.id,
      productId: realProduct.id,
      name: realProduct.name,
      price: realProduct.price,
      quantity: 1,
      imageUrl: realProduct.images.isNotEmpty ? realProduct.images[0] : '',
      description: realProduct.description,
      category: realProduct.category,
      color: const <String>[],
      images: realProduct.images,
      brand: realProduct.brand,
      countInStock: realProduct.countInStock,
      numReviews: realProduct.numReviews,
      rating: realProduct.rating,
      manufacturer: realProduct.manufacturer,
      discount: realProduct.discount ?? 0.0,
      isNew: realProduct.isNew,
    );
  }
}

/// Custom delegate for the tab bar header
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabController tabController;
  final double minHeight;
  final double maxHeight;

  _TabBarDelegate({
    required this.tabController,
    required this.minHeight,
    required this.maxHeight,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: Colors.white.withValues(alpha: 0.6),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: TabBar(
              controller: tabController,
              labelColor: AppDesignSystem.warmBrown,
              unselectedLabelColor: AppDesignSystem.warmBrown.withValues(alpha: 0.5),
              indicatorColor: AppDesignSystem.warmGold,
              indicatorWeight: 3,
              labelStyle: AppDesignSystem.labelMedium.copyWith(fontWeight: FontWeight.w800),
              unselectedLabelStyle: AppDesignSystem.labelMedium,
              tabs: const [
                Tab(text: 'Favorites'),
                Tab(text: 'Add-ons'),
                Tab(text: 'Recommended'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return false;
  }
}
