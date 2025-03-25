import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/cart_provider.dart';

class CartScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Cart'),
      ),
      body: cartState.isLoading
          ? Center(child: CircularProgressIndicator())
          : cartState.error != null
              ? Center(child: Text('Error: ${cartState.error}'))
              : ListView.builder(
                  itemCount: cartState.items.length,
                  itemBuilder: (context, index) {
                    final item = cartState.items[index];
                    return ListTile(
                      title: Text(item.name),
                      subtitle: Text('Quantity: ${item.quantity}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Total: \\$${(item.price * item.quantity).toStringAsFixed(2)}'),
                          IconButton(
                            icon: Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              final cartNotifier = ref.read(cartProvider.notifier);
                              cartNotifier.removeFromCart(item.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Removed from cart')),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}