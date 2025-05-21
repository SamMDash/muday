import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/products/presentation/widgets/product_card.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class ProductSection extends StatelessWidget {
  final String title;
  final String routePath;
  final List<dynamic> products;
  final bool isLoading;
  final String? error;
  final bool isHorizontalList;
  final int maxItems;
  final Function()? onRetry;
  final String heroTagPrefix;

  const ProductSection({
    super.key,
    required this.title,
    required this.routePath,
    required this.products,
    this.isLoading = false,
    this.error,
    this.isHorizontalList = false,
    this.maxItems = 8,
    this.onRetry,
    required this.heroTagPrefix,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => context.push(routePath),
                child: Row(
                  children: [
                    Text('See All', style: TextStyle(
                      color: theme.colorScheme.primary,
                    )),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 16, color: theme.colorScheme.primary),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        if (isLoading) 
          SizedBox(
            height: isHorizontalList ? 320 : 300,
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (error != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text('Error loading products', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(error ?? 'Unknown error'),
                  const SizedBox(height: 16),
                  if (onRetry != null)
                    ElevatedButton(
                      onPressed: onRetry,
                      child: const Text('Retry'),
                    ),
                ],
              ),
            ),
          )
        else if (products.isEmpty)
          SizedBox(
            height: 200,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox, color: Colors.grey[400], size: 48),
                  const SizedBox(height: 16),
                  const Text('No products available'),
                  const SizedBox(height: 8),
                  Text(
                    'Check back later for updates',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          )
        else if (isHorizontalList)
          SizedBox(
            height: 320,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: products.length > maxItems ? maxItems : products.length,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemBuilder: (context, index) {
                final product = products[index];
                return Container(
                  width: 180,
                  margin: const EdgeInsets.only(right: 16),
                  child: ProductCard(
                    id: product.id,
                    name: product.name,
                    description: product.description,
                    price: product.price,
                    imageUrl: product is Product ? 
                      (product.images.isNotEmpty ? product.images[0] : '') : 
                      product.imageUrl,
                    category: product.category,
                    color: product.color,
                    images: product is Product ? product.images : [product.imageUrl],
                    brand: product.brand,
                    countInStock: product.countInStock,
                    rating: product.rating,
                    numReviews: product.numReviews,
                    material: product.material,
                    discount: product.discount,
                    heroTag: '${heroTagPrefix}_${product.id}',
                    onPress: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductDetailScreen(
                            productId: product.id,
                            heroTag: '${heroTagPrefix}_${product.id}',
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MasonryGridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 768 ? 4 : 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length > maxItems ? maxItems : products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return ProductCard(
                  id: product.id,
                  name: product.name,
                  description: product.description,
                  price: product.price,
                  imageUrl: product is Product ? 
                    (product.images.isNotEmpty ? product.images[0] : '') : 
                    product.imageUrl,
                  category: product.category,
                  color: product.color,
                  images: product is Product ? product.images : [product.imageUrl],
                  brand: product.brand,
                  countInStock: product.countInStock,
                  rating: product.rating,
                  numReviews: product.numReviews,
                  material: product.material,
                  discount: product.discount,
                  heroTag: '${heroTagPrefix}_${product.id}',
                  onPress: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProductDetailScreen(
                          productId: product.id,
                          heroTag: '${heroTagPrefix}_${product.id}',
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}