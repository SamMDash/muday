import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/shared/widgets/product_grid.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/sections/presentation/constants/section_styles.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/home/presentation/widgets/cards/fashion_product_card.dart';

class SectionDetailScreen extends ConsumerStatefulWidget {
  final String title;
  final String? subtitle;
  final List<dynamic> products;
  final String? backgroundImageUrl;
  final Color? backgroundColor;
  final CartItem Function(dynamic)? createCartItemCallback;

  const SectionDetailScreen({
    Key? key,
    required this.title,
    this.subtitle,
    required this.products,
    this.backgroundImageUrl,
    this.backgroundColor,
    this.createCartItemCallback,
  }) : super(key: key);

  @override
  ConsumerState<SectionDetailScreen> createState() => _SectionDetailScreenState();
}

class _SectionDetailScreenState extends ConsumerState<SectionDetailScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _filteredProducts = [];
  bool _isSearching = false;
  bool _isLoading = false;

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

  void _filterProducts(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = widget.products;
      } else {
        _filteredProducts = widget.products
            .where((product) => 
                product.name.toLowerCase().contains(query.toLowerCase()) ||
                (product.description?.toLowerCase() ?? "").contains(query.toLowerCase()) ||
                (product.brand?.toLowerCase() ?? "").contains(query.toLowerCase()))
            .toList();
      }
    });
  }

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
                      Navigator.of(context).pop();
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
                              // Navigate to cart screen
                              Navigator.of(context).pushNamed('/cart');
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
              )
            else
              // Product grid as a SliverGrid
              SliverPadding(
                padding: EdgeInsets.zero,
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isMobile ? 2 : (screenWidth > 768 && screenWidth <= 1024) ? 3 : 4,
                    crossAxisSpacing: 1.0,
                    mainAxisSpacing: 1.0,
                    childAspectRatio: isMobile ? 0.5 : ((screenWidth > 768 && screenWidth <= 1024) ? 0.55 : 0.6),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = _filteredProducts[index];
                      final wishlistState = ref.watch(wishlistProvider);
                      final isInWishlist = wishlistState.isInWishlist(product.id);
                      
                      return Container(
                        decoration: BoxDecoration(
                          border: Border(
                            right: BorderSide(color: Colors.grey.shade200, width: 1),
                            bottom: BorderSide(color: Colors.grey.shade200, width: 1),
                          ),
                        ),
                        child: FashionProductCard(
                          name: product.name,
                          price: product.price,
                          imageUrl: product.images.isNotEmpty ? product.images[0] : '',
                          discount: product.discount ?? 0,
                          isNew: product.isNew,
                          isWishlisted: isInWishlist,
                          colors: product.color,
                          onTap: () {
                            context.push('/product/${product.id}');
                          },
                          onFavorite: () {
                            final wishlistNotifier = ref.read(wishlistProvider.notifier);
                            
                            if (isInWishlist) {
                              wishlistNotifier.removeFromWishlist(product.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Removed from wishlist')),
                              );
                            } else {
                              final cartItem = widget.createCartItemCallback != null 
                                  ? widget.createCartItemCallback!(product) 
                                  : ProductGrid.createDefaultCartItem(product);
                              wishlistNotifier.addToWishlist(cartItem);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Added to wishlist')),
                              );
                            }
                          },
                          onAddToCart: () {
                            final cartNotifier = ref.read(cartProviderNotifier.notifier);
                            final cartItem = widget.createCartItemCallback != null 
                                ? widget.createCartItemCallback!(product) 
                                : ProductGrid.createDefaultCartItem(product);
                            cartNotifier.addToCart(cartItem);
                            
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Added to cart')),
                            );
                          },
                        ),
                      );
                    },
                    childCount: _filteredProducts.length,
                  ),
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
