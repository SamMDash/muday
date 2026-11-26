import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/shared/services/logger_service.dart';
import 'package:zemen/shared/widgets/product_section.dart';
import '../../../../core/design/app_design_system.dart';
import 'package:zemen/features/home/presentation/widgets/navigation/navigation.dart';
import 'package:zemen/shared/models/navigation_model.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

/// SectionDetailScreen displays a product section with search, filtering, and cart integration.
/// Uses Riverpod for state management and AppDesignSystem for design consistency.
class SectionDetailScreen extends ConsumerStatefulWidget {
  final String title;
  final String? subtitle;
  final List<dynamic> products;
  final String? backgroundImageUrl;
  final Color? backgroundColor;
  final CartItem Function(dynamic)? createCartItemCallback;
  final List<CatalogItem>? categories;

  const SectionDetailScreen({
    super.key,
    required this.title,
    this.subtitle,
    required this.products,
    this.backgroundImageUrl,
    this.backgroundColor,
    this.createCartItemCallback,
    this.categories,
  });

  @override
  ConsumerState<SectionDetailScreen> createState() =>
      _SectionDetailScreenState();
}

class _SectionDetailScreenState extends ConsumerState<SectionDetailScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<dynamic> _filteredProducts = [];
  final bool _isLoading = false;
  bool _showSearchBar = true;
  double _lastScrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _filteredProducts = widget.products;
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Handles scroll events to show/hide search bar
  void _onScroll() {
    final currentScrollOffset = _scrollController.offset;
    final scrollingDown = currentScrollOffset > _lastScrollOffset;
    final scrollingUp = currentScrollOffset < _lastScrollOffset;

    // Only toggle if scrolled more than 10 pixels
    if ((currentScrollOffset - _lastScrollOffset).abs() > 10) {
      if (scrollingDown && _showSearchBar && currentScrollOffset > 60) {
        setState(() {
          _showSearchBar = false;
        });
      } else if (scrollingUp && !_showSearchBar) {
        setState(() {
          _showSearchBar = true;
        });
      }
      _lastScrollOffset = currentScrollOffset;
    }
  }

  /// Filters products by search query.
  void _filterProducts(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = widget.products;
      } else {
        try {
          _filteredProducts =
              widget.products
                  .where(
                    (product) =>
                        product.name.toLowerCase().contains(
                          query.toLowerCase(),
                        ) ||
                        (product.description?.toLowerCase() ?? "").contains(
                          query.toLowerCase(),
                        ) ||
                        (product.brand?.toLowerCase() ?? "").contains(
                          query.toLowerCase(),
                        ),
                  )
                  .toList();
        } catch (e, stack) {
          LoggerService.logError(
            'SectionDetailScreen: Error filtering products',
            error: e,
            stackTrace: stack,
          );
          _filteredProducts = widget.products;
        }
      }
    });
  }

  @override
  @override
  Widget build(BuildContext context) {
    // Use static members directly from AppDesignSystem
    // Use static members directly from AppDesignSystem
    final cartState = ref.watch(cartProviderNotifier);
    final cartItemCount = cartState.items.length;

    return Scaffold(
      backgroundColor: widget.backgroundColor ?? AppDesignSystem.background,
      body: Stack(
        children: [
          // Background pattern
          Positioned.fill(
            child: Image.asset(
              'assets/images/ethiopian_pattern_bg.jpg',
              fit: BoxFit.cover,
            ),
          ),
          // Warm cream veil
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppDesignSystem.warmCream.withValues(alpha: 0.85),
                    AppDesignSystem.warmCream.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
          ),
          // Main content
          SafeArea(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverAppBar(
                  pinned: true,
                  automaticallyImplyLeading: false,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  toolbarHeight: 65.0,
                  flexibleSpace: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppDesignSystem.surface.withValues(alpha: 0.7),
                          border: Border(
                            bottom: BorderSide(
                              color: AppDesignSystem.warmGold.withValues(
                                alpha: 0.2,
                              ),
                              width: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      // Back button
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back,
                          size: 24.0,
                          color: AppDesignSystem.onSurface,
                        ),
                        onPressed: () {
                          try {
                            Navigator.of(context).pop();
                          } catch (e, stack) {
                            LoggerService.logError(
                              'SectionDetailScreen: Error on back navigation',
                              error: e,
                              stackTrace: stack,
                            );
                          }
                        },
                      ),

                      // Title
                      Expanded(
                        child: Text(
                          widget.title.toUpperCase(),
                          style: AppDesignSystem.titleLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: AppDesignSystem.onSurface,
                          ),
                          textAlign: TextAlign.left,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // Item count
                      Text(
                        '${_filteredProducts.length} items',
                        style: AppDesignSystem.bodyMedium.copyWith(
                          color: AppDesignSystem.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      SizedBox(width: AppDesignSystem.spaceSM),

                      // Search icon
                      IconButton(
                        icon: Icon(
                          Icons.search,
                          size: 24.0,
                          color: AppDesignSystem.onSurface,
                        ),
                        onPressed: () {
                          // Handle search
                        },
                      ),

                      // Cart icon with badge
                      Stack(
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.shopping_bag_outlined,
                              size: 24.0,
                              color: AppDesignSystem.onSurface,
                            ),
                            onPressed: () {
                              try {
                                Navigator.of(context).pushNamed('/cart');
                              } catch (e, stack) {
                                LoggerService.logError(
                                  'SectionDetailScreen: Error navigating to cart',
                                  error: e,
                                  stackTrace: stack,
                                );
                              }
                            },
                          ),
                          if (cartItemCount > 0)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                padding: EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppDesignSystem.primary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                constraints: BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  '$cartItemCount',
                                  style: AppDesignSystem.labelSmall.copyWith(
                                    color: AppDesignSystem.onPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Search bar and filter section
                SliverToBoxAdapter(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    height: _showSearchBar ? 75 : 0,
                    color: Colors.transparent,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 150),
                      opacity: _showSearchBar ? 1.0 : 0.0,
                      child:
                          _showSearchBar
                              ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppDesignSystem.spaceMD,
                                  vertical: AppDesignSystem.spaceSM,
                                ),
                                child: Row(
                                  children: [
                                    // Search bar
                                    Expanded(
                                      child: Container(
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            AppDesignSystem.radius3XL,
                                          ),
                                        ),
                                        child: TextField(
                                          controller: _searchController,
                                          onChanged: _filterProducts,
                                          decoration: InputDecoration(
                                            hintText:
                                                'Search within ${widget.title}',
                                            hintStyle: AppDesignSystem
                                                .bodyMedium
                                                .copyWith(
                                                  color: AppDesignSystem
                                                      .warmBrown
                                                      .withValues(alpha: 0.6),
                                                ),
                                            prefixIcon: Icon(
                                              Icons.search,
                                              color:
                                                  AppDesignSystem
                                                      .onSurfaceVariant,
                                              size: 22,
                                            ),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal:
                                                      AppDesignSystem.spaceSM,
                                                  vertical:
                                                      AppDesignSystem.spaceSM,
                                                ),
                                          ),
                                          style: AppDesignSystem.bodyMedium
                                              .copyWith(
                                                color:
                                                    AppDesignSystem.warmBrown,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(
                                      width: AppDesignSystem.spaceSM,
                                    ),

                                    // Filter button
                                    Container(
                                      height: 48,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppDesignSystem.spaceMD,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppDesignSystem.warmGold,
                                            AppDesignSystem.primaryVariant,
                                          ],
                                        ),

                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppDesignSystem.warmGold
                                                .withValues(alpha: 0.2),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.tune_rounded,
                                            size: 18,
                                            color: Colors.black87,
                                          ),
                                          const SizedBox(
                                            width: AppDesignSystem.spaceXS,
                                          ),
                                          Text(
                                            'Filter',
                                            style: AppDesignSystem.labelMedium
                                                .copyWith(
                                                  color: Colors.black87,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              : const SizedBox.shrink(),
                    ),
                  ),
                ),

                if (widget.categories != null && widget.categories!.isNotEmpty)
                  SliverToBoxAdapter(
                    child: CatalogNavigation(categories: widget.categories!),
                  ),

                // Product grid — uses centralized ProductSection for consistent
                // responsive layout (2 cols mobile / 3 tablet / 4 desktop, 0.48
                // aspect ratio, skeleton-matched loading state)
                SliverToBoxAdapter(
                  child: WebLayout.isDesktopWeb(context)
                      ? WebLayout.constrain(
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: AppDesignSystem.spaceMD,
                            ),
                            child: ProductSection(
                              products: _filteredProducts,
                              isLoading: _isLoading,
                              heroTagPrefix: 'section_detail',
                              createCartItemCallback: widget.createCartItemCallback,
                              emptyMessage: 'No products found in "${widget.title}"',
                            ),
                          ),
                        )
                      : Padding(
                          padding: EdgeInsets.all(AppDesignSystem.spaceSM),
                          child: ProductSection(
                            products: _filteredProducts,
                            isLoading: _isLoading,
                            heroTagPrefix: 'section_detail',
                            createCartItemCallback: widget.createCartItemCallback,
                            emptyMessage: 'No products found in "${widget.title}"',
                          ),
                        ),
                ),

                if (WebLayout.isDesktopWeb(context))
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: WebFooter(),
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
