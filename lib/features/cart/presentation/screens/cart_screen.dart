import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/auth/presentation/widgets/auth_gate.dart';
import 'package:zemen/features/products/presentation/screens/product_detail_screen/product_detail_screen.dart'; // Import product detail screen
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart'; // Import TabsScreen for navigation
import 'package:zemen/features/checkout/presentation/screens/payment_method_screen.dart'; // Update to use payment method screen directly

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
      final cartNotifier = ref.read(cartProviderNotifier.notifier);
      cartNotifier.fetchCart();
    });
  }

  double calculateSubtotal() {
    final cartState = ref.watch(cartProviderNotifier);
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
    final cartState = ref.watch(cartProviderNotifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('Cart'),
      ),
      body: cartState.isLoading
          ? Center(child: CircularProgressIndicator())
          : cartState.error != null
              ? Center(child: Text('Error: ${cartState.error}'))
              : cartState.items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.shopping_cart_outlined,
                            size: 80,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Your cart is empty',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Add items to your cart to checkout',
                            style: TextStyle(
                              color: Colors.grey[500],
                            ),
                          ),
                          SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () {
                              // Navigate to products or home screen
                              TabsScreen.navigateToTab(context, 0);
                            },
                            child: Text('Continue Shopping'),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: ListView.builder(
                            itemCount: cartState.items.length,
                            itemBuilder: (context, index) {
                              final item = cartState.items[index];
                              return Card(
                                margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                                child: InkWell(
                                  // Make the card clickable to navigate to product detail
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ProductDetailScreen(
                                          productId: item.productId,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Row(
                                      children: [
                                        // Product image
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            item.imageUrl,
                                            width: 80,
                                            height: 80,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) =>
                                                Container(
                                                  width: 80,
                                                  height: 80,
                                                  color: Colors.grey[200],
                                                  child: Icon(Icons.image_not_supported, color: Colors.grey[400]),
                                                ),
                                          ),
                                        ),
                                        SizedBox(width: 16),
                                        // Product details
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.name,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              SizedBox(height: 4),
                                              Text(
                                                '\$${item.price.toStringAsFixed(2)}',
                                                style: TextStyle(
                                                  color: Theme.of(context).colorScheme.primary,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              SizedBox(height: 8),
                                              // Quantity controls
                                              Row(
                                                children: [
                                                  IconButton(
                                                    icon: Icon(Icons.remove_circle_outline),
                                                    onPressed: () {
                                                      if (item.quantity > 1) {
                                                        ref.read(cartProviderNotifier.notifier).updateQuantity(item.id, item.quantity - 1);
                                                      }
                                                    },
                                                    iconSize: 20,
                                                    padding: EdgeInsets.zero,
                                                    constraints: BoxConstraints(),
                                                  ),
                                                  Container(
                                                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      border: Border.all(color: Colors.grey.shade300),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      '${item.quantity}',
                                                      style: TextStyle(fontWeight: FontWeight.bold),
                                                    ),
                                                  ),
                                                  IconButton(
                                                    icon: Icon(Icons.add_circle_outline),
                                                    onPressed: () {
                                                      ref.read(cartProviderNotifier.notifier).updateQuantity(item.id, item.quantity + 1);
                                                    },
                                                    iconSize: 20,
                                                    padding: EdgeInsets.zero,
                                                    constraints: BoxConstraints(),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Total price and delete button
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'Total: \$${(item.price * item.quantity).toStringAsFixed(2)}',
                                              style: TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                            IconButton(
                                              icon: Icon(Icons.delete, color: Colors.red),
                                              onPressed: () {
                                                ref.read(cartProviderNotifier.notifier).removeFromCart(item.id);
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Removed from cart')),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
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
                                  // Navigate to payment screen with the total amount
                                  double subtotal = calculateSubtotal();
                                  double tax = calculateTax(subtotal);
                                  double total = calculateTotal(subtotal, tax);
                                  
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PaymentMethodScreen(
                                        amount: total,
                                        directCheckout: true,
                                      ),
                                    ),
                                  );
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