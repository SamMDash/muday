import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/cart/presentation/widgets/cart_item_widget.dart';
import 'package:zemen/features/cart/presentation/widgets/simple_product_card.dart';
import 'package:zemen/features/cart/presentation/widgets/sticky_checkout_bar.dart';
import 'package:zemen/features/cart/presentation/widgets/discount_code_section.dart';
import 'package:zemen/features/auth/services/auth_service.dart';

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
              ),

              // Cart content
              cartState.items.isEmpty
                  ? _buildEmptyCartSliver()
                  : _buildCartContentSliver(cartState, cartNotifier),

              // Tabbed recommendations section
              SliverPersistentHeader(
                pinned: false,
                delegate: _TabBarDelegate(
                  tabController: _tabController,
                  minHeight: 48,
                  maxHeight: 48,
                ),
              ),

              // Tab content
              SliverFillRemaining(
                hasScrollBody: false,
                child: SizedBox(
                  height: 400, // Fixed height for tab content
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildTabContent(_getFavoriteProducts()),
                      _buildTabContent(_getAddOnProducts()),
                      _buildTabContent(_getRecommendedProducts()),
                    ],
                  ),
                ),
              ),              // Bottom padding for checkout bar
              if (cartState.items.isNotEmpty)
                const SliverToBoxAdapter(
                  child: SizedBox(height: 120), // Space for sticky checkout bar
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
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Consumer(
        builder: (context, ref, child) {
          final authState = ref.watch(authServiceProvider);
          
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Your bag is empty.',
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
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      // Navigate to shop
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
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
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () {
                        // Navigate to sign in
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
      delegate: SliverChildListDelegate([
        // Sync notification - only show if user is not authenticated
        if (!authState.isAuthenticated)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    "Don't lose your bag! Sync it to your email.",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  child: const Text(
                    'email',
                    style: TextStyle(
                      decoration: TextDecoration.underline,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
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
    );
  }  // Tab content builder
  Widget _buildTabContent(List<Map<String, dynamic>> products) {
    if (products.isEmpty) {
      return const Center(
        child: Text(
          'No items available',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Determine number of columns based on screen width
          final screenWidth = constraints.maxWidth;
          final isSmallScreen = screenWidth < 600; // Small screen threshold
          final crossAxisCount = isSmallScreen ? 3 : 4;
          
          // Calculate item width and adjust aspect ratio accordingly
          final itemWidth = (screenWidth - 32 - ((crossAxisCount - 1) * 12)) / crossAxisCount;
          final aspectRatio = itemWidth / (itemWidth * 1.4); // Height is 1.4x width
          
          return Column(
            children: [
              Expanded(
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(), // Disable grid scrolling
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: aspectRatio,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return SimpleProductCard(
                      name: product['name'] ?? 'Product Name',
                      price: product['price']?.toDouble() ?? 0.0,
                      originalPrice: product['originalPrice']?.toDouble(),
                      imageUrl: product['image'],
                      onTap: () {
                        // Navigate to product detail
                      },
                      onAddToBag: () {
                        // Add to cart functionality
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${product['name']} added to bag'),
                            duration: const Duration(seconds: 2),
                            backgroundColor: Colors.green[700],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              
              // See all button (optional)
              if (products.length > 6)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: TextButton(
                        onPressed: () {
                          // Navigate to see all products
                        },
                        child: const Text(
                          'See all',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }









  // Mock data for favorites tab
  List<Map<String, dynamic>> _getFavoriteProducts() {
    return [
      {
        'name': 'Denim Maxi Dress',
        'price': 34.00,
        'originalPrice': 43.00,
        'image': null,
      },
    ];
  }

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
