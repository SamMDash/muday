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
              ? Center(child: Text('Error: ${wishlistState.error}'))              : wishlistState.items.isEmpty
                  ? Container(
                      color: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.favorite_border,
                              size: 80,
                              color: Colors.black,
                            ),
                            SizedBox(height: 24),
                            Text(
                              'Your wishlist is empty',
                              style: TextStyle(
                                fontSize: 24,
                                color: Colors.black,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Save items you like for later',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),                            SizedBox(height: 32),
                            SizedBox(
                              width: 200,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: () {
                                  TabsScreen.navigateToTab(context, 0);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(25),
                                  ),
                                ),
                                child: Text(
                                  'Start shopping',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ): SingleChildScrollView(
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