import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';  // Added cart provider import
import 'package:zemen/features/auth/presentation/widgets/auth_gate.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart'; // Added import for product detail screen
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart'; // Import TabsScreen for navigation

class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});

  @override
  ConsumerState<WishlistScreen> createState() => WishlistScreenState();
}

class WishlistScreenState extends ConsumerState<WishlistScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(wishlistProvider.notifier).fetchWishlist();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Wrap the entire wishlist screen content with AuthGate
    return AuthGate(
      message: 'Please login or create an account to view your wishlist',
      child: _buildWishlistScreen(),
    );
  }

  Widget _buildWishlistScreen() {
    final wishlistState = ref.watch(wishlistProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Wishlist'),
      ),
      body: wishlistState.isLoading
          ? Center(child: CircularProgressIndicator())
          : wishlistState.error != null
              ? Center(child: Text('Error: ${wishlistState.error}'))
              : wishlistState.items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.favorite_border,
                            size: 80,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Your wishlist is empty',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Save items you like for later',
                            style: TextStyle(
                              color: Colors.grey[500],
                            ),
                          ),
                          SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () {
                              // Navigate to products or home screen
                              TabsScreen.navigateToTab(context, 0); // Use TabsScreen.navigateToTab
                            },
                            child: Text('Continue Shopping'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: wishlistState.items.length,
                      itemBuilder: (context, index) {
                        final item = wishlistState.items[index];
                        return Card(
                          margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                          child: InkWell( // Wrap with InkWell to make the entire card clickable
                            onTap: () {
                              // Navigate to product detail screen
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ProductDetailScreen(
                                    productId: item.productId,
                                  ),
                                ),
                              );
                            },
                            child: ListTile(
                              contentPadding: EdgeInsets.all(16),
                              leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        item.imageUrl,
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) =>
                                            Container(
                                              width: 60,
                                              height: 60,
                                              color: Colors.grey[200],
                                              child: Icon(Icons.image_not_supported, color: Colors.grey[400]),
                                            ),
                                      ),
                                    ),
                              title: Text(
                                item.name,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(height: 4),
                                  Text('\$${item.price.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      )),
                                  SizedBox(height: 8),
                                  Row(
                                    children: [
                                      OutlinedButton.icon(
                                        icon: Icon(Icons.shopping_cart),
                                        label: Text('Add to Cart'),
                                        onPressed: () {
                                          // Add to cart functionality
                                          ref.read(cartProviderNotifier.notifier).addToCart(item);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Added to cart')),
                                          );
                                        },
                                      ),
                                      SizedBox(width: 8),
                                      IconButton(
                                        icon: Icon(Icons.delete_outline, color: Colors.red),
                                        onPressed: () {
                                          ref.read(wishlistProvider.notifier).removeFromWishlist(item.id);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Removed from wishlist')),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}