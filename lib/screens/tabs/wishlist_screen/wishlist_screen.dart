import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/wishlist_provider.dart';
import 'package:zemen/providers/cart_provider.dart';
import 'package:zemen/constants/theme.dart';

class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({Key? key}) : super(key: key);

  @override
  _WishlistScreenState createState() => _WishlistScreenState();
}

class _WishlistScreenState extends ConsumerState<WishlistScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final wishlistNotifier = ref.read(wishlistProvider.notifier);
      wishlistNotifier.fetchWishlist();
    });
  }

  @override
  Widget build(BuildContext context) {
    final wishlistState = ref.watch(wishlistProvider);
    final isDarkMode = ref.watch(themeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wishlist'),
      ),
      body: wishlistState.isLoading
          ? Center(child: CircularProgressIndicator())
          : wishlistState.error != null
              ? Center(child: Text('Error: ${wishlistState.error}'))
              : wishlistState.items.isEmpty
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
                      padding: const EdgeInsets.all(8),
                      itemCount: wishlistState.items.length,
                      itemBuilder: (context, index) {
                        final item = wishlistState.items[index];
                        return Card(
                          margin: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                          child: ListTile(
                            leading: item.imageUrl.isNotEmpty
                                ? SizedBox(
                                    width: 60,
                                    height: 60,
                                    child: Image.network(
                                      item.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) {
                                        return Icon(Icons.image_not_supported);
                                      },
                                    ),
                                  )
                                : Icon(Icons.image_not_supported),
                            title: Text(
                              item.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isDarkMode ? darkTextColor : textColor,
                              ),
                            ),
                            subtitle: Text(
                              '\$${item.price.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Move to cart button
                                IconButton(
                                  icon: Icon(Icons.shopping_cart_outlined),
                                  tooltip: 'Move to cart',
                                  onPressed: () {
                                    ref.read(wishlistProvider.notifier).moveToCart(item.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Moved to cart'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                                // Remove from wishlist button
                                IconButton(
                                  icon: Icon(Icons.delete_outline, color: Colors.red),
                                  tooltip: 'Remove from wishlist',
                                  onPressed: () {
                                    ref.read(wishlistProvider.notifier).removeFromWishlist(item.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Removed from wishlist'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            onTap: () {
                              // Navigate to product details if desired
                              // Navigator.push(...)
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}