import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/home/presentation/widgets/index.dart';
import 'package:zemen/features/home/presentation/widgets/navigation/catalog_navigation.dart';
import 'package:zemen/features/home/presentation/controllers/home_scroll_manager.dart';
import 'package:zemen/shared/providers/catalog_providers.dart';
import 'package:zemen/features/home/presentation/providers/trend_provider.dart';
import 'package:zemen/features/home/presentation/constants/home_screen_constants.dart';
import 'package:zemen/shared/models/catalog_item.dart';
import 'package:zemen/features/home/domain/models/trend_model.dart';
import 'package:zemen/features/home/presentation/utils/section_navigator.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/navigation/presentation/screens/navigation_demo_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  late final HomeScrollManager _scrollManager;
  late TabController _tabController;
  bool _isLoadingMore = false;
  bool _isScrolled = false; // Track scroll state
  
  // Create persistent maps to store keys, controllers, and notifiers for each tab
  final Map<String, GlobalKey> _tabKeys = {};
  final Map<String, ValueNotifier<bool>> _tabStickyNotifiers = {};
  final Map<String, ScrollController> _tabScrollControllers = {};
  @override
  void initState() {
    super.initState();
    _scrollManager = HomeScrollManager();
    
    // Initialize TabController with default length - will be updated when brands load
    _tabController = TabController(
      length: 1,
      vsync: this,
    );
    
    _initializeData();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollManager.refreshPositions();
    });
  }
  
  // Update scroll state
  void _handleScrollChange(bool isScrolled) {
    if (_isScrolled != isScrolled) {
      setState(() {
        _isScrolled = isScrolled;
      });
    }
  }
    void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
    });
  }
  
  void _loadMoreProducts() {
    setState(() {
      _isLoadingMore = true;
    });
    
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _isLoadingMore = false;
      });
    });
  }

  // Helper method to convert CatalogItem to Map<String, dynamic>
  List<Map<String, dynamic>> _convertCategoriesToMaps(List<CatalogItem> categories) {
    return categories.map((category) => {
      'name': category.name,
      'isSelected': category.isSelected,
    }).toList();
  }
  
  // Helper method to convert TrendModel to Map<String, String>
  List<Map<String, String>> _convertTrendsToMaps(List<TrendModel> trends) {
    return trends.map((trend) => {
      'title': trend.title,
      'imagePath': trend.imagePath,
      'category': trend.category,
    }).toList();
  }

  // Helper method to create a CartItem
  CartItem _createCartItem(dynamic product) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: 1,
      imageUrl: product.images.isNotEmpty ? product.images[0] : '',
      description: product.description ?? '',      category: product.category ?? '',
      color: product.colors ?? [],
      images: product.images ?? [],
      brand: product.brand ?? '',
      countInStock: product.countInStock ?? 0,
      numReviews: product.numReviews ?? 0,
      rating: product.rating ?? 0,
      material: product.material ?? '',
    );
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _scrollManager.dispose();
    
    // Clean up all tab-specific controllers and notifiers
    for (final controller in _tabScrollControllers.values) {
      controller.dispose();
    }
    
    // Clean up all sticky notifiers
    for (final notifier in _tabStickyNotifiers.values) {
      notifier.dispose();
    }
    
    // Clear maps to release any references
    _tabKeys.clear();
    _tabStickyNotifiers.clear();
    _tabScrollControllers.clear();
    
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;
    @override
  Widget build(BuildContext context) {
    super.build(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= HomeScreenConstants.mobileBreakpoint;
    final shopLatestFilters = ref.watch(shopLatestFilterProvider);
    final trends = ref.watch(trendProvider);
    final brandsAsync = ref.watch(brandProvider);
    
    // Convert model objects to maps for compatibility with existing components
    final trendMaps = _convertTrendsToMaps(trends);
    final shopLatestFilterMaps = _convertCategoriesToMaps(shopLatestFilters);
    
    // Refresh positions on every build to ensure we've captured the shop latest position
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollManager.refreshPositions();
    });
    
    return brandsAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading brands: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(brandProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),      data: (brands) {
        return _buildScaffoldContent(context, brands, trendMaps, shopLatestFilterMaps, isMobile);
      },
    );
  }
  Widget _buildScaffoldContent(
    BuildContext context,
    List<CatalogItem> brands,
    List<Map<String, String>> trendMaps,
    List<Map<String, dynamic>> shopLatestFilterMaps,
    bool isMobile,
  ) {
    // Update TabController length if needed
    if (_tabController.length != brands.length) {
      final oldIndex = _tabController.index;
      _tabController.dispose();
      _tabController = TabController(
        length: brands.length,
        vsync: this,
        initialIndex: oldIndex < brands.length ? oldIndex : 0,
      );
    }
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            // Update scroll state directly - don't schedule it for later
            _isScrolled = innerBoxIsScrolled;
            
            final screenWidth = MediaQuery.of(context).size.width;
            final isLargeScreen = screenWidth > 1024;
            
            if (isLargeScreen) {
              return [
                // Combined responsive navigation header for large screens
                SliverPersistentHeader(
                  delegate: StickyResponsiveNavigationDelegate(
                    tabController: _tabController,
                    onTabChanged: (index) {
                      // Handle tab change if needed
                    },
                    showHistoryButton: false,
                    isScrolled: innerBoxIsScrolled, // Pass scroll state
                  ),
                  pinned: true,
                ),
              ];
            }
            
            return [
              // Custom App Bar that stays at the top (mobile only)
              CustomSliverAppBar(
                onScroll: _handleScrollChange,
                isScrolled: innerBoxIsScrolled, // Pass scroll state
              ),
              // Search bar that will stick below the app bar (mobile only)
              SliverPersistentHeader(
                delegate: StickySearchBarDelegate(
                  isScrolled: innerBoxIsScrolled, // Pass scroll state
                  onHistoryTap: () {
                    // Handle history action (e.g., navigation to history screen)
                  },
                  child: SizedBox(), // Empty as we build it in the delegate now
                ),
                pinned: true,
              ),
              
              // Navigation section with brand tabs and categories (mobile only)
              SliverPersistentHeader(
                delegate: StickyNavigationDelegate(
                  child: NavigationSection(
                    tabController: _tabController,
                    onTabChanged: (index) {
                      // Handle tab change if needed
                    },
                  ),
                ),
                pinned: true, // Pinned so it stays at top when scrolled
              ),
            ];
          },          body: TabBarView(
            controller: _tabController,
            physics: const AlwaysScrollableScrollPhysics(),
            children: brands.map((brand) {
              // Use the categoryProvider to get categories for the selected brand
              final categoriesAsync = ref.watch(categoryProvider);
              
              return categoriesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Error loading categories: $error'),
                      ElevatedButton(
                        onPressed: () => ref.refresh(categoryProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (brandCategories) => _buildTabContent(
                  context,
                  brandCategories,
                  trendMaps,
                  shopLatestFilterMaps,
                  isMobile,
                ),
              );
            }).toList(),          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const NavigationDemoScreen(),
            ),
          );
        },
        backgroundColor: Colors.black,
        child: const Icon(
          Icons.explore,
          color: Colors.white,
        ),
        tooltip: 'New Navigation Demo',
      ),
    );
  }
  
  Widget _buildTabContent(
    BuildContext context,
    List<CatalogItem> categories,
    List<Map<String, String>> trendMaps,
    List<Map<String, dynamic>> shopLatestFilterMaps,
    bool isMobile,
  ) {
    // Generate a truly unique identifier for this tab content
    final String tabIdentifier = categories.isNotEmpty 
        ? '${categories[0].name}-${categories.length}-${categories.hashCode}'
        : 'default-${DateTime.now().millisecondsSinceEpoch}';
    
    // Create or reuse keys and notifiers for this specific tab
    if (!_tabKeys.containsKey(tabIdentifier)) {
      _tabKeys[tabIdentifier] = GlobalKey();
      _tabStickyNotifiers[tabIdentifier] = ValueNotifier<bool>(false);
      _tabScrollControllers[tabIdentifier] = ScrollController();
        // Setup scroll listener for this tab's controller with improved sticky detection
      _tabScrollControllers[tabIdentifier]!.addListener(() {
        // Check if shop latest section is out of view
        final renderBox = _tabKeys[tabIdentifier]!.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox != null) {
          // Convert the position to the global coordinate space
          final shopLatestPosition = renderBox.localToGlobal(Offset.zero).dy;
          
          // Calculate the app bar and navigation section height (adjust if needed)
          // The threshold value should be the sum of all pinned headers (app bar + search bar + navigation)
          final appBarHeight = 56.0; // Typical app bar height
          final searchBarHeight = 48.0; // Search bar height
          final navigationHeight = 48.0; // Navigation section height
          final totalHeaderHeight = appBarHeight + searchBarHeight + navigationHeight;
          
          // When position is less than the header heights, the section is scrolled out of view
          final shouldBeSticky = shopLatestPosition <= totalHeaderHeight;
          
          if (_tabStickyNotifiers[tabIdentifier]!.value != shouldBeSticky) {
            _tabStickyNotifiers[tabIdentifier]!.value = shouldBeSticky;
          }
        }
      });
    }
    
    // Get the persistent references for this tab
    final shopLatestKey = _tabKeys[tabIdentifier]!;
    final shopLatestStickyNotifier = _tabStickyNotifiers[tabIdentifier]!;
    final scrollController = _tabScrollControllers[tabIdentifier]!;
    
    return Stack(
      children: [
        CustomScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Add category navigation at the top of the content
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: CatalogNavigation(categories: categories),
              ),
            ),

            // Main Content Sections
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                // Ensure full width content with no horizontal constraints
                children: [
                  PromotionBanner(
                    title: "NEW STYLES ADDED",
                    subtitle: "60-90% OFF SALE",
                    buttonText: "SHOP NOW",
                    routePath: "/products/flash-sales",
                    onTap: () {
                      // Use SectionNavigator to navigate to section detail screen
                      final productState = ref.read(productProvider);
                      SectionNavigator.navigateToSection(
                        context,
                        title: "NEW STYLES ADDED",
                        subtitle: "60-90% OFF SALE",
                        products: productState.products,
                        createCartItemCallback: _createCartItem,
                        backgroundColor: Colors.grey.shade100,
                      );
                    },
                  ),
                  
                  const SizedBox(height: HomeScreenConstants.sectionSpacing),
                  
                  // Pass the converted trend maps instead of the TrendModel objects
                  TrendReport(
                    trends: trendMaps,
                    onTrendTap: (title, category, imageUrl) {
                      final productState = ref.read(productProvider);
                      // Filter products based on the trend category
                      final trendProducts = productState.products
                          .where((product) => 
                              (product.category.toLowerCase()).contains(category.toLowerCase()) ||
                              (product.description.toLowerCase()).contains(category.toLowerCase()) ||
                              (product.name.toLowerCase()).contains(category.toLowerCase()))
                          .toList();
                      
                      // Use all products if no matching products are found
                      final productsToShow = trendProducts.isNotEmpty 
                          ? trendProducts 
                          : productState.products;
                          
                      SectionNavigator.navigateToSection(
                        context,
                        title: title,
                        subtitle: "TREND REPORT",
                        products: productsToShow,
                        createCartItemCallback: _createCartItem,
                        backgroundImageUrl: imageUrl,
                      );
                    },
                  ),
                  
                  TopPromotionBanner(
                    title: "Exclusive Offer",
                    subtitle: "Get 50% off on your first purchase!",
                    buttonText: "Shop Now",
                    onTap: () {
                      final productState = ref.read(productProvider);
                      // Filter products to show exclusive offers (could be based on discount)
                      final exclusiveProducts = productState.products
                          .where((product) => (product.discount ?? 0) >= 50)
                          .toList();
                      
                      SectionNavigator.navigateToSection(
                        context,
                        title: "Exclusive Offer",
                        subtitle: "Get 50% off on your first purchase!",
                        products: exclusiveProducts,
                        createCartItemCallback: _createCartItem,
                        backgroundColor: Colors.blue.shade50,
                      );
                    },
                  ),
                  
                  VacationBanner(
                    title: "VACATION",
                    subtitle: "Effortless pieces for wherever you land.",
                    buttonText: "SHOP NOW",
                    onTap: () {
                      final productState = ref.read(productProvider);
                      // Filter products for vacation collection (could be based on category)
                      final vacationProducts = productState.products
                          .where((product) => 
                              product.category.toLowerCase().contains('vacation') || 
                              product.category.toLowerCase().contains('summer'))
                          .toList();
                      
                      SectionNavigator.navigateToSection(
                        context,
                        title: "VACATION COLLECTION",
                        subtitle: "Effortless pieces for wherever you land.",
                        products: vacationProducts.isEmpty ? productState.products : vacationProducts,
                        createCartItemCallback: _createCartItem,
                        backgroundImageUrl: "https://images.pexels.com/photos/3935702/pexels-photo-3935702.jpeg",
                      );
                    },
                  ),
                ],
              ),
            ),
            
            // Shop by Brand Section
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
                  final productState = ref.read(productProvider);
                  // Filter products for island escape collection
                  final islandProducts = productState.products
                      .where((product) => 
                          product.category.toLowerCase().contains('swim') || 
                          product.category.toLowerCase().contains('beach') ||
                          product.material.toLowerCase().contains('linen'))
                      .toList();
                  
                  SectionNavigator.navigateToSection(
                    context,
                    title: "ISLAND ESCAPE",
                    subtitle: "Swim, linens, florals—basically a vacation in your closet.",
                    products: islandProducts.isEmpty ? productState.products : islandProducts,
                    createCartItemCallback: _createCartItem,
                    backgroundImageUrl: "https://images.pexels.com/photos/1450372/pexels-photo-1450372.jpeg",
                    backgroundColor: Colors.blue.shade50,
                  );
                },
              ),
            ),
            
            // Shop by Category Section
            SliverToBoxAdapter(
              child: ShopByCatalogSection(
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
                    'imageUrl': 'https://images.pexels.com/photos/388415/pexels-photo-388415.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                  },
                  {
                    'name': 'Activewear',
                    'imageUrl': 'https://images.pexels.com/photos/32123490/pexels-photo-32123490/free-photo-of-trendy-woman-in-casual-fashion-surrounded-by-pampas-grass.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                  },
                ],
                onCategoryTap: (categoryName, imageUrl) {
                  final productState = ref.read(productProvider);
                  
                  // Filter products based on the selected category
                  final categoryProducts = productState.products
                      .where((product) => 
                        (product.category.toLowerCase()).contains(categoryName.toLowerCase()) ||
                        (product.name.toLowerCase()).contains(categoryName.toLowerCase()) ||
                        (product.description.toLowerCase()).contains(categoryName.toLowerCase()))
                      .toList();
                  
                  // Navigate to section detail screen
                  SectionNavigator.navigateToSection(
                    context,
                    title: categoryName,
                    subtitle: "Shop by Category",
                    products: categoryProducts.isNotEmpty ? categoryProducts : productState.products,
                    createCartItemCallback: _createCartItem,
                    backgroundImageUrl: imageUrl,
                  );
                },
              ),
            ),
            
            // Shop The Latest Section with a unique key for each tab
            SliverToBoxAdapter(
              child: ShopTheLatestSection(
                // Use ValueKey with tabIdentifier to ensure uniqueness
                key: ValueKey('shop-latest-$tabIdentifier'),
                quickFilters: shopLatestFilterMaps,
                onFilterSelected: (index) {
                  ref.read(shopLatestFilterProvider.notifier).selectCategory(index);
                },
                onLoadMore: _loadMoreProducts,
                isLoadingMore: _isLoadingMore,
                sectionKey: shopLatestKey,
                isFilterStickyNotifier: shopLatestStickyNotifier,
              ),
            ),
            
            // Bottom padding
            SliverToBoxAdapter(
              child: SizedBox(
                height: isMobile 
                    ? HomeScreenConstants.mobileBottomPadding 
                    : HomeScreenConstants.bottomPadding
              ),
            ),
          ],
        ),
          // Fixed sticky filter at the top when scrolled
        Positioned(
          top: 0, // Position at the top of the stack
          left: 0,
          right: 0,
          child: ValueListenableBuilder<bool>(
            valueListenable: shopLatestStickyNotifier,
            builder: (context, isSticky, _) {
              // Use SlideTransition inside ValueListenableBuilder for smoother animation
              return AnimatedSlide(
                offset: isSticky ? Offset.zero : const Offset(0, -1),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                child: AnimatedOpacity(
                  opacity: isSticky ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    height: 36.0, // Fixed height to avoid layout shifts
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: isSticky ? [
                        BoxShadow(
                          color: Colors.black.withAlpha(20),
                          blurRadius: 4.0,
                          offset: const Offset(0, 2),
                        ),
                      ] : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: QuickFilters(
                        filters: shopLatestFilterMaps,
                        onFilterSelected: (index) {
                          ref.read(shopLatestFilterProvider.notifier).selectCategory(index);
                        },
                        usePills: true,
                        backgroundColor: Colors.white,
                        useElevation: false,
                        activeColor: Colors.black,
                        inactiveColor: Colors.grey.shade700,
                        fontSize: 10.0,
                        pillPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        alignment: Alignment.centerLeft,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
