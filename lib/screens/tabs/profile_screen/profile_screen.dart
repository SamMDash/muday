import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math' as math; // Added this import for math.min
import 'package:zemen/services/authentication/core/auth_service.dart'; // Updated import
import 'package:zemen/providers/order_history_provider.dart';
import 'package:zemen/providers/wishlist_provider.dart';
import 'package:zemen/widgets/list_display.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/screens/auth/login_signup_screen.dart';
import 'package:zemen/screens/shared/product_detail_screen.dart'; // Import product detail screen

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);
    
    // If no user is logged in, show the login/signup screen
    if (authState.user == null) {
      return const LoginSignupScreen(
        message: 'Sign in to view your profile, track orders, and access your wishlist',
      );
    }
    
    final orderHistory = ref.watch(orderHistoryProvider);
    final wishlist = ref.watch(wishlistProvider);
    final theme = Theme.of(context);
    final userName = authState.user?.name ?? 'User';
    final userEmail = authState.user?.email ?? 'Not available';
    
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
                      Text(
                        userName,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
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
                
                // Order History Card
                _buildSection(
                  context: context,
                  title: 'Order History',
                  content: SizedBox(
                    // Set a fixed height to ensure scrollability
                    height: orderHistory.orders.isEmpty ? 50 : math.min(300, orderHistory.orders.length * 80.0),
                    child: ListDisplay(
                      items: orderHistory.orders,
                      emptyMessage: 'No orders found.',
                      scrollable: true, // Enable scrolling
                      itemBuilder: (context, order) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.amber,
                            child: Icon(Icons.shopping_bag, color: Colors.white),
                          ),
                          title: Text(
                            'Order #${order.id}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('Total: ${order.total} • Date: ${order.date}'),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () {
                            // Navigate to order details
                          },
                        ),
                      ),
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
  
  Widget _buildSection({
    required BuildContext context,
    required String title,
    required Widget content,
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