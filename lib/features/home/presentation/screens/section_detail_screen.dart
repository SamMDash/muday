import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/home/presentation/constants/section_styles.dart';
import 'package:zemen/shared/services/logger_service.dart';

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
  void didUpdateWidget(SectionDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.products != widget.products) {
      _filteredProducts = widget.products;
      _filterProducts(_searchController.text);
    }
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
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;
    final cartState = ref.watch(cartProviderNotifier);
    final cartItemCount = cartState.items.length;

    // Get theme for this section
    final sectionTheme = SectionStyles.getThemeForSection(widget.title);
    final titleColor = widget.backgroundColor != null ? Colors.black : sectionTheme.titleColor;

    return Scaffold(
      backgroundColor: widget.backgroundColor ?? sectionTheme.backgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App bar with back button, title and actions
            SliverAppBar(
              pinned: true,
              automaticallyImplyLeading: false,
              backgroundColor: widget.backgroundColor ?? sectionTheme.backgroundColor,
              elevation: 0,
              toolbarHeight: isMobile ? 56.0 : 70.0,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back button
                  IconButton(
                    icon: Icon(Icons.arrow_back, 
                      size: isMobile ? 22.0 : 24.0,
                      color: Colors.black,
                    ),
                    onPressed: () {
                      try {
                        Navigator.of(context).pop();
                      } catch (e, stack) {
                        LoggerService.logError('SectionDetailScreen: Error on back navigation', error: e, stackTrace: stack);
                      }
                    },
                  ),
                  
                  // Section title
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: isMobile ? 18.0 : 22.0,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  
                  // Action buttons
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          _isSearching ? Icons.close : Icons.search,
                          size: isMobile ? 22.0 : 24.0,
                          color: Colors.black,
                        ),
                        onPressed: _toggleSearch,
                      ),
                      Stack(
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.shopping_bag_outlined,
                              size: isMobile ? 22.0 : 24.0,
                              color: Colors.black,
                            ),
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
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: sectionTheme.accentColor,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  '$cartItemCount',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isMobile ? 9 : 10,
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
                ],
              ),
              bottom: _isSearching ? PreferredSize(
                preferredSize: Size.fromHeight(60.0),
                child: Padding(
                  padding: const EdgeInsets.only(
                    bottom: 10.0,
                    left: 16.0,
                    right: 16.0,
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search in ${widget.title}',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: BorderSide(
                          color: Colors.grey.shade300,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: BorderSide(
                          color: Colors.grey.shade300,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: BorderSide(
                          color: sectionTheme.accentColor,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 0.0,
                        horizontal: 16.0,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    onChanged: _filterProducts,
                  ),
                ),
              ) : null,
            ),
            
            // Section subtitle and item count
            if (widget.subtitle != null || widget.products.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: 16.0,
                    left: 32.0,
                    right: 32.0,
                    bottom: 16.0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (widget.subtitle != null)
                        Text(
                          widget.subtitle!,
                          style: TextStyle(
                            fontSize: isMobile ? 14.0 : 16.0,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      Text(
                        '${_filteredProducts.length} items',
                        style: TextStyle(
                          fontSize: isMobile ? 14.0 : 16.0,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            
            // Optional background image
            if (widget.backgroundImageUrl != null)
              SliverToBoxAdapter(
                child: Container(
                  height: 150.0,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16.0),
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: NetworkImage(widget.backgroundImageUrl!),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),            // Loading indicator
            if (_isLoading)
              SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                    color: sectionTheme.accentColor,
                  ),
                ),
              )            else              // Use reusable ProductGrid component wrapped in a SliverToBoxAdapter
              SliverToBoxAdapter(
                child: ProductGrid(
                  products: _filteredProducts,
                  isLoading: false, // We handle loading state separately in this screen
                  createCartItemCallback: widget.createCartItemCallback ?? ProductGrid.createDefaultCartItem,
                  // Set custom padding to match section design
                  padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
                  // Use ClampingScrollPhysics to avoid bouncing effect
                  physics: const ClampingScrollPhysics(),
                  heroTagPrefix: 'section_detail',
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
