import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Removed responsive_framework dependency. Use standard Flutter responsive helpers.
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/home/presentation/constants/section_styles.dart';
import 'package:zemen/shared/services/logger_service.dart';
import '../../../../core/design/app_design_system.dart';

/// SectionDetailScreen displays a product section with search, filtering, and cart integration.
/// Uses Riverpod for state management and AppDesignSystem for design consistency.
class SectionDetailScreen extends ConsumerStatefulWidget {
  final String title;
  final String? subtitle;
  final List<dynamic> products;
  final String? backgroundImageUrl;
  final Color? backgroundColor;
  final CartItem Function(dynamic)? createCartItemCallback;

  const SectionDetailScreen({
    super.key,
    required this.title,
    this.subtitle,
    required this.products,
    this.backgroundImageUrl,
    this.backgroundColor,
    this.createCartItemCallback,
  });

  @override
  ConsumerState<SectionDetailScreen> createState() => _SectionDetailScreenState();
}

class _SectionDetailScreenState extends ConsumerState<SectionDetailScreen> {
  /// Toggles the search bar visibility and resets search state.
  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _filteredProducts = widget.products;
      }
    });
  }

  /// Filters products by search query.
  void _filterProducts(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = widget.products;
      } else {
        try {
          _filteredProducts = widget.products
              .where((product) => 
                  product.name.toLowerCase().contains(query.toLowerCase()) ||
                  (product.description?.toLowerCase() ?? "").contains(query.toLowerCase()) ||
                  (product.brand?.toLowerCase() ?? "").contains(query.toLowerCase()))
              .toList();
        } catch (e, stack) {
          LoggerService.logError('SectionDetailScreen: Error filtering products', error: e, stackTrace: stack);
          _filteredProducts = widget.products;
        }
      }
    });
  }
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _filteredProducts = [];
  bool _isSearching = false;
  final bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _filteredProducts = widget.products;
  }

  @override
  @override
  Widget build(BuildContext context) {
  // Use static members directly from AppDesignSystem
  // Use static members directly from AppDesignSystem
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;
    final cartState = ref.watch(cartProviderNotifier);
    final cartItemCount = cartState.items.length;
    final sectionTheme = SectionStyles.getThemeForSection(widget.title);
    final titleColor = widget.backgroundColor != null ? Colors.black : sectionTheme.titleColor;

    return Scaffold(
      backgroundColor: widget.backgroundColor ?? AppDesignSystem.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              automaticallyImplyLeading: false,
              backgroundColor: widget.backgroundColor ?? AppDesignSystem.surface,
              elevation: 0,
              toolbarHeight: isMobile ? 56.0 : 70.0,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, size: isMobile ? 22.0 : 24.0, color: AppDesignSystem.onSurface),
                    onPressed: () {
                      try {
                        Navigator.of(context).pop();
                      } catch (e, stack) {
                        LoggerService.logError('SectionDetailScreen: Error on back navigation', error: e, stackTrace: stack);
                      }
                    },
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: AppDesignSystem.headlineMedium.copyWith(color: titleColor),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(_isSearching ? Icons.close : Icons.search, size: isMobile ? 22.0 : 24.0, color: AppDesignSystem.onSurface),
                        onPressed: _toggleSearch,
                      ),
                      Stack(
                        children: [
                          IconButton(
                            icon: Icon(Icons.shopping_bag_outlined, size: isMobile ? 22.0 : 24.0, color: AppDesignSystem.onSurface),
                            onPressed: () {
                              try {
                                Navigator.of(context).pushNamed('/cart');
                              } catch (e, stack) {
                                LoggerService.logError('SectionDetailScreen: Error navigating to cart', error: e, stackTrace: stack);
                              }
                            },
                          ),
                          if (cartItemCount > 0)
                            Positioned(
                              right: 5,
                              top: 5,
                              child: Container(
                                padding: EdgeInsets.all(AppDesignSystem.space1),
                                decoration: BoxDecoration(
                                  color: AppDesignSystem.primary,
                                  borderRadius: BorderRadius.circular(AppDesignSystem.space2),
                                ),
                                constraints: BoxConstraints(minWidth: 16, minHeight: 16),
                                child: Text(
                                  '$cartItemCount',
                                  style: AppDesignSystem.labelSmall.copyWith(color: AppDesignSystem.onPrimary),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              bottom: _isSearching
                  ? PreferredSize(
                      preferredSize: Size.fromHeight(60.0),
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: AppDesignSystem.space2,
                          left: AppDesignSystem.space4,
                          right: AppDesignSystem.space4,
                        ),
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search in ${widget.title}',
                            prefixIcon: Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppDesignSystem.space3),
                              borderSide: BorderSide(color: AppDesignSystem.outlineVariant),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppDesignSystem.space3),
                              borderSide: BorderSide(color: AppDesignSystem.outlineVariant),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppDesignSystem.space3),
                              borderSide: BorderSide(color: AppDesignSystem.primary),
                            ),
                            contentPadding: EdgeInsets.symmetric(vertical: AppDesignSystem.space1, horizontal: AppDesignSystem.space3),
                            filled: true,
                            fillColor: AppDesignSystem.surface,
                          ),
                          onChanged: _filterProducts,
                        ),
                      ),
                    )
                  : null,
            ),
            if (widget.subtitle != null || widget.products.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: AppDesignSystem.space2,
                    horizontal: AppDesignSystem.space4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (widget.subtitle != null)
                        Text(
                          widget.subtitle!,
                          style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.onSurfaceVariant),
                        ),
                      Text(
                        '${_filteredProducts.length} items',
                        style: AppDesignSystem.bodyMedium.copyWith(color: AppDesignSystem.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.backgroundImageUrl != null)
              SliverToBoxAdapter(
                child: Container(
                  height: 150.0,
                  width: double.infinity,
                  margin: EdgeInsets.only(bottom: AppDesignSystem.space2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppDesignSystem.space3),
                    image: DecorationImage(
                      image: NetworkImage(widget.backgroundImageUrl!),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            if (_isLoading)
              SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppDesignSystem.primary),
                ),
              )
            else
              SliverToBoxAdapter(
                child: ProductGrid(
                  products: _filteredProducts,
                  isLoading: false,
                  createCartItemCallback: widget.createCartItemCallback ?? ProductGrid.createDefaultCartItem,
                  padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.space1, vertical: AppDesignSystem.space1),
                  physics: ClampingScrollPhysics(),
                  heroTagPrefix: 'section_detail',
                ),
              ),
          ],
        ),
      ),
    );
  }
            
            // Optional background image
            // ...existing code...
            // The improved widget tree is already present above. Remove duplicate/invalid blocks.
            // ...existing code...

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
