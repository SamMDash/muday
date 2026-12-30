import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/shared/utils/app_snackbar.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/home/presentation/widgets/index.dart';
import 'package:zemen/features/home/presentation/widgets/navigation/navigation.dart';
import 'package:zemen/features/home/presentation/utils/section_navigator.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/products/utils/product_filter.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/home/presentation/controllers/home_scroll_manager.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/features/home/presentation/constants/home_screen_constants.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/design/muday_brand_tokens.dart';
import 'package:zemen/app/theme/theme_provider.dart';
import 'package:zemen/core/utils/responsive_layout.dart';
import 'package:zemen/shared/models/navigation_model.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/core/services/data_preloader.dart';
import 'package:zemen/core/services/image_preloader.dart';
import 'package:zemen/shared/widgets/skeleton_loading.dart';
import 'package:zemen/shared/widgets/add_to_cart_sheet.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/auth/presentation/widgets/registration_fee_modal_sheet.dart';
import 'package:zemen/features/subscription/presentation/widgets/subscription_banner.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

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
  bool _tabControllerUpdateScheduled = false;
  int? _pendingTabControllerLength;
  // Keep the homepage storefront concise; the complete section opens separately.
  static const int _previewProductLimit = 8;
  // Create persistent maps to store keys for each tab
  final Map<String, GlobalKey> _tabKeys = {};
  @override
  void initState() {
    super.initState();
    _scrollManager = HomeScrollManager();

    _tabController = TabController(length: 1, vsync: this);

    _initializeData();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollManager.refreshPositions();
    });
  }

  Future<void> _openRegistrationFeeGate() async {
    if (!mounted) return;
    await showRegistrationFeeModalSheet(context);
  }

  Widget _buildTeaserLockOverlay({required String title}) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.04),
                Colors.black.withValues(alpha: 0.12),
              ],
            ),
          ),
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: EdgeInsets.all(AppDesignSystem.spaceMD),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDesignSystem.spaceSM,
                  vertical: AppDesignSystem.spaceXS,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: AppDesignSystem.iconSizeSM,
                      color: Colors.white,
                    ),
                    SizedBox(width: AppDesignSystem.spaceXS),
                    Text(
                      '$title locked',
                      style: AppDesignSystem.labelSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTeaserSection({
    required Widget child,
    required String title,
    required bool isLimitedAccess,
  }) {
    if (!isLimitedAccess) return child;

    return Stack(children: [child, _buildTeaserLockOverlay(title: title)]);
  }

  /// Initializes product data on screen load.
  void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        // First try to load cached data
        await _loadCachedData();

        // Then fetch fresh data in background
        ref.read(productProvider.notifier).fetchProducts();

        // Note: Image preloading is now done in build method with context
      } catch (e, stack) {
        LoggerService.logError(
          'HomeScreen: Failed to initialize data',
          error: e,
          stackTrace: stack,
        );
      }
    });
  }

  /// Load cached data to show immediately
  Future<void> _loadCachedData() async {
    try {
      // Load cached categories
      final cachedCategories = await DataPreloader.getPreloadedCategories();
      if (cachedCategories != null && cachedCategories.isNotEmpty) {
        // Categories loaded successfully
      }

      // Load cached products
      final cachedProducts = await DataPreloader.getPreloadedTopProducts();
      if (cachedProducts != null && cachedProducts.isNotEmpty) {
        // Products loaded successfully
      }
    } catch (e) {
      LoggerService.logError(
        'HomeScreen: Failed to load cached data',
        error: e,
      );
    }
  }

  /// Preload images for cached data
  void _preloadImagesForCachedData(BuildContext context) {
    // Schedule image preloading for next frame to avoid async gap
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DataPreloader.getPreloadedTopProducts()
          .then((cachedProducts) {
            if (cachedProducts != null && cachedProducts.isNotEmpty) {
              final imageUrls =
                  cachedProducts
                      .where((product) => product.images.isNotEmpty)
                      .map((product) => product.images.first)
                      .toList();

              // Preload first few images for immediate viewport
              if (context.mounted) {
                ImagePreloader.preloadViewportImages(
                  context,
                  imageUrls.take(6).toList(),
                );
              }

              // Mark remaining images for predictive loading
              if (imageUrls.length > 6) {
                ImagePreloader.preloadPredictiveImages(
                  imageUrls.skip(6).toList(),
                );
              }
            }
          })
          .catchError((e) {
            LoggerService.logError(
              'HomeScreen: Failed to preload images',
              error: e,
            );
          });
    });
  }

  // Legacy unscoped loader removed; use brand-scoped `_loadMoreProductsForBrand` instead.

  List<dynamic> _filterProductsForPrimaryCategory(
    List<dynamic> products,
    String primaryCategory,
  ) {
    return _filterProductsForActiveContext(
      products,
      primaryCategory: primaryCategory,
    );
  }

  List<dynamic> _filterProductsForActiveContext(
    List<dynamic> products, {
    required String primaryCategory,
    String? secondaryCategory,
    String? tertiaryCategory,
  }) {
    return products.where((product) {
      if (product is! Product) {
        return false;
      }

      return ProductFilter.matchesCategoryContext(
        product,
        brand: primaryCategory,
        category: secondaryCategory,
        subcategory: tertiaryCategory,
      );
    }).toList();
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
    // AppDesignSystem exposes static theme tokens; subscribe explicitly so
    // cached keep-alive home content rebuilds when the selected theme changes.
    ref.watch(isDarkModeProvider);
    final isMobile =
        ResponsiveLayout.getDeviceType(context) == DeviceType.mobile;
    final brandsAsync = ref.watch(primaryCategoryProvider);
    final authState = ref.watch(authServiceProvider);
    final isLimitedAccess = authState.hasLimitedAccess;
    final isPreview =
        !authState.isAuthenticated ||
        authState.pendingRegistrationFee ||
        isLimitedAccess;

    // Preload images for cached products
    _preloadImagesForCachedData(context);

    // Refresh positions on every build to ensure we've captured the shop latest position
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollManager.refreshPositions();
    });

    return FutureBuilder<List<CatalogItem>?>(
      key: const Key('homeScreen'),
      future: DataPreloader.getPreloadedCategories(),
      builder: (context, cachedSnapshot) {
        final cachedBrands = cachedSnapshot.data;

        return brandsAsync.when(
          loading: () {
            // Show cached data immediately if available, otherwise show skeleton
            if (cachedBrands != null && cachedBrands.isNotEmpty) {
              return _buildScaffoldContent(
                context,
                cachedBrands,
                [], // Empty trend maps for cached content
                isMobile,
                isPreview,
                isLimitedAccess,
              );
            } else {
              return _buildSkeletonContent(context, isMobile);
            }
          },
          error: (error, stack) {
            LoggerService.logError(
              'HomeScreen: Error loading brands',
              error: error,
              stackTrace: stack,
            );
            // Show cached data if available, otherwise show error
            if (cachedBrands != null && cachedBrands.isNotEmpty) {
              return _buildScaffoldContent(
                context,
                cachedBrands,
                [], // Empty trend maps for cached content
                isMobile,
                isPreview,
                isLimitedAccess,
              );
            }
            return Scaffold(
              backgroundColor: ResponsiveLayout.isWebPlatform()
            ? AppDesignSystem.background
            : Colors.transparent,
              body: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getHomeContentInset(context), vertical: AppDesignSystem.spaceSM),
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
              [],
              isMobile,
              isPreview,
              isLimitedAccess,
            );
          },
        );
      },
    );
  }

  Widget _buildScaffoldContent(
    BuildContext context,
    List<CatalogItem> brands,
    List<Map<String, String>> trendMaps,
    bool isMobile,
    bool isPreview,
    bool isLimitedAccess,
  ) {
    // If there are no brands yet, return a safe placeholder to avoid
    // constructing TabController/TabBarView with a zero-length list which
    // can cause runtime errors in the Tab widgets.
    if (brands.isEmpty) {
      return Scaffold(
        backgroundColor: ResponsiveLayout.isWebPlatform()
            ? AppDesignSystem.background
            : Colors.transparent,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getHomeContentInset(context), vertical: AppDesignSystem.spaceSM),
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
    if (_tabController.length != brands.length) {
      _scheduleTabControllerUpdate(brands.length);
      return _buildSkeletonContent(context, isMobile);
    }
    return Scaffold(
      backgroundColor: ResponsiveLayout.isWebPlatform()
            ? AppDesignSystem.background
            : Colors.transparent,
      body: Stack(
        children: [
          // A quiet, theme-aware canvas lets authentic product photography
          // and the restrained Tibeb details carry the visual identity.
          // Keep the shared root textile visible beneath scrolling content.
          // Web retains its opaque page canvas because it has no native backdrop.
          if (ResponsiveLayout.isWebPlatform())
            Positioned.fill(
              child: ColoredBox(
              color: ResponsiveLayout.isWebPlatform()
                  ? AppDesignSystem.background
                  : Colors.transparent,
            ),
            ),
          // Main content
          NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              // The application-level website frame provides the logo,
              // search, account and shopping navigation on every web viewport.
              // Keep only this page's category selector beneath that header.
              if (ResponsiveLayout.isWebPlatform()) {
                return [
                  SliverOverlapAbsorber(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                    sliver: SliverPersistentHeader(
                      pinned: true,
                      delegate: StickyNavigationDelegate(
                        child: NavigationSection(
                          tabController: _tabController,
                          onTabChanged: (index) {
                            ref
                                .read(selectedSecondaryCategoryProvider.notifier)
                                .clearSelection();
                            ref
                                .read(selectedTertiaryCategoryProvider.notifier)
                                .clearSelection();
                          },
                        ),
                      ),
                    ),
                  ),
                ];
              }

              final screenWidth = MediaQuery.of(context).size.width;
              final isLargeScreen = screenWidth > 1024;

              if (isLargeScreen) {
                return [
                  SliverOverlapAbsorber(
                    handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                    sliver: SliverPersistentHeader(
                      pinned: true,
                      delegate: StickyResponsiveNavigationDelegate(
                        tabController: _tabController,
                        onTabChanged: (index) {
                          ref
                              .read(selectedSecondaryCategoryProvider.notifier)
                              .clearSelection();
                          ref
                              .read(selectedTertiaryCategoryProvider.notifier)
                              .clearSelection();
                        },
                        onNotificationTap: () => context.push('/notifications'),
                        showHistoryButton: false,
                        isScrolled: innerBoxIsScrolled,
                      ),
                    ),
                  ),
                ];
              }

              // Keep the collapsing app bar and category row in one persistent
              // header sliver. This avoids grouping multiple pinned slivers
              // inside SliverOverlapAbsorber while preserving both behaviours.
              return [
                SliverOverlapAbsorber(
                  handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                  sliver: SliverPersistentHeader(
                    pinned: true,
                    delegate: _MobileHomeHeaderDelegate(
                      tabController: _tabController,
                      onTabChanged: (index) {
                        ref
                            .read(selectedSecondaryCategoryProvider.notifier)
                            .clearSelection();
                        ref
                            .read(selectedTertiaryCategoryProvider.notifier)
                            .clearSelection();
                      },
                      onNotificationTap: () => context.push('/notifications'),
                      isScrolled: innerBoxIsScrolled,
                    ),
                  ),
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
                      secondaryCategoriesByPrimaryProvider(brand.name),
                    );

                    return categoriesAsync.when(
                      loading:
                          () =>
                              const Center(child: CircularProgressIndicator()),
                      error:
                          (error, stack) => Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getHomeContentInset(context), vertical: AppDesignSystem.spaceSM),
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
                                          secondaryCategoriesByPrimaryProvider(
                                            brand.name,
                                          ),
                                        ),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      data:
                          (categories) => _buildTabContent(
                            context,
                            brand,
                            categories,
                            [], // trendMaps
                            isMobile,
                            isPreview,
                            isLimitedAccess,
                          ),
                    );
                  }).toList(),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          isPreview
              ? SafeArea(
                child: SubscriptionPromptBar(
                  onJoinTap: _openRegistrationFeeGate,
                ),
              )
              : null,
    );
  }

  void _scheduleTabControllerUpdate(int length) {
    _pendingTabControllerLength = length;
    if (_tabControllerUpdateScheduled) return;

    _tabControllerUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tabControllerUpdateScheduled = false;
      final targetLength = _pendingTabControllerLength;
      _pendingTabControllerLength = null;

      if (!mounted || targetLength == null || targetLength <= 0) return;
      if (_tabController.length == targetLength) return;

      final oldController = _tabController;
      final initialIndex =
          oldController.index < targetLength ? oldController.index : 0;

      // The mismatch frame renders no tab widgets, so it is now safe to tear
      // down the old controller before the next frame builds the replacement.
      oldController.dispose();
      setState(() {
        _tabController = TabController(
          length: targetLength,
          vsync: this,
          initialIndex: initialIndex,
        );
      });
    });
  }

  Widget _buildSkeletonContent(BuildContext context, bool isMobile) {
    return Scaffold(
      backgroundColor: ResponsiveLayout.isWebPlatform()
            ? AppDesignSystem.background
            : Colors.transparent,
      body: SafeArea(child: SkeletonLoading.homeScreen()),
    );
  }

  Widget _buildTabContent(
    BuildContext context,
    CatalogItem brand,
    List<CatalogItem> categories,
    List<Map<String, String>> trendMaps,
    bool isMobile,
    bool isPreview,
    bool isLimitedAccess,
  ) {
    final authState = ref.watch(authServiceProvider);

    // Generate a simple identifier for this tab content
    final String tabIdentifier =
        categories.isNotEmpty ? categories[0].name : 'default';
    // Create or reuse keys for this specific tab
    if (!_tabKeys.containsKey(tabIdentifier)) {
      _tabKeys[tabIdentifier] = GlobalKey();
    }

    // Precompute Shop The Latest section state (used by subsequent slivers)
    final shopProductState = ref.watch(productProvider);
    final selectedSecondaryCategory = ref.watch(
      selectedSecondaryCategoryProvider,
    );
    final selectedTertiaryCategory = ref.watch(
      selectedTertiaryCategoryProvider,
    );

    final brandProducts = _filterProductsForActiveContext(
      shopProductState.products,
      primaryCategory: brand.name,
    );
    final categoryProducts = _filterProductsForActiveContext(
      brandProducts,
      primaryCategory: brand.name,
      secondaryCategory: selectedSecondaryCategory,
      tertiaryCategory: selectedTertiaryCategory,
    );
    final shopDisplayProducts =
        categoryProducts.take(_previewProductLimit).toList();
    final allowedLimitedProductIds =
        shopDisplayProducts.map((product) => product.id.toString()).toSet();
    final shopIsLoading = shopProductState.isLoading;
    final wishlistState = ref.watch(wishlistProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobileShop = screenWidth <= 768;
    // Keep storefront content close to the viewport edges. Desktop retains
    // its centered maximum-width layout, with only a minimal outer gutter.
    final horizontalContentPadding = WebLayout.isDesktopWeb(context)
        ? ((screenWidth - WebLayout.contentMaxWidth) / 2).clamp(8.0, 600.0)
        : AppDesignSystem.getHomeContentInset(context);

    return Stack(
      children: [
        // Wrap with RefreshIndicator for pull-to-refresh functionality
        RefreshIndicator(
          onRefresh: () async {
            ref
                .read(selectedSecondaryCategoryProvider.notifier)
                .clearSelection();
            ref
                .read(selectedTertiaryCategoryProvider.notifier)
                .clearSelection();
            // Refresh product data
            await ref.read(productProvider.notifier).fetchProducts();
            // Refresh categories
            ref.invalidate(primaryCategoryProvider);
            ref.invalidate(secondaryCategoriesByPrimaryProvider(brand.name));
            // Refresh wishlist
            await ref.read(wishlistProvider.notifier).fetchWishlist();
          },
          child: Builder(
            // This Builder creates a context below NestedScrollView. The
            // context passed into _buildTabContent belongs to the outer
            // FutureBuilder and cannot access NestedScrollView's overlap handle.
            builder: (scrollContext) => CustomScrollView(
            // Remove the separate scroll controller to work with NestedScrollView
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Reserve the complete main-header height before rendering
              // any tab content. This keeps the first banner and every
              // subsequent section below the header on all mobile layouts.
              SliverOverlapInjector(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(scrollContext),
              ),

              // Main Content Sections
              SliverToBoxAdapter(
                child: WebLayout.isDesktopWeb(context)
                    ? WebLayout.constrain(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SubscriptionBanner(),
                            _buildTeaserSection(
                              title: 'Trending',
                              isLimitedAccess: isLimitedAccess,
                              child: TrendReport(
                                trendingProducts: brandProducts,
                                activePrimaryCategory: brand.name,
                                onProductTap: (product) {
                                  if (isLimitedAccess) {
                                    _openRegistrationFeeGate();
                                    return;
                                  }
                                  final productId = product.id ?? product.sId ?? '';
                                  if (productId.isNotEmpty) {
                                    context.push('/product/$productId');
                                  }
                                },
                              ),
                            ),
                            _buildTeaserSection(
                              title: 'Categories',
                              isLimitedAccess: isLimitedAccess,
                              child: CategorySpotlightSection(
                                products: brandProducts,
                                activePrimaryCategory: brand.name,
                                isRestrictedAccess: isLimitedAccess,
                                onRestrictedTap: () {
                                  _openRegistrationFeeGate();
                                },
                              ),
                            ),
  
                            _buildTeaserSection(
                              title: 'Hero deal',
                              isLimitedAccess: isLimitedAccess,
                              child: HeroDealBanner(
                                activePrimaryCategory: brand.name,
                                onTap:
                                    isLimitedAccess
                                        ? () {
                                          _openRegistrationFeeGate();
                                        }
                                        : null,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SubscriptionBanner(heightScale: 1.25),
                          _buildTeaserSection(
                            title: 'Trending',
                            isLimitedAccess: isLimitedAccess,
                            child: TrendReport(
                              trendingProducts: brandProducts,
                              activePrimaryCategory: brand.name,
                              onProductTap: (product) {
                                if (isLimitedAccess) {
                                  _openRegistrationFeeGate();
                                  return;
                                }
                                final productId = product.id ?? product.sId ?? '';
                                if (productId.isNotEmpty) {
                                  context.push('/product/$productId');
                                }
                              },
                            ),
                          ),
                          _buildTeaserSection(
                            title: 'Categories',
                            isLimitedAccess: isLimitedAccess,
                            child: CategorySpotlightSection(
                              products: brandProducts,
                              activePrimaryCategory: brand.name,
                              isRestrictedAccess: isLimitedAccess,
                              onRestrictedTap: () {
                                _openRegistrationFeeGate();
                              },
                            ),
                          ),

                          _buildTeaserSection(
                            title: 'Hero deal',
                            isLimitedAccess: isLimitedAccess,
                            child: HeroDealBanner(
                              activePrimaryCategory: brand.name,
                              onTap:
                                  isLimitedAccess
                                      ? () {
                                        _openRegistrationFeeGate();
                                      }
                                      : null,
                            ),
                          ),
                        ],
                      ),
              ),

              // Shop by Brand Section - now loads real sellers from API
              SliverToBoxAdapter(
                child: _buildTeaserSection(
                  title: 'Brands',
                  isLimitedAccess: isLimitedAccess,
                  child: ShopByBrandSection(
                    maxItems: isPreview ? 4 : null,
                    showSeeAll: !isPreview,
                    activePrimaryCategory: brand.name,
                    isRestrictedAccess: isLimitedAccess,
                    onRestrictedTap: () {
                      _openRegistrationFeeGate();
                    },
                  ),
                ),
              ),

              // Vacation banner moved below Shop by Brand
              SliverToBoxAdapter(
                child: _buildTeaserSection(
                  title: 'Collection',
                  isLimitedAccess: isLimitedAccess,
                  child: SeasonalCollectionBanner(
                    title: '${brand.name} Collection',
                    subtitle: 'Explore pieces selected from ${brand.name}',
                    buttonText: 'Shop collection',
                    onTap: () {
                      if (isPreview) {
                        if (!authState.isAuthenticated) {
                          context.push('/login');
                        } else {
                          _openRegistrationFeeGate();
                        }
                        return;
                      }
                      SectionNavigator.navigateToSection(
                        context,
                        title: '${brand.name} Collection',
                        products: brandProducts,
                        categories: categories,
                        createCartItemCallback: ProductGrid.createDefaultCartItem,
                      );
                    },
                    activePrimaryCategory: brand.name,
                  ),
                ),
              ),

              // Island Escape banner removed

              // Shop The Latest Section rendered as slivers to avoid shrink-wrapped GridView
              // (sliver widgets follow; state variables are declared above)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalContentPadding,
                    vertical: AppDesignSystem.spaceSM,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Shop the Latest',
                        style: (isMobileShop
                                ? AppDesignSystem.headlineMedium
                                : AppDesignSystem.headlineSmall)
                            .copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppDesignSystem.heading,
                              letterSpacing: -0.3,
                            ),
                      ),

                    ],
                  ),
                ),
              ),

              SliverPersistentHeader(
                pinned: true,
                delegate: _StickyCatalogNavigationDelegate(
                  categories: categories,
                  showTertiaryCategories: selectedSecondaryCategory != null,
                ),
              ),

              // Grid (as a Sliver)
              if (shopIsLoading && shopDisplayProducts.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalContentPadding),
                  sliver: SliverToBoxAdapter(child: SkeletonLoading.productGrid()),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalContentPadding,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, rowIndex) {
                        final crossAxisCount = WebLayout.gridColumnCount(context);
                        final startIndex = rowIndex * crossAxisCount;
                        final endIndex =
                            (startIndex + crossAxisCount) >
                                    shopDisplayProducts.length
                                ? shopDisplayProducts.length
                                : (startIndex + crossAxisCount);
                        final rowProducts = shopDisplayProducts.sublist(
                          startIndex,
                          endIndex,
                        );

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: List.generate(crossAxisCount, (colIndex) {
                            if (colIndex >= rowProducts.length) {
                              return Expanded(child: SizedBox());
                            }

                            final product = rowProducts[colIndex];

                            return Expanded(
                              child: ProductCard(
                                key: ValueKey(
                                  'shop_product_${rowIndex}_$colIndex',
                                ),
                                id: product.id,
                                name: product.name,
                                description: product.description,
                                price: product.price.toDouble(),
                                imageUrl:
                                    (product.images.isNotEmpty)
                                        ? product.images.first
                                        : '',
                                category: product.category,
                                images: product.images,
                                brand: product.brand,
                                countInStock: product.countInStock,
                                rating: product.rating.toDouble(),
                                numReviews: product.numReviews,
                                manufacturer: product.manufacturer,
                                product: product,
                                imageHeightMultiplier: 1.5,
                                discount: (product.discount ?? 0.0).toDouble(),
                                isNew: product.isNew,
                                isFavorite: wishlistState.isInWishlist(
                                  product.id,
                                ),
                                onPress: () {
                                  if (isLimitedAccess &&
                                      !allowedLimitedProductIds.contains(
                                        product.id.toString(),
                                      )) {
                                    _openRegistrationFeeGate();
                                    return;
                                  }
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (context) => ProductDetailScreen(
                                            productId: product.id,
                                            allowInLimitedAccess:
                                                allowedLimitedProductIds
                                                    .contains(
                                                      product.id.toString(),
                                                    ),
                                          ),
                                    ),
                                  );
                                },
                                onFavorite: () {
                                  if (isLimitedAccess) {
                                    _openRegistrationFeeGate();
                                    return;
                                  }
                                  final wishlistNotifier = ref.read(
                                    wishlistProvider.notifier,
                                  );
                                  final isInWishlist = wishlistState
                                      .isInWishlist(product.id);

                                  if (isInWishlist) {
                                    wishlistNotifier.removeFromWishlist(
                                      product.id,
                                    );
                                    AppSnackBar.show(
                                      context,
                                      message: 'Removed from wishlist',
                                    );
                                  } else {
                                    wishlistNotifier.addToWishlist(
                                      ProductGrid.createDefaultCartItem(
                                        product,
                                      ),
                                    );
                                    AppSnackBar.show(
                                      context,
                                      message: 'Added to wishlist',
                                    );
                                  }
                                },
                                onAddToCart: () {
                                  if (isLimitedAccess) {
                                    _openRegistrationFeeGate();
                                    return;
                                  }
                                  AddToCartBottomSheet.show(
                                    context,
                                    product,
                                    currency: product.currency,
                                  );
                                },
                              ),
                            );
                          }),
                        );
                      },
                      childCount:
                          (shopDisplayProducts.length /
                                  WebLayout.gridColumnCount(context))
                              .ceil(),
                    ),
                  ),
                ),

              // Keep the homepage preview short and open the full filtered section on demand.
              if (categoryProducts.length > _previewProductLimit ||
                  shopProductState.hasMore)
                SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: AppDesignSystem.spaceLG,
                      ),
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (isPreview) {
                            if (!authState.isAuthenticated) {
                              context.push('/login');
                            } else {
                              _openRegistrationFeeGate();
                            }
                            return;
                          }
                          SectionNavigator.navigateToSection(
                            context,
                            title: 'Shop the Latest',
                            products: categoryProducts,
                            categories: categories,
                            createCartItemCallback:
                                ProductGrid.createDefaultCartItem,
                          );
                        },
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('View all'),
                      ),
                    ),
                  ),
                ),

              // Web footer (desktop only)
              if (WebLayout.isDesktopWeb(context))
                const SliverToBoxAdapter(
                  child: WebFooter(),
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
          ),
          ),
        ),
      ],
    );
  }
}

class _MobileHomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  final TabController tabController;
  final ValueChanged<int>? onTabChanged;
  final VoidCallback? onNotificationTap;
  final bool isScrolled;

  _MobileHomeHeaderDelegate({
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    required this.isScrolled,
  });

  static const double _categoryNavigationHeight = 40;
  CustomSliverAppBar get _appBar => CustomSliverAppBar(
        onNotificationTap: onNotificationTap,
        isScrolled: isScrolled,
      );

  @override
  double get minExtent => _appBar.minExtent + _categoryNavigationHeight;

  @override
  double get maxExtent => _appBar.maxExtent + _categoryNavigationHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final appBar = _appBar;
    final appBarCollapseRange = appBar.maxExtent - appBar.minExtent;
    final appBarShrinkOffset = shrinkOffset.clamp(0.0, appBarCollapseRange);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glassTint = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.antiqueGold;

    final glassEdge = isDark
        ? MudayBrandTokens.champagne
        : MudayBrandTokens.bronze;

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Keep the Ethiopian artwork above scrolling content. The glass
          // treatment below intentionally matches the Shop and Profile cards:
          // a subtle tinted surface rather than a heavy blur or opaque fill.
          Image.asset(
            isDark
                ? 'assets/images/ethiopian_pattern_bg_dark.png'
                : 'assets/images/ethiopian_pattern_bg.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: glassTint.withValues(alpha: isDark ? 0.13 : 0.12),
              border: Border(
                bottom: BorderSide(
                  color: glassEdge.withValues(alpha: 0.20),
                  width: 1,
                ),
              ),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: appBar.maxExtent - appBarShrinkOffset,
                  child: appBar.build(context, appBarShrinkOffset, overlapsContent),
                ),
                SizedBox(
                  height: _categoryNavigationHeight,
                  child: NavigationSection(
                    tabController: tabController,
                    onTabChanged: onTabChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MobileHomeHeaderDelegate oldDelegate) =>
      oldDelegate.tabController != tabController ||
      oldDelegate.onTabChanged != onTabChanged ||
      oldDelegate.onNotificationTap != onNotificationTap ||
      oldDelegate.isScrolled != isScrolled;
}

class _StickyCatalogNavigationDelegate extends SliverPersistentHeaderDelegate {
  final List<CatalogItem> categories;
  final bool showTertiaryCategories;

  _StickyCatalogNavigationDelegate({
    required this.categories,
    required this.showTertiaryCategories,
  });

  double get _height => showTertiaryCategories ? 70 : 40;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glassTint = isDark
        ? MudayBrandTokens.darkSurface
        : MudayBrandTokens.porcelain;

    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: glassTint.withValues(alpha: isDark ? 0.52 : 0.48),
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.30),
                width: 0.7,
              ),
            ),
          ),
          child: CatalogNavigation(
            categories: categories,
            showTertiaryCategories: showTertiaryCategories,
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyCatalogNavigationDelegate oldDelegate) {
    return oldDelegate.categories != categories ||
        oldDelegate.showTertiaryCategories != showTertiaryCategories;
  }
}
