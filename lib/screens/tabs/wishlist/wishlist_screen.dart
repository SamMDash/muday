import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/wishlist_provider.dart';
import 'package:zemen/constants/theme.dart';
import 'package:zemen/widgets/product_card.dart';

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlistState = ref.watch(wishlistProvider);
    final isDarkMode = ref.watch(themeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wishlist'),
      ),
      body: wishlistState.items.isEmpty
          ? Center(
              child: Text(
                'Your wishlist is empty.',
                style: TextStyle(
                  fontSize: 18,
                  color: isDarkMode ? darkTextColor : textColor,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: wishlistState.items.length,
              itemBuilder: (context, index) {
                final item = wishlistState.items[index];
                return ProductCard(
                  id: item.id,
                  name: item.name,
                  description: item.description,
                  price: item.price,
                  imageUrl: item.imageUrl,
                  category: item.category,
                  color: item.color,
                  images: item.images,
                  brand: item.brand,
                  countInStock: item.countInStock,
                  numReviews: item.numReviews,
                  rating: item.rating,
                  material: item.material,
                  onPress: () {
                    // Navigate to product details
                  },
                  onRemove: () {
                    ref.read(wishlistProvider.notifier).removeFromWishlist(item.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Removed from wishlist')),
                    );
                  },
                );
              },
            ),
    );
  }
}