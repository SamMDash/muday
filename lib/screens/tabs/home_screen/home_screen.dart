import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:zemen/constants/theme.dart' show darkBackgroundColor, backgroundColor;
import 'package:zemen/providers/product_provider.dart';
import 'package:zemen/providers/theme_provider.dart';
import 'package:zemen/providers/recommendation_provider.dart';
import 'package:zemen/widgets/product_card.dart';
import 'package:zemen/widgets/header_widget.dart';
import 'package:zemen/widgets/skeleton_loading.dart';
import 'package:zemen/screens/shared/product_detail_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/screens/tabs/tabs_screen.dart';
import 'package:zemen/services/authentication/core/auth_service.dart';
import 'package:zemen/screens/auth/login_signup_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isAppBarVisible = true;
  
  final List<String> _bannerImages = [
    'https://images.unsplash.com/photo-1567401893414-76b7b1e5a7a5?w=800&auto=format',
    'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=800&auto=format',
    'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?w=800&auto=format',
    'https://images.unsplash.com/photo-1550614000-4895a10e1bfd?w=800&auto=format',
  ];

  int _currentBannerIndex = 0;
  final List<Map<String, dynamic>> _categories = [
    {'name': 'All', 'icon': Icons.apps},
    {'name': 'Women', 'icon': Icons.girl},
    {'name': 'Men', 'icon': Icons.man},
    {'name': 'Kids', 'icon': Icons.child_care},
    {'name': 'Accessories', 'icon': Icons.watch},
    {'name': 'Beauty', 'icon': Icons.spa},
    {'name': 'Sale', 'icon': Icons.local_offer},
  ];
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _initializeData();
    _setupScrollListener();
  }
  
  void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
      ref.read(recommendationProvider.notifier).fetchRecommendations(limit: 10);
    });
  }
  
  void _setupScrollListener() {
    _scrollController.addListener(() {
      if (_scrollController.position.pixels > 10 && _isAppBarVisible) {
        setState(() {
          _isAppBarVisible = false;
        });
      } else if (_scrollController.position.pixels <= 10 && !_isAppBarVisible) {
        setState(() {
          _isAppBarVisible = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  Widget _buildBannerSlider() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: CarouselSlider(
            items: _bannerImages.map((url) => _buildBannerItem(url)).toList(),
            options: CarouselOptions(
              autoPlay: true,
              enlargeCenterPage: true,
              aspectRatio: MediaQuery.of(context).size.width > 768 ? 2.5 : 1.3,
              viewportFraction: 1.0,
              onPageChanged: (index, reason) {
                setState(() => _currentBannerIndex = index);
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildBannerIndicator(),
      ],
    );
  }

  Widget _buildBannerItem(String url) {
    return Stack(
      children: [
        // Shimmer loading for image
        Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.grey.shade200,
        ),
        
        // Image with shimmer loading effect
        CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          placeholder: (context, url) => Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(color: Colors.white),
          ),
          errorWidget: (context, url, error) => const Icon(Icons.error),
        ),
        
        // Content overlay with gradient
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black.withAlpha((0.7 * 255).toInt())],
            ),
          ),
        ),
        
        // Content (text and buttons)
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getBannerTitle(_currentBannerIndex),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        offset: Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _getBannerSubtitle(_currentBannerIndex),
                  style: TextStyle(
                    color: Colors.white.withAlpha((0.9 * 255).toInt()),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    shadows: [
                      const Shadow(
                        color: Colors.black54,
                        offset: Offset(0, 1),
                        blurRadius: 2,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: () => context.push('/products/featured'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 4,
                      ),
                      child: const Text(
                        'Shop Now', 
                        style: TextStyle(
                          fontSize: 16, 
                          fontWeight: FontWeight.bold
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: () => context.push('/products/new-arrivals'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: const Row(
                        children: [
                          Text('View Collection', style: TextStyle(fontSize: 15)),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward_ios, size: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _getBannerTitle(int index) {
    switch (index) {
      case 0: return 'Summer Collection';
      case 1: return 'New Arrivals';
      case 2: return 'Sale Up To 70%';
      case 3: return 'Exclusive Offers';
      default: return 'Featured Collection';
    }
  }

  String _getBannerSubtitle(int index) {
    switch (index) {
      case 0: return 'Discover the latest trends for the season';
      case 1: return 'Fresh styles just for you';
      case 2: return 'Limited time discount on selected items';
      case 3: return 'Member exclusive deals this weekend only';
      default: return 'Find your perfect style';
    }
  }

  Widget _buildBannerIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: _bannerImages.asMap().entries.map((entry) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: _currentBannerIndex == entry.key ? 18 : 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: _currentBannerIndex == entry.key
                ? Theme.of(context).primaryColor
                : Colors.grey.withAlpha((0.4 * 255).toInt()),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryChips() {
    return Container(
      height: 100,
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category['name'];
          
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategory = category['name'];
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected 
                          ? Theme.of(context).primaryColor 
                          : Theme.of(context).cardColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(25),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      category['icon'],
                      color: isSelected 
                          ? Colors.white 
                          : Theme.of(context).colorScheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    category['name'],
                    style: TextStyle(
                      color: isSelected 
                          ? Theme.of(context).primaryColor 
                          : Theme.of(context).textTheme.bodyMedium?.color,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPromoTiles() {
    final List<Map<String, dynamic>> promos = [
      {
        'title': 'Buy 1 Get 1 Free',
        'subtitle': 'On selected items',
        'color': Colors.pink.shade100,
        'icon': Icons.card_giftcard,
        'route': '/promotions/bogo'
      },
      {
        'title': '30% OFF',
        'subtitle': 'Summer collection',
        'color': Colors.amber.shade100,
        'icon': Icons.flash_on,
        'route': '/promotions/summer-sale'
      },
      {
        'title': 'Free Shipping',
        'subtitle': 'On orders over \$50',
        'color': Colors.teal.shade100,
        'icon': Icons.local_shipping,
        'route': '/promotions/free-shipping'
      },
    ];

    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: promos.length,
        itemBuilder: (context, index) {
          final promo = promos[index];
          
          return Container(
            width: MediaQuery.of(context).size.width * 0.7,
            margin: const EdgeInsets.only(right: 16),
            child: Card(
              elevation: 4,
              shadowColor: Colors.black26,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: InkWell(
                onTap: () => context.push(promo['route']),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: promo['color'],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.white,
                        radius: 24,
                        child: Icon(promo['icon'], color: Theme.of(context).primaryColor),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              promo['title'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              promo['subtitle'],
                              style: TextStyle(
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductGrid(productState, {int crossAxisCount = 2}) {
    if (productState.isLoading) return _buildShimmerProductGrid(crossAxisCount: crossAxisCount);
    if (productState.error != null) return _buildErrorState(productState.error!);
    if (productState.products.isEmpty) return _buildEmptyState();

    final products = productState.products.isNotEmpty ? productState.products : [];
    
    return MasonryGridView.count(
      crossAxisCount: crossAxisCount,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: products.length > 10 ? 10 : products.length, // Limit to 10 items
      itemBuilder: (context, index) {
        final product = products[index];
        return Material(
          type: MaterialType.transparency,
          child: Hero(
            tag: 'product-${product.id}',
            child: ProductCard(
              id: product.id,
              name: product.name,
              description: product.description,
              price: product.price,
              imageUrl: product.images.isNotEmpty ? product.images[0] : '',
              category: product.category,
              color: product.color,
              images: product.images,
              brand: product.brand,
              countInStock: product.countInStock,
              rating: product.rating,
              numReviews: product.numReviews,
              material: product.material,
              discount: product.discount,
              onPress: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProductDetailScreen(productId: product.id),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildShimmerProductGrid({int crossAxisCount = 2}) {
    return MasonryGridView.count(
      crossAxisCount: crossAxisCount,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 6,
      itemBuilder: (context, index) {
        return SkeletonLoading.productCard(
          height: index % 2 == 0 ? 280 : 240, // Varying heights for more realistic look
        );
      },
    );
  }

  Widget _buildErrorState(String error) {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text('Error: $error', style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref.read(productProvider.notifier).fetchProducts(),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 48, color: Colors.grey),
          SizedBox(height: 16),
          Text('No products found', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildRecommendationsSection() {
    final recommendationState = ref.watch(recommendationProvider);
    final theme = Theme.of(context);

    if (recommendationState.isLoading) {
      return SkeletonLoading.horizontalList(height: 320);
    }

    if (recommendationState.error != null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Unable to load recommendations: ${recommendationState.error}',
          style: TextStyle(color: Colors.red),
        ),
      );
    }

    if (recommendationState.products.isEmpty) {
      return Container(
        height: 160,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.recommend, color: Colors.grey[400], size: 32),
            const SizedBox(height: 12),
            Text(
              'Browse more to get personalized recommendations',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    // Group products by recommendation reason
    final groupedProducts = <String, List<dynamic>>{};
    for (final product in recommendationState.products) {
      final reason = product.recommendationReason;
      if (!groupedProducts.containsKey(reason)) {
        groupedProducts[reason] = [];
      }
      groupedProducts[reason]!.add(product);
    }

    // Priority order for recommendation types
    final priorityOrder = [
      'wishlisted',
      'purchased',
      'categoryInterest',
      'viewed',
      'similar',
      'trending'
    ];

    // Find the first available group based on priority
    String? selectedReason;
    for (final reason in priorityOrder) {
      if (groupedProducts.containsKey(reason) && 
          groupedProducts[reason]!.isNotEmpty) {
        selectedReason = reason;
        break;
      }
    }

    // If no priority group found, use any available group
    selectedReason ??= groupedProducts.keys.first;
    
    final recommendedProducts = groupedProducts[selectedReason]!;
    
    // Get user-friendly description
    String reasonTitle = 'Recommended for you';
    if (recommendedProducts.isNotEmpty) {
      // Use the getReasonDescription method if available
      if (recommendedProducts.first.getReasonDescription != null) {
        reasonTitle = recommendedProducts.first.getReasonDescription();
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.auto_awesome, color: Colors.amber.shade800, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  reasonTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/products/recommended'),
                child: const Row(
                  children: [
                    Text('See All'),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 320,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            physics: const BouncingScrollPhysics(),
            itemCount: recommendedProducts.length.clamp(0, 10), // Limit to 10 items
            itemBuilder: (context, index) {
              final product = recommendedProducts[index];
              return SizedBox(
                width: 180,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: ProductCard(
                    id: product.id,
                    name: product.name,
                    description: product.description,
                    price: product.price,
                    imageUrl: product.images.isNotEmpty ? product.images[0] : '',
                    category: product.category,
                    color: product.color,
                    images: product.images,
                    brand: product.brand,
                    countInStock: product.countInStock,
                    rating: product.rating,
                    numReviews: product.numReviews,
                    material: product.material,
                    discount: product.discount,
                    onPress: () {
                      // Record product view for recommendation engine
                      ref.read(recommendationProvider.notifier)
                          .recordProductView(product.id);
                          
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductDetailScreen(
                            productId: product.id,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNewArrivalsRow() {
    final productState = ref.watch(productProvider);
    final isSmallScreen = MediaQuery.of(context).size.width < 768;
    
    return SizedBox(
      height: 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.fiber_new, color: Colors.teal.shade800, size: 18),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Just Arrived',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/products/new-arrivals'),
                  child: const Row(
                    children: [
                      Text('See All'),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: productState.isLoading
                ? SkeletonLoading.horizontalList(height: 220)
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: productState.products.length.clamp(0, 8),
                    itemBuilder: (context, index) {
                      final product = productState.products[index];
                      return SizedBox(
                        width: isSmallScreen ? 160 : 180,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: ProductCard(
                            id: product.id,
                            name: product.name,
                            description: product.description,
                            price: product.price,
                            imageUrl: product.images.isNotEmpty ? product.images[0] : '',
                            category: product.category,
                            color: product.color,
                            images: product.images,
                            brand: product.brand,
                            countInStock: product.countInStock,
                            rating: product.rating,
                            numReviews: product.numReviews,
                            material: product.material,
                            discount: product.discount,
                            onPress: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ProductDetailScreen(
                                    productId: product.id,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopByCategory() {
    final categories = [
      {'name': 'Dresses', 'image': 'https://images.unsplash.com/photo-1612336307429-8a898d10e223?w=300&auto=format'},
      {'name': 'Tops', 'image': 'https://images.unsplash.com/photo-1562157873-818bc0726f68?w=300&auto=format'},
      {'name': 'Jeans', 'image': 'https://images.unsplash.com/photo-1542272604-787c3835535d?w=300&auto=format'},
      {'name': 'Shoes', 'image': 'https://images.unsplash.com/photo-1560343090-f0409e92791a?w=300&auto=format'},
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.category, color: Colors.purple.shade800, size: 18),
              ),
              const SizedBox(width: 12),
              const Text(
                'Shop by Category',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
        ),
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.5,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
          ),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final category = categories[index];
            return GestureDetector(
              onTap: () => context.push('/products/category/${category['name']}'),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: category['image'] as String,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Shimmer.fromColors(
                          baseColor: Colors.grey[300]!,
                          highlightColor: Colors.grey[100]!,
                          child: Container(color: Colors.white),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.error),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withAlpha((0.7 * 255).toInt()),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 12,
                        left: 12,
                        right: 12,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              category['name'] as String,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            const CircleAvatar(
                              radius: 14,
                              backgroundColor: Colors.white,
                              child: Icon(Icons.arrow_forward, size: 16, color: Colors.black),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    final isDarkMode = ref.watch(themeProvider);
    final productState = ref.watch(productProvider);
    final authState = ref.watch(authServiceProvider);
    final theme = Theme.of(context);
    final isSmallScreen = MediaQuery.of(context).size.width < 768;

    return Scaffold(
      backgroundColor: isDarkMode ? darkBackgroundColor : backgroundColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: _isAppBarVisible ? 100 : 0,
          child: _isAppBarVisible 
              ? HeaderWidget(
                  searchController: _searchController,
                  onSearchFocus: (_) {},
                )
              : const SizedBox.shrink(),
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withAlpha(77),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          tooltip: authState.isAuthenticated ? 'View Cart' : 'Login',
          backgroundColor: theme.colorScheme.primary,
          elevation: 0,
          highlightElevation: 0,
          isExtended: !authState.isAuthenticated,
          icon: Icon(
            authState.isAuthenticated ? Icons.shopping_cart : Icons.person,
            color: Colors.white,
            size: authState.isAuthenticated ? 24 : 20,
          ),
          label: authState.isAuthenticated 
              ? const SizedBox.shrink() 
              : const Text('Login', style: TextStyle(color: Colors.white)),
          onPressed: () {
            if (authState.isAuthenticated) {
              TabsScreen.navigateToTab(context, 2);
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginSignupScreen()),
              );
            }
          },
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(productProvider.notifier).fetchProducts();
          await ref.read(recommendationProvider.notifier).fetchRecommendations();
        },
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _buildBannerSlider(),
            _buildCategoryChips(),
            const SizedBox(height: 8),
            _buildPromoTiles(),
            const SizedBox(height: 24),
            
            // Shop By Category Grid
            _buildShopByCategory(),
            const SizedBox(height: 24),
            
            // Recommended Products
            _buildRecommendationsSection(),
            const SizedBox(height: 24),
            
            // Featured Products
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.star, color: Colors.blue.shade800, size: 18),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Featured Products',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/products/featured'),
                    child: const Row(
                      children: [
                        Text('See All'),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward, size: 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            _buildProductGrid(productState, crossAxisCount: isSmallScreen ? 2 : 4),
            const SizedBox(height: 24),
            
            // New Arrivals
            _buildNewArrivalsRow(),
            const SizedBox(height: 40), // Bottom padding
          ],
        ),
      ),
    );
  }
}