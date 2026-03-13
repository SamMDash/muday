import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';
import '../../../../core/utilities/performance_utility.dart';

class ProductListScreen extends ConsumerWidget {
  final String title;
  final String productType;

  const ProductListScreen({
    super.key,
    required this.title,
    required this.productType,
  });

  /// Calculate optimal column count based on screen size
  int _getOptimalColumnCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width > 1400) return 5;
    if (width > 1200) return 4;
    if (width > 800) return 3;
    if (width > 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productState = ref.watch(productProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.teal,
        centerTitle: true,
      ),
      body:
          productState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : productState.error != null
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error, color: Colors.red, size: 50),
                    const SizedBox(height: 10),
                    Text(
                      'Error: ${productState.error}',
                      style: TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              )
              : productState.products.isEmpty
              ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off, size: 50, color: Colors.grey),
                    SizedBox(height: 10),
                    Text(
                      'No products available',
                      style: TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              )
              : MasonryGridView.count(
                padding: const EdgeInsets.all(8),
                crossAxisCount: _getOptimalColumnCount(context),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                itemCount: productState.products.length,
                cacheExtent: PerformanceUtility.getOptimalCacheExtent(context),
                itemBuilder: (context, index) {
                  final product = productState.products[index];

                  // Use RepaintBoundary for better performance
                  return RepaintBoundary(
                    key: ValueKey('product_${product.id}'),
                    child: ProductCard(
                      id: product.id,
                      name: product.name,
                      description: product.description,
                      price: product.price,
                      imageUrl:
                          product.images.isNotEmpty ? product.images[0] : '',
                      category: product.category,
                        color: product.variantColors,
                      images: product.images,
                      brand: product.brand,
                      countInStock: product.countInStock,
                      numReviews: product.numReviews,
                      rating: product.rating,
                      manufacturer: product.manufacturer,
                      onPress: () {
                        // Navigate to product details
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) =>
                                    ProductDetailScreen(productId: product.id),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
    );
  }
}
