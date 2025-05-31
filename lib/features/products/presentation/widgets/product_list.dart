import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/presentation/providers/product_provider.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart';

class ProductListScreen extends ConsumerWidget {
  final String title;
  final String productType;

  const ProductListScreen({
    super.key,
    required this.title,
    required this.productType,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productState = ref.watch(productProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.teal,
        centerTitle: true,
      ),
      body: productState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : productState.error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, color: Colors.red, size: 50),
                      const SizedBox(height: 10),
                      Text('Error: ${productState.error}',
                          style: TextStyle(fontSize: 16)),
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
                          Text('No products available',
                              style: TextStyle(fontSize: 16)),
                        ],
                      ),
                    )
                  : MasonryGridView.count(
                      padding: const EdgeInsets.all(8),
                      crossAxisCount: MediaQuery.of(context).size.width > 1400 ? 5 : MediaQuery.of(context).size.width > 1200 ? 4 : MediaQuery.of(context).size.width > 800 ? 3 : MediaQuery.of(context).size.width > 600 ? 2 : 1,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      itemCount: productState.products.length,
                      itemBuilder: (context, index) {
                        final product = productState.products[index];
                        return ProductCard(
                          id: product.id,
                          name: product.name,
                          description: product.description,
                          price: product.price,
                          imageUrl: product.images.isNotEmpty ? product.images[0] : '',                          category: product.category,
                          color: product.colors,
                          images: product.images,
                          brand: product.brand,
                          countInStock: product.countInStock,
                          numReviews: product.numReviews,
                          rating: product.rating,
                          material: product.material,
                          onPress: () {
                            // Navigate to product details
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProductDetailScreen(
                                  productId: product.id,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
    );
  }
}