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
  
  final List<Map<String, dynamic>> _shopLatestFilters = [
    {'name': 'NEW IN', 'isSelected': true},
    {'name': 'SALE', 'isSelected': false},
    {'name': 'MATCHING SETS', 'isSelected': false},
    {'name': 'GRAPHICS', 'isSelected': false},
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

  double _shopTheLatestPosition = double.infinity;

  @override
  void initState() {
    super.initState();
    _initializeData();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _captureShopLatestPosition();
    });
    
    _scrollController.addListener(() {
      final showScrollToTop = _scrollController.position.pixels > 800;
      final shouldMakeSticky = _scrollController.position.pixels > 80;

      if (_shopTheLatestPosition == double.infinity) {
        _captureShopLatestPosition();
      }

      final isQuickFilterSticky = _scrollController.position.pixels >= (_shopTheLatestPosition - _calculateDynamicTopOffset());

      if (showScrollToTop != _showScrollToTop || 
          shouldMakeSticky != _isCategorySticky || 
          isQuickFilterSticky != _isQuickFilterSticky) {
        setState(() {
          _showScrollToTop = showScrollToTop;
          _isCategorySticky = shouldMakeSticky;
          _isQuickFilterSticky = isQuickFilterSticky;
        });
      }
    });
  }
  
  void _captureShopLatestPosition() {
    final RenderBox? shopTheLatestBox = _shopTheLatestKey.currentContext?.findRenderObject() as RenderBox?;
    if (shopTheLatestBox != null) {
      final shopTheLatestPosition = shopTheLatestBox.localToGlobal(Offset.zero).dy;
      if (shopTheLatestPosition > 0) {
        setState(() {
          _shopTheLatestPosition = shopTheLatestPosition;
        });
      }
    }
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
  
  void _selectShopLatestFilter(int index) {
    setState(() {
      for (var i = 0; i < _shopLatestFilters.length; i++) {
        _shopLatestFilters[i]['isSelected'] = i == index;
      }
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

  double _calculateDynamicTopOffset() {
    if (_isCategorySticky) {
      return 144;
    } else {
      return 100;
    }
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

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_shopTheLatestPosition == double.infinity) {
        _captureShopLatestPosition();
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(height: _isCategorySticky ? 50 : 0),
              ),
              
              SliverToBoxAdapter(
                child: _isCategorySticky ? SizedBox.shrink() : CustomSearchBar(),
              ),
              
              SliverToBoxAdapter(
                child: _isCategorySticky ? SizedBox.shrink() : SizedBox(height: 8),
              ),
              
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PromotionBanner(
                      title: "NEW STYLES ADDED",
                      subtitle: "60-90% OFF SALE",
                      buttonText: "SHOP NOW",
                      routePath: "/products/flash-sales",
                    ),
                    
                    const SizedBox(height: 16),
                    
                    TrendReport(trends: _trendData),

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

              SliverToBoxAdapter(
                child: ShopTheLatestSection(
                  key: _shopTheLatestKey,
                  quickFilters: _shopLatestFilters,
                  onFilterSelected: _selectShopLatestFilter,
                  onLoadMore: _loadMoreProducts,
                  isLoadingMore: _isLoadingMore,
                ),
              ),
              
              SliverToBoxAdapter(
                child: SizedBox(height: isMobile ? 70 : 90),
              ),
            ],
          ),
          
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
          
          Positioned(
            top: _isCategorySticky ? 50 : -200,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _isCategorySticky ? 1.0 : 0.0,
              child: Container(
                color: Colors.white,
                child: Column(
                  children: [
                    QuickFilters(
                      filters: _mainCategories,
                      onFilterSelected: _selectMainCategory,
                      usePills: false,
                      backgroundColor: Colors.white,
                    ),
                    
                    QuickFilters(
                      filters: _subCategories,
                      onFilterSelected: _selectSubCategory,
                      usePills: false,
                      backgroundColor: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          Positioned(
            top: 56,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _isCategorySticky ? 0.0 : 1.0,
              child: Container(
                color: Colors.white,
                child: Column(
                  children: [
                    QuickFilters(
                      filters: _mainCategories,
                      onFilterSelected: _selectMainCategory,
                      usePills: false,
                      backgroundColor: Colors.white,
                    ),
                    
                    QuickFilters(
                      filters: _subCategories,
                      onFilterSelected: _selectSubCategory,
                      usePills: false,
                      backgroundColor: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          if (_isQuickFilterSticky)
            Positioned(
              top: _isCategorySticky ? _calculateDynamicTopOffset() : 100,
              left: 0,
              right: 0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                transform: Matrix4.translationValues(
                  0, 
                  _isQuickFilterSticky ? 0 : -100,
                  0
                ),
                child: QuickFilters(
                  filters: _shopLatestFilters,
                  onFilterSelected: _selectShopLatestFilter,
                  usePills: true,
                  backgroundColor: Colors.white,
                  useElevation: true,
                ),
              ),
            ),
          
          if (_showScrollToTop)
            Positioned(
              bottom: 90,
              right: 16,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _showScrollToTop ? 1.0 : 0.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        _scrollController.animateTo(
                          0,
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeInOut,
                        );
                      },
                      customBorder: CircleBorder(),
                      splashColor: Colors.white.withOpacity(0.3),
                      child: const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Icon(
                          Icons.arrow_upward_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}