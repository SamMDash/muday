import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../presentation/providers/category_providers.dart';

class CustomSearchBar extends StatefulWidget {
  final VoidCallback? onNotificationTap;
  final bool showHistoryButton; // New property to control history button visibility

  const CustomSearchBar({
    super.key,
    this.onNotificationTap,
    this.showHistoryButton = false, // Default to false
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
    return Row(
      children: [
        Expanded(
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
                  ),
                  boxShadow: _isHovering
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: Offset(0, 3),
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
                        size: 22, // Slightly larger icon for better visibility
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Search for products, brands and more',
                        style: TextStyle(
                          color: _isHovering ? Colors.black54 : Colors.grey.shade500,
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Spacer(),
                      if (widget.showHistoryButton) // Conditionally show history button
                        Icon(
                          Icons.history,
                          color: Colors.grey.shade400,
                          size: 22,
                        ),
                      if (widget.showHistoryButton)
                        const SizedBox(width: 8),
                      Icon(
                        Icons.qr_code_scanner,
                        color: _isHovering ? Colors.black87 : Colors.grey.shade400,
                        size: 22, // Adjusted size for consistency
                      ),
                    ],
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

class CustomSliverAppBar extends StatelessWidget {
  final ValueChanged<bool> onScroll; // New callback to notify scroll state

  const CustomSliverAppBar({
    super.key,
    required this.onScroll,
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

  StickyResponsiveNavigationDelegate({
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.showHistoryButton = false,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    // Full opacity to completely hide what's underneath
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ResponsiveNavigationHeader(
        tabController: tabController,
        onTabChanged: onTabChanged,
        onNotificationTap: onNotificationTap,
        showHistoryButton: showHistoryButton,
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
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
}

// Kept for backward compatibility
class StickySearchBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  StickySearchBarDelegate({required this.child});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }

  @override
  double get maxExtent => 60.0;

  @override
  double get minExtent => 60.0;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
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

  const ResponsiveNavigationHeader({
    super.key,
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.showHistoryButton = false,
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
      );
    } else {
      // Original mobile layout with separate components
      return Column(
        children: [
          SizedBox(
            height: 60,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: CustomSearchBar(
                onNotificationTap: onNotificationTap,
                showHistoryButton: showHistoryButton,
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

  const LargeScreenNavigationHeader({
    super.key,
    required this.tabController,
    this.onTabChanged,
    this.onNotificationTap,
    this.showHistoryButton = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brands = ref.watch(brandProvider);
    
    return Container(
      height: 70,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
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
            ),
          ),
          
          const SizedBox(width: 40),
          
          // Brand navigation tabs in the middle
          Expanded(
            child: TabBar(
              controller: tabController,
              tabs: brands.map((brand) => Tab(text: brand.name)).toList(),
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey.shade600,
              indicatorColor: Colors.black,
              indicatorSize: TabBarIndicatorSize.label,
              isScrollable: true,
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
          
          const SizedBox(width: 20),
          
          // Search bar on the right with fixed width
          SizedBox(
            width: 300,
            child: CustomSearchBar(
              onNotificationTap: onNotificationTap,
              showHistoryButton: showHistoryButton,
            ),
          ),
        ],
      ),
    );
  }
}