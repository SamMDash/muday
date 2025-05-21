import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/home/presentation/screens/widgets/fashion_product_card.dart';
import 'package:zemen/features/home/presentation/screens/widgets/load_more_button.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/home/presentation/screens/widgets/quick_filters.dart';
import 'package:go_router/go_router.dart';

class ShopTheLatestSection extends ConsumerStatefulWidget {
  final List<Map<String, dynamic>> quickFilters;
  final Function(int) onFilterSelected;
  final VoidCallback onLoadMore;
  final bool isLoadingMore;

  const ShopTheLatestSection({
    super.key,
    required this.quickFilters,
    required this.onFilterSelected,
    required this.onLoadMore,
    required this.isLoadingMore,
  });

  @override
  _ShopTheLatestSectionState createState() => _ShopTheLatestSectionState();
}

class _ShopTheLatestSectionState extends ConsumerState<ShopTheLatestSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
    });
  }

  // Helper method to create a CartItem
  CartItem _createCartItem(dynamic product) {
    return CartItem(
      id: product.id,
      productId: product.id,
      name: product.name,
      price: product.price,
      quantity: 1,
      imageUrl: product.images.isNotEmpty ? product.images[0] : '',
      description: product.description,
      category: product.category,
      color: product.color,
      images: product.images,
      brand: product.brand,
      countInStock: product.countInStock,
      numReviews: product.numReviews,
      rating: product.rating,
      material: product.material,
    );
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final wishlistState = ref.watch(wishlistProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth <= 768;
    final isTablet = screenWidth > 768 && screenWidth <= 1024;

    // Calculate the number of rows and columns dynamically
    final crossAxisCount = isMobile ? 2 : isTablet ? 3 : 4;
    final cardHeight = isMobile ? 320.0 : (isTablet ? 350.0 : 380.0);
    final availableHeight = screenHeight - 300; // Subtracting space for other UI elements

    // Adjust maxRows to ensure multiple rows are displayed if there are enough products
    final maxRows = (availableHeight / cardHeight).floor();
    final maxItems = maxRows > 1 ? maxRows * crossAxisCount : productState.products.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16.0 : 24.0,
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
                onPressed: () {},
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
        
        // Enhanced Filter Navigation
        QuickFilters(
          filters: widget.quickFilters,
          onFilterSelected: widget.onFilterSelected,
          usePills: true,
          backgroundColor: Colors.grey.shade50,
          useElevation: false,
        ),
        
        const SizedBox(height: 16.0),
        
        // Product Grid - Adjusted to limit items and prevent overflow
        productState.isLoading
            ? Center(child: CircularProgressIndicator())
            : Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16.0 : 24.0,
                ),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16.0,
                    mainAxisSpacing: 16.0,
                    childAspectRatio: isMobile ? 0.6 : (isTablet ? 0.65 : 0.7),
                  ),
                  itemCount: productState.products.length > maxItems
                      ? maxItems
                      : productState.products.length,
                  itemBuilder: (context, index) {
                    final product = productState.products[index];
                    final isInWishlist = wishlistState.isInWishlist(product.id);
                    
                    return FashionProductCard(
                      name: product.name,
                      price: product.price,
                      imageUrl: product.images.isNotEmpty ? product.images[0] : '',
                      discount: product.discount ?? 0,
                      isNew: product.isNew,
                      isWishlisted: isInWishlist,
                      colors: product.color,
                      onTap: () {
                        // Navigate to product detail page
                        context.push('/product/${product.id}');
                      },
                      onFavorite: () {
                        final wishlistNotifier = ref.read(wishlistProvider.notifier);
                        
                        if (isInWishlist) {
                          // Remove from wishlist
                          wishlistNotifier.removeFromWishlist(product.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Removed from wishlist')),
                          );
                        } else {
                          // Add to wishlist
                          wishlistNotifier.addToWishlist(_createCartItem(product));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Added to wishlist')),
                          );
                        }
                      },
                      onAddToCart: () {
                        // Add to cart
                        final cartNotifier = ref.read(cartProviderNotifier.notifier);
                        cartNotifier.addToCart(_createCartItem(product));
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Added to cart')),
                        );
                      },
                    );
                  },
                ),
              ),
              
        const SizedBox(height: 24.0),
        
        // Load More Button
        Center(
          child: LoadMoreButton(
            isLoading: widget.isLoadingMore,
            onPressed: widget.onLoadMore,
          ),
        ),
        
        const SizedBox(height: 16.0),
      ],
    );
  }
}