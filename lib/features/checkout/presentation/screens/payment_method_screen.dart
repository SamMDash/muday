import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:zemen/features/checkout/presentation/screens/order_review_screen.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/core/constants/app_constants.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/core/services/payment/telebirr_service.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';

class PaymentMethodScreen extends ConsumerStatefulWidget {
  static const routeName = '/payment-method';

  final double? amount;
  final bool directCheckout;

  const PaymentMethodScreen({
    super.key,
    this.amount,
    this.directCheckout = false,
  });

  @override
  ConsumerState<PaymentMethodScreen> createState() =>
      _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends ConsumerState<PaymentMethodScreen> {
  String? _selectedMethod;
  bool _isLoading = false;
  String? _errorMessage;

  final List<Map<String, dynamic>> _paymentMethods = [
    {
      'id': 'telebirr',
      'name': 'Telebirr',
      'icon': Icons.phone_android,
      'description': 'Pay using Telebirr mobile money',
    },
    {
      'id': 'card',
      'name': 'Credit/Debit Card',
      'icon': Icons.credit_card,
      'description': 'Pay using your credit or debit card',
    },
    {
      'id': 'paypal',
      'name': 'PayPal',
      'icon': Icons.paypal,
      'description': 'Pay using your PayPal account',
    },
    {
      'id': 'apple_pay',
      'name': 'Apple Pay',
      'icon': Icons.apple,
      'description': 'Pay using Apple Pay',
    },
    {
      'id': 'google_pay',
      'name': 'Google Pay',
      'icon': Icons.g_mobiledata,
      'description': 'Pay using Google Pay',
    },
    {
      'id': 'cash',
      'name': 'Cash on Delivery',
      'icon': Icons.money,
      'description': 'Pay when you receive your order',
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final checkoutState = ref.read(checkoutProviderNotifier);
      setState(() {
        _selectedMethod = checkoutState.paymentMethod;
      });
    });
  }

  void _continueToReview() {
    if (_selectedMethod == null) {
      setState(() {
        _errorMessage = 'Please select a payment method';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    ref
        .read(checkoutProviderNotifier.notifier)
        .savePaymentMethod(_selectedMethod!);

    setState(() {
      _isLoading = false;
    });

    Navigator.of(context).pushNamed(OrderReviewScreen.routeName);
  }

  Future<bool> _showTelebirrConfirmationDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Telebirr Payment'),
        content: const Text(
          'Please complete the payment in the Telebirr app/page. Have you finished the payment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, Payment Completed'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _processPayment() async {
    if (_selectedMethod == null) {
      setState(() {
        _errorMessage = 'Please select a payment method';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final amount = widget.amount!;
      String? transactionId;

      if (_selectedMethod == 'telebirr') {
        final result = await TelebirrService.instance.processZemenPayment(
          orderId: 'ORD-${DateTime.now().millisecondsSinceEpoch}',
          amount: amount,
          subject: 'Zemen Order Payment',
        );

        if (result == TelebirrPayResult.success && mounted) {
          // Show confirmation dialog for Telebirr
          final confirmed = await _showTelebirrConfirmationDialog();
          if (!confirmed) {
            setState(() => _isLoading = false);
            return;
          }
          transactionId = 'TB-${DateTime.now().millisecondsSinceEpoch}';
        } else if (result == TelebirrPayResult.appNotInstalled && mounted) {
          throw Exception('Telebirr app is not installed on your device.');
        } else if (result == TelebirrPayResult.cancel && mounted) {
          throw Exception('Payment was cancelled.');
        } else {
          throw Exception('Failed to initiate Telebirr payment');
        }
      } else {
        await Future.delayed(const Duration(seconds: 2));
      }

      final cartState = ref.read(cartProviderNotifier);
      final cartItems = cartState.items;

      if (cartItems.isEmpty) {
        throw Exception('Your cart is empty. Please add products to continue.');
      }

      final orderItems =
          cartItems
              .map(
                (item) => {
                  'name': item.name,
                  'qty': item.quantity,
                  'price': item.price,
                  'image': item.imageUrl,
                  'product': item.productId,
                },
              )
              .toList();

      final taxPrice = amount * AppConstants.taxRate;
      final totalPrice = amount;

      final Map<String, dynamic>? paymentResult =
          transactionId != null ? {'id': transactionId} : null;

      final orderResult = await ref
          .read(orderProvider.notifier)
          .createOrder(
            orderItems: orderItems,
            paymentMethod: _selectedMethod!,
            taxPrice: taxPrice,
            totalPrice: totalPrice,
            paymentResult: paymentResult,
          );

      if (orderResult != null) {
        ref.read(cartProviderNotifier.notifier).clearCart();

        try {
          final analyticsService = await AnalyticsService.getInstance();
          await analyticsService.logPurchase(
            orderId: orderResult.id,
            value: totalPrice,
            currency: 'USD',
            itemCount: orderItems.length,
            tax: taxPrice,
          );
        } catch (e, stackTrace) {
          AppLogger.error('Analytics error', e, stackTrace);
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        if (orderResult != null) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder:
                    (context) => PaymentSuccessPage(
                      amount: totalPrice,
                      paymentMethod: _selectedMethod!,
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
          _isLoading = false;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const CustomAppBar(title: 'Payment Method'),
      body: Column(
        children: [
          if (_errorMessage != null)
            Container(
              margin: const EdgeInsets.all(16),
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

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _paymentMethods.length,
              itemBuilder: (context, index) {
                final method = _paymentMethods[index];
                final isSelected = method['id'] == _selectedMethod;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: isSelected ? 3 : 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color:
                          isSelected ? theme.primaryColor : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedMethod = method['id'];
                        _errorMessage = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Icon(
                            method['icon'] as IconData,
                            size: 28,
                            color: isSelected ? theme.primaryColor : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  method['name'],
                                  style: TextStyle(
                                    fontWeight:
                                        isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  method['description'],
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Icon(Icons.check_circle, color: theme.primaryColor),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed:
                    _selectedMethod == null
                        ? null
                        : (widget.directCheckout
                            ? _processPayment
                            : _continueToReview),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primaryColor,
                  disabledBackgroundColor: Colors.grey[300],
                ),
                child:
                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                          widget.directCheckout
                              ? 'Pay Now'
                              : 'Continue to Review',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
          automaticallyImplyLeading: false,
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.1),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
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
                        orderId
                            .substring(
                              0,
                              orderId.length > 8 ? 8 : orderId.length,
                            )
                            .toUpperCase(),
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  'What would you like to do next?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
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
                          builder:
                              (context) => OrderDetailsScreen(orderId: orderId),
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
