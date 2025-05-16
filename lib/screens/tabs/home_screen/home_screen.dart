import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:intl/intl.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isAppBarVisible = true;
  TabController? _tabController;
  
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
  
  final List<String> _subCategories = [
    'New Arrivals', 'Trending', 'Dresses', 'Tops', 'Bottoms', 'Activewear', 'Swim', 'Accessories', 'Footwear'
  ];
  
  String _selectedCategory = 'All';
  bool _showScrollToTop = false;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _subCategories.length, vsync: this);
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
      final showScrollToTop = _scrollController.position.pixels > 800;
      if (showScrollToTop != _showScrollToTop) {
        setState(() {
          _showScrollToTop = showScrollToTop;
        });
      }
      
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
    _tabController?.dispose();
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
              aspectRatio: MediaQuery.of(context).size.width > 768 ? 2.5 : 1.2,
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
        SizedBox(
          width: double.infinity,
          height: MediaQuery.of(context).size.width > 768 ? 300 : 200,
          child: CachedNetworkImage(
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
              
              // Subtle haptic feedback on selection
              HapticFeedback.lightImpact();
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

  Widget _buildSubcategoryTabs() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      height: 48,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: Theme.of(context).primaryColor,
        unselectedLabelColor: Colors.grey,
        indicatorColor: Theme.of(context).primaryColor,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 14),
        tabs: _subCategories.map((category) => Tab(text: category)).toList(),
      ),
    );
  }

  Widget _buildPromoTiles() {
    final List<Map<String, dynamic>> promos = [
      {
        'title': 'EXTRA 60% OFF',
        'subtitle': 'Sitewide with code',
        'code': 'EXTRA60',
        'color': Colors.pink.shade100,
        'icon': Icons.card_giftcard,
        'route': '/promotions/bogo'
      },
      {
        'title': 'FREE SHIPPING',
        'subtitle': 'On orders over \$50',
        'color': Colors.amber.shade100,
        'icon': Icons.local_shipping,
        'route': '/promotions/free-shipping'
      },
      {
        'title': 'NEW VIP PROGRAM',
        'subtitle': 'Join for exclusive perks',
        'color': Colors.teal.shade100,
        'icon': Icons.vpn_key,
        'route': '/promotions/vip'
      },
      {
        'title': 'REFER & EARN',
        'subtitle': 'Get \$20 for each friend',
        'color': Colors.purple.shade100,
        'icon': Icons.people,
        'route': '/promotions/refer'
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
                onTap: () {
                  if (promo.containsKey('code')) {
                    _showPromoCodeDialog(promo['code'], promo['title']);
                  } else {
                    context.push(promo['route']);
                  }
                },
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
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              promo['subtitle'],
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontSize: 13,
                              ),
                            ),
                            if (promo.containsKey('code'))
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: Text(
                                  promo['code'],
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).primaryColor,
                                  ),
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

  void _showPromoCodeDialog(String code, String title) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Use code for $title'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Tap the code to copy'),
              const SizedBox(height: 16),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Promo code copied to clipboard!'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  Navigator.pop(context);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        code,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.copy, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                context.push('/products/featured');
              },
              child: const Text('Shop Now'),
            ),
          ],
        );
      },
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
    final isSmallScreen = MediaQuery.of(context).size.width < 768;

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

    return SizedBox(
      height: 300,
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
                    color: Colors.amber.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.auto_awesome, color: Colors.amber.shade800, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    reasonTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/products/recommended'),
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('See All'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).primaryColor,
                    side: BorderSide(color: Theme.of(context).primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const BouncingScrollPhysics(),
              itemCount: recommendedProducts.length.clamp(0, 10), // Limit to 10 items
              itemBuilder: (context, index) {
                final product = recommendedProducts[index];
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
      ),
    );
  }

  Widget _buildNewArrivalsRow() {
    final productState = ref.watch(productProvider);
    final isSmallScreen = MediaQuery.of(context).size.width < 768;
    
    return SizedBox(
      height: 300,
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
                    'Just Dropped',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/products/new-arrivals'),
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('See All'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).primaryColor,
                    side: BorderSide(color: Theme.of(context).primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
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
                  child: SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Placeholder container while image loads
                        Container(
                          color: Colors.grey.shade200,
                          width: double.infinity,
                          height: double.infinity,
                        ),
                        CachedNetworkImage(
                          imageUrl: category['image'] as String,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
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
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTodaysDeal() {
    final dealEnd = DateTime.now().add(const Duration(hours: 8));
    final formatter = DateFormat('hh:mm:ss a');
    final formattedTime = formatter.format(dealEnd);
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.deepPurple.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.flash_on, color: Colors.deepPurple.shade800),
                const SizedBox(width: 8),
                const Text(
                  'TODAY\'S DEAL',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                Text(
                  'Ends at $formattedTime',
                  style: TextStyle(
                    color: Colors.deepPurple.shade800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Add sized container for image
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 120,
                    height: 150,
                    child: Stack(
                      children: [
                        // Placeholder while image loads
                        Container(
                          color: Colors.grey.shade200,
                          width: 120,
                          height: 150,
                        ),
                        CachedNetworkImage(
                          imageUrl: 'https://images.unsplash.com/photo-1551232864-3f0890e580d9?w=300&auto=format',
                          fit: BoxFit.cover,
                          width: 120,
                          height: 150,
                          placeholder: (context, url) => Shimmer.fromColors(
                            baseColor: Colors.grey[300]!,
                            highlightColor: Colors.grey[100]!,
                            child: Container(color: Colors.white),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.error, color: Colors.grey),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Designer Summer Dress',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            '\$29.99',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            '\$59.99',
                            style: TextStyle(
                              decoration: TextDecoration.lineThrough,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              '50% OFF',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Limited time offer on our bestselling summer dress. Perfect for beach days and summer parties.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text('Buy Now'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () {},
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Theme.of(context).primaryColor,
                              side: BorderSide(color: Theme.of(context).primaryColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text('Add to Cart'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBestSellers() {
    final productState = ref.watch(productProvider);
    final isSmallScreen = MediaQuery.of(context).size.width < 768;
    
    if (productState.isLoading) {
      return SkeletonLoading.horizontalList(height: 320);
    }
    
    if (productState.products.isEmpty) {
      return const SizedBox.shrink();
    }
    
    // Sort products by rating and number of reviews
    final sortedProducts = List.from(productState.products)
      ..sort((a, b) => (b.rating * b.numReviews).compareTo(a.rating * a.numReviews));
    
    // Take only top 5 products
    final bestSellers = sortedProducts.take(5).toList();
    
    return SizedBox(
      height: 300,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12, top: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.trending_up, color: Colors.red.shade800, size: 18),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Bestsellers',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/products/trending'),
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('See All'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).primaryColor,
                    side: BorderSide(color: Theme.of(context).primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const BouncingScrollPhysics(),
              itemCount: bestSellers.length,
              itemBuilder: (context, index) {
                final product = bestSellers[index];
                final rank = index + 1;
                
                return SizedBox(
                  width: isSmallScreen ? 160 : 180,
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 16, top: 24),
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
                      Positioned(
                        top: 0,
                        left: 10,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).primaryColor,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              '#$rank',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstagramSection() {
    final images = [
      'https://images.unsplash.com/photo-1581044777550-4cfa60707c03?w=300&auto=format',
      'https://images.unsplash.com/photo-1566206091558-7f218b696731?w=300&auto=format',
      'https://images.unsplash.com/photo-1554412933-514a83d2f3c8?w=300&auto=format',
      'https://images.unsplash.com/photo-1558769132-cb1aea458c5e?w=300&auto=format',
      'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=300&auto=format',
      'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=300&auto=format',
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
                  gradient: LinearGradient(
                    colors: [Colors.purple, Colors.pink, Colors.orange],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Shop our Instagram',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.person, size: 16),
                label: const Text('Follow us'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.pink,
                  side: const BorderSide(color: Colors.pink),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            physics: const BouncingScrollPhysics(),
            itemCount: images.length,
            itemBuilder: (context, index) {
              return Container(
                width: 160,
                margin: const EdgeInsets.only(right: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Add sized container as a placeholder while image loads
                      Container(
                        color: Colors.grey.shade200,
                        width: 160,
                        height: 160,
                      ),
                      CachedNetworkImage(
                        imageUrl: images[index],
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Shimmer.fromColors(
                          baseColor: Colors.grey[300]!,
                          highlightColor: Colors.grey[100]!,
                          child: Container(color: Colors.white),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.error, color: Colors.grey),
                        ),
                      ),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {},
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.3),
                                ],
                              ),
                            ),
                            child: const Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Icon(
                                  Icons.shopping_bag_outlined,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTrendingHashtags() {
    final hashtags = [
      '#SummerStyle', '#NewArrivals', '#TrendAlert', 
      '#OOTD', '#Streetwear', '#FashionInspo'
    ];
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trending Hashtags',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: hashtags.map((tag) {
              return InkWell(
                onTap: () {},
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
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

    return Stack(
      children: [
        Scaffold(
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
          floatingActionButton: authState.isAuthenticated 
              ? null  // Don't show the FAB for authenticated users
              : Container(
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
                    tooltip: 'Login',
                    backgroundColor: theme.colorScheme.primary,
                    elevation: 0,
                    highlightElevation: 0,
                    isExtended: true,
                    icon: const Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: const Text('Login', style: TextStyle(color: Colors.white)),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginSignupScreen()),
                      );
                    },
                  ),
                ),
          body: Stack(
            children: [
              RefreshIndicator(
                color: theme.primaryColor,
                onRefresh: () async {
                  setState(() {
                    _isRefreshing = true;
                  });
                  await ref.read(productProvider.notifier).fetchProducts();
                  await ref.read(recommendationProvider.notifier).fetchRecommendations();
                  setState(() {
                    _isRefreshing = false;
                  });
                },
                child: ListView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _buildBannerSlider(),
                    _buildCategoryChips(),
                    _buildSubcategoryTabs(),
                    const SizedBox(height: 8),
                    _buildPromoTiles(),
                    const SizedBox(height: 16),
                    
                    // Today's Deal Section
                    _buildTodaysDeal(),
                    
                    // Shop By Category Grid
                    _buildShopByCategory(),
                    const SizedBox(height: 24),
                    
                    // Trending Hashtags
                    _buildTrendingHashtags(),
                    
                    // Best Sellers
                    _buildBestSellers(),
                    const SizedBox(height: 16),
                    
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
                          OutlinedButton.icon(
                            onPressed: () => context.push('/products/featured'),
                            icon: const Icon(Icons.arrow_forward, size: 16),
                            label: const Text('See All'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Theme.of(context).primaryColor,
                              side: BorderSide(color: Theme.of(context).primaryColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    _buildProductGrid(productState, crossAxisCount: isSmallScreen ? 2 : 4),
                    const SizedBox(height: 24),
                    
                    // New Arrivals
                    _buildNewArrivalsRow(),
                    const SizedBox(height: 24),
                    
                    // Recommended Products
                    _buildRecommendationsSection(),
                    const SizedBox(height: 24),
                    
                    // Shop Instagram
                    _buildInstagramSection(),
                    
                    // Newsletter subscription
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'JOIN OUR VIP LIST',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Sign up to get exclusive offers, early access to new drops, and 15% off your first order!',
                            style: TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  decoration: InputDecoration(
                                    hintText: 'Enter your email',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(30),
                                      borderSide: BorderSide.none,
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton(
                                onPressed: () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.primaryColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                ),
                                child: const Text('SUBSCRIBE'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // Bottom padding
                    const SizedBox(height: 40),
                  ],
                ),
              ),
              // Scroll to top button
              if (_showScrollToTop)
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: AnimatedOpacity(
                    opacity: _showScrollToTop ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    child: FloatingActionButton.small(
                      tooltip: 'Scroll to top',
                      backgroundColor: theme.colorScheme.primary.withOpacity(0.8),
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
                ),
            ],
          ),
        ),
        if (_isRefreshing)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.1),
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor),
                ),
              ),
            ),
          ),
      ],
    );
  }
}