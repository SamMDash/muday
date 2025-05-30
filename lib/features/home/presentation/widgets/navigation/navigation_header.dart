import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../presentation/providers/category_providers.dart';

class CustomSearchBar extends StatefulWidget {
  final VoidCallback? onNotificationTap;
  final bool showHistoryButton;
  final bool isScrolled; // Add isScrolled property
  final double widthFactor; // Add widthFactor property to control width animation

  const CustomSearchBar({
    super.key,
    this.onNotificationTap,
    this.showHistoryButton = false,
    this.isScrolled = false, // Default is not scrolled
    this.widthFactor = 1.0, // Default to full width
  });

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _isHovering = false;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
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
      duration: const Duration(milliseconds: 300),
      width: double.infinity, // Let parent control the width constraints
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovering = true),
        onExit: (_) => setState(() => _isHovering = false),        child: GestureDetector(
          onTap: () => context.push('/search'),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 38, // Reduced height
            decoration: BoxDecoration(
              gradient: _isHovering 
                ? LinearGradient(
                    colors: [Colors.white, Colors.grey.shade50],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: [Colors.white, Colors.grey.shade50],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                color: _isHovering ? Colors.grey.shade300 : Colors.grey.shade200,
                width: 1,
              ),
              boxShadow: _isHovering
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0), // Reduced padding
              child: Row(                children: [
                  Icon(
                    Icons.search,
                    color: _isHovering ? Colors.black87 : Colors.grey.shade400,
                    size: 18, // Reduced icon size
                  ),
                  const SizedBox(width: 10), // Reduced spacing
                  Expanded(
                    child: Text(
                      'Search for products, brands and more',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _isHovering ? Colors.black54 : Colors.grey.shade500,
                        fontSize: 12, // Reduced font size
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.qr_code_scanner,
                    color: _isHovering ? Colors.black87 : Colors.grey.shade400,
                    size: 18, // Reduced icon size
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CustomSliverAppBar extends StatelessWidget {
  final ValueChanged<bool> onScroll;
  final bool showHistoryButton;
  final bool isScrolled;

  const CustomSliverAppBar({
    super.key,
    required this.onScroll,
    this.showHistoryButton = false,
    this.isScrolled = false,
  });

  @override
  Widget build(BuildContext context) {
    // Used only in mobile view
    return SliverAppBar(
      backgroundColor: Colors.white,
      elevation: 0,      title: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: 'FASHION',
              style: TextStyle(
                fontSize: 18, // Reduced font size
                fontWeight: FontWeight.w400,
                color: Colors.black,
                letterSpacing: 1.0, // Reduced letter spacing
              ),
            ),
            TextSpan(
              text: 'NOVA',
              style: TextStyle(
                fontSize: 18, // Reduced font size
                fontWeight: FontWeight.bold,
                color: Colors.black,
                letterSpacing: 1.0, // Reduced letter spacing
              ),
            ),
          ],
        ),
      ),      actions: [
        IconButton(
          icon: Icon(Icons.refresh, color: Colors.black, size: 20), // Reduced icon size
          onPressed: () {
            // Refresh functionality
          },
        ),
      ],
      floating: true,
      snap: true,
      onStretchTrigger: () async {
        onScroll(false); // Notify app bar is visible
      },
    );
  }
}

// Navigation section with brands and categories
class NavigationSection extends ConsumerStatefulWidget {
  final Function(int)? onTabChanged;
  final TabController? tabController;

  const NavigationSection({
    super.key, 
    this.onTabChanged,
    this.tabController,
  });

  @override
  ConsumerState<NavigationSection> createState() => _NavigationSectionState();
}

class _NavigationSectionState extends ConsumerState<NavigationSection> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    
    // Use the provided tab controller or create one
    if (widget.tabController != null) {
      _tabController = widget.tabController!;
    } else {
      // Initialize the tab controller
      final brands = ref.read(brandProvider);
      _tabController = TabController(
        length: brands.length, 
        vsync: this,
        initialIndex: _selectedTabIndex
      );
    }
    
    // Add listener to update the selected tab in the brand provider
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _tabController.index != _selectedTabIndex) {
        setState(() {
          _selectedTabIndex = _tabController.index;
        });
        ref.read(brandProvider.notifier).selectCategory(_tabController.index);
        
        // Call the onTabChanged callback if provided
        if (widget.onTabChanged != null) {
          widget.onTabChanged!(_tabController.index);
        }
      }
    });
  }
  
  @override
  void dispose() {
    // Only dispose the controller if we created it
    if (widget.tabController == null) {
      _tabController.dispose();
    }
    super.dispose();
  }  @override
  Widget build(BuildContext context) {
    final brands = ref.watch(brandProvider);
    
    // Update tab controller if brands length changes
    if (_tabController.length != brands.length) {
      _tabController.dispose();
      _tabController = TabController(
        length: brands.length,
        vsync: this,
        initialIndex: _selectedTabIndex < brands.length ? _selectedTabIndex : 0,
      );
      _tabController.addListener(() {
        if (!_tabController.indexIsChanging) {
          setState(() {
            _selectedTabIndex = _tabController.index;
          });
          ref.read(brandProvider.notifier).selectCategory(_tabController.index);
        }
      });
    }
    
    // Ensure the tab controller's index reflects the selected tab from the brand provider
    final selectedBrandIndex = brands.indexWhere((brand) => brand.isSelected);
    if (selectedBrandIndex != -1 && _tabController.index != selectedBrandIndex) {
      _tabController.animateTo(selectedBrandIndex);
    }      return TabBar(
      controller: _tabController,
      tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
      labelColor: Colors.black,
      unselectedLabelColor: Colors.grey.shade600,
      indicatorColor: Colors.black,
      indicatorSize: TabBarIndicatorSize.label,
      indicatorWeight: 2.5, // Slightly thicker indicator
      isScrollable: true,
      padding: const EdgeInsets.only(left: 0),
      tabAlignment: TabAlignment.start,
      labelStyle: const TextStyle(
        fontSize: 12, // Reduced font size
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8, // Reduced letter spacing
      ),
      unselectedLabelStyle: const TextStyle(
        fontSize: 12, // Reduced font size
        fontWeight: FontWeight.w500,
        letterSpacing: 0.6, // Reduced letter spacing
      ),
      onTap: (index) {
        ref.read(brandProvider.notifier).selectCategory(index);
      },
    );
  }
}

// Sticky responsive navigation delegate - combines search and navigation for large screens
class StickyResponsiveNavigationDelegate extends SliverPersistentHeaderDelegate {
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
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    // Full opacity to completely hide what's underneath
    final bool currentlyScrolled = isScrolled || shrinkOffset > 0;
      return Container(
      color: Colors.white, // Ensure white background
      child: ResponsiveNavigationHeader(
        tabController: tabController,
        onTabChanged: onTabChanged,
        onNotificationTap: onNotificationTap,
        showHistoryButton: showHistoryButton,
        isScrolled: currentlyScrolled, // Pass the scroll state
      ),
    );
  }  @override
  double get maxExtent {
    final view = PlatformDispatcher.instance.views.first;
    final screenWidth = view.physicalSize.width / view.devicePixelRatio;
    return screenWidth > 1024 ? 55.0 : 85.0; // Reduced heights: 85 = 45 (search) + 40 (tabs)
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

// Animated search bar with history icon that slides in/out
class AnimatedSearchBarWithHistory extends StatefulWidget {
  final Widget child;
  final bool isScrolled;
  final VoidCallback? onHistoryTap;

  const AnimatedSearchBarWithHistory({
    super.key,
    required this.child,
    this.isScrolled = false,
    this.onHistoryTap,
  });

  @override
  State<AnimatedSearchBarWithHistory> createState() => _AnimatedSearchBarWithHistoryState();
}

class _AnimatedSearchBarWithHistoryState extends State<AnimatedSearchBarWithHistory> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    _opacityAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.5, 1.0, curve: Curves.easeInOut),
      ),
    );
    
    // Set initial animation state
    if (widget.isScrolled) {
      _animController.value = 1.0;
    }
  }
  
  @override
  void didUpdateWidget(AnimatedSearchBarWithHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScrolled != oldWidget.isScrolled) {
      if (widget.isScrolled) {
        _animController.forward();
      } else {
        _animController.reverse();
      }
    }
  }
  
  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min, // Use minimum required space
      children: [
        // Search bar with flexible width
        Expanded(
          child: widget.child,
        ),
        
        // Using simpler animation approach that's less likely to cause layout issues
        ClipRect(
          child: SizeTransition(
            sizeFactor: _animController,
            axis: Axis.horizontal,
            child: SizedBox(
              width: 40, // Fixed width for the button
              child: FadeTransition(
                opacity: _opacityAnimation,
                child: Center(
                  child: IconButton(
                    padding: EdgeInsets.zero,                    constraints: const BoxConstraints(
                      minWidth: 20, // Reduced minimum size
                      minHeight: 20,
                    ),
                    icon: const Icon(Icons.history, size: 18), // Reduced icon size
                    onPressed: widget.onHistoryTap ?? () {
                      // Default history action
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

class StickySearchBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final bool isScrolled;
  final VoidCallback? onHistoryTap;
  
  StickySearchBarDelegate({
    required this.child, 
    this.isScrolled = false,
    this.onHistoryTap,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    // Calculate if we're scrolled based on shrinkOffset
    final bool currentlyScrolled = shrinkOffset > 0;
      return SizedBox(
      height: maxExtent,
      width: double.infinity,      child: Container(
        decoration: BoxDecoration(
          color: Colors.white, // Ensure white background
          boxShadow: currentlyScrolled ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ] : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0), // Reduced vertical padding
        child: AnimatedSearchBarWithHistory(
          isScrolled: currentlyScrolled,
          onHistoryTap: onHistoryTap,
          child: CustomSearchBar(
            showHistoryButton: false,
            isScrolled: currentlyScrolled,
            // We're not using widthFactor anymore
          ),
        ),
      ),
    );
  }
  @override
  double get maxExtent => 45.0; // Reduced height for search bar

  @override
  double get minExtent => 45.0;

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

  @override  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white, // Ensure white background
      child: child,
    );
  }  @override
  double get maxExtent => 40.0; // Reduced height for tabbar only

  @override
  double get minExtent => 40.0;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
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
      );    } else {      // Mobile layout with white background
      return Container(
        color: Colors.white, // Ensure white background
        child: Column(
          children: [
            SizedBox(
              height: 45, // Reduced height
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0), // Reduced vertical padding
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
    final brands = ref.watch(brandProvider);
      return Container(
      height: 55, // Reduced height
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20.0), // Reduced padding
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [          // Logo on the left with subtle styling
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.grey.shade200,
                width: 1,
              ),
            ),
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'FASHION',
                    style: TextStyle(
                      fontSize: 16, // Reduced font size
                      fontWeight: FontWeight.w400,
                      color: Colors.black87,
                      letterSpacing: 0.8, // Reduced letter spacing
                    ),
                  ),
                  TextSpan(
                    text: 'NOVA',
                    style: TextStyle(
                      fontSize: 16, // Reduced font size
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      letterSpacing: 0.8, // Reduced letter spacing
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(width: 16), // Reduced spacing between logo and tabs
          // Brand navigation tabs in the middle - adjust to take appropriate space
          Expanded(
            flex: 3, // Allocate more space for tabs
            child: Row(
              children: [
                Expanded(
                  child: TabBar(
                    controller: tabController,
                    tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
                    labelColor: Colors.black,
                    unselectedLabelColor: Colors.grey.shade600,
                    indicatorColor: Colors.black,
                    dividerColor: Colors.transparent, // Remove the divider
                    indicatorSize: TabBarIndicatorSize.label,
                    isScrollable: true,
                    padding: const EdgeInsets.only(left: 0), // No additional padding here since we already have the SizedBox for spacing                    tabAlignment: TabAlignment.start, // Set alignment to start to ensure tabs start from left
                    labelStyle: const TextStyle(
                      fontSize: 12, // Reduced font size
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8, // Reduced letter spacing
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 12, // Reduced font size
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.6, // Reduced letter spacing
                    ),
                    onTap: (index) {
                      if (onTabChanged != null) onTabChanged!(index);
                      ref.read(brandProvider.notifier).selectCategory(index);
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
              padding: const EdgeInsets.symmetric(horizontal: 16.0), // Reduced padding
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
      margin: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: Colors.white, // Ensure white background
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            // Handle icon action based on icon type
          },
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white, // Ensure white background
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.grey.shade200,
                width: 0.5,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }
}