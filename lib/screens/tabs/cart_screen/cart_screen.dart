import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/cart_provider.dart';
import 'package:zemen/widgets/auth_gate.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  CartScreenState createState() => CartScreenState();
}

class CartScreenState extends ConsumerState<CartScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cartNotifier = ref.read(cartProvider.notifier);
      cartNotifier.fetchCart();
    });
  }

  double calculateSubtotal() {
    final cartState = ref.watch(cartProvider);
    return cartState.items.fold(0, (sum, item) => sum + (item.price * item.quantity));
  }

  double calculateTax(double subtotal) {
    return subtotal * 0.1; // Example: 10% tax
  }

  double calculateTotal(double subtotal, double tax) {
    return subtotal + tax;
  }

  @override
  Widget build(BuildContext context) {
    // Wrap the entire cart screen content with AuthGate
    return AuthGate(
      message: 'Please login or create an account to view your cart',
      child: _buildCartScreen(),
    );
  }

  Widget _buildCartScreen() {
    final cartState = ref.watch(cartProvider);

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
                                          ref.read(cartProvider.notifier).updateQuantity(item.id, item.quantity - 1);
                                        }
                                      },
                                    ),
                                    Text('Quantity: ${item.quantity}'),
                                    IconButton(
                                      icon: Icon(Icons.add_circle_outline),
                                      onPressed: () {
                                        ref.read(cartProvider.notifier).updateQuantity(item.id, item.quantity + 1);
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
                                        ref.read(cartProvider.notifier).removeFromCart(item.id);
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