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
        onExit: (_) => setState(() => _isHovering = false),
        child: GestureDetector(
          onTap: () => context.push('/search'),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 44,
            decoration: BoxDecoration(
              color: _isHovering ? Colors.grey.shade100 : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _isHovering ? Colors.grey.shade300 : Colors.grey.shade200,
                width: 1.5,
              ),              boxShadow: _isHovering
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Icon(
                    Icons.search,
                    color: _isHovering ? Colors.black87 : Colors.grey.shade400,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Search for products, brands and more',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _isHovering ? Colors.black54 : Colors.grey.shade500,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.qr_code_scanner,
                    color: _isHovering ? Colors.black87 : Colors.grey.shade400,
                    size: 22,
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
    }    
    return TabBar(
      controller: _tabController,
      tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
      labelColor: Colors.black,
      unselectedLabelColor: Colors.grey.shade600,
      indicatorColor: Colors.black,
      indicatorSize: TabBarIndicatorSize.label,
      isScrollable: true,
      padding: const EdgeInsets.only(left: 0), // Added left padding to align tabs more to the left
      tabAlignment: TabAlignment.start, // Setting alignment to start to ensure tabs start from left
      labelStyle: const TextStyle(
        fontSize: 14, 
        fontWeight: FontWeight.w600,
        letterSpacing: 1.1,
      ),
      unselectedLabelStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.0,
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
      color: Theme.of(context).scaffoldBackgroundColor,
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
    final screenWidth = WidgetsBinding.instance.window.physicalSize.width / 
                        WidgetsBinding.instance.window.devicePixelRatio;
    return screenWidth > 1024 ? 70.0 : 108.0; // 108 = 60 (search) + 48 (tabs)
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
            child: Container(
              width: 40, // Fixed width for the button
              child: FadeTransition(
                opacity: _opacityAnimation,
                child: Center(
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                    icon: const Icon(Icons.history, size: 22),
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
      height: maxExtent, // Explicitly set the height
      width: double.infinity,
      child: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: AnimatedSearchBarWithHistory(
          isScrolled: currentlyScrolled,
          child: CustomSearchBar(
            showHistoryButton: false,
            isScrolled: currentlyScrolled,
            // We're not using widthFactor anymore
          ),
          onHistoryTap: onHistoryTap,
        ),
      ),
    );
  }

  @override
  double get maxExtent => 60.0;

  @override
  double get minExtent => 60.0;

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
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }
  @override
  double get maxExtent => 48.0; // Height for tabbar only

  @override
  double get minExtent => 48.0;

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
      );
    } else {
      // Original mobile layout with separate components
      return Column(
        children: [          SizedBox(
            height: 60,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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
            height: 48,
            child: NavigationSection(
              tabController: tabController,
              onTabChanged: onTabChanged,
            ),
          ),
        ],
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
      height: 70,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Logo on the left
          RichText(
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
            ),          ),
          
          const SizedBox(width: 24), // Reduced spacing between logo and tabs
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
                    padding: const EdgeInsets.only(left: 0), // No additional padding here since we already have the SizedBox for spacing
                    tabAlignment: TabAlignment.start, // Set alignment to start to ensure tabs start from left
                    labelStyle: const TextStyle(
                      fontSize: 14, 
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.0,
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
              padding: const EdgeInsets.symmetric(horizontal: 24.0),              child: AnimatedSearchBarWithHistory(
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
          
          // Action icons
          const SizedBox(width: 16),
          Wrap(
            spacing: 4, // Horizontal space between icons
            children: [
              IconButton(
                icon: Icon(Icons.history, size: 22),
                onPressed: () {
                  // Handle history action
                },
                padding: const EdgeInsets.symmetric(horizontal: 8),
                constraints: const BoxConstraints(), // Minimize constraints
              ),
              IconButton(
                icon: Icon(Icons.person_outline, size: 22),
                onPressed: () {
                  // Handle account action
                },
                padding: const EdgeInsets.symmetric(horizontal: 8),
                constraints: const BoxConstraints(), // Minimize constraints
              ),
              IconButton(
                icon: Icon(Icons.favorite_border, size: 22),
                onPressed: () {
                  // Handle favorites action
                },
                padding: const EdgeInsets.symmetric(horizontal: 8),
                constraints: const BoxConstraints(), // Minimize constraints
              ),
              IconButton(
                icon: Icon(Icons.shopping_bag_outlined, size: 22),
                onPressed: () {
                  // Handle shopping bag action
                },
                padding: const EdgeInsets.symmetric(horizontal: 8),
                constraints: const BoxConstraints(), // Minimize constraints
              ),
            ],
          ),
        ],
      ),
    );
  }
}