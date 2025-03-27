import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/auth_provider.dart';
import 'package:zemen/providers/order_history_provider.dart';
import 'package:zemen/providers/wishlist_provider.dart';
import 'package:zemen/widgets/list_display.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final orderHistory = ref.watch(orderHistoryProvider);
    final wishlist = ref.watch(wishlistProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () {
              ref.read(authProvider.notifier).logout();
              context.go('/login');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Info Section
            Text(
              'Hello, ${authState.user?.name ?? 'User'}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Email: ${authState.user?.email ?? 'Not available'}'),
            const SizedBox(height: 16),

            // Order History Section
            const Text(
              'Order History',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ListDisplay(
              items: orderHistory.orders,
              emptyMessage: 'No orders found.',
              itemBuilder: (context, order) => ListTile(
                title: Text('Order #${order.id}'),
                subtitle: Text('Total: ${order.total} - Date: ${order.date}'),
              ),
            ),
            const SizedBox(height: 16),

            // Wishlist Section
            const Text(
              'Wishlist',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ListDisplay(
              items: wishlist.items,
              emptyMessage: 'Your wishlist is empty.',
              itemBuilder: (context, item) => ListTile(
                title: Text(item.name),
                subtitle: Text('Price: ${item.price}'),
              ),
            ),
            const SizedBox(height: 16),

            // Profile Actions
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    context.push('/edit-profile');
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit Profile'),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    context.push('/settings');
                  },
                  icon: const Icon(Icons.settings),
                  label: const Text('Settings'),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.read(authProvider.notifier).logout();
                    context.go('/login');
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text('Logout', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}