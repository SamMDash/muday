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
    // Simulate loading - in real app this would load more data
    setState(() {
      _isLoadingMore = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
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
    final shopLatestFilters = ref.watch(shopLatestFilterProvider);
    // trendProvider removed / not available; we'll build trends from categories below
    final trends = <TrendModel>[];
    final brandsAsync = ref.watch(primaryCategoryProvider);

    // Convert model objects to maps for compatibility with existing components
    final trendMaps =
        trends
            .map(
              (trend) => {
                'title': trend.title,
                'imagePath': trend.imagePath,
                'category': trend.category,
              },
            )
            .toList();
    final shopLatestFilterMaps =
        shopLatestFilters
            .map(
              (category) => {
                'name': category.name,
                'isSelected': category.isSelected,
              },
            )
            .toList();

    // Refresh positions on every build to ensure we've captured the shop latest position
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollManager.refreshPositions();
    });
    return brandsAsync.when(
      loading:
          () => _buildScaffoldContent(
            context,
            [], // Pass empty list to show content immediately
            trendMaps,
            shopLatestFilterMaps,
            isMobile,
          ),
      error: (error, stack) {
        LoggerService.logError(
          'HomeScreen: Error loading brands',
          error: error,
          stackTrace: stack,
        );
        return Scaffold(
          backgroundColor: AppDesignSystem.background,
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.spaceLG),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: AppDesignSystem.error,
                  ),
                  SizedBox(height: AppDesignSystem.spaceMD),
                  Text(
                    'Unable to load brands',
                    style: AppDesignSystem.titleMedium.copyWith(
                      color: AppDesignSystem.error,
                    ),
                  ),
                  SizedBox(height: AppDesignSystem.spaceSM),
                  Text(
                    'Please check your connection and try again',
                    style: AppDesignSystem.bodyMedium.copyWith(
                      color: AppDesignSystem.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: AppDesignSystem.spaceLG),
                  FilledButton(
                    onPressed: () => ref.refresh(primaryCategoryProvider),
                    child: const Text('Retry'),
                  ),
                ],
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
    // If there are no brands yet, return a safe placeholder to avoid
    // constructing TabController/TabBarView with a zero-length list which
    // can cause runtime errors in the Tab widgets.
    if (brands.isEmpty) {
      return Scaffold(
        backgroundColor: AppDesignSystem.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.spaceLG),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Loading brands...'),
                ],
              ),
            ),
          ),
        ),
      );
    }
    // Update TabController length if needed. Create the new controller
    // first and then dispose the old one to avoid passing a disposed
    // controller to children during the rebuild (which caused
    // 'Unexpected null value' in TabBar internals).
    if (_tabController.length != brands.length) {
      final oldIndex = _tabController.index;
      final oldController = _tabController;
      final newController = TabController(
        length: brands.length,
        vsync: this,
        initialIndex: oldIndex < brands.length ? oldIndex : 0,
      );
      _tabController = newController;
      // Dispose old controller after swapping to ensure any widgets
      // still referencing it during this frame won't hit a disposed
      // controller.
      try {
        oldController.dispose();
      } catch (_) {
        // Ignore any dispose-time errors; the swap prevents the main issue.
      }
    }
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      body: Container(
        color: AppDesignSystem.background,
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
                          () =>
                              const Center(child: CircularProgressIndicator()),
                      error:
                          (error, stack) => Center(
                            child: Padding(
                              padding: EdgeInsets.all(AppDesignSystem.spaceLG),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.category_outlined,
                                    size: 48,
                                    color: AppDesignSystem.error,
                                  ),
                                  SizedBox(height: AppDesignSystem.spaceMD),
                                  Text(
                                    'Categories for ${brand.name} unavailable',
                                    style: AppDesignSystem.titleMedium.copyWith(
                                      color: AppDesignSystem.error,
                                    ),
                                  ),
                                  SizedBox(height: AppDesignSystem.spaceSM),
                                  Text(
                                    'Please try again',
                                    style: AppDesignSystem.bodyMedium.copyWith(
                                      color: AppDesignSystem.onSurfaceVariant,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  SizedBox(height: AppDesignSystem.spaceLG),
                                  FilledButton(
                                    onPressed:
                                        () => ref.refresh(
                                          secondaryCategoryProvider,
                                        ),
                                    child: const Text('Retry'),
                                  ),
                                ],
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
    // Use trend data or generate basic trends for the category
    final List<Map<String, String>> filteredTrends =
        trendMaps.isNotEmpty
            ? trendMaps
            : TrendReport.generateTrendsForCategory(brand.name, categories);

    // Banners fetch their own product data now; HomeScreen just instantiates them.

    // Generate a simple identifier for this tab content
    final String tabIdentifier =
        categories.isNotEmpty ? categories[0].name : 'default';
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
                  // Personalized Header Section - Moved to very top
                  PersonalizedHeader(),

                  SizedBox(height: HomeScreenConstants.sectionSpacing),

                  FeaturedProductBanner(),

                  SizedBox(height: HomeScreenConstants.sectionSpacing),

                  // Flash Sales Section - Moved up for urgency/FOMO
                  FlashSalesSection(),

                  SizedBox(height: HomeScreenConstants.sectionSpacing),

                  // Ethiopian-themed Trend Report (use local assets)
                  TrendReport(trends: filteredTrends),

                  SizedBox(height: HomeScreenConstants.sectionSpacing),

                  // Category Spotlight Section
                  CategorySpotlightSection(),

                  SizedBox(height: HomeScreenConstants.sectionSpacing),

                  // Social Proof Section
                  SocialProofSection(),

                  SizedBox(height: HomeScreenConstants.sectionSpacing),

                  HeroDealBanner(),

                  // Vacation banner removed
                ],
              ),
            ),

            // Shop by Brand Section - now loads real sellers from API
            SliverToBoxAdapter(child: ShopByBrandSection()),

            // Vacation banner moved below Shop by Brand
            SliverToBoxAdapter(
              child: SeasonalCollectionBanner(
                title: '${brand.name} Collection',
                subtitle: 'Discover the latest ${brand.name} trends',
                buttonText: 'Explore ${brand.name}',
                onTap: () {},
              ),
            ),

            // Island Escape banner removed

            // Shop The Latest Section with a unique key for each tab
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
