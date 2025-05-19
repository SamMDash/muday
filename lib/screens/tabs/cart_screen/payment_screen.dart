import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/providers/cart_provider.dart';
import 'package:zemen/providers/order_provider.dart';
import 'package:zemen/screens/tabs/tabs_screen.dart';
import 'package:zemen/screens/orders/order_details_screen.dart';
import 'package:zemen/services/analytics/analytics_service.dart';
import 'package:zemen/constants/app_constants.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final double amount;

  const PaymentScreen({super.key, required this.amount});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  bool _isProcessing = false;
  String _selectedPaymentMethod = '';
  String? _errorMessage;

  final List<Map<String, dynamic>> _paymentMethods = [
    {'name': 'Credit Card', 'icon': Icons.credit_card, 'description': 'Pay with debit or credit card'},
    {'name': 'PayPal', 'icon': Icons.paypal, 'description': 'Fast and secure payment with PayPal'},
    {'name': 'Apple Pay', 'icon': Icons.apple, 'description': 'Quick payment with Apple Pay'},
    {'name': 'Google Pay', 'icon': Icons.g_mobiledata, 'description': 'Easy checkout with Google Pay'},
  ];

  Future<void> _processPayment() async {
    if (_selectedPaymentMethod.isEmpty) {
      setState(() {
        _errorMessage = 'Please select a payment method';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      // Simulate payment processing
      await Future.delayed(const Duration(seconds: 2));

      // Get cart items
      final cartState = ref.read(cartProviderNotifier);
      final cartItems = cartState.items;
      
      if (cartItems.isEmpty) {
        throw Exception('Your cart is empty. Please add products to continue.');
      }

      // Convert CartItems to OrderItems for the API
      final orderItems = cartItems.map((item) => {
        'name': item.name,
        'qty': item.quantity,
        'price': item.price,
        'image': item.imageUrl,
        'product': item.productId, // Required by the server
      }).toList();

      // Create shipping address as Map (using default values for now)
      // In a real app, you'd get this from the user's saved addresses
      final shippingAddressMap = {
        'address': '123 Main St',
        'city': 'Anytown',
        'postalCode': '12345',
        'country': 'USA',
      };

      // Calculate prices 
      final taxPrice = widget.amount * AppConstants.taxRate; // Use constant for tax rate
      final shippingPrice = AppConstants.shippingCost; // Use constant for shipping
      final totalPrice = widget.amount;

      // Place the order using the OrderNotifier
      final orderResult = await ref
          .read(orderProvider.notifier)
          .createOrder(
            orderItems: orderItems,
            shippingAddress: shippingAddressMap,
            paymentMethod: _selectedPaymentMethod,
            taxPrice: taxPrice,
            shippingPrice: shippingPrice,
            totalPrice: totalPrice,
          );

      // Clear the cart after successful order
      if (orderResult != null) {
        ref.read(cartProviderNotifier.notifier).clearCart();
        
        // Log purchase for analytics
        try {
          final analyticsService = await AnalyticsService.getInstance();
          await analyticsService.logPurchase(
            orderId: orderResult.id,
            value: totalPrice,
            currency: 'USD',
            itemCount: orderItems.length,
            shipping: shippingPrice,
            tax: taxPrice,
          );
        } catch (e) {
          // Silent fail for analytics
          debugPrint('Analytics error: $e');
        }
      }
      
      // Show success page
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });

        // Check if we got a valid order
        if (orderResult != null) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => PaymentSuccessPage(
                  amount: widget.amount,
                  paymentMethod: _selectedPaymentMethod,
                  orderId: orderResult.id,
                ),
              ),
            );
          }
        } else {
          throw Exception('Failed to create order');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = e.toString();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'DISMISS',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    }
  }

  void _cancelPayment() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(
                      Icons.shopping_cart_checkout,
                      size: 32,
                      color: theme.primaryColor,
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Order Total'),
                        const SizedBox(height: 4),
                        Text(
                          '\$${widget.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: theme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            if (_errorMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),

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
                        color: isSelected
                            ? theme.primaryColor
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedPaymentMethod = method['name'];
                          _errorMessage = null;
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
                              color: isSelected
                                  ? theme.primaryColor
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    method['name'],
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  if (method['description'] != null)
                                    Text(
                                      method['description'],
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: theme.primaryColor,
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
                          backgroundColor: theme.primaryColor,
                        ),
                        child: _isProcessing
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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

// PaymentSuccessPage class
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
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Payment Successful'),
          automaticallyImplyLeading: false, // Remove back button
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Success icon animation
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.green.withAlpha((0.1 * 255).toInt()),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: Colors.green,
                    size: 80,
                  ),
                ),
                const SizedBox(height: 32),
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
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Order ID: ',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SelectableText(
                        orderId.substring(0, orderId.length > 8 ? 8 : orderId.length).toUpperCase(),
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  'What would you like to do next?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('View Order Details'),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OrderDetailsScreen(orderId: orderId),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.home),
                    label: const Text('Back to Home'),
                    onPressed: () {
                      // Clear all routes and go back to the first tab (home)
                      Navigator.popUntil(context, (route) => route.isFirst);
                      TabsScreen.navigateToTab(context, 0);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
