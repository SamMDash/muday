import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math' as math; // Added this import for math.min
import 'package:zemen/services/authentication/core/auth_service.dart';
import 'package:zemen/providers/order_provider.dart';
import 'package:zemen/providers/wishlist_provider.dart';
import 'package:zemen/providers/recently_viewed_provider.dart'; // Added import for recently viewed products
import 'package:zemen/widgets/list_display.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/widgets/auth_gate.dart';
import 'package:zemen/screens/shared/product_detail_screen.dart';
import 'package:intl/intl.dart';
import 'package:zemen/screens/order/order_detail_screen.dart';
import 'package:zemen/widgets/product_card.dart'; // Added for product cards

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Wrap the entire profile screen with AuthGate for consistent auth handling
    return AuthGate(
      message: 'Sign in to view your profile, track orders, and access your wishlist',
      child: _buildProfileScreen(context, ref),
    );
  }

  Widget _buildProfileScreen(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    final orderState = ref.watch(orderProvider);
    final wishlist = ref.watch(wishlistProvider);
    final recentlyViewedState = ref.watch(recentlyViewedProvider);
    final theme = Theme.of(context);
    
    final userName = authState.user?.name ?? 'User';
    final userEmail = authState.user?.email ?? 'Not available';
    
    // Only fetch orders if the user is authenticated
    if (authState.isAuthenticated && orderState.orders.isEmpty && !orderState.isLoading && orderState.error == null) {
      // Use Future.microtask to avoid calling setState during build
      Future.microtask(() => ref.read(orderProvider.notifier).fetchOrders());
    }
    
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar with Profile Info
          SliverAppBar(
            expandedHeight: 200.0,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [theme.primaryColor, theme.primaryColorLight],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 16),
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.white,
                        child: Text(
                          userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: theme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Add personalized greeting based on time of day
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '${_getGreeting()}, ',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: Colors.white70,
                              ),
                            ),
                            TextSpan(
                              text: userName,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        userEmail,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Logout',
                onPressed: () {
                  ref.read(authServiceProvider.notifier).logout();
                  context.go('/login');
                },
              ),
            ],
          ),
          
          // Content
          SliverPadding(
            padding: const EdgeInsets.all(16.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Profile Actions
                _buildActionCard(
                  context: context,
                  title: 'Account',
                  actions: [
                    _buildActionTile(
                      icon: Icons.edit,
                      title: 'Edit Profile',
                      onTap: () => context.push('/edit-profile'),
                    ),
                    _buildActionTile(
                      icon: Icons.settings,
                      title: 'Settings',
                      onTap: () => context.push('/settings'),
                    ),
                    // Show admin dashboard option only for admin users
                    if (authState.user?.isAdmin == true)
                      _buildActionTile(
                        icon: Icons.admin_panel_settings,
                        title: 'Admin Dashboard',
                        onTap: () => context.push('/admin/dashboard'),
                      ),
                    _buildActionTile(
                      icon: Icons.logout,
                      title: 'Logout',
                      onTap: () {
                        ref.read(authServiceProvider.notifier).logout();
                        context.go('/login');
                      },
                      color: Colors.red,
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Recently Viewed Products
                if (recentlyViewedState.products.isNotEmpty) ...[
                  _buildRecentlyViewedProducts(context, ref, recentlyViewedState, theme),
                  const SizedBox(height: 16),
                ],
                
                // Order History Card - Updated to use orderProvider
                _buildSection(
                  context: context,
                  title: 'Order History',
                  content: orderState.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : orderState.error != null 
                      ? Column(
                          children: [
                            Text('Error: ${orderState.error}', style: TextStyle(color: Colors.red)),
                            ElevatedButton(
                              onPressed: () => ref.read(orderProvider.notifier).fetchOrders(),
                              child: Text('Retry'),
                            ),
                          ],
                        )
                      : orderState.orders.isEmpty
                        ? const Center(child: Text('No orders found.', style: TextStyle(fontStyle: FontStyle.italic)))
                        : SizedBox(
                            // Set a fixed height to ensure scrollability
                            height: math.min(300, orderState.orders.length * 80.0),
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: orderState.orders.length,
                              itemBuilder: (context, index) {
                                final order = orderState.orders[index];
                                final formattedDate = DateFormat('MMM dd, yyyy').format(order.createdAt);
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: _getStatusColor(order.status),
                                      child: Icon(Icons.shopping_bag, color: Colors.white),
                                    ),
                                    title: Text(
                                      'Order #${order.id.substring(0, 6)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text('Total: \$${order.totalPrice.toStringAsFixed(2)} • Date: $formattedDate'),
                                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                    onTap: () {
                                      // Navigate to order details
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => OrderDetailScreen(
                                            orderId: order.id,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
                ),
                
                const SizedBox(height: 16),
                
                // Wishlist Card
                _buildSection(
                  context: context,
                  title: 'Wishlist',
                  content: SizedBox(
                    // Set a fixed height to ensure scrollability
                    height: wishlist.items.isEmpty ? 50 : math.min(300, wishlist.items.length * 80.0),
                    child: ListDisplay(
                      items: wishlist.items,
                      emptyMessage: 'Your wishlist is empty.',
                      scrollable: true, // Enable scrolling
                      itemBuilder: (context, item) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.red,
                            child: Icon(Icons.favorite, color: Colors.white),
                          ),
                          title: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('Price: ${item.price}'),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () {
                            // Navigate to product details
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProductDetailScreen(
                                  productId: item.productId,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to get greeting based on time of day
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    } else if (hour < 17) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }
  
  // Widget for Recently Viewed Products section
  Widget _buildRecentlyViewedProducts(BuildContext context, WidgetRef ref, RecentlyViewedState state, ThemeData theme) {
    return _buildSection(
      context: context,
      title: 'Recently Viewed',
      content: SizedBox(
        height: 220, // Fixed height for horizontal scrolling
        child: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.products.isEmpty
            ? const Center(child: Text('No recently viewed products.'))
            : ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: state.products.length,
                itemBuilder: (context, index) {
                  final product = state.products[index];
                  return SizedBox(
                    width: 160,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: ProductCard(
                        id: product.id,
                        name: product.name,
                        description: product.description,
                        price: product.price,
                        imageUrl: product.images.isNotEmpty ? product.images[0] : '',
                        category: product.category,
                        color: product.color,
                        images: product.images,
                        brand: product.brand,
                        countInStock: product.countInStock,
                        rating: product.rating,
                        numReviews: product.numReviews,
                        material: product.material,
                        discount: product.discount,
                        onPress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProductDetailScreen(
                                productId: product.id,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
      ),
      actionText: 'Clear All',
      onAction: state.products.isNotEmpty
        ? () => ref.read(recentlyViewedProvider.notifier).clearRecentlyViewed()
        : null,
    );
  }
  
  // Helper method to get color based on order status
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return Colors.green;
      case 'shipped':
        return Colors.blue;
      case 'processing':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
  
  Widget _buildSection({
    required BuildContext context,
    required String title,
    required Widget content,
    String? actionText,
    VoidCallback? onAction,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (actionText != null && onAction != null)
                  TextButton(
                    onPressed: onAction,
                    child: Text(actionText),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            content,
          ],
        ),
      ),
    );
  }
  
  Widget _buildActionCard({
    required BuildContext context,
    required String title,
    required List<Widget> actions,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...actions,
          ],
        ),
      ),
    );
  }
  
  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color != null ? color.withAlpha(26) : Colors.blue.withAlpha(26),
        child: Icon(icon, color: color ?? Colors.blue),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}