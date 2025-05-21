import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';
import 'package:lottie/lottie.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';

class OrderSuccessScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-success';
  final String? orderId;

  const OrderSuccessScreen({super.key, this.orderId});

  @override
  ConsumerState<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends ConsumerState<OrderSuccessScreen> {
  bool _isLoading = true;
  String _orderId = '';
  String? _orderNumber;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    
    // Initialize with the provided orderId if available
    if (widget.orderId != null) {
      _orderId = widget.orderId!;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // If orderId wasn't provided as a parameter, check route arguments
    if (_orderId.isEmpty) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args != null && args is String) {
        _orderId = args;
      }
    }
    
    if (_orderId.isNotEmpty) {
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
      final orderNotifier = ref.read(orderProvider.notifier);
      
      final order = await orderNotifier.getOrderDetails(_orderId);
      
      if (order != null) {
        setState(() {
          _orderNumber = order.id;
          _isLoading = false;
        });
      } else {
        final errorMessage = ref.read(orderProvider).error;
        setState(() {
          _isLoading = false;
          _errorMessage = errorMessage ?? 'Failed to load order details.';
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
    
    // Navigate to the home tab (index 0)
    TabsScreen.navigateToTab(context, 0);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Prevent back button from going back to checkout
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _continueShopping();
        }
        return;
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
              'Your order #${_orderNumber?.substring(0, Math.min(8, _orderNumber?.length ?? 0)).toUpperCase()} has been placed successfully.',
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

// Add missing Math utility for min operation
class Math {
  static int min(int a, int b) => a < b ? a : b;
}