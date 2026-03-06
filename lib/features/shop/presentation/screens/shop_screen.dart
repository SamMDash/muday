import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../home/presentation/widgets/navigation/navigation_header.dart';
import '../../../../shared/providers/navigation_providers.dart';
import '../../../../shared/services/navigation_service.dart';
import '../../../../shared/models/navigation_model.dart';
import '../widgets/catalog_list.dart';

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> with TickerProviderStateMixin {
  TabController? _tabController;
  bool _isScrolled = false;

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  void _updateTabController(int length) {
    if (_tabController?.length != length) {
      _tabController?.dispose();
      _tabController = TabController(
        length: length,
        vsync: this,
      );
    }
  }

  // Update scroll state
  void _handleScrollChange(bool isScrolled) {
    if (_isScrolled != isScrolled) {
      setState(() {
        _isScrolled = isScrolled;
      });
    }
  }

  void _handleHistoryTap() {
    if (!mounted) return;
    context.push('/orders');
  }

  @override
  Widget build(BuildContext context) {
    final brandsAsyncValue = ref.watch(primaryCategoryProvider);
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: brandsAsyncValue.when(
          data: (brands) {
            // Update tab controller if brands length changes
            _updateTabController(brands.length);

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
                        onHistoryTap: _handleHistoryTap,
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
                    onHistoryTap: _handleHistoryTap,
                    isScrolled: innerBoxIsScrolled,
                  ),
                  // Search bar that will stick below the app bar (mobile only)
                  SliverPersistentHeader(
                    delegate: StickySearchBarDelegate(
                      isScrolled: innerBoxIsScrolled,
                      onHistoryTap: _handleHistoryTap,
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
                children: brands.map((brand) {
                  return FutureBuilder<List<CatalogItem>>(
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
