import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zemen/screens/orders/order_details_screen.dart';
import 'package:zemen/widgets/app_bar_widget.dart';
import 'package:lottie/lottie.dart';

class OrderProvider with ChangeNotifier {
  String? error;

  Future<Order?> getOrderDetails(String orderId) async {
    try {
      // Mock implementation - replace with actual API call
      await Future.delayed(const Duration(seconds: 1));
      return Order(id: orderId);
    } catch (e) {
      error = e.toString();
      return null;
    }
  }
}

class Order {
  final String id;
  
  Order({required this.id});
}

class OrderSuccessScreen extends StatefulWidget {
  static const routeName = '/order-success';

  const OrderSuccessScreen({super.key});

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen> {
  bool _isLoading = true;
  String _orderId = '';
  String? _orderNumber;
  String? _errorMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // Get the order ID from route arguments
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is String) {
      _orderId = args;
      _loadOrderDetails();
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Order information not available.';
      });
    }
  }

  Future<void> _loadOrderDetails() async {
    try {
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);
      
      final order = await orderProvider.getOrderDetails(_orderId);
      
      if (order != null) {
        setState(() {
          _orderNumber = order.id;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = orderProvider.error ?? 'Failed to load order details.';
        });
      }
    } catch (error) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'An error occurred: $error';
      });
    }
  }

  void _viewOrderDetails() {
    Navigator.of(context).pushReplacementNamed(
      OrderDetailsScreen.routeName,
      arguments: _orderId,
    );
  }

  void _continueShopping() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Prevent back button from going back to checkout
      onPopInvokedWithResult: (didPop, dynamic result) {
        if (didPop) {
          return;
        }
        _continueShopping();
      },
      child: Scaffold(
        appBar: const CustomAppBar(
          title: 'Order Confirmation',
          showBackButton: false,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? _buildErrorView()
                : _buildSuccessView(),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LottieBuilder.network(
              'https://assets10.lottiefiles.com/packages/lf20_xlkxtmul.json',
              width: 200,
              height: 200,
              repeat: false,
              onLoaded: (composition) {
                // Optional: Add animation loaded callback
              },
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 120,
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Thank you for your order!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Your order #${_orderNumber?.substring(0, 8).toUpperCase()} has been placed successfully.',
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'You will receive an email confirmation shortly.',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _viewOrderDetails,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                ),
                child: const Text(
                  'View Order Details',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: _continueShopping,
                child: const Text(
                  'Continue Shopping',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 80,
            ),
            const SizedBox(height: 24),
            const Text(
              'Something went wrong',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Failed to load order information.',
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _continueShopping,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                ),
                child: const Text(
                  'Return to Home',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}