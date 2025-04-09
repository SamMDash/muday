import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/screens/tabs/home_screen/home_screen.dart';
import 'package:zemen/screens/tabs/wishlist_screen/wishlist_screen.dart';
import 'package:zemen/screens/tabs/cart_screen/cart_screen.dart';
import 'package:zemen/screens/tabs/history_screen/order_history_screen.dart'; // Updated import path
import 'package:zemen/screens/tabs/profile_screen/profile_screen.dart';
import 'package:zemen/providers/cart_provider.dart';
import 'package:zemen/providers/wishlist_provider.dart' as wishlist;
import 'package:zemen/constants/theme.dart' as theme_constants; // Alias to resolve themeProvider conflict

class TabsScreen extends ConsumerStatefulWidget {
  const TabsScreen({super.key});

  // Static method to navigate to a specific tab
  static void navigateToTab(BuildContext context, int tabIndex) {
    final tabsState = context.findAncestorStateOfType<_TabsScreenState>();
    if (tabsState != null) {
      tabsState._onItemTapped(tabIndex);
    }
  }

  @override
  ConsumerState<TabsScreen> createState() => _TabsScreenState();
}

class _TabsScreenState extends ConsumerState<TabsScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    HomeScreen(),
    const WishlistScreen(),
    CartScreen(),
    const OrderHistoryScreen(), // Now using the OrderHistoryScreen from orders directory
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Fetch cart data when TabsScreen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cartProviderNotifier.notifier).fetchCart();
      ref.read(wishlist.wishlistProvider.notifier).fetchWishlist();
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProviderNotifier);
    final wishlistState = ref.watch(wishlist.wishlistProvider);
    final totalCartItems = cartState.items.length;
    final totalWishlistItems = wishlistState.items.length;
    final isDarkMode = ref.watch(theme_constants.themeProvider);

    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: isDarkMode ? theme_constants.darkSecondaryTextColor : theme_constants.secondaryTextColor,
        backgroundColor: isDarkMode ? theme_constants.darkBackgroundColor : Colors.white,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.favorite),
                if (totalWishlistItems > 0)
                  Positioned(
                    right: -8,
                    top: -8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        totalWishlistItems.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            label: 'Wishlist',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_cart),
                if (totalCartItems > 0)
                  Positioned(
                    right: -8,
                    top: -8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        totalCartItems.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            label: 'Cart',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}