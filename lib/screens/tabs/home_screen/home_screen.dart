import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/providers/product_provider.dart';
import 'package:zemen/providers/recommendation_provider.dart';
import 'package:zemen/screens/tabs/home_screen/widgets/index.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _shopTheLatestKey = GlobalKey();
  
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
  
  final List<Map<String, String>> _trendData = [
    {
      'title': 'Summer Whites',
      'imagePath': 'https://images.pexels.com/photos/886521/pexels-photo-886521.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
    },
    {
      'title': 'Florals',
      'imagePath': 'https://images.pexels.com/photos/1133957/pexels-photo-1133957.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
    },
    {
      'title': 'Fresh Pastels',
      'imagePath': 'https://images.pexels.com/photos/158063/bellingrath-gardens-alabama-landscape-scenic-158063.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
    },
    {
      'title': 'BodyCtrl',
      'imagePath': 'https://images.pexels.com/photos/1386604/pexels-photo-1386604.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
    },
  ];

  bool _showScrollToTop = false;
  bool _isCategorySticky = false;
  bool _isLoadingMore = false;
  bool _isQuickFilterSticky = false;

  @override
  void initState() {
    super.initState();
    _initializeData();
    
    // Add scroll listener for scroll-to-top functionality and sticky headers
    _scrollController.addListener(() {
      final showScrollToTop = _scrollController.position.pixels > 800;
      final shouldMakeSticky = _scrollController.position.pixels > 80;

      // Check if the quick filter should be sticky
      final RenderBox? shopTheLatestBox = _shopTheLatestKey.currentContext?.findRenderObject() as RenderBox?;
      final shopTheLatestPosition = shopTheLatestBox?.localToGlobal(Offset.zero).dy ?? double.infinity;
      final isQuickFilterSticky = shopTheLatestPosition <= 0;

      if (showScrollToTop != _showScrollToTop || shouldMakeSticky != _isCategorySticky || isQuickFilterSticky != _isQuickFilterSticky) {
        setState(() {
          _showScrollToTop = showScrollToTop;
          _isCategorySticky = shouldMakeSticky;
          _isQuickFilterSticky = isQuickFilterSticky;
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
  
  void _loadMoreProducts() {
    setState(() {
      _isLoadingMore = true;
    });
    
    // Load 4 more products
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _isLoadingMore = false;
      });
    });
  }

  double _calculateDynamicTopOffset() {
    // Logic to calculate dynamic top offset
    return 140; // Example value, replace with actual calculation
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

    // Get responsive settings based on device type
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;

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
                    
                    const SizedBox(height: 16),
                    
                    // Updated TrendReport with dynamic data
                    TrendReport(trends: _trendData),

                    // Top promotion banner
                    TopPromotionBanner(
                      title: "Exclusive Offer",
                      subtitle: "Get 50% off on your first purchase!",
                      buttonText: "Shop Now",
                      onTap: () {
                        context.push('/exclusive-offer');
                      },
                    ),

                    // Vacation banner
                    VacationBanner(
                      title: "VACATION",
                      subtitle: "Effortless pieces for wherever you land.",
                      buttonText: "SHOP NOW",
                      onTap: () {
                        context.push('/vacation-collection');
                      },
                    ),
                  ],
                ),
              ),
              
              // Shop by Brand section
              SliverToBoxAdapter(
                child: ShopByBrandSection(
                  brands: [
                    {
                      'name': 'NOVA MEN',
                      'imageUrl': 'https://images.pexels.com/photos/1308881/pexels-photo-1308881.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'NOVA LUXE',
                      'imageUrl': 'https://images.pexels.com/photos/1659438/pexels-photo-1659438.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'NOVA CURVE',
                      'imageUrl': 'https://images.pexels.com/photos/919278/pexels-photo-919278.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'NOVA KIDS',
                      'imageUrl': 'https://images.pexels.com/photos/1007018/pexels-photo-1007018.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'NOVA SPORT',
                      'imageUrl': 'https://images.pexels.com/photos/32128438/pexels-photo-32128438/free-photo-of-casual-male-fashion-in-jakarta-urban-setting.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'NOVA BEAUTY',
                      'imageUrl': 'https://images.pexels.com/photos/32123490/pexels-photo-32123490/free-photo-of-trendy-woman-in-casual-fashion-surrounded-by-pampas-grass.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                  ],
                ),
              ),

              // Island Escape Banner
              SliverToBoxAdapter(
                child: IslandEscapeBanner(
                  title: "ISLAND ESCAPE",
                  subtitle: "Swim, linens, florals—basically a vacation in your closet.",
                  buttonText: "SHOP NOW",
                  onTap: () {
                    context.push('/island-escape');
                  },
                ),
              ),

              // Shop by Category Section
              SliverToBoxAdapter(
                child: ShopByCategorySection(
                  categories: [
                    {
                      'name': 'Dresses',
                      'imageUrl': 'https://images.pexels.com/photos/1308881/pexels-photo-1308881.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'Matching Sets',
                      'imageUrl': 'https://images.pexels.com/photos/1659438/pexels-photo-1659438.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'Tops',
                      'imageUrl': 'https://images.pexels.com/photos/919278/pexels-photo-919278.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'Bottoms',
                      'imageUrl': 'https://images.pexels.com/photos/1007018/pexels-photo-1007018.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'Shoes',
                      'imageUrl': 'https://images.pexels.com/photos/32128438/pexels-photo-32128438/free-photo-of-casual-male-fashion-in-jakarta-urban-setting.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                    {
                      'name': 'Sleepwear',
                      'imageUrl': 'https://images.pexels.com/photos/32123490/pexels-photo-32123490/free-photo-of-trendy-woman-in-casual-fashion-surrounded-by-pampas-grass.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                    },
                  ],
                ),
              ),

              // Shop the Latest Section
              SliverToBoxAdapter(
                child: ShopTheLatestSection(
                  key: _shopTheLatestKey,
                  quickFilters: [
                    {'name': 'NEW IN', 'isSelected': true},
                    {'name': 'SALE', 'isSelected': false},
                    {'name': 'MATCHING SETS', 'isSelected': false},
                    {'name': 'GRAPHICS', 'isSelected': false},
                  ],
                  onFilterSelected: (int index) {
                    // Add your filter selection logic here
                  },
                  onLoadMore: _loadMoreProducts,
                  isLoadingMore: _isLoadingMore,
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
                    Align(
                      alignment: Alignment.centerLeft,
                      child: QuickFilterNavigation(
                        quickFilters: _mainCategories,
                        onFilterSelected: _selectMainCategory,
                      ),
                    ),
                    
                    // Add horizontal line below categories
                    Divider(
                      color: Colors.grey.shade300,
                      thickness: 1,
                    ),
                    
                    // Subcategories row
                    Align(
                      alignment: Alignment.centerLeft,
                      child: QuickFilterNavigation(
                        quickFilters: _subCategories,
                        onFilterSelected: _selectSubCategory,
                      ),
                    ),

                    // Add horizontal line below subcategories
                    Divider(
                      color: Colors.grey.shade300,
                      thickness: 1,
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
                    Align(
                      alignment: Alignment.centerLeft,
                      child: QuickFilterNavigation(
                        quickFilters: _mainCategories,
                        onFilterSelected: _selectMainCategory,
                      ),
                    ),
                    
                    // Add horizontal line below categories
                    Divider(
                      color: Colors.grey.shade300,
                      thickness: 1,
                    ),
                    
                    // Subcategories row
                    Align(
                      alignment: Alignment.centerLeft,
                      child: QuickFilterNavigation(
                        quickFilters: _subCategories,
                        onFilterSelected: _selectSubCategory,
                      ),
                    ),

                    // Add horizontal line below subcategories
                    Divider(
                      color: Colors.grey.shade300,
                      thickness: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Refactored sticky quick filter logic to centralize and ensure smooth animations
          if (_isQuickFilterSticky)
            Positioned(
              top: _isCategorySticky ? _calculateDynamicTopOffset() : 100, // Dynamically calculate top offset
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _isQuickFilterSticky ? 1.0 : 0.0,
                child: QuickFilters(
                  filters: [
                    {'name': 'NEW IN', 'isSelected': true},
                    {'name': 'SALE', 'isSelected': false},
                    {'name': 'MATCHING SETS', 'isSelected': false},
                    {'name': 'GRAPHICS', 'isSelected': false},
                  ],
                  onFilterSelected: (int index) {
                    // Unified filter selection logic
                  },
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
}