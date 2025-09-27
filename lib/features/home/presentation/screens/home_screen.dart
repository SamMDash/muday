import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/home/presentation/widgets/index.dart';
import 'package:zemen/features/home/presentation/widgets/navigation/navigation.dart';
import 'package:zemen/features/home/presentation/controllers/home_scroll_manager.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/features/home/presentation/constants/home_screen_constants.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/models/navigation_model.dart';
import 'package:zemen/features/home/domain/models/trend_model.dart';
import 'package:zemen/features/home/presentation/utils/section_navigator.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/shared/services/logger_service.dart';

/// HomeScreen displays the main landing page for the app, including product tabs, trends, and navigation.
/// Uses Riverpod for state management and AppDesignSystem for consistent design.
/// Handles product fetching, tab navigation, and scroll management.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  late final HomeScrollManager _scrollManager;
  late TabController _tabController;
  bool _isLoadingMore = false;
  bool _isScrolled = false; // Track scroll state
  // Create persistent maps to store keys for each tab
  final Map<String, GlobalKey> _tabKeys = {};
  @override
  void initState() {
    super.initState();
    _scrollManager = HomeScrollManager();

    // Initialize TabController with default length - will be updated when brands load
    _tabController = TabController(length: 1, vsync: this);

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

  /// Initializes product data on screen load.
  void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        ref.read(productProvider.notifier).fetchProducts();
      } catch (e, stack) {
        LoggerService.logError(
          'HomeScreen: Failed to fetch products',
          error: e,
          stackTrace: stack,
        );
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

  // Helper method to convert CatalogItem to Map<String, dynamic>
  List<Map<String, dynamic>> _convertCategoriesToMaps(
    List<CatalogItem> categories,
  ) {
    return categories
        .map(
          (category) => {
            'name': category.name,
            'isSelected': category.isSelected,
          },
        )
        .toList();
  }

  // Helper method to convert TrendModel to Map<String, String>
  List<Map<String, String>> _convertTrendsToMaps(List<TrendModel> trends) {
    return trends
        .map(
          (trend) => {
            'title': trend.title,
            'imagePath': trend.imagePath,
            'category': trend.category,
          },
        )
        .toList();
  }

  // Helper method to create a CartItem
  /// Creates a CartItem from a product object.
  CartItem _createCartItem(dynamic product) {
    try {
      return CartItem(
        id: product.id,
        productId: product.id,
        name: product.name,
        price: product.price,
        quantity: 1,
        imageUrl: product.images.isNotEmpty ? product.images[0] : '',
        description: product.description ?? '',
        category: product.category ?? '',
        color: product.colors ?? [],
        images: product.images ?? [],
        brand: product.brand ?? '',
        countInStock: product.countInStock ?? 0,
        numReviews: product.numReviews ?? 0,
        rating: product.rating ?? 0,
        material: product.material ?? '',
      );
    } catch (e, stack) {
      LoggerService.logError(
        'HomeScreen: Failed to create CartItem',
        error: e,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollManager.dispose();

    // Clear maps to release any references
    _tabKeys.clear();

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
    // trendProvider removed / not available; we'll build trends from categories below
    final trends = <TrendModel>[];
    final brandsAsync = ref.watch(primaryCategoryProvider);

    // Convert model objects to maps for compatibility with existing components
    final trendMaps = _convertTrendsToMaps(trends);
    final shopLatestFilterMaps = _convertCategoriesToMaps(shopLatestFilters);

    // Refresh positions on every build to ensure we've captured the shop latest position
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollManager.refreshPositions();
    });
    return brandsAsync.when(
      loading:
          () => Scaffold(
            backgroundColor: AppDesignSystem.background,
            body: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.background,
                    AppDesignSystem.surfaceVariant.withValues(alpha: 0.3),
                  ],
                ),
              ),
              child: Center(
                child: Card(
                  elevation: 8,
                  shadowColor: AppDesignSystem.shadow.withValues(alpha: 0.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.space4),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceLG * 1.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.primary.withValues(
                              alpha: 0.1,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: CircularProgressIndicator(
                            color: AppDesignSystem.primary,
                            strokeWidth: 3,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceLG),
                        Text(
                          'Loading Zemen',
                          style: AppDesignSystem.headlineSmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppDesignSystem.primary,
                          ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceSM),
                        Text(
                          'Setting up your shopping experience...',
                          style: AppDesignSystem.bodyMedium.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      error: (error, stack) {
        LoggerService.logError(
          'HomeScreen: Error loading brands',
          error: error,
          stackTrace: stack,
        );
        return Scaffold(
          backgroundColor: AppDesignSystem.background,
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppDesignSystem.background,
                  AppDesignSystem.errorContainer.withValues(alpha: 0.05),
                ],
              ),
            ),
            child: Center(
              child: Container(
                margin: EdgeInsets.all(AppDesignSystem.spaceLG),
                child: Card(
                  elevation: 12,
                  shadowColor: AppDesignSystem.error.withValues(alpha: 0.15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDesignSystem.space4),
                    side: BorderSide(
                      color: AppDesignSystem.error.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(AppDesignSystem.spaceLG * 1.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: EdgeInsets.all(AppDesignSystem.spaceMD),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.errorContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.wifi_off_rounded,
                            size: AppDesignSystem.iconSizeLG * 1.5,
                            color: AppDesignSystem.error,
                          ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceLG),
                        Text(
                          'Connection Error',
                          style: AppDesignSystem.headlineSmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppDesignSystem.error,
                          ),
                        ),
                        SizedBox(height: AppDesignSystem.spaceSM),
                        Text(
                          'Unable to load content. Please check your internet connection.',
                          style: AppDesignSystem.bodyMedium.copyWith(
                            color: AppDesignSystem.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: AppDesignSystem.spaceXS),
                        Text(
                          error.toString().length > 100
                              ? '${error.toString().substring(0, 100)}...'
                              : error.toString(),
                          style: AppDesignSystem.bodySmall.copyWith(
                            color: AppDesignSystem.onSurfaceVariant.withValues(
                              alpha: 0.7,
                            ),
                            fontStyle: FontStyle.italic,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: AppDesignSystem.spaceLG * 1.5),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: AppDesignSystem.outline,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppDesignSystem.spaceLG,
                                  vertical: AppDesignSystem.spaceMD,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppDesignSystem.space3,
                                  ),
                                ),
                              ),
                              child: Text(
                                'Go Back',
                                style: TextStyle(
                                  color: AppDesignSystem.onSurfaceVariant,
                                ),
                              ),
                            ),
                            SizedBox(width: AppDesignSystem.spaceMD),
                            FilledButton(
                              onPressed:
                                  () => ref.refresh(primaryCategoryProvider),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppDesignSystem.primary,
                                foregroundColor: AppDesignSystem.onPrimary,
                                elevation: 4,
                                shadowColor: AppDesignSystem.primary.withValues(
                                  alpha: 0.3,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: AppDesignSystem.spaceLG * 1.5,
                                  vertical: AppDesignSystem.spaceMD,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppDesignSystem.space3,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.refresh, size: 18),
                                  SizedBox(width: AppDesignSystem.spaceXS),
                                  const Text('Try Again'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      data: (brands) {
        return _buildScaffoldContent(
          context,
          brands,
          trendMaps,
          shopLatestFilterMaps,
          isMobile,
        );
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
      backgroundColor: AppDesignSystem.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppDesignSystem.background,
              AppDesignSystem.surfaceVariant.withValues(alpha: 0.2),
              AppDesignSystem.background,
            ],
            stops: const [0.0, 0.3, 1.0],
          ),
        ),
        child: SafeArea(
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
                    child:
                        SizedBox(), // Empty as we build it in the delegate now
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
            },
            body: TabBarView(
              controller: _tabController,
              physics: const AlwaysScrollableScrollPhysics(),
              children:
                  brands.map<Widget>((brand) {
                    // Use the categoryProvider to get categories for the selected brand
                    final categoriesAsync = ref.watch(
                      secondaryCategoryProvider,
                    );

                    return categoriesAsync.when(
                      loading:
                          () => Center(
                            child: Container(
                              padding: EdgeInsets.all(AppDesignSystem.spaceLG),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(
                                      AppDesignSystem.spaceMD,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppDesignSystem.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: CircularProgressIndicator(
                                      color: AppDesignSystem.primary,
                                      strokeWidth: 3,
                                      strokeCap: StrokeCap.round,
                                    ),
                                  ),
                                  SizedBox(height: AppDesignSystem.spaceMD),
                                  Text(
                                    'Loading categories...',
                                    style: AppDesignSystem.bodyMedium.copyWith(
                                      color: AppDesignSystem.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      error:
                          (error, stack) => Center(
                            child: Container(
                              margin: EdgeInsets.all(AppDesignSystem.spaceLG),
                              child: Card(
                                elevation: 8,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppDesignSystem.space4,
                                  ),
                                  side: BorderSide(
                                    color: AppDesignSystem.error.withValues(
                                      alpha: 0.2,
                                    ),
                                    width: 1,
                                  ),
                                ),
                                child: Padding(
                                  padding: EdgeInsets.all(
                                    AppDesignSystem.spaceLG,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(
                                          AppDesignSystem.spaceMD,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppDesignSystem.errorContainer,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.category_outlined,
                                          size: AppDesignSystem.iconSizeLG,
                                          color: AppDesignSystem.error,
                                        ),
                                      ),
                                      SizedBox(height: AppDesignSystem.spaceMD),
                                      Text(
                                        'Categories Unavailable',
                                        style: AppDesignSystem.titleMedium
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: AppDesignSystem.error,
                                            ),
                                      ),
                                      SizedBox(height: AppDesignSystem.spaceSM),
                                      Text(
                                        'Unable to load product categories',
                                        style: AppDesignSystem.bodyMedium
                                            .copyWith(
                                              color:
                                                  AppDesignSystem
                                                      .onSurfaceVariant,
                                            ),
                                        textAlign: TextAlign.center,
                                      ),
                                      SizedBox(height: AppDesignSystem.spaceLG),
                                      FilledButton.icon(
                                        onPressed:
                                            () => ref.refresh(
                                              secondaryCategoryProvider,
                                            ),
                                        icon: Icon(Icons.refresh, size: 18),
                                        label: const Text('Retry'),
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              AppDesignSystem.primary,
                                          foregroundColor:
                                              AppDesignSystem.onPrimary,
                                          padding: EdgeInsets.symmetric(
                                            horizontal: AppDesignSystem.spaceLG,
                                            vertical: AppDesignSystem.spaceMD,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppDesignSystem.space3,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      data:
                          (brandCategories) => _buildTabContent(
                            context,
                            brand,
                            brandCategories,
                            trendMaps,
                            shopLatestFilterMaps,
                            isMobile,
                          ),
                    );
                  }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(
    BuildContext context,
    CatalogItem brand,
    List<CatalogItem> categories,
    List<Map<String, String>> trendMaps,
    List<Map<String, dynamic>> shopLatestFilterMaps,
    bool isMobile,
  ) {
    // Prepare brand name for matching
    final brandNameLower = brand.name.toLowerCase().trim();

    // If there's no external trend provider data, build a basic trend list
    // from the available categories so the TrendReport can display something
    // relevant to the current tab.
    String imageForCategory(String name) {
      final n = name.toLowerCase();
      if (n.contains('habesha')) {
        return 'assets/images/habesha_kemis/weg_design/weg_design_2.jpg';
      }
      if (n.contains('chiffon')) {
        return 'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_1.jpg';
      }
      if (n.contains('leather') || n.contains('lether')) {
        return 'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg';
      }
      // Fallback: empty string will cause TrendReport to show shimmer/placeholder
      return '';
    }

    // Curated local trend items per primary tab (Ethiopian-focused)
    final Map<String, List<Map<String, String>>> curatedTrends = {
      'Habesha Kemis': [
        {
          'title': 'Habesha Chic',
          'imagePath':
              'assets/images/habesha_kemis/weg_design/weg_design_2.jpg',
          'category': 'Habesha Kemis',
        },
        {
          'title': 'Ceremonial Colors',
          'imagePath':
              'assets/images/habesha_kemis/selam_design/selam_design_3.jpg',
          'category': 'Traditional',
        },
        {
          'title': 'Cultural Accessories',
          'imagePath':
              'assets/images/habesha_kemis/queens_closet/queens_closet_2.jpg',
          'category': 'Jewellery',
        },
      ],
      'Chiffon': [
        {
          'title': 'Chiffon Elegance',
          'imagePath':
              'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_1.jpg',
          'category': 'Chiffon',
        },
        {
          'title': 'Soft Drapes',
          'imagePath':
              'assets/images/chiffon/lewam_chiffon/lewam_chiffon_1.jpg',
          'category': 'Chiffon Dresses',
        },
      ],
      'Leather': [
        {
          'title': 'Crafted Leather',
          'imagePath':
              'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg',
          'category': 'Leather',
        },
      ],
    };

    // try to find a curated match for the current brand
    String? curatedKey;
    for (final key in curatedTrends.keys) {
      final kl = key.toLowerCase();
      if (brandNameLower.contains(kl) || kl.contains(brandNameLower)) {
        curatedKey = key;
        break;
      }
    }

    final List<Map<String, String>> baseTrends =
        trendMaps.isNotEmpty
            ? List<Map<String, String>>.from(trendMaps)
            : (curatedKey != null
                ? curatedTrends[curatedKey]!
                : categories
                    .map(
                      (c) => {
                        'title': c.name,
                        'imagePath': imageForCategory(c.name),
                        'category': c.name,
                      },
                    )
                    .toList());

    // First try to match trends by the primary brand/tab name (case-insensitive)
    List<Map<String, String>> filteredTrends =
        baseTrends.where((trend) {
          final cat = (trend['category'] ?? '').toLowerCase();
          return cat.contains(brandNameLower) || brandNameLower.contains(cat);
        }).toList();

    // If no direct matches, try matching by the tab's categories list
    if (filteredTrends.isEmpty && categories.isNotEmpty) {
      final categoryNames =
          categories.map((c) => c.name.toLowerCase()).toList();
      filteredTrends =
          baseTrends.where((trend) {
            final cat = (trend['category'] ?? '').toLowerCase();
            return categoryNames.any(
              (cn) => cn.contains(cat) || cat.contains(cn),
            );
          }).toList();
    }

    // Fallback aliases - common variants
    if (filteredTrends.isEmpty) {
      final Map<String, List<String>> trendAliases = {
        'Habesha Kemis': ['habesha', 'habesha kemis', 'traditional'],
        'Chiffon': ['chiffon', 'chiffon dresses'],
        'Leather': ['leather', 'lether'],
      };
      String? matchedAliasKey;
      for (final entry in trendAliases.entries) {
        for (final alias in entry.value) {
          final a = alias.toLowerCase();
          if (brandNameLower.contains(a) || a.contains(brandNameLower)) {
            matchedAliasKey = entry.key;
            break;
          }
        }
        if (matchedAliasKey != null) break;
      }
      if (matchedAliasKey != null) {
        filteredTrends =
            baseTrends
                .where(
                  (t) => (t['category'] ?? '').toLowerCase().contains(
                    matchedAliasKey!.toLowerCase(),
                  ),
                )
                .toList();
      }
    }

    // Final fallback: show constructed base trends if nothing matched to avoid empty UI
    if (filteredTrends.isEmpty) {
      filteredTrends = List<Map<String, String>>.from(baseTrends);
    }
    // Generate a truly unique identifier for this tab content
    final String tabIdentifier =
        categories.isNotEmpty
            ? '${categories[0].name}-${categories.length}-${categories.hashCode}'
            : 'default-${DateTime.now().millisecondsSinceEpoch}';
    // Create or reuse keys for this specific tab
    if (!_tabKeys.containsKey(tabIdentifier)) {
      _tabKeys[tabIdentifier] = GlobalKey();
    }
    // Get the persistent references for this tab
    final shopLatestKey = _tabKeys[tabIdentifier]!;

    return Stack(
      children: [
        // Use CustomScrollView that works with NestedScrollView
        CustomScrollView(
          // Remove the separate scroll controller to work with NestedScrollView
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Add category navigation at the top of the content
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: AppDesignSystem.spaceSM),
                child: CatalogNavigation(categories: categories),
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
                      // Use SectionNavigator to navigate to section detail screen
                      final productState = ref.read(productProvider);
                      SectionNavigator.navigateToSection(
                        context,
                        title: "NEW STYLES ADDED",
                        subtitle: "60-90% OFF SALE",
                        products: productState.products,
                        createCartItemCallback: _createCartItem,
                        backgroundColor: AppDesignSystem.surfaceVariant,
                      );
                    },
                  ),

                  SizedBox(height: HomeScreenConstants.sectionSpacing),

                  // Ethiopian-themed Trend Report (use local assets)
                  TrendReport(
                    trends: filteredTrends,
                    onTrendTap: (title, category, imageUrl) {
                      final productState = ref.read(productProvider);
                      // Filter products based on the trend category
                      final trendProducts =
                          productState.products
                              .where(
                                (product) =>
                                    (product.category.toLowerCase()).contains(
                                      category.toLowerCase(),
                                    ) ||
                                    (product.description.toLowerCase())
                                        .contains(category.toLowerCase()) ||
                                    (product.name.toLowerCase()).contains(
                                      category.toLowerCase(),
                                    ),
                              )
                              .toList();

                      // Use all products if no matching products are found
                      final productsToShow =
                          trendProducts.isNotEmpty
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
                      final exclusiveProducts =
                          productState.products
                              .where((product) => (product.discount ?? 0) >= 50)
                              .toList();

                      SectionNavigator.navigateToSection(
                        context,
                        title: "Exclusive Offer",
                        subtitle: "Get 50% off on your first purchase!",
                        products: exclusiveProducts,
                        createCartItemCallback: _createCartItem,
                        backgroundColor: AppDesignSystem.surface,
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
                      final vacationProducts =
                          productState.products
                              .where(
                                (product) =>
                                    product.category.toLowerCase().contains(
                                      'vacation',
                                    ) ||
                                    product.category.toLowerCase().contains(
                                      'summer',
                                    ),
                              )
                              .toList();

                      SectionNavigator.navigateToSection(
                        context,
                        title: "VACATION COLLECTION",
                        subtitle: "Effortless pieces for wherever you land.",
                        products:
                            vacationProducts.isEmpty
                                ? productState.products
                                : vacationProducts,
                        createCartItemCallback: _createCartItem,
                        backgroundImageUrl:
                            "https://images.pexels.com/photos/3935702/pexels-photo-3935702.jpeg",
                      );
                    },
                  ),
                ],
              ),
            ),

            // Shop by Brand Section
            SliverToBoxAdapter(
              child: ShopByBrandSection(
                brands:
                    (() {
                      // Group brands by primary category so we can show only the
                      // relevant brands for the active primary tab.
                      final Map<String, List<Map<String, String>>>
                      brandGroups = {
                        'Chiffon': [
                          {
                            'name': 'Aniye chiffon',
                            'imagePath':
                                'assets/images/chiffon/aniye_chiffon/aniye_chiffon_1.jpg',
                          },
                          {
                            'name': 'Chiffon by messi',
                            'imagePath':
                                'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_1.jpg',
                          },
                          {
                            'name': 'Lewam chiffon',
                            'imagePath':
                                'assets/images/chiffon/lewam_chiffon/lewam_chiffon_1.jpg',
                          },
                          {
                            'name': 'Lidiya chiffon',
                            'imagePath':
                                'assets/images/chiffon/lidiya_chiffon/lidiya_chiffon_1.jpg',
                          },
                          {
                            'name': 'Mercy chiffon',
                            'imagePath':
                                'assets/images/chiffon/mercy_chiffon/mercy_chiffon_1.jpg',
                          },
                        ],
                        'Habesha Kemis': [
                          {
                            'name': 'weg design',
                            'imagePath':
                                'assets/images/habesha_kemis/weg_design/weg_design_1.jpg',
                          },
                          {
                            'name': 'Selam design',
                            'imagePath':
                                'assets/images/habesha_kemis/selam_design/selam_design_1.jpg',
                          },
                          {
                            'name': 'Queens closet',
                            'imagePath':
                                'assets/images/habesha_kemis/queens_closet/queens_closet_1.jpg',
                          },
                          {
                            'name': 'Hindeke habesha dress',
                            'imagePath':
                                'assets/images/habesha_kemis/hindeke_habesha_dress/hindeke_habesha_dress_1.jpg',
                          },
                          {
                            'name': 'Habesha dress(store)',
                            'imagePath':
                                'assets/images/habesha_kemis/habesha_dress(store)/habesha_dress(store)_1.jpg',
                          },
                        ],
                        'Leather': [
                          {
                            'name': 'Abyssinia lether',
                            'imagePath':
                                'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg',
                          },
                          {
                            'name': 'Dalga leather',
                            'imagePath':
                                'assets/images/leather/dalga_leather/dalga_leather_1.jpg',
                          },
                          {
                            'name': 'Infinite lether',
                            'imagePath':
                                'assets/images/leather/infinite_lether/infinite_lether_1.jpg',
                          },
                          {
                            'name': 'Sabawian lether',
                            'imagePath':
                                'assets/images/leather/sabawian_lether/sabawian_lether_1.jpg',
                          },
                          {
                            'name': 'Tibeb lether',
                            'imagePath':
                                'assets/images/leather/tibeb_lether/tibeb_lether_1.jpg',
                          },
                        ],
                      };

                      // Use the primary brand's name to pick the right group.
                      // Try exact, partial and alias matches (case-insensitive)
                      final brandNameLower = brand.name.toLowerCase().trim();
                      String? matchedKey;
                      for (final key in brandGroups.keys) {
                        final keyLower = key.toLowerCase();
                        if (brandNameLower == keyLower ||
                            brandNameLower.contains(keyLower) ||
                            keyLower.contains(brandNameLower)) {
                          matchedKey = key;
                          break;
                        }
                      }

                      // Fallback alias mapping for common variants/spelling
                      if (matchedKey == null) {
                        final Map<String, List<String>> aliases = {
                          'Chiffon': ['chiffon dresses', 'chiffon'],
                          'Habesha Kemis': [
                            'habesha',
                            'habesha kemis',
                            'habesha kemise',
                          ],
                          'Leather': ['leather', 'lether'],
                        };
                        for (final entry in aliases.entries) {
                          for (final alias in entry.value) {
                            final a = alias.toLowerCase();
                            if (brandNameLower.contains(a) ||
                                a.contains(brandNameLower)) {
                              matchedKey = entry.key;
                              break;
                            }
                          }
                          if (matchedKey != null) break;
                        }
                      }

                      return matchedKey != null
                          ? brandGroups[matchedKey]!
                          : <Map<String, String>>[];
                    })(),
              ),
            ),

            // Island Escape Banner
            SliverToBoxAdapter(
              child: IslandEscapeBanner(
                title: "ISLAND ESCAPE",
                subtitle:
                    "Swim, linens, florals—basically a vacation in your closet.",
                buttonText: "SHOP NOW",
                onTap: () {
                  final productState = ref.read(productProvider);
                  // Filter products for island escape collection
                  final islandProducts =
                      productState.products
                          .where(
                            (product) =>
                                product.category.toLowerCase().contains(
                                  'swim',
                                ) ||
                                product.category.toLowerCase().contains(
                                  'beach',
                                ) ||
                                product.material.toLowerCase().contains(
                                  'linen',
                                ),
                          )
                          .toList();

                  SectionNavigator.navigateToSection(
                    context,
                    title: "ISLAND ESCAPE",
                    subtitle:
                        "Swim, linens, florals—basically a vacation in your closet.",
                    products:
                        islandProducts.isEmpty
                            ? productState.products
                            : islandProducts,
                    createCartItemCallback: _createCartItem,
                    backgroundImageUrl:
                        "https://images.pexels.com/photos/1450372/pexels-photo-1450372.jpeg",
                    backgroundColor: AppDesignSystem.surface,
                  );
                },
              ),
            ),

            // Shop by Category Section
            SliverToBoxAdapter(
              child: ShopByCatalogSection(
                categories:
                    (() {
                      // Define curated category groups per primary tab.
                      final Map<String, List<Map<String, String>>>
                      categoryGroups = {
                        'Habesha Kemis': [
                          {
                            'name': 'Habesha Kemis',
                            'imageUrl':
                                'assets/images/habesha_kemis/weg_design/weg_design_1.jpg',
                          },
                          {
                            'name': 'Traditional Accessories',
                            'imageUrl':
                                'assets/images/habesha_kemis/queens_closet/queens_closet_1.jpg',
                          },
                          {
                            'name': 'Ceremonial Colors',
                            'imageUrl':
                                'assets/images/habesha_kemis/selam_design/selam_design_1.jpg',
                          },
                        ],
                        'Chiffon': [
                          {
                            'name': 'Chiffon Dresses',
                            'imageUrl':
                                'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_2.jpg',
                          },
                          {
                            'name': 'Soft Drapes',
                            'imageUrl':
                                'assets/images/chiffon/lewam_chiffon/lewam_chiffon_1.jpg',
                          },
                          {
                            'name': 'Evening Chiffon',
                            'imageUrl':
                                'assets/images/chiffon/aniye_chiffon/aniye_chiffon_1.jpg',
                          },
                        ],
                        'Leather': [
                          {
                            'name': 'Leather Bags',
                            'imageUrl':
                                'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg',
                          },
                          {
                            'name': 'Leather Shoes',
                            'imageUrl':
                                'assets/images/leather/abyssinia_lether/abyssinia_lether_1.jpg',
                          },
                        ],
                      };

                      final brandNameLower = brand.name.toLowerCase().trim();
                      String? matchedKey;
                      for (final key in categoryGroups.keys) {
                        final keyLower = key.toLowerCase();
                        if (brandNameLower == keyLower ||
                            brandNameLower.contains(keyLower) ||
                            keyLower.contains(brandNameLower)) {
                          matchedKey = key;
                          break;
                        }
                      }

                      // Try simple aliases if nothing matched exactly
                      if (matchedKey == null) {
                        final Map<String, List<String>> aliases = {
                          'Habesha Kemis': [
                            'habesha',
                            'habesha kemis',
                            'traditional',
                          ],
                          'Chiffon': ['chiffon', 'chiffon dresses'],
                          'Leather': ['leather', 'lether'],
                        };
                        for (final entry in aliases.entries) {
                          for (final alias in entry.value) {
                            final a = alias.toLowerCase();
                            if (brandNameLower.contains(a) ||
                                a.contains(brandNameLower)) {
                              matchedKey = entry.key;
                              break;
                            }
                          }
                          if (matchedKey != null) break;
                        }
                      }

                      // Helper to ensure the returned list has at least 7 items
                      List<Map<String, String>> ensureSeven(
                        List<Map<String, String>> src,
                      ) {
                        final result = List<Map<String, String>>.from(src);
                        while (result.length < 7) {
                          result.add({'name': '', 'imageUrl': ''});
                        }
                        return result;
                      }

                      if (matchedKey != null) {
                        return ensureSeven(categoryGroups[matchedKey]!);
                      }

                      // If no curated group matched, fall back to the runtime categories
                      if (categories.isNotEmpty) {
                        final runtimeList =
                            categories
                                .map(
                                  (c) => {
                                    'name': c.name,
                                    'imageUrl': imageForCategory(c.name),
                                  },
                                )
                                .toList();
                        return ensureSeven(runtimeList);
                      }

                      // Final fallback: minimal default set to preserve layout (padded)
                      return ensureSeven([
                        {
                          'name': 'All Categories',
                          'imageUrl':
                              'assets/images/habesha_kemis/weg_design/weg_design_1.jpg',
                        },
                        {
                          'name': 'New Arrivals',
                          'imageUrl':
                              'assets/images/chiffon/chiffon_by_messi/chiffon_by_messi_2.jpg',
                        },
                      ]);
                    })(),
                onCategoryTap: (categoryName, imageUrl) {
                  final productState = ref.read(productProvider);

                  // Filter products based on the selected category
                  final categoryProducts =
                      productState.products
                          .where(
                            (product) =>
                                (product.category.toLowerCase()).contains(
                                  categoryName.toLowerCase(),
                                ) ||
                                (product.name.toLowerCase()).contains(
                                  categoryName.toLowerCase(),
                                ) ||
                                (product.description.toLowerCase()).contains(
                                  categoryName.toLowerCase(),
                                ),
                          )
                          .toList();

                  // Navigate to section detail screen
                  SectionNavigator.navigateToSection(
                    context,
                    title: categoryName,
                    subtitle: "Shop by Category",
                    products:
                        categoryProducts.isNotEmpty
                            ? categoryProducts
                            : productState.products,
                    createCartItemCallback: _createCartItem,
                    backgroundImageUrl: imageUrl,
                  );
                },
              ),
            ), // Shop The Latest Section with a unique key for each tab
            SliverToBoxAdapter(
              child: ShopTheLatestSection(
                // Use ValueKey with tabIdentifier to ensure uniqueness
                key: ValueKey('shop-latest-$tabIdentifier'),
                quickFilters: shopLatestFilterMaps,
                onFilterSelected: (index) {
                  ref
                      .read(shopLatestFilterProvider.notifier)
                      .selectCategory(index);
                },
                onLoadMore: _loadMoreProducts,
                isLoadingMore: _isLoadingMore,
                sectionKey: shopLatestKey,
              ),
            ),

            // Bottom padding
            SliverToBoxAdapter(
              child: SizedBox(
                height:
                    isMobile
                        ? HomeScreenConstants.mobileBottomPadding
                        : HomeScreenConstants.bottomPadding,
              ),
            ),
          ],
        ), // Fixed sticky filter at the top when scrolled
        Positioned(
          top: 0, // Position at the top of the stack
          left: 0,
          right: 0,
          child: AnimatedSlide(
            offset: _isScrolled ? Offset.zero : const Offset(0, -1),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            child: AnimatedOpacity(
              opacity: _isScrolled ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                height: 36.0,
                decoration: BoxDecoration(
                  color: AppDesignSystem.background,
                  boxShadow: _isScrolled ? AppDesignSystem.shadowSM : null,
                ),
                child: Padding(
                  padding: EdgeInsets.only(top: AppDesignSystem.spaceXS),
                  child: QuickFilters(
                    filters: shopLatestFilterMaps,
                    onFilterSelected: (index) {
                      ref
                          .read(shopLatestFilterProvider.notifier)
                          .selectCategory(index);
                    },
                    usePills: true,
                    backgroundColor: AppDesignSystem.background,
                    useElevation: false,
                    activeColor: AppDesignSystem.primary,
                    inactiveColor: AppDesignSystem.onSurfaceVariant,
                    fontSize: 10.0,
                    pillPadding: EdgeInsets.symmetric(
                      horizontal: AppDesignSystem.spaceSM,
                      vertical: AppDesignSystem.spaceXS,
                    ),
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
