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
  final ValueNotifier<bool>?
  isFilterStickyNotifier; // Added for sticky functionality
  final GlobalKey? sectionKey; // Added to track section position

  // Static cache to prevent duplicate keys
  static final Map<String, GlobalKey> _keyCache = {};

  // Factory to get a unique key based on filters - ensures consistent keys across rebuilds
  static GlobalKey getSectionKey(String identifier) {
    if (!_keyCache.containsKey(identifier)) {
      _keyCache[identifier] = GlobalKey();
    }
    return _keyCache[identifier]!;
  }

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

class ShopTheLatestSectionState extends ConsumerState<ShopTheLatestSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _filterAnimationController;
  late final Animation<double> _filterOffsetAnimation;
  bool _isFilterSticky = false;

  // Cache widget reference for reuse to avoid rebuilds
  QuickFilters? _cachedFilters;
  List<Map<String, dynamic>>? _lastFilters;
  @override
  void initState() {
    super.initState();

    // Use Future.microtask to safely fetch products after the current build cycle
    // This prevents the "provider update during build" error
    Future.microtask(() {
      if (mounted) {
        ref.read(productProvider.notifier).fetchProducts();
      }
    });

    // Initialize animation controller for smooth sticky effect
    _filterAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // Animation that moves the filter from its normal position to the top
    _filterOffsetAnimation =
        Tween<double>(
          begin: 0.0,
          end: -32.0, // Negative value to move up
        ).animate(
          CurvedAnimation(
            parent: _filterAnimationController,
            curve: Curves.easeOut,
            reverseCurve: Curves.easeIn,
          ),
        );

    // Listen to the sticky notifier if provided
    if (widget.isFilterStickyNotifier != null) {
      widget.isFilterStickyNotifier!.addListener(_handleFilterStickyChange);
    }
  }

  @override
  void dispose() {
    _filterAnimationController.dispose();
    if (widget.isFilterStickyNotifier != null) {
      widget.isFilterStickyNotifier!.removeListener(_handleFilterStickyChange);
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(ShopTheLatestSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update listener if the notifier changes
    if (widget.isFilterStickyNotifier != oldWidget.isFilterStickyNotifier) {
      oldWidget.isFilterStickyNotifier?.removeListener(
        _handleFilterStickyChange,
      );
      widget.isFilterStickyNotifier?.addListener(_handleFilterStickyChange);
    }

    // Reset cached filters if quickFilters changes
    if (widget.quickFilters != oldWidget.quickFilters) {
      _cachedFilters = null;
      _lastFilters = null;
    }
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

  // Create a QuickFilters widget and cache it for reuse
  QuickFilters _getQuickFiltersWidget() {
    // Return cached filters if they haven't changed
    if (_cachedFilters != null && _lastFilters == widget.quickFilters) {
      return _cachedFilters!;
    }

    final filters = QuickFilters(
      filters: widget.quickFilters,
      onFilterSelected: widget.onFilterSelected,
      usePills: true,
      backgroundColor: Colors.white, // White background
      useElevation: false,
      activeColor: Colors.black, // Black for selected filter
      inactiveColor: Colors.grey.shade700, // Dark grey for inactive filters
      fontSize: 10.0, // Further reduced font size
      pillPadding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ), // Even smaller padding
      alignment: Alignment.centerLeft, // Left alignment
    );

    // Cache for reuse
    _cachedFilters = filters;
    _lastFilters = widget.quickFilters;

    return filters;
  }

  /// Creates a custom style for the QuickFilters widget with black and white color scheme and smaller size
  Widget _buildCompactFilters(BuildContext context) {
    return AnimatedBuilder(
      animation: _filterAnimationController,
      builder: (context, _) {
        return Container(
          // Using a const ValueKey for better performance
          key: const ValueKey('compact_filters_container'),
          height: 32.0, // Even smaller container height
          decoration: BoxDecoration(
            color: Colors.white, // White background
            boxShadow: _isFilterSticky
                ? [
                    BoxShadow(
                      color: Colors.black.withAlpha(20),
                      blurRadius: 4.0,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          // Apply the transform based on animation
          transform: Matrix4.translationValues(
            0,
            _filterOffsetAnimation.value,
            0,
          ),
          child: _getQuickFiltersWidget(),
        );
      },
    );
  }

  // Build method that includes sticky filter - using AnimatedSwitcher instead of AnimatedOpacity
  Widget _buildStickyFilter() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (Widget child, Animation<double> animation) {
        // Use a slide transition + fade to make it look smoother
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -1),
            end: Offset.zero,
          ).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: _isFilterSticky
          ? Container(
              key: const ValueKey('sticky_filter_visible'),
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
              child: _getQuickFiltersWidget(),
            )
          : const SizedBox.shrink(key: ValueKey('sticky_filter_hidden')),
    );
  }

  // Section title widget extracted for clarity and reusability
  Widget _buildSectionTitle(BuildContext context, bool isMobile) {
    final productState = ref.read(productProvider);

    return Padding(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;

    return Stack(
      children: [
        // Position tracking container - placed at the top of the shop latest section for proper scroll detection
        if (widget.sectionKey != null)
          RepaintBoundary(
            child: SizedBox(
              key: widget.sectionKey,
              height:
                  2, // Slight height to ensure render box exists, but not visible
              width: double.infinity,
            ),
          ),

        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title section with "Shop the Latest" and "See All" button
            _buildSectionTitle(context, isMobile),

            // Filter section
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 0.0 : 24.0),
              child: _buildCompactFilters(context),
            ),

            const SizedBox(
              height: 8.0,
            ), // Product grid - using RepaintBoundary for better performance
            RepaintBoundary(
              child: ProductGrid(
                products: productState.products,
                isLoading: productState.isLoading,
                createCartItemCallback: ProductGrid.createDefaultCartItem,
                heroTagPrefix: 'shop_latest',
              ),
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

        // Sticky filter that appears when scrolling - use Positioned.fill for better layout performance
        if (widget.isFilterStickyNotifier != null)
          Positioned(left: 0, right: 0, top: 0, child: _buildStickyFilter()),
      ],
    );
  }
}
