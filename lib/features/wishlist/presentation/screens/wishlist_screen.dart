import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/features/home/presentation/widgets/product_grid.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';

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
    return _buildWishlistScreen();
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
                              TabsScreen.navigateToTab(context, 0);
                            },
                            child: Text('Continue Shopping'),
                          ),
                        ],
                      ),
                    )                  : SingleChildScrollView(
                      padding: EdgeInsets.all(16),
                      child: ProductGrid(
                        products: wishlistState.items,
                        isLoading: false,
                        createCartItemCallback: (item) => item as CartItem,
                        physics: NeverScrollableScrollPhysics(),
                        heroTagPrefix: 'wishlist',
                      ),
                    ),
    );
  }
}