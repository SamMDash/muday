import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/home/presentation/widgets/buttons/load_more_button.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/home/presentation/widgets/filters/quick_filters.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/home/presentation/utils/section_navigator.dart';

/// Displays the "Shop the Latest" section on the home screen with filters and products
///
/// Uses the reusable ProductGrid component to render the actual product grid
class ShopTheLatestSection extends ConsumerStatefulWidget {
  final List<Map<String, dynamic>> quickFilters;
  final Function(int) onFilterSelected;
  final VoidCallback onLoadMore;
  final bool isLoadingMore;
  final ValueNotifier<bool>? isFilterStickyNotifier; // Added for sticky functionality
  final GlobalKey? sectionKey; // Added to track section position

  const ShopTheLatestSection({
    super.key,
    required this.quickFilters,
    required this.onFilterSelected,
    required this.onLoadMore,
    required this.isLoadingMore,
    this.isFilterStickyNotifier,
    this.sectionKey,
  });

  @override
  ShopTheLatestSectionState createState() => ShopTheLatestSectionState();
}

class ShopTheLatestSectionState extends ConsumerState<ShopTheLatestSection> with SingleTickerProviderStateMixin {
  late AnimationController _filterAnimationController;
  late Animation<double> _filterOffsetAnimation;
  bool _isFilterSticky = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
    });

    // Initialize animation controller for smooth sticky effect
    _filterAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // Animation that moves the filter from its normal position to the top
    _filterOffsetAnimation = Tween<double>(
      begin: 0.0,
      end: -32.0, // Negative value to move up
    ).animate(CurvedAnimation(
      parent: _filterAnimationController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    ));

    // Listen to the sticky notifier if provided
    widget.isFilterStickyNotifier?.addListener(_handleFilterStickyChange);
  }

  @override
  void dispose() {
    _filterAnimationController.dispose();
    widget.isFilterStickyNotifier?.removeListener(_handleFilterStickyChange);
    super.dispose();
  }

  void _handleFilterStickyChange() {
    if (widget.isFilterStickyNotifier != null) {
      final isSticky = widget.isFilterStickyNotifier!.value;
      if (isSticky != _isFilterSticky) {
        setState(() {
          _isFilterSticky = isSticky;
        });

        if (isSticky) {
          _filterAnimationController.forward();
        } else {
          _filterAnimationController.reverse();
        }
      }
    }
  }

  /// Creates a custom style for the QuickFilters widget with black and white color scheme and smaller size
  Widget _buildCompactFilters(BuildContext context) {
    return AnimatedBuilder(
      animation: _filterAnimationController,
      builder: (context, child) {
        return Container(
          // Change from using widget.sectionKey to a dedicated key for this container
          key: ValueKey('compact_filters_container'), // Using ValueKey instead of the shared GlobalKey
          height: 32.0, // Even smaller container height
          decoration: BoxDecoration(
            color: Colors.white, // White background
            boxShadow: _isFilterSticky ? [
              BoxShadow(
                color: Colors.black.withAlpha(20),
                blurRadius: 4.0,
                offset: const Offset(0, 2),
              ),
            ] : null,
          ),
          // Apply the transform based on animation
          transform: Matrix4.translationValues(0, _filterOffsetAnimation.value, 0),
          child: QuickFilters(
            filters: widget.quickFilters,
            onFilterSelected: widget.onFilterSelected,
            usePills: true,
            backgroundColor: Colors.white, // White background
            useElevation: false,
            activeColor: Colors.black, // Black for selected filter
            inactiveColor: Colors.grey.shade700, // Dark grey for inactive filters
            fontSize: 10.0, // Further reduced font size
            pillPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), // Even smaller padding
            alignment: Alignment.centerLeft, // Left alignment
          ),
        );
      },
    );
  }

  // Build method that includes sticky filter
  Widget _buildStickyFilter() {
    if (!_isFilterSticky) return const SizedBox.shrink(); // Only show when sticky

    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: AnimatedOpacity(
        opacity: _isFilterSticky ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          key: const ValueKey('sticky_filter_container'), // Adding a unique key
          height: 32.0,
          decoration: BoxDecoration(
            color: Colors.white, // White background
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(20),
                blurRadius: 4.0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: QuickFilters(
            filters: widget.quickFilters,
            onFilterSelected: widget.onFilterSelected,
            usePills: true,
            backgroundColor: Colors.white, // White background
            useElevation: false,
            activeColor: Colors.black,
            inactiveColor: Colors.grey.shade700,
            fontSize: 10.0,
            pillPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            alignment: Alignment.centerLeft,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;

    return Stack(
      children: [
        // Add a container with the section key at the top level for position tracking
        widget.sectionKey != null ? Container(key: widget.sectionKey, height: 0) : const SizedBox.shrink(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title section with "Shop the Latest" and "See All" button
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 0.0 : 24.0,
                vertical: isMobile ? 8.0 : 12.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Shop the Latest",
                    style: TextStyle(
                      fontSize: isMobile ? 20.0 : 28.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final productState = ref.read(productProvider);
                      SectionNavigator.navigateToSection(
                        context,
                        title: "Shop the Latest",
                        products: productState.products,
                        createCartItemCallback: ProductGrid.createDefaultCartItem,
                      );
                    },
                    child: Row(
                      children: [
                        Text(
                          "See All",
                          style: TextStyle(
                            fontSize: isMobile ? 14.0 : 16.0,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          size: isMobile ? 16 : 18,
                          color: Theme.of(context).primaryColor,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Filter section
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 0.0 : 24.0,
              ),
              child: _buildCompactFilters(context),
            ),

            const SizedBox(height: 8.0),

            // Product grid
            ProductGrid(
              products: productState.products,
              isLoading: productState.isLoading,
              createCartItemCallback: ProductGrid.createDefaultCartItem,
            ),

            const SizedBox(height: 12.0),

            // Load more button
            Center(
              child: LoadMoreButton(
                isLoading: widget.isLoadingMore,
                onPressed: widget.onLoadMore,
              ),
            ),

            const SizedBox(height: 16.0),
          ],
        ),

        // Sticky filter that appears when scrolling
        if (widget.isFilterStickyNotifier != null)
          _buildStickyFilter(),
      ],
    );
  }
}