import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../../../../core/design/app_design_system.dart';
import '../../../../../shared/widgets/app_logo.dart';

/// A minimalist search bar component with modern black and white design
class CustomSearchBar extends StatelessWidget {
  final VoidCallback? onNotificationTap;
  final bool showHistoryButton;
  final bool isScrolled;
  final double widthFactor;
  final double? height;

  const CustomSearchBar({
    super.key,
    this.onNotificationTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
    this.widthFactor = 1.0,
    this.height,
  });

  void _openSearch(BuildContext context) {
    context.push('/search');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? AppDesignSystem.darkOnSurface : AppDesignSystem.onSurface;
    final onSurfaceVariantColor = isDark ? AppDesignSystem.darkOnSurfaceVariant : AppDesignSystem.onSurfaceVariant;

    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: SizedBox(
        height: height ?? 44,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
            onTap: () => _openSearch(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppDesignSystem.radius3XL),
                color: onSurfaceColor.withValues(alpha: 0.08),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.search,
                    size: 18,
                    color: onSurfaceVariantColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Search products',
                      style: AppDesignSystem.bodyMedium.copyWith(
                        color: onSurfaceVariantColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (showHistoryButton) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      icon: const Icon(Icons.history_outlined, size: 18),
                      color: onSurfaceVariantColor,
                      onPressed: () => context.push('/orders'),
                    ),
                  ],
                  if (onNotificationTap != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      icon: const Icon(Icons.notifications_none, size: 18),
                      color: onSurfaceVariantColor,
                      onPressed: onNotificationTap,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ResponsiveNavigationHeader extends ConsumerWidget {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onHistoryTap;
  final bool showHistoryButton;
  final bool isScrolled;

  const ResponsiveNavigationHeader({
    super.key,
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.onHistoryTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth > 1024) {
      return LargeScreenNavigationHeader(
        tabController: tabController,
        onTabChanged: onTabChanged,
        onNotificationTap: onNotificationTap,
        onHistoryTap: onHistoryTap,
        showHistoryButton: showHistoryButton,
        isScrolled: isScrolled,
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      color: isDark 
          ? AppDesignSystem.darkSurface.withValues(alpha: 0.92) 
          : AppDesignSystem.warmCream.withValues(alpha: 0.92),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopattern.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                SizedBox(
                  height: 45,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 4.0,
                    ),
                    child: AnimatedSearchBarWithHistory(
                      isScrolled: isScrolled,
                      onHistoryTap: onHistoryTap,
                      child: CustomSearchBar(
                        onNotificationTap: onNotificationTap,
                        showHistoryButton: showHistoryButton,
                        isScrolled: isScrolled,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 40,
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
}

class StickyResponsiveNavigationDelegate
    extends SliverPersistentHeaderDelegate {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onHistoryTap;
  final bool showHistoryButton;
  final bool isScrolled;

  StickyResponsiveNavigationDelegate({
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.onHistoryTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    // Full opacity to completely hide what's underneath
    final bool currentlyScrolled = isScrolled || shrinkOffset > 0;
    return Container(
      color: Colors.transparent,
      child: ResponsiveNavigationHeader(
        tabController: tabController,
        onTabChanged: onTabChanged,
        onNotificationTap: onNotificationTap,
        onHistoryTap: onHistoryTap,
        showHistoryButton: showHistoryButton,
        isScrolled: currentlyScrolled, // Pass the scroll state
      ),
    );
  }

  @override
  double get maxExtent {
    final view = PlatformDispatcher.instance.views.first;
    final screenWidth = view.physicalSize.width / view.devicePixelRatio;
    final topPadding = view.padding.top / view.devicePixelRatio;
    return screenWidth > 1024
        ? 55.0 + topPadding
        : 85.0 + topPadding; // Added topPadding to include status bar area
  }

  @override
  double get minExtent => maxExtent;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    if (oldDelegate is StickyResponsiveNavigationDelegate) {
      return oldDelegate.isScrolled != isScrolled ||
          oldDelegate.showHistoryButton != showHistoryButton;
    }
    return true;
  }
}

/// A compact sliver app bar used by mobile home layout.
class CustomSliverAppBar extends StatelessWidget {
  final ValueChanged<bool> onScroll;
  final VoidCallback? onHistoryTap;
  final bool showHistoryButton;
  final bool isScrolled;

  const CustomSliverAppBar({
    super.key,
    required this.onScroll,
    this.onHistoryTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onSurfaceColor = isDark ? AppDesignSystem.darkOnSurface : AppDesignSystem.onSurface;

    return SliverAppBar(
      backgroundColor: isDark 
          ? AppDesignSystem.darkSurface.withValues(alpha: 0.92) 
          : AppDesignSystem.warmCream.withValues(alpha: 0.92),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      flexibleSpace: Image.asset('assets/images/ethiopattern.png', fit: BoxFit.cover),
      title: Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(height: 40, child: AppLogo(height: 40)),
      ),
      actions: [
        AnimatedOpacity(
          opacity: isScrolled ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 400),
          curve: isScrolled ? Curves.easeInBack : Curves.easeOut,
          child: AnimatedScale(
            scale: isScrolled ? 0.8 : 1.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (onHistoryTap != null) {
                    onHistoryTap!();
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.history,
                    color: onSurfaceColor,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
      floating: true,
      snap: true,
      onStretchTrigger: () async {
        onScroll(false);
      },
    );
  }
}

// An animated search bar with a history icon that slides in and out.
///
/// This widget displays a search bar (passed as a child) with an animated
/// history button that appears when the user scrolls. It handles animation
/// state changes automatically based on the scroll state.
class AnimatedSearchBarWithHistory extends StatefulWidget {
  /// The search bar widget to display
  final Widget child;

  /// Whether the parent container is scrolled (controls animation)
  final bool isScrolled;

  /// Callback when the history icon is tapped
  final VoidCallback? onHistoryTap;

  const AnimatedSearchBarWithHistory({
    super.key,
    required this.child,
    this.isScrolled = false,
    this.onHistoryTap,
  });

  @override
  State<AnimatedSearchBarWithHistory> createState() =>
      _AnimatedSearchBarWithHistoryState();
}

class _AnimatedSearchBarWithHistoryState
    extends State<AnimatedSearchBarWithHistory> {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Search bar with flexible width that decreases when history button slides in
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOutQuart,
            margin: EdgeInsets.only(
              right:
                  widget.isScrolled
                      ? 12.0
                      : 0.0, // Slightly more margin for smoother feel
            ),
            child: widget.child,
          ),
        ),

        // Sliding history button with smooth position animation
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic,
          width:
              widget.isScrolled
                  ? 44.0
                  : 0.0, // Slightly wider for better proportions
          child: AnimatedOpacity(
            opacity: widget.isScrolled ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 350),
            curve: widget.isScrolled ? Curves.elasticOut : Curves.easeInCubic,
            child:
                widget.isScrolled
                    ? _buildSlidingHistoryButton()
                    : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  /// Build the sliding history button that appears from the right
  Widget _buildSlidingHistoryButton() {
    return AnimatedScale(
      scale: widget.isScrolled ? 1.0 : 0.7,
      duration: const Duration(milliseconds: 300),
      curve: Curves.elasticOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap:
              widget.onHistoryTap ??
              () {
                // Default history action if no callback provided
              },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            child: const Icon(
              Icons.history,
              size: 18,
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class StickySearchBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final bool isScrolled;
  final VoidCallback? onHistoryTap;

  // Height constants for better maintainability
  static const double _inputHeight = 48.0;
  static const double _verticalPadding = 6.0;
  static const double _totalHeight = _inputHeight + (_verticalPadding * 2);

  StickySearchBarDelegate({
    required this.child,
    this.isScrolled = false,
    this.onHistoryTap,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final view = PlatformDispatcher.instance.views.first;
    final topPadding = view.padding.top / view.devicePixelRatio;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: maxExtent,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: isDark ? AppDesignSystem.darkSurface.withValues(alpha: 0.92) : AppDesignSystem.warmCream.withValues(alpha: 0.92),
            ),
          ),
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopattern.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.transparent,
                boxShadow:
                    isScrolled
                        ? [
                          BoxShadow(
                            color: AppDesignSystem.overlay,
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                        : null,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              top: isScrolled ? topPadding + _verticalPadding : _verticalPadding,
              bottom: _verticalPadding,
            ),
            child: AnimatedSearchBarWithHistory(
              isScrolled: isScrolled,
              onHistoryTap: onHistoryTap,
              child: CustomSearchBar(
                showHistoryButton: false,
                isScrolled: isScrolled,
                height: _inputHeight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  double get maxExtent {
    if (!isScrolled) {
      return _totalHeight;
    }
    final view = PlatformDispatcher.instance.views.first;
    final topPadding = view.padding.top / view.devicePixelRatio;
    return _totalHeight + topPadding;
  }

  @override
  double get minExtent {
    if (!isScrolled) {
      return _totalHeight;
    }
    final view = PlatformDispatcher.instance.views.first;
    final topPadding = view.padding.top / view.devicePixelRatio;
    return _totalHeight + topPadding;
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    if (oldDelegate is StickySearchBarDelegate) {
      return oldDelegate.isScrolled != isScrolled;
    }
    return true;
  }
}

// Kept for backward compatibility
class StickyNavigationDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  StickyNavigationDelegate({required this.child});

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  double get maxExtent => 40.0; // Reduced height for tabbar only

  @override
  double get minExtent => 40.0;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      true;
}

// LargeScreenNavigationHeader with logo, categories, and search in one row
class LargeScreenNavigationHeader extends ConsumerWidget {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onHistoryTap;
  final bool showHistoryButton;
  final bool isScrolled;

  const LargeScreenNavigationHeader({
    super.key,
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.onHistoryTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brandsAsync = ref.watch(primaryCategoryProvider);

    return brandsAsync.when(
      data: (brands) => _buildHeader(context, ref, brands),
      loading:
          () => Container(
            height: 55,
            color: AppDesignSystem.surface,
            child: const Center(child: CircularProgressIndicator()),
          ),
      error:
          (error, _) => Container(
            height: 55,
            color: AppDesignSystem.surface,
            child: Center(child: Text('Error: $error')),
          ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    List<CatalogItem> brands,
  ) {
    return Container(
      height: 55, // Reduced height
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.overlay,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopattern.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              color: AppDesignSystem.warmCream.withValues(alpha: 0.88),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceXL,
            ), // Reduced padding
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo on the left with minimalist styling
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDesignSystem.spaceSM,
                    vertical: AppDesignSystem.spaceXS,
                  ),
                  child: SizedBox(height: 28, child: AppLogo(height: 28)),
                ),

                SizedBox(
                  width: AppDesignSystem.spaceLG,
                ), // Reduced spacing between logo and tabs
                // Brand navigation tabs in the middle - adjust to take appropriate space
                Expanded(
                  flex: 3, // Allocate more space for tabs
                  child: Row(
                    children: [
                      Expanded(
                        child: TabBar(
                          controller: tabController,
                          tabs:
                              brands
                                  .map((brand) => Tab(text: brand.name))
                                  .toList(),
                          labelColor: AppDesignSystem.onSurface,
                          unselectedLabelColor:
                              AppDesignSystem.onSurfaceVariant,
                          indicatorColor: AppDesignSystem.primary,
                          dividerColor:
                              Colors.transparent, // Remove the divider
                          indicatorSize: TabBarIndicatorSize.label,
                          isScrollable: true,
                          padding: const EdgeInsets.only(
                            left: 0,
                          ), // No additional padding here since we already have the SizedBox for spacing                    tabAlignment: TabAlignment.start, // Set alignment to start to ensure tabs start from left
                          labelStyle: AppDesignSystem.labelLarge.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                          unselectedLabelStyle: AppDesignSystem.labelMedium
                              .copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
                              ),
                          onTap: (index) {
                            if (onTabChanged != null) onTabChanged!(index);
                            ref
                                .read(selectedPrimaryCategoryProvider.notifier)
                                .selectPrimaryCategory(brands[index].name);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                // Search bar with expanded width
                Expanded(
                  flex: 2, // Allocate space for search bar
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                    ), // Reduced padding
                    child: AnimatedSearchBarWithHistory(
                      isScrolled: isScrolled,
                      onHistoryTap: onHistoryTap,
                      child: CustomSearchBar(
                        onNotificationTap: onNotificationTap,
                        showHistoryButton: showHistoryButton,
                        isScrolled: isScrolled,
                      ),
                    ),
                  ),
                ),

                // Action icons with cool styling
                const SizedBox(width: 12), // Reduced spacing
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Wrap(
                    spacing: 2, // Reduced horizontal space between icons
                    children: [
                      _buildCoolIconButton(
                        context,
                        Icons.history_outlined,
                        onTap:
                            onHistoryTap ??
                            () {
                              context.push('/orders');
                            },
                      ),
                      _buildCoolIconButton(context, Icons.person_outline),
                      _buildCoolIconButton(context, Icons.favorite_border),
                      _buildCoolIconButton(context, Icons.shopping_bag_outlined),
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

  // Helper method to create cool styled icon buttons
  Widget _buildCoolIconButton(BuildContext context, IconData icon, {VoidCallback? onTap}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppDesignSystem.darkSurface : AppDesignSystem.surface;
    final borderCol = isDark ? AppDesignSystem.darkBorder : AppDesignSystem.border;
    final iconColor = isDark ? AppDesignSystem.darkOnSurfaceVariant : AppDesignSystem.onSurfaceVariant;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXS),
      child: Material(
        color: surfaceColor, // Ensure adaptive background
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          onTap: onTap,
          hoverColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
          focusColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
          splashColor: AppDesignSystem.primary.withValues(alpha: 0.08),
          child: Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceSM),
            decoration: BoxDecoration(
              color: surfaceColor, // Ensure adaptive background
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              border: Border.all(
                color: borderCol,
                width: 0.5,
              ),
            ),
            child: Icon(
              icon,
              size: AppDesignSystem.iconSizeSM,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}

/// A navigation section with brand tabs that adapts to data changes.
///
/// This widget displays a horizontal tab bar for navigating between brands.
/// It integrates with Riverpod for state management and supports both
/// externally provided tab controllers and creating its own.
class NavigationSection extends ConsumerStatefulWidget {
  /// Callback when a tab is changed
  final Function(int)? onTabChanged;

  /// Optional external tab controller
  final TabController? tabController;

  const NavigationSection({super.key, this.onTabChanged, this.tabController});

  @override
  ConsumerState<NavigationSection> createState() => _NavigationSectionState();
}

class _NavigationSectionState extends ConsumerState<NavigationSection>
    with SingleTickerProviderStateMixin {
  /// Tab controller for managing tab state
  late TabController _tabController;

  /// Track selected tab index for state management
  int _selectedTabIndex = 0;

  /// Track whether we own the tab controller
  bool _ownsTabController = false;

  /// Store the current brands list for tab change handling
  List<CatalogItem> _brands = [];

  @override
  void initState() {
    super.initState();
    _initializeTabController();
  }

  /// Initialize the tab controller either from props or create a new one
  void _initializeTabController() {
    if (widget.tabController != null) {
      _tabController = widget.tabController!;
      _ownsTabController = false;
    } else {
      // Initialize with default length - will be updated when brands load
      _tabController = TabController(length: 1, vsync: this, initialIndex: 0);
      _ownsTabController = true;
    }

    _addTabListener();
  }

  /// Add listener to sync tab state with brand selection
  void _addTabListener() {
    _tabController.addListener(_onTabChange);
  }

  /// Handle tab changes and update state accordingly
  void _onTabChange() {
    if (!_tabController.indexIsChanging &&
        _tabController.index != _selectedTabIndex) {
      setState(() {
        _selectedTabIndex = _tabController.index;
      });
      // Update the primary category provider if we have brands loaded
      if (_brands.isNotEmpty && _tabController.index < _brands.length) {
        ref
            .read(selectedPrimaryCategoryProvider.notifier)
            .selectPrimaryCategory(_brands[_tabController.index].name);
      }

      // Call the onTabChanged callback if provided
      if (widget.onTabChanged != null) {
        widget.onTabChanged!(_tabController.index);
      }
    }
  }

  @override
  void didUpdateWidget(NavigationSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Handle tab controller changes from parent
    if (widget.tabController != oldWidget.tabController) {
      if (_ownsTabController) {
        _tabController.removeListener(_onTabChange);
        _tabController.dispose();
      }

      _initializeTabController();
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChange);

    // Only dispose the controller if we created it
    if (_ownsTabController) {
      _tabController.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brandsAsync = ref.watch(primaryCategoryProvider);

    return brandsAsync.when(
      data: (brands) {
        // Store brands for tab change handling
        _brands = brands;

        // Update tab controller if brands length changes
        _updateTabControllerIfNeeded(brands);
        // Sync with selected primary category in provider
        _syncWithSelectedPrimaryCategory(brands);

        return _buildTabBar(brands);
      },
      loading:
          () => const SizedBox(
            height: 50,
            child: Center(child: CircularProgressIndicator()),
          ),
      error:
          (error, _) => SizedBox(
            height: 50,
            child: Center(child: Text('Error loading brands: $error')),
          ),
    );
  }

  /// Update tab controller when brand data changes
  void _updateTabControllerIfNeeded(List<CatalogItem> brands) {
    if (_ownsTabController && _tabController.length != brands.length) {
      _tabController.removeListener(_onTabChange);
      _tabController.dispose();

      _tabController = TabController(
        length: brands.length,
        vsync: this,
        initialIndex: _selectedTabIndex < brands.length ? _selectedTabIndex : 0,
      );

      _addTabListener();
    }
  }

  /// Sync tab controller with the selected primary category
  void _syncWithSelectedPrimaryCategory(List<CatalogItem> brands) {
    final selectedPrimaryCategory = ref.watch(selectedPrimaryCategoryProvider);
    final selectedBrandIndex = brands.indexWhere(
      (brand) =>
          brand.name.toLowerCase() == selectedPrimaryCategory.toLowerCase(),
    );
    if (selectedBrandIndex != -1 &&
        _tabController.index != selectedBrandIndex) {
      _tabController.animateTo(selectedBrandIndex);
    }
  }

  /// Build the tab bar UI with modern styling
  Widget _buildTabBar(List<CatalogItem> brands) {
    return SizedBox(
      height: 52, // Increased height for better touch targets
      child: TabBar(
        controller: _tabController,
        tabs: brands.map((brand) => _buildModernTab(brand)).toList(),
        indicatorColor: AppDesignSystem.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorWeight: 2.0,
        indicatorPadding: const EdgeInsets.symmetric(horizontal: 16),
        isScrollable: true,
        padding: const EdgeInsets.only(left: 20, right: 20),
        tabAlignment: TabAlignment.start,
        dividerColor: Colors.transparent, // Remove divider
        onTap: (index) {
          if (_brands.isNotEmpty && index < _brands.length) {
            ref
                .read(selectedPrimaryCategoryProvider.notifier)
                .selectPrimaryCategory(_brands[index].name);
          }
        },
      ),
    );
  }

  /// Builds a modern tab with improved styling
  Widget _buildModernTab(CatalogItem brand) {
    final isSelected = _tabController.index == _brands.indexOf(brand);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tab(
      height: 44, // Explicit tab height
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          style: TextStyle(
            color:
                isSelected
                    ? (isDark ? AppDesignSystem.darkOnSurface : AppDesignSystem.onSurface)
                    : (isDark ? AppDesignSystem.darkOnSurfaceVariant : AppDesignSystem.onSurfaceVariant),
            fontWeight: FontWeight.bold,
            fontSize: 17,
            letterSpacing: 0.3,
            height: 1.2,
          ),
          child: Text(brand.name, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
