import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../home/presentation/widgets/navigation/navigation_header.dart';
import '../../../home/presentation/providers/category_providers.dart';
import '../../../home/presentation/providers/brand_categories_provider.dart';
import '../widgets/category_list.dart';

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    
    // Initialize TabController for brand switching
    final brands = ref.read(brandProvider);
    _tabController = TabController(
      length: brands.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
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
    final brands = ref.watch(brandProvider);
    
    // Make sure the tab controller length is updated if brands change
    if (_tabController.length != brands.length) {
      _tabController.dispose();
      _tabController = TabController(
        length: brands.length,
        vsync: this,
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: NestedScrollView(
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
                    tabController: _tabController,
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
                    tabController: _tabController,
                    onTabChanged: (index) {
                      // Handle tab change if needed
                    },
                  ),
                ),
                pinned: true,
              ),
            ];
          },
          body: TabBarView(            controller: _tabController,
            physics: const AlwaysScrollableScrollPhysics(),
            children: brands.map((brand) {
              // Get brand-specific categories from the provider
              final brandCategories = ref.watch(brandCategoriesProvider)[brand.name] ?? [];
              
              return CategoryList(categories: brandCategories);
            }).toList(),
          ),
        ),
      ),
    );
  }
}
