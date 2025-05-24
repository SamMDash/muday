import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/products/presentation/providers/recommendation_provider.dart';
import 'package:zemen/features/home/presentation/widgets/index.dart';
import 'package:zemen/features/home/presentation/controllers/home_scroll_manager.dart';
import 'package:zemen/features/home/presentation/providers/category_providers.dart';
import 'package:zemen/features/home/presentation/providers/trend_provider.dart';
import 'package:zemen/features/home/presentation/constants/home_screen_constants.dart';
import 'package:zemen/features/home/domain/models/category_model.dart';
import 'package:zemen/features/home/domain/models/trend_model.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  late final HomeScrollManager _scrollManager;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollManager = HomeScrollManager();
    _initializeData();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollManager.refreshPositions();
    });
  }
  
  void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
      ref.read(recommendationProvider.notifier).fetchRecommendations(limit: 10);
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

  // Helper method to convert CategoryModel to Map<String, dynamic>
  List<Map<String, dynamic>> _convertCategoriesToMaps(List<CategoryModel> categories) {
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
    }).toList();
  }

  @override
  void dispose() {
    _scrollManager.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= HomeScreenConstants.mobileBreakpoint;
    
    final mainCategories = ref.watch(mainCategoryProvider);
    final subCategories = ref.watch(subCategoryProvider);
    final shopLatestFilters = ref.watch(shopLatestFilterProvider);
    final trends = ref.watch(trendProvider);
    
    // Convert model objects to maps for compatibility with existing components
    final trendMaps = _convertTrendsToMaps(trends);
    final shopLatestFilterMaps = _convertCategoriesToMaps(shopLatestFilters);
    
    // Refresh positions on every build to ensure we've captured the shop latest position
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollManager.refreshPositions();
    });

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            title: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'FASHION',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                      letterSpacing: 1.2,
                    ),
                  ),
                  TextSpan(
                    text: 'NOVA',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.refresh, color: Colors.black, size: 24),
                onPressed: () {
                  // Refresh functionality
                },
              ),
            ],
            floating: true,
            snap: true,
          ),

          // Use CustomSearchBar
          SliverToBoxAdapter(
            child: CustomSearchBar(
              onNotificationTap: () {
                // Handle notification tap
              },
            ),
          ),

          // Horizontal Navigation Bar
          SliverToBoxAdapter(
            child: Column(
              children: [
                // Main Categories Navigation
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: mainCategories.map((category) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: GestureDetector(
                          onTap: () {
                            ref.read(mainCategoryProvider.notifier).selectCategory(mainCategories.indexOf(category));
                          },
                          child: Text(
                            category.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: category.isSelected ? Colors.black : Colors.grey.shade600,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // Subcategories Navigation
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: subCategories.map((subcategory) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: GestureDetector(
                          onTap: () {
                            ref.read(subCategoryProvider.notifier).selectCategory(subCategories.indexOf(subcategory));
                          },
                          child: Text(
                            subcategory.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: subcategory.isSelected ? Colors.red : Colors.grey.shade600,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          SliverToBoxAdapter(
            child: ValueListenableBuilder<bool>(
              valueListenable: _scrollManager.isCategorySticky,
              builder: (context, isCategorySticky, _) {
                return SizedBox(height: isCategorySticky ? HomeScreenConstants.searchBarHeight : 0);
              },
            ),
          ),
          
          // Main Content Sections
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PromotionBanner(
                  title: "NEW STYLES ADDED",
                  subtitle: "60-90% OFF SALE",
                  buttonText: "SHOP NOW",
                  routePath: "/products/flash-sales",
                  onTap: () {
                    context.push('/products/flash-sales');
                  },
                ),
                
                const SizedBox(height: HomeScreenConstants.sectionSpacing),
                
                // Pass the converted trend maps instead of the TrendModel objects
                TrendReport(trends: trendMaps),

                TopPromotionBanner(
                  title: "Exclusive Offer",
                  subtitle: "Get 50% off on your first purchase!",
                  buttonText: "Shop Now",
                  onTap: () {
                    context.push('/exclusive-offer');
                  },
                ),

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
                  'imageUrl': 'https://images.pexels.com/photos/388415/pexels-photo-388415.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                },
                {
                  'name': 'Sleepwear',
                  'imageUrl': 'https://images.pexels.com/photos/32123490/pexels-photo-32123490/free-photo-of-trendy-woman-in-casual-fashion-surrounded-by-pampas-grass.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
                },
              ],
            ),
          ),

          // Shop The Latest Section with stored key - passing converted maps
          SliverToBoxAdapter(
            child: ShopTheLatestSection(
              key: _scrollManager.shopTheLatestKey,
              quickFilters: shopLatestFilterMaps,
              onFilterSelected: (index) {
                ref.read(shopLatestFilterProvider.notifier).selectCategory(index);
              },
              onLoadMore: _loadMoreProducts,
              isLoadingMore: _isLoadingMore,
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
    );
  }
}