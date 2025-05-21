import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/shell/presentation/navigation/shell_navigation.dart';
import 'package:zemen/features/shell/presentation/providers/navigation_state_provider.dart';
import 'package:zemen/features/home/presentation/screens/home_screen.dart';
import 'package:zemen/features/wishlist/presentation/screens/wishlist_screen.dart';
import 'package:zemen/features/cart/presentation/screens/cart_screen.dart';
import 'package:zemen/features/orders/presentation/screens/order_history_screen.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/wishlist/presentation/providers/wishlist_provider.dart';

/// Main shell screen that contains the navigation and content screens
class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});

  /// Static method to navigate to a specific tab
  static void navigateToTab(BuildContext context, int tabIndex) {
    final ref = ProviderScope.containerOf(context);
    ref.read(navigationStateProvider.notifier).setSelectedTab(tabIndex);
  }

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  final List<Widget> _screens = [
    const HomeScreen(),
    const WishlistScreen(),
    const CartScreen(),
    const OrderHistoryScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Fetch cart and wishlist data when shell initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cartProviderNotifier.notifier).fetchCart();
      ref.read(wishlistProvider.notifier).fetchWishlist();
    });
  }

  @override
  Widget build(BuildContext context) {
    final navigationState = ref.watch(navigationStateProvider);
    final selectedIndex = navigationState.selectedTabIndex;

    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: const ShellNavigation(),
    );
  }
}