import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/home/presentation/widgets/buttons/load_more_button.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:zemen/features/home/presentation/widgets/filters/quick_filters.dart';
import 'package:zemen/features/shared/widgets/product_grid.dart';
import 'package:zemen/features/sections/presentation/utils/section_navigator.dart';

/// Displays the "Shop the Latest" section on the home screen with filters and products
///
/// Uses the reusable ProductGrid component to render the actual product grid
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
  ShopTheLatestSectionState createState() => ShopTheLatestSectionState();
}

class ShopTheLatestSectionState extends ConsumerState<ShopTheLatestSection> {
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
  }  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 0.0 : 24.0, // Remove padding on mobile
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
              ),              TextButton(
                onPressed: () {
                  final productState = ref.read(productProvider);
                  SectionNavigator.navigateToSection(
                    context,
                    title: "Shop the Latest",
                    products: productState.products,
                    createCartItemCallback: _createCartItem,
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
          // Enhanced Filter Navigation
        Padding(
          padding: EdgeInsets.symmetric(
            // Keep horizontal padding consistent with headers - no padding on mobile
            horizontal: isMobile ? 0.0 : 24.0,
          ),
          child: QuickFilters(
            filters: widget.quickFilters,
            onFilterSelected: widget.onFilterSelected,
            usePills: true,
            backgroundColor: Colors.grey.shade50,
            useElevation: false,
          ),
        ),
        
        const SizedBox(height: 16.0),        // Use reusable ProductGrid component - let it handle all grid-related logic
        ProductGrid(
          products: productState.products,
          isLoading: productState.isLoading,
          createCartItemCallback: _createCartItem,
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