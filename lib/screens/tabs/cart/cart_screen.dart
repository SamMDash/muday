import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/cart_provider.dart';

class CartScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);

    double calculateSubtotal() {
      return cartState.items.fold(0, (sum, item) => sum + (item.price * item.quantity));
    }

    double calculateTax(double subtotal) {
      return subtotal * 0.1; // Example: 10% tax
    }

    double calculateTotal(double subtotal, double tax) {
      return subtotal + tax;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Cart'),
      ),
      body: cartState.isLoading
          ? Center(child: CircularProgressIndicator())
          : cartState.error != null
              ? Center(child: Text('Error: ${cartState.error}'))
              : cartState.items.isEmpty
                  ? Center(child: Text('Your cart is empty'))
                  : Column(
                      children: [
                        Expanded(
                          child: ListView.builder(
                            itemCount: cartState.items.length,
                            itemBuilder: (context, index) {
                              final item = cartState.items[index];
                              return ListTile(
                                title: Text(item.name),
                                subtitle: Row(
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.remove_circle_outline),
                                      onPressed: () {
                                        if (item.quantity > 1) {
                                          cartNotifier.updateQuantity(item.id, item.quantity - 1);
                                        }
                                      },
                                    ),
                                    Text('Quantity: ${item.quantity}'),
                                    IconButton(
                                      icon: Icon(Icons.add_circle_outline),
                                      onPressed: () {
                                        cartNotifier.updateQuantity(item.id, item.quantity + 1);
                                      },
                                    ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Total: \$${(item.price * item.quantity).toStringAsFixed(2)}'),
                                    IconButton(
                                      icon: Icon(Icons.delete, color: Colors.red),
                                      onPressed: () {
                                        cartNotifier.removeFromCart(item.id);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Removed from cart')),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.favorite_border),
                                      onPressed: () {
                                        cartNotifier.moveToWishlist(item.id);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Moved to wishlist')),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Subtotal: \$${calculateSubtotal().toStringAsFixed(2)}'),
                              Text('Tax: \$${calculateTax(calculateSubtotal()).toStringAsFixed(2)}'),
                              Text('Total: \$${calculateTotal(calculateSubtotal(), calculateTax(calculateSubtotal())).toStringAsFixed(2)}'),
                              SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () {
                                  // Navigate to checkout screen
                                },
                                child: Text('Proceed to Checkout'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
    );
  }
}