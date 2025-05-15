import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/cart_provider.dart';
import 'package:zemen/providers/order_provider.dart';
import 'package:zemen/screens/tabs/tabs_screen.dart';
import 'package:zemen/screens/orders/order_details_screen.dart'; // Updated import path

class PaymentScreen extends ConsumerStatefulWidget {
  final double amount;

  const PaymentScreen({super.key, required this.amount});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  bool _isProcessing = false;
  String _selectedPaymentMethod = '';

  final List<Map<String, dynamic>> _paymentMethods = [
    {'name': 'Credit Card', 'icon': Icons.credit_card},
    {'name': 'PayPal', 'icon': Icons.paypal},
    {'name': 'Apple Pay', 'icon': Icons.apple},
    {'name': 'Google Pay', 'icon': Icons.g_mobiledata},
  ];

  _processPayment() async {
    if (_selectedPaymentMethod.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a payment method')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // Simulate payment processing
      await Future.delayed(const Duration(seconds: 2));

      // Get cart items
      final cartState = ref.read(cartProviderNotifier);
      final cartItems = cartState.items;

      // Convert CartItems to OrderItems for the API
      final orderItems = cartItems.map((item) => {
        'id': item.id,
        'productId': item.productId,
        'name': item.name,
        'qty': item.quantity,
        'price': item.price,
        'image': item.imageUrl,
      }).toList();

      // Create shipping address as Map (using default values for now)
      final shippingAddressMap = {
        'address': '123 Main St',
        'city': 'Anytown',
        'postalCode': '12345',
        'country': 'USA',
      };

      // Calculate prices (these should match values from cart)
      final taxPrice = widget.amount * 0.1; // 10% tax
      final shippingPrice = 5.0; // Fixed shipping cost
      final totalPrice = widget.amount;

      // Place the order using the OrderNotifier
      final orderId = await ref
          .read(orderProvider.notifier)
          .placeOrder(
            orderItems: orderItems,
            shippingAddress: shippingAddressMap,
            paymentMethod: _selectedPaymentMethod,
            taxPrice: taxPrice,
            shippingPrice: shippingPrice,
            totalPrice: totalPrice,
          );

      // Clear the cart after successful order
      ref.read(cartProviderNotifier.notifier).clearCart();

      // Log analytics event - use string instead of boolean for success
      // Analytics.logEvent('payment_completed', {'success': '1', 'method': _selectedPaymentMethod});
      
      // Show success page
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });

        // Fetch orders to refresh the list
        await ref.read(orderProvider.notifier).fetchOrders();

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => PaymentSuccessPage(
                    amount: widget.amount,
                    paymentMethod: _selectedPaymentMethod,
                    // Use the server-generated order ID or fallback to a timestamp if null
                    orderId: orderId?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                  ),
            ),
          );
        }
      }
    } catch (e) {
      // Log analytics event - use string instead of boolean for failure
      // Analytics.logEvent('payment_failed', {'success': '0', 'error': e.toString()});
      
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Payment failed: $e')));
      }
    }
  }

  void _cancelPayment() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total Amount: \$${widget.amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Select Payment Method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),

            // Payment method selection
            Expanded(
              child: ListView.builder(
                itemCount: _paymentMethods.length,
                itemBuilder: (context, index) {
                  final method = _paymentMethods[index];
                  final isSelected = method['name'] == _selectedPaymentMethod;

                  return Card(
                    elevation: isSelected ? 4 : 1,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color:
                            isSelected
                                ? Theme.of(context).primaryColor
                                : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedPaymentMethod = method['name'];
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Icon(
                              method['icon'],
                              size: 32,
                              color:
                                  isSelected
                                      ? Theme.of(context).primaryColor
                                      : null,
                            ),
                            const SizedBox(width: 16),
                            Text(
                              method['name'],
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight:
                                    isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                              ),
                            ),
                            const Spacer(),
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: Theme.of(context).primaryColor,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Action buttons
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isProcessing ? null : _cancelPayment,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isProcessing ? null : _processPayment,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child:
                            _isProcessing
                                ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                                : const Text('Pay Now'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Add PaymentSuccessPage class
class PaymentSuccessPage extends ConsumerWidget {
  final double amount;
  final String paymentMethod;
  final String orderId;

  const PaymentSuccessPage({
    super.key,
    required this.amount,
    required this.paymentMethod,
    required this.orderId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Successful'),
        automaticallyImplyLeading: false, // Remove back button
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Colors.green,
              size: 100,
            ),
            const SizedBox(height: 24),
            const Text(
              'Payment Successful!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Your transaction of \$${amount.toStringAsFixed(2)} using $paymentMethod has been completed.',
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Order ID: $orderId',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.home),
                  label: const Text('Back to Home'),
                  onPressed: () {
                    // Clear all routes and go back to the first tab (home)
                    Navigator.popUntil(context, (route) => route.isFirst);
                    TabsScreen.navigateToTab(context, 0);
                  },
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('View Order'),
                  onPressed: () {
                    // Navigate to order details
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => OrderDetailsScreen(orderId: orderId),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
