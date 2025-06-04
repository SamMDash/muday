import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/cart/presentation/widgets/cart_item_widget.dart';
import 'package:zemen/features/cart/presentation/widgets/sticky_checkout_bar.dart';
import 'package:zemen/features/cart/presentation/widgets/discount_code_section.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

/// Simple mock product class for cart recommendations
class MockProduct {
  final String id;
  final String name;
  final double price;
  final List<String> images;
  final String description;
  final String category;
  final List<String> colors;
  final String brand;
  final int countInStock;
  final int numReviews;
  final double rating;
  final String material;
  final double? discount;
  final bool isNew;

  MockProduct({
    required this.id,
    required this.name,
    required this.price,
    this.images = const [],
    this.description = '',
    this.category = '',
    this.colors = const [],
    this.brand = '',
    this.countInStock = 10,
    this.numReviews = 0,
    this.rating = 0.0,
    this.material = '',
    this.discount,
    this.isNew = false,
  });

  /// Convert map data to MockProduct
  factory MockProduct.fromMap(Map<String, dynamic> data, int index) {
    return MockProduct(
      id: 'mock_${index}_${data['name']?.replaceAll(' ', '_').toLowerCase()}',
      name: data['name'] ?? 'Product',
      price: data['price']?.toDouble() ?? 0.0,
      images: data['image'] != null ? [data['image']] : [],
      discount: data['originalPrice'] != null 
          ? ((data['originalPrice'] - data['price']) / data['originalPrice'] * 100).toDouble()
          : null,
      isNew: data['isNew'] ?? false,
    );  }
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

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main scrollable content
          CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                floating: true,
                pinned: true,
                automaticallyImplyLeading: false,
                title: Text(
                  cartState.items.isEmpty ? 'My Bag' : 'My Bag (${cartState.items.length})',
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
                    icon: const Icon(
                      Icons.share_outlined,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),              // Cart content
              cartState.items.isEmpty
                  ? _buildEmptyCartSliver()
                  : _buildCartContentSliver(cartState, cartNotifier),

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
              
              // Bottom padding for checkout bar (only when cart has items)
              SliverToBoxAdapter(
                child: SizedBox(height: cartState.items.isNotEmpty ? 120 : 20), // Space for sticky checkout bar or just padding
              ),
            ],
          ),

          // Sticky checkout bar at bottom
          if (cartState.items.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: StickyCheckoutBar(
                total: cartState.total,
                onCheckout: () {
                  // Navigate to checkout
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
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 80,
                  color: Colors.black,
                ),
                SizedBox(height: 24),
                const Text(
                  'Your bag is empty',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  authState.isAuthenticated 
                      ? 'Ready to start shopping?'
                      : 'Have an account? Sign in to view your bag',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 32),
                  // Start shopping button
                SizedBox(
                  width: 200,
                  height: 50,
                  child: ElevatedButton(onPressed: () {
                      // Navigate to home screen (tab 0)
                      TabsScreen.navigateToTab(context, 0);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: const Text(
                      'Start shopping',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                
                // Only show sign in button if user is not authenticated
                if (!authState.isAuthenticated) ...[
                  const SizedBox(height: 16),
                    // Sign in button
                  SizedBox(
                    width: 200,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () {
                        // Navigate to login screen
                        context.goNamed('login');
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey[300]!),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        'Sign in',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
  // Cart content as sliver
  Widget _buildCartContentSliver(cartState, cartNotifier) {
    final authState = ref.watch(authServiceProvider);
    
    return SliverList(
      delegate: SliverChildListDelegate([        // Sync notification - only show if user is not authenticated
        if (!authState.isAuthenticated)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    "Don't lose your bag! Sync it to ",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      GoRouter.of(context).goNamed('login');
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'your email.',
                      style: TextStyle(
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Cart items
        ...cartState.items.map<Widget>((item) => CartItemWidget(item: item)),

        // Discount code section
        DiscountCodeSection(
          onApplyDiscount: () {
            // Handle discount application
          },
        ),
      ]),
    );  }

  /// Build favorites tab using wishlist data (same pattern as wishlist screen)
  Widget _buildFavoritesTab() {
    final wishlistState = ref.watch(wishlistProvider);

    return wishlistState.isLoading
        ? const Center(child: CircularProgressIndicator())
        : wishlistState.error != null
            ? Center(child: Text('Error: ${wishlistState.error}'))
            : wishlistState.items.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.favorite_border,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No favorites yet',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: ProductGrid(
                      products: wishlistState.items,
                      isLoading: false,
                      createCartItemCallback: (item) => item as CartItem,
                      physics: const NeverScrollableScrollPhysics(),
                      heroTagPrefix: 'cart_favorites',
                    ),
                  );
  }
  /// Build add-ons tab using mock data (same pattern as wishlist screen)
  Widget _buildAddOnsTab() {
    final addOnProductsData = _getAddOnProducts();
    
    if (addOnProductsData.isEmpty) {
      return const Center(
        child: Text(
          'No add-ons available',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey,
          ),
        ),
      );
    }

    // Convert map data to MockProduct objects
    final products = addOnProductsData.asMap().entries.map((entry) {
      return MockProduct.fromMap(entry.value, entry.key);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProductGrid(
        products: products,
        isLoading: false,
        maxItems: 6,
        createCartItemCallback: _createCartItemFromMockProduct,
        physics: const NeverScrollableScrollPhysics(),
        heroTagPrefix: 'cart_addons',
      ),
    );
  }
  /// Build recommended tab using mock data (same pattern as wishlist screen)
  Widget _buildRecommendedTab() {
    final recommendedProductsData = _getRecommendedProducts();
    
    if (recommendedProductsData.isEmpty) {
      return const Center(
        child: Text(
          'No recommendations available',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey,
          ),
        ),
      );
    }

    // Convert map data to MockProduct objects
    final products = recommendedProductsData.asMap().entries.map((entry) {
      return MockProduct.fromMap(entry.value, entry.key);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProductGrid(
        products: products,
        isLoading: false,
        maxItems: 6,
        createCartItemCallback: _createCartItemFromMockProduct,
        physics: const NeverScrollableScrollPhysics(),
        heroTagPrefix: 'cart_recommended',
      ),
    );
  }

  /// Convert MockProduct to CartItem for adding to cart
  CartItem _createCartItemFromMockProduct(dynamic product) {
    final mockProduct = product as MockProduct;
    return CartItem(
      id: mockProduct.id,
      productId: mockProduct.id,
      name: mockProduct.name,
      price: mockProduct.price,
      quantity: 1,
      imageUrl: mockProduct.images.isNotEmpty ? mockProduct.images[0] : '',
      description: mockProduct.description,
      category: mockProduct.category,
      color: mockProduct.colors,
      images: mockProduct.images,
      brand: mockProduct.brand,
      countInStock: mockProduct.countInStock,
      numReviews: mockProduct.numReviews,
      rating: mockProduct.rating,
      material: mockProduct.material,
      discount: mockProduct.discount ?? 0.0,
      isNew: mockProduct.isNew,
    );  }

  // Mock data for add-ons tab
  List<Map<String, dynamic>> _getAddOnProducts() {
    return [
      {
        'name': 'Basic White Tee',
        'price': 9.00,
        'originalPrice': 17.00,
        'image': null,
      },
      {
        'name': 'Curved Hem Dress',
        'price': 34.00,
        'originalPrice': 43.00,
        'image': null,
      },
      {
        'name': 'High Waist Shorts',
        'price': 6.00,
        'originalPrice': 11.00,
        'image': null,
      },
      {
        'name': 'Sheer Tights',
        'price': 9.00,
        'originalPrice': 17.00,
        'image': null,
      },
      {
        'name': 'Long Sleeve Jumpsuit',
        'price': 16.00,
        'originalPrice': 20.00,
        'image': null,
      },
      {
        'name': 'Jogger Set',
        'price': 6.00,
        'originalPrice': 13.00,
        'image': null,
      },
    ];
  }

  // Mock data for recommended tab
  List<Map<String, dynamic>> _getRecommendedProducts() {
    return [
      {
        'name': 'Zip Up Tracksuit',
        'price': 28.00,
        'originalPrice': 34.00,
        'image': null,
      },
      {
        'name': 'Off Shoulder Dress',
        'price': 22.00,
        'originalPrice': 43.00,
        'image': null,
      },
      {
        'name': 'Gift Card',
        'price': 3.00,
        'image': null,
      },
      {
        'name': 'Makeup Set',
        'price': 14.00,
        'originalPrice': 29.00,
        'image': null,
        'hasOffer': true,
      },
      {
        'name': 'Blazer Dress',
        'price': 24.00,
        'originalPrice': 34.00,
        'image': null,
      },
      {
        'name': 'Wide Leg Jeans',
        'price': 23.00,
        'originalPrice': 33.00,
        'image': null,
      },
    ];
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
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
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
