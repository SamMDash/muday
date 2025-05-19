import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/providers/product_provider.dart';
import 'package:zemen/providers/recommendation_provider.dart';
import 'package:zemen/screens/tabs/home_screen/widgets/index.dart';
import 'package:zemen/screens/shared/product_detail_screen.dart';
import 'package:zemen/providers/cart_provider.dart';
import 'package:zemen/providers/wishlist_provider.dart';
import 'package:zemen/utils/responsive_layout.dart';
import 'package:zemen/models/cart_item.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  
  final List<Map<String, dynamic>> _mainCategories = [
    {'name': 'WOMEN', 'isSelected': true},
    {'name': 'PLUS+CURVE', 'isSelected': false},
    {'name': 'MEN', 'isSelected': false},
    {'name': 'KIDS', 'isSelected': false},
    {'name': 'BEAUTY', 'isSelected': false},
  ];
  
  final List<Map<String, dynamic>> _subCategories = [
    {'name': 'NEW IN', 'isSelected': true},
    {'name': 'CLOTHING', 'isSelected': false},
    {'name': 'SALE', 'isSelected': false},
    {'name': 'NOVA DEALS', 'isSelected': false},
    {'name': 'GIRLS', 'isSelected': false},
    {'name': 'BOYS', 'isSelected': false},
  ];
  
  final List<Map<String, dynamic>> _quickFilters = [
    {'name': 'NEW IN', 'isSelected': true},
    {'name': 'SALE', 'isSelected': false},
    {'name': 'MATCHING SETS', 'isSelected': false},
    {'name': 'GRAPHICS', 'isSelected': false},
  ];

  bool _showScrollToTop = false;
  bool _isCategorySticky = false;
  bool _isLoadingMore = false;
  int _productsToShow = 8;

  @override
  void initState() {
    super.initState();
    _initializeData();
    
    // Add scroll listener for scroll-to-top functionality and sticky headers
    _scrollController.addListener(() {
      final showScrollToTop = _scrollController.position.pixels > 800;
      final shouldMakeSticky = _scrollController.position.pixels > 80;
      
      if (showScrollToTop != _showScrollToTop || shouldMakeSticky != _isCategorySticky) {
        setState(() {
          _showScrollToTop = showScrollToTop;
          _isCategorySticky = shouldMakeSticky;
        });
      }
    });
  }
  
  void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
      ref.read(recommendationProvider.notifier).fetchRecommendations(limit: 10);
    });
  }
  
  void _selectMainCategory(int index) {
    setState(() {
      for (var i = 0; i < _mainCategories.length; i++) {
        _mainCategories[i]['isSelected'] = i == index;
      }
    });
  }
  
  void _selectSubCategory(int index) {
    setState(() {
      for (var i = 0; i < _subCategories.length; i++) {
        _subCategories[i]['isSelected'] = i == index;
      }
    });
  }
  
  void _selectQuickFilter(int index) {
    setState(() {
      for (var i = 0; i < _quickFilters.length; i++) {
        _quickFilters[i]['isSelected'] = i == index;
      }
    });
  }
  
  void _loadMoreProducts() {
    setState(() {
      _isLoadingMore = true;
    });
    
    // Load 4 more products
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _productsToShow += 4;
        _isLoadingMore = false;
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final productState = ref.watch(productProvider);
    final wishlistState = ref.watch(wishlistProvider);
    final cartNotifier = ref.read(cartProviderNotifier.notifier);
    final wishlistNotifier = ref.read(wishlistProvider.notifier);
    
    // Get responsive settings based on device type
    final padding = ResponsiveLayout.getHorizontalPadding(context);
    final isDesktop = context.isDesktop;
    final isTablet = context.isTablet;
    final isMobile = context.isMobile;
    
    // Determine grid settings based on screen size
    final crossAxisCount = ResponsiveLayout.getCrossAxisCount(context, defaultCount: 2);
    final gridSpacing = ResponsiveLayout.getGridSpacing(context);
    final childAspectRatio = ResponsiveLayout.getChildAspectRatio(context);

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Space for the sticky app bar when it becomes sticky
              SliverToBoxAdapter(
                child: SizedBox(height: _isCategorySticky ? 50 : 0),
              ),
              
              // Non-sticky app bar (only shown when not sticky)
              SliverToBoxAdapter(
                child: _isCategorySticky ? SizedBox.shrink() : CustomSearchBar(),
              ),
              
              // Space for main categories when not sticky
              SliverToBoxAdapter(
                child: SizedBox(height: _isCategorySticky ? 0 : 48),
              ),
              
              // Space for subcategories when not sticky
              SliverToBoxAdapter(
                child: SizedBox(height: _isCategorySticky ? 0 : 40),
              ),
              
              // Main content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top promotion banner
                    PromotionBanner(
                      title: "NEW STYLES ADDED",
                      subtitle: "60-90% OFF SALE",
                      buttonText: "SHOP NOW",
                      routePath: "/products/flash-sales",
                    ),
                    
                    // Shop the Latest section
                    Padding(
                      padding: EdgeInsets.only(
                        left: padding.left, 
                        top: isMobile ? 20 : 30, 
                        bottom: isMobile ? 16 : 20, 
                        right: padding.right
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isDesktop ? 1200 : double.infinity,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Shop the Latest",
                              style: TextStyle(
                                fontSize: context.responsiveFontSize(18),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.push('/products/new-arrivals'),
                              child: Text(
                                "See All",
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  decoration: TextDecoration.underline,
                                  fontSize: context.responsiveFontSize(14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    // Quick filters row
                    if (!_isCategorySticky)
                      QuickFilters(
                        filters: _quickFilters,
                        onFilterSelected: _selectQuickFilter,
                      ),
                  ],
                ),
              ),
              
              // Featured product grid
              SliverPadding(
                padding: padding,
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isDesktop ? crossAxisCount : (isTablet ? 3 : 2),
                    childAspectRatio: childAspectRatio,
                    mainAxisSpacing: gridSpacing,
                    crossAxisSpacing: gridSpacing,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (productState.isLoading) {
                        return _buildShimmerLoading();
                      }
                      
                      if (index >= productState.products.length) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      final product = productState.products[index];
                      final isInWishlist = wishlistState.isInWishlist(product.id);
                      
                      // Determine if a product is new (using default logic since createdAt isn't available)
                      // This could be based on other criteria like product id, release date, or just a flag in the product model
                      final isNew = product.isNew || 
                                   (product.id.length > 5 && int.tryParse(product.id.substring(0, 6)) != null ? 
                                    int.parse(product.id.substring(0, 6)) > DateTime.now().millisecondsSinceEpoch ~/ 100000000 : false);
                      
                      return FashionProductCard(
                        name: product.name,
                        price: product.price,
                        imageUrl: product.images.isNotEmpty ? product.images[0] : '',
                        discount: product.discount ?? 0,
                        isNew: isNew,
                        isWishlisted: isInWishlist,
                        colors: product.color, // Pass color data from server
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProductDetailScreen(
                                productId: product.id,
                                heroTag: 'product_${product.id}',
                              ),
                            ),
                          );
                        },
                        onFavorite: () {
                          if (isInWishlist) {
                            wishlistNotifier.removeFromWishlist(product.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Removed from wishlist')),
                            );
                          } else {
                            wishlistNotifier.addToWishlist(
                              _createWishlistItem(product),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Added to wishlist')),
                            );
                          }
                        },
                        onAddToCart: () {
                          cartNotifier.addToCart(_createCartItem(product));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Added to cart')),
                          );
                        },
                      );
                    },
                    childCount: productState.isLoading ? 4 : 
                               (productState.products.length > _productsToShow ? 
                                _productsToShow : productState.products.length),
                  ),
                ),
              ),
              
              // Load More Button
              SliverToBoxAdapter(
                child: LoadMoreButton(
                  isLoading: _isLoadingMore,
                  onPressed: productState.products.length > _productsToShow ? _loadMoreProducts : null,
                ),
              ),
              
              // Bottom padding to avoid content being hidden by navigation bar
              SliverToBoxAdapter(
                child: SizedBox(height: isMobile ? 70 : 90),
              ),
            ],
          ),
          
          // Sticky app bar with search
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _isCategorySticky ? 1.0 : 0.0,
              child: Container(
                color: Colors.white,
                child: CustomSearchBar(),
              ),
            ),
          ),
          
          // Sticky main categories
          Positioned(
            top: _isCategorySticky ? 50 : -200,  // Adjusted to appear below sticky search bar
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _isCategorySticky ? 1.0 : 0.0,
              child: Container(
                color: Colors.white,
                child: Column(
                  children: [
                    // Main categories row
                    CategoryNavigation(
                      categories: _mainCategories,
                      onCategorySelected: _selectMainCategory,
                      isSticky: true,
                    ),
                    
                    // Subcategories row
                    SubcategoryNavigation(
                      subcategories: _subCategories,
                      onSubcategorySelected: _selectSubCategory,
                    ),
                    
                    // Quick filters (sticky version)
                    QuickFilters(
                      filters: _quickFilters,
                      onFilterSelected: _selectQuickFilter,
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Non-sticky headers (initial view)
          Positioned(
            top: 56, // Below app bar
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _isCategorySticky ? 0.0 : 1.0,
              child: Container(
                color: Colors.white,
                child: Column(
                  children: [
                    // Main categories row
                    CategoryNavigation(
                      categories: _mainCategories,
                      onCategorySelected: _selectMainCategory,
                    ),
                    
                    // Subcategories row
                    SubcategoryNavigation(
                      subcategories: _subCategories,
                      onSubcategorySelected: _selectSubCategory,
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Scroll to top button - show when scrolled down
          if (_showScrollToTop)
            Positioned(
              bottom: 90,
              right: 16,
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Colors.black.withAlpha((0.7 * 255).toInt()),
                onPressed: () {
                  _scrollController.animateTo(
                    0,
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                  );
                },
                child: const Icon(Icons.arrow_upward, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
  
  // Helper method to create cart item from product
  CartItem _createCartItem(dynamic product) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: 1,
      imageUrl: product.images.isNotEmpty ? product.images[0] : '',
      description: product.description,
      category: product.category,
      color: product.color ?? [],
      images: product.images,
      brand: product.brand ?? 'Unknown',
      countInStock: product.countInStock ?? 0,
      numReviews: product.numReviews ?? 0,
      rating: product.rating ?? 0.0,
      material: product.material ?? 'Not specified',
    );
  }
  
  // Helper method to create wishlist item from product
  CartItem _createWishlistItem(dynamic product) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: 1,
      imageUrl: product.images.isNotEmpty ? product.images[0] : '',
      description: product.description,
      category: product.category,
      color: product.color ?? [],
      images: product.images,
      brand: product.brand ?? 'Unknown',
      countInStock: product.countInStock ?? 0,
      numReviews: product.numReviews ?? 0,
      rating: product.rating ?? 0.0,
      material: product.material ?? 'Not specified',
    );
  }
  
  // Shimmer loading effect for product cards
  Widget _buildShimmerLoading() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image placeholder
          AspectRatio(
            aspectRatio: 0.9,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Title placeholder
          Container(
            height: 14,
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Price placeholder
          Container(
            height: 14,
            width: 80,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Color options placeholder
          Row(
            children: List.generate(
              3,
              (index) => Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.only(left: 8, right: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}