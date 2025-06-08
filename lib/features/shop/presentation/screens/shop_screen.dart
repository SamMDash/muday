import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../home/presentation/widgets/navigation/navigation_header.dart';
import '../../../../shared/providers/navigation_providers.dart';
import '../../../../shared/services/navigation_service.dart';
import '../../../../shared/models/navigation_model.dart';
import '../widgets/catalog_list.dart';

// Import the missing delegate classes
class CustomSliverAppBar extends StatelessWidget {
  final Function(bool) onScroll;
  final bool isScrolled;
  
  const CustomSliverAppBar({
    super.key,
    required this.onScroll,
    required this.isScrolled,
  });
  
  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      title: const Text('Shop'),
      floating: true,
      snap: true,
    );
  }
}

class StickySearchBarDelegate extends SliverPersistentHeaderDelegate {
  final bool isScrolled;
  final VoidCallback onHistoryTap;
  final Widget child;

  StickySearchBarDelegate({
    required this.isScrolled,
    required this.onHistoryTap,
    required this.child,
  });

  @override
  double get minExtent => 60.0;

  @override
  double get maxExtent => 60.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      height: 60,
      color: Colors.white,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return false;
  }
}

class StickyNavigationDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  StickyNavigationDelegate({required this.child});

  @override
  double get minExtent => 100.0;

  @override
  double get maxExtent => 100.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return false;
  }
}

class NavigationSection extends StatelessWidget {
  final TabController tabController;
  final Function(int) onTabChanged;

  const NavigationSection({
    super.key,
    required this.tabController,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      color: Colors.white,
      child: const Center(child: Text('Navigation Section')),
    );
  }
}

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> with SingleTickerProviderStateMixin {
  TabController? _tabController;
  bool _isScrolled = false;

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  // Update scroll state
  void _handleScrollChange(bool isScrolled) {
    if (_isScrolled != isScrolled) {
      setState(() {
        _isScrolled = isScrolled;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brandsAsyncValue = ref.watch(primaryCategoryProvider);
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: brandsAsyncValue.when(
          data: (brands) {
            // Initialize tab controller if needed
            if (_tabController == null || _tabController!.length != brands.length) {
              _tabController?.dispose();
              _tabController = TabController(
                length: brands.length,
                vsync: this,
              );
            }

            return NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                // Update scroll state
                _isScrolled = innerBoxIsScrolled;
                
                final screenWidth = MediaQuery.of(context).size.width;
                final isLargeScreen = screenWidth > 1024;
                
                if (isLargeScreen) {
                  return [
                    // Combined responsive navigation header for large screens
                    SliverPersistentHeader(
                      delegate: StickyResponsiveNavigationDelegate(
                        tabController: _tabController!,
                        onTabChanged: (index) {
                          // Handle tab change if needed
                        },
                        showHistoryButton: false,
                        isScrolled: innerBoxIsScrolled,
                      ),
                      pinned: true,
                    ),
                  ];
                }
                
                return [
                  // Custom App Bar that stays at the top (mobile only)
                  CustomSliverAppBar(
                    onScroll: _handleScrollChange,
                    isScrolled: innerBoxIsScrolled,
                  ),
                  // Search bar that will stick below the app bar (mobile only)
                  SliverPersistentHeader(
                    delegate: StickySearchBarDelegate(
                      isScrolled: innerBoxIsScrolled,
                      onHistoryTap: () {
                        // Handle history action
                      },
                      child: SizedBox(),
                    ),
                    pinned: true,
                  ),
                  
                  // Navigation section with brand tabs and categories (mobile only)
                  SliverPersistentHeader(
                    delegate: StickyNavigationDelegate(
                      child: NavigationSection(
                        tabController: _tabController!,
                        onTabChanged: (index) {
                          // Handle tab change if needed
                        },
                      ),
                    ),
                    pinned: true,
                  ),
                ];
              },
              body: TabBarView(
                controller: _tabController!,
                physics: const AlwaysScrollableScrollPhysics(),
                children: brands.map((brand) {                  return FutureBuilder<List<CatalogItem>>(
                    future: NavigationService.getSecondaryCategories(brand.name),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                'Failed to load categories',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: () => setState(() {}), // Refresh
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        );
                      }
                      
                      final categories = snapshot.data ?? [];
                      return CatalogList(categories: categories);
                    },
                  );
                }).toList(),
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'Failed to load brands',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () => ref.invalidate(primaryCategoryProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
