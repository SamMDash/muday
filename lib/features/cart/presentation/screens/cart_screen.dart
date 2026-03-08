import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/cart_provider.dart';
import '../widgets/cart_item_widget.dart';
import '../widgets/sticky_checkout_bar.dart';
import '../../../auth/services/auth_service.dart';
import '../../../home/presentation/widgets/product_grid.dart';
import '../../data/models/cart_item.dart';
import '../../../wishlist/presentation/providers/wishlist_provider.dart';
import '../../../shell/presentation/screens/tabs_screen.dart';
import '../../services/recommendations_service.dart';
import '../widgets/coupon_input_widget.dart';
import '../widgets/loading_widgets.dart';
import '../../../products/data/models/product.dart';
import 'package:zemen/shared/widgets/price_display.dart';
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
    
    // Check preview mode
    final authState = ref.watch(authServiceProvider);
    final isPreview = !authState.isAuthenticated || authState.pendingRegistrationFee;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main scrollable content with pull-to-refresh
          RefreshIndicator(
            onRefresh: () async {
              await cartNotifier.fetchCart();
            },
            child: CustomScrollView(
              slivers: [
              // App Bar
              SliverAppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                floating: true,
                pinned: true,
                automaticallyImplyLeading: false,
                title: Text(
                  cartState.items.isEmpty
                      ? 'My Bag'
                      : 'My Bag (${cartState.items.length})',
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                actions: [
                  IconButton(
                    onPressed: () {
                      // Share functionality
                    },
                    icon: const Icon(Icons.share_outlined, color: Colors.black),
                  ),
                  // Temporary clear cart button to fix corrupted data
                  IconButton(
                    onPressed: () async {
                      final shouldClear = await showDialog<bool>(
                        context: context,
                        builder:
                            (context) => AlertDialog(
                              title: const Text('Clear Cart'),
                              content: const Text(
                                'This will remove all items from your cart. Continue?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed:
                                      () => Navigator.of(context).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed:
                                      () => Navigator.of(context).pop(true),
                                  child: const Text('Clear'),
                                ),
                              ],
                            ),
                      );
                      if (shouldClear == true) {
                        await cartNotifier.clearCart();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Cart cleared')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.clear_all, color: Colors.red),
                    tooltip: 'Clear Cart',
                  ),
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
                pinned: false,
                delegate: _TabBarDelegate(
                  tabController: _tabController,
                  minHeight: 48,
                  maxHeight: 48,
                ),
              ),

              // Tab content using consistent approach like wishlist
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 500, // Adequate height for product cards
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
                      message: 'Create an account and subscribe to complete your purchase and enjoy exclusive benefits.',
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

  // Empty cart content as sliver
  Widget _buildEmptyCartSliver() {
    return SliverToBoxAdapter(
      child: Consumer(
        builder: (context, ref, child) {
          final authState = ref.watch(authServiceProvider);

          return Container(
            height: MediaQuery.of(context).size.height * 0.4,
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Enhanced empty cart illustration
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    size: 60,
                    color: Colors.grey[400],
                  ),
                ),

                const SizedBox(height: 32),

                Text(
                  'Your bag is feeling lonely',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                Text(
                  authState.isAuthenticated
                      ? 'Ready to add some style to your life?'
                      : 'Sign in to sync your cart across devices',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 40),

                // Enhanced action buttons
                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () {
                          // Navigate to home screen (tab 0)
                          TabsScreen.navigateToTab(context, 0);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(27),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Start Shopping',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    if (!authState.isAuthenticated) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: OutlinedButton(
                          onPressed: () {
                            // Navigate to login screen
                            context.goNamed('login');
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.grey[300]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(27),
                            ),
                          ),
                          child: const Text(
                            'Sign In to Continue',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 48),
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

        // Cart summary
        if (cartState.items.isNotEmpty)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Subtotal (${cartState.items.length} ${cartState.items.length == 1 ? 'item' : 'items'})',
                      style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                    ),
                    PriceDisplay(
                      cartState.subtotal,
                      sourceCurrency: 'USD',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Shipping',
                      style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                    ),
                    Text(
                      'Calculated at checkout',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),
      ]),
    );
  }

  /// Build favorites tab using wishlist data (same pattern as wishlist screen)
  Widget _buildFavoritesTab() {
    final wishlistState = ref.watch(wishlistProvider);

    if (wishlistState.isLoading) {
      return const ProductGridShimmer(itemCount: 4);
    }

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
      child: ProductGrid(
        products: wishlistState.items,
        isLoading: false,
        createCartItemCallback: _createCartItemFromProduct,
        physics: const NeverScrollableScrollPhysics(),
        heroTagPrefix: 'cart_favorites',
      ),
    );
  }

  /// Build add-ons tab using smart recommendations
  Widget _buildAddOnsTab() {
    final cartState = ref.watch(cartProviderNotifier);

    return FutureBuilder<List<Product>>(
      future: ref
          .read(recommendationsServiceProvider)
          .getAddOns(cartState.items),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ProductGridShimmer(itemCount: 4);
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const EmptyRecommendationsWidget(
            message: 'No add-ons available for your cart',
            icon: Icons.add_shopping_cart,
          );
        }

        final products = snapshot.data!;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ProductGrid(
            products: products,
            isLoading: false,
            createCartItemCallback: _createCartItemFromProduct,
            physics: const NeverScrollableScrollPhysics(),
            heroTagPrefix: 'cart_addons',
          ),
        );
      },
    );
  }

  /// Build recommended tab using smart recommendations
  Widget _buildRecommendedTab() {
    final cartState = ref.watch(cartProviderNotifier);

    return FutureBuilder<List<Product>>(
      future: ref
          .read(recommendationsServiceProvider)
          .getRecommendationsForCart(cartState.items),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ProductGridShimmer(itemCount: 6);
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const EmptyRecommendationsWidget(
            message: 'No recommendations available',
            icon: Icons.lightbulb_outline,
          );
        }

        final products = snapshot.data!;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ProductGrid(
            products: products,
            isLoading: false,
            createCartItemCallback: _createCartItemFromProduct,
            physics: const NeverScrollableScrollPhysics(),
            heroTagPrefix: 'cart_recommended',
          ),
        );
      },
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
      color: realProduct.colors.isNotEmpty ? realProduct.colors : ['Default'],
      images: realProduct.images,
      brand: realProduct.brand,
      countInStock: realProduct.countInStock,
      numReviews: realProduct.numReviews,
      rating: realProduct.rating,
      material: realProduct.material,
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
    return Container(
      color: Colors.white,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        child: TabBar(
          controller: tabController,
          labelColor: Colors.black,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.black,
          indicatorWeight: 2,
          tabs: const [
            Tab(text: 'Favorites'),
            Tab(text: 'Add-ons'),
            Tab(text: 'Recommended'),
          ],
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
