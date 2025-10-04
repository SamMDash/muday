import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../shared/providers/navigation_providers.dart';
import '../../../../../shared/models/navigation_model.dart';
import '../../../../products/presentation/screens/search_screen.dart';
import '../../../../../core/design/app_design_system.dart';

/// A minimalist search bar component with modern black and white design
class CustomSearchBar extends StatefulWidget {
  /// Callback when the notification icon is tapped
  final VoidCallback? onNotificationTap;

  /// Whether to show the history button
  final bool showHistoryButton;

  /// Whether the parent container is scrolled
  final bool isScrolled;

  /// Width factor for animated sizing (1.0 = full width)
  final double widthFactor;

  /// Custom height for the search bar
  final double? height;

  const CustomSearchBar({
    super.key,
    this.onNotificationTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
    this.widthFactor = 1.0,
    this.height,
  });

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: AppDesignSystem.durationMedium,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDesignSystem.durationMedium,
      width: double.infinity,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => _updateHoverState(true),
        onExit: (_) => _updateHoverState(false),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
            borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
            child: _buildSearchBarContainer(),
          ),
        ),
      ),
    );
  }

  /// Updates the hover state with setState only when needed
  void _updateHoverState(bool isHovering) {
    if (_isHovering != isHovering) {
      setState(() => _isHovering = isHovering);
      if (isHovering) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  /// Builds the main search bar container with modern styling
  Widget _buildSearchBarContainer() {
    return AnimatedContainer(
      duration: AppDesignSystem.durationMedium,
      height: widget.height ?? AppDesignSystem.inputHeight,
      decoration: BoxDecoration(
        color:
            _isHovering
                ? AppDesignSystem.surfaceVariant
                : AppDesignSystem.surfaceVariant.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppDesignSystem.radiusFull),
        // Removed border completely to match Fashion Nova style
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceMD),
        child: _buildSearchBarContent(),
      ),
    );
  }

  /// Builds the content inside the search bar (icons and text)
  Widget _buildSearchBarContent() {
    return Row(
      children: [
        Icon(
          Icons.search_rounded,
          color: AppDesignSystem.onSurfaceVariant,
          size:
              AppDesignSystem.iconSize, // Increased from iconSizeSM to iconSize
        ),
        SizedBox(width: AppDesignSystem.spaceSM),
        Expanded(
          child: Text(
            'Search for products, brands and more',
            overflow: TextOverflow.ellipsis,
            style: AppDesignSystem.bodyMedium.copyWith(
              color: AppDesignSystem.onSurfaceVariant,
            ),
          ),
        ),
        Icon(
          Icons.qr_code_scanner_rounded,
          color:
              _isHovering
                  ? AppDesignSystem.primary
                  : AppDesignSystem.onSurfaceVariant,
          size: AppDesignSystem.iconSizeSM,
        ),
      ],
    );
  }
}

/// A custom sliver app bar for the mobile view with modern design
class CustomSliverAppBar extends StatelessWidget {
  /// Callback to notify when scroll state changes
  final ValueChanged<bool> onScroll;

  /// Whether to show the history button
  final bool showHistoryButton;

  /// Whether the header is in scrolled state
  final bool isScrolled;

  const CustomSliverAppBar({
    super.key,
    required this.onScroll,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      backgroundColor: AppDesignSystem.background,
      surfaceTintColor: AppDesignSystem.background,
      elevation: 0,
      title: _buildAppTitle(),
      actions: _buildActions(),
      floating: true,
      snap: true,
      onStretchTrigger: () async {
        onScroll(false);
      },
    );
  }

  /// Builds the app title with modern typography
  Widget _buildAppTitle() {
    return Align(
      alignment: Alignment.centerLeft,
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: 'ZEMEN',
              style: AppDesignSystem.displaySmall.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
                color: AppDesignSystem.onSurface,
              ),
            ),
            TextSpan(
              text: 'NOVA',
              style: AppDesignSystem.displaySmall.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
                color: AppDesignSystem.onSurface,
                shadows: [
                  Shadow(
                    offset: Offset(0.5, 0.5),
                    blurRadius: 0.5,
                    color: AppDesignSystem.onSurface.withValues(alpha: 0.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the action buttons for the app bar
  List<Widget> _buildActions() {
    return [
      // History button that will slide to search bar on scroll
      AnimatedOpacity(
        opacity: isScrolled ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 400),
        curve: isScrolled ? Curves.easeInBack : Curves.elasticOut,
        child: AnimatedScale(
          scale: isScrolled ? 0.8 : 1.0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic,
          child: IconButton(
            icon: const Icon(
              Icons.history,
              color: AppDesignSystem.onSurface,
              size: 20,
            ),
            onPressed: () {
              // History functionality
            },
            tooltip: 'Search History',
          ),
        ),
      ),
    ];
  }
}

class StickyResponsiveNavigationDelegate
    extends SliverPersistentHeaderDelegate {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final bool showHistoryButton;
  final bool isScrolled;

  StickyResponsiveNavigationDelegate({
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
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
      color: AppDesignSystem.surface, // Ensure white background
      child: ResponsiveNavigationHeader(
        tabController: tabController,
        onTabChanged: onTabChanged,
        onNotificationTap: onNotificationTap,
        showHistoryButton: showHistoryButton,
        isScrolled: currentlyScrolled, // Pass the scroll state
      ),
    );
  }

  @override
  double get maxExtent {
    final view = PlatformDispatcher.instance.views.first;
    final screenWidth = view.physicalSize.width / view.devicePixelRatio;
    return screenWidth > 1024
        ? 55.0
        : 85.0; // Reduced heights: 85 = 45 (search) + 40 (tabs)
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
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppDesignSystem.surfaceVariant.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppDesignSystem.overlay.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          icon: const Icon(
            Icons.history,
            size: 18,
            color: AppDesignSystem.onSurfaceVariant,
          ),
          onPressed:
              widget.onHistoryTap ??
              () {
                // Default history action if no callback provided
              },
          tooltip: 'Search History',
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
    // Calculate if we're scrolled based on shrinkOffset
    final bool currentlyScrolled = shrinkOffset > 0;
    return SizedBox(
      height: maxExtent,
      width: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          color: AppDesignSystem.surface, // Ensure white background
          boxShadow:
              currentlyScrolled
                  ? [
                    BoxShadow(
                      color: AppDesignSystem.overlay,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : null,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 16.0,
          vertical: _verticalPadding,
        ),
        child: AnimatedSearchBarWithHistory(
          isScrolled: currentlyScrolled,
          onHistoryTap: onHistoryTap,
          child: CustomSearchBar(
            showHistoryButton: false,
            isScrolled: currentlyScrolled,
            height: _inputHeight,
            // We're not using widthFactor anymore
          ),
        ),
      ),
    );
  }

  @override
  double get maxExtent => _totalHeight;

  @override
  double get minExtent => _totalHeight;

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
    return Container(
      color: AppDesignSystem.surface, // Ensure white background
      child: child,
    );
  }

  @override
  double get maxExtent => 40.0; // Reduced height for tabbar only

  @override
  double get minExtent => 40.0;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      true;
}

// ResponsiveNavigationHeader to handle different layouts based on screen size
class ResponsiveNavigationHeader extends StatelessWidget {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final bool showHistoryButton;
  final bool isScrolled;

  const ResponsiveNavigationHeader({
    super.key,
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth > 1024; // Adjust breakpoint as needed

    if (isLargeScreen) {
      return LargeScreenNavigationHeader(
        tabController: tabController,
        onTabChanged: onTabChanged,
        onNotificationTap: onNotificationTap,
        showHistoryButton: showHistoryButton,
        isScrolled: isScrolled,
      );
    } else {
      // Mobile layout with white background
      return Container(
        color: AppDesignSystem.surface, // Ensure white background
        child: Column(
          children: [
            SizedBox(
              height: 45, // Reduced height
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 4.0,
                ), // Reduced vertical padding
                child: AnimatedSearchBarWithHistory(
                  isScrolled: isScrolled,
                  child: CustomSearchBar(
                    onNotificationTap: onNotificationTap,
                    showHistoryButton: showHistoryButton,
                    isScrolled: isScrolled,
                  ),
                  onHistoryTap: () {
                    // Handle history tap
                  },
                ),
              ),
            ),
            SizedBox(
              height: 40, // Reduced height
              child: NavigationSection(
                tabController: tabController,
                onTabChanged: onTabChanged,
              ),
            ),
          ],
        ),
      );
    }
  }
}

// LargeScreenNavigationHeader with logo, categories, and search in one row
class LargeScreenNavigationHeader extends ConsumerWidget {
  final TabController tabController;
  final Function(int)? onTabChanged;
  final VoidCallback? onNotificationTap;
  final bool showHistoryButton;
  final bool isScrolled;

  const LargeScreenNavigationHeader({
    super.key,
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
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
        color: AppDesignSystem.surface,
        boxShadow: [
          BoxShadow(
            color: AppDesignSystem.overlay,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: AppDesignSystem.spaceXL,
      ), // Reduced padding
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Logo on the left with subtle styling
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDesignSystem.spaceMD,
              vertical: AppDesignSystem.spaceSM,
            ),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface,
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusMD),
              border: Border.all(
                color: AppDesignSystem.surfaceVariant,
                width: 1,
              ),
            ),
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'ZEMEN',
                    style: TextStyle(
                      fontSize: 24, // Much larger font size
                      fontWeight: FontWeight.w600, // Changed to w600
                      color: AppDesignSystem.onSurface,
                      letterSpacing: 1.2,
                    ),
                  ),
                  TextSpan(
                    text: 'NOVA',
                    style: TextStyle(
                      fontSize: 24, // Much larger font size
                      fontWeight: FontWeight.w900, // Very bold
                      color: AppDesignSystem.onSurface,
                      letterSpacing: 1.0,
                      shadows: [
                        Shadow(
                          offset: Offset(0.5, 0.5),
                          blurRadius: 0.5,
                          color: AppDesignSystem.onSurface.withValues(
                            alpha: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
                    tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
                    labelColor: AppDesignSystem.onSurface,
                    unselectedLabelColor: AppDesignSystem.onSurfaceVariant,
                    indicatorColor: AppDesignSystem.primary,
                    dividerColor: Colors.transparent, // Remove the divider
                    indicatorSize: TabBarIndicatorSize.label,
                    isScrollable: true,
                    padding: const EdgeInsets.only(
                      left: 0,
                    ), // No additional padding here since we already have the SizedBox for spacing                    tabAlignment: TabAlignment.start, // Set alignment to start to ensure tabs start from left
                    labelStyle: AppDesignSystem.labelLarge.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                    unselectedLabelStyle: AppDesignSystem.labelMedium.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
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
                child: CustomSearchBar(
                  onNotificationTap: onNotificationTap,
                  showHistoryButton: showHistoryButton,
                  isScrolled: isScrolled,
                ),
                onHistoryTap: () {
                  // Handle history tap
                },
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
                _buildCoolIconButton(Icons.history_outlined),
                _buildCoolIconButton(Icons.person_outline),
                _buildCoolIconButton(Icons.favorite_border),
                _buildCoolIconButton(Icons.shopping_bag_outlined),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to create cool styled icon buttons
  Widget _buildCoolIconButton(IconData icon) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDesignSystem.spaceXS),
      child: Material(
        color: AppDesignSystem.surface, // Ensure white background
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
          onTap: () {
            // Handle icon action based on icon type
          },
          hoverColor: AppDesignSystem.surfaceVariant,
          focusColor: AppDesignSystem.surfaceVariant,
          splashColor: AppDesignSystem.primary.withValues(alpha: 0.08),
          child: Container(
            padding: EdgeInsets.all(AppDesignSystem.spaceSM),
            decoration: BoxDecoration(
              color: AppDesignSystem.surface, // Ensure white background
              borderRadius: BorderRadius.circular(AppDesignSystem.radiusSM),
              border: Border.all(
                color: AppDesignSystem.surfaceVariant,
                width: 0.5,
              ),
            ),
            child: Icon(
              icon,
              size: AppDesignSystem.iconSizeSM,
              color: AppDesignSystem.onSurfaceVariant,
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

  /// Build the tab bar UI
  Widget _buildTabBar(List<CatalogItem> brands) {
    return TabBar(
      controller: _tabController,
      tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
      labelColor: Colors.black,
      unselectedLabelColor: AppDesignSystem.onSurfaceVariant,
      indicatorColor: Colors.black,
      indicatorSize: TabBarIndicatorSize.label,
      indicatorWeight: 2.5,
      isScrollable: true,
      padding: const EdgeInsets.only(left: 0),
      tabAlignment: TabAlignment.start,
      labelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
      ),
      unselectedLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.6,
      ),
      onTap: (index) {
        if (_brands.isNotEmpty && index < _brands.length) {
          ref
              .read(selectedPrimaryCategoryProvider.notifier)
              .selectPrimaryCategory(_brands[index].name);
        }
      },
    );
  }
}
