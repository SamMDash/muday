import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:zemen/features/checkout/presentation/screens/order_review_screen.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/orders/presentation/providers/payment_provider.dart';
import 'package:zemen/features/orders/presentation/screens/order_details_screen.dart';
import 'package:zemen/features/shell/presentation/screens/tabs_screen.dart';
import 'package:zemen/core/services/analytics/analytics_service.dart';
import 'package:zemen/core/constants/app_constants.dart';
import 'package:zemen/core/utils/app_logger.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/core/config/payment_config.dart';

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

  bool get _supportsStripeForCurrentCart {
    final items = ref.read(cartProviderNotifier).items;
    if (items.isEmpty) return false;
    final currencies = items.map((item) => item.currency.toUpperCase()).toSet();
    return currencies.length == 1 &&
        const {'USD', 'EUR', 'GBP', 'CAD'}.contains(currencies.first);
  }

  List<Map<String, dynamic>> get _paymentMethods => [
    if (PaymentConfig.canOfferCardPayments && _supportsStripeForCurrentCart)
      {
        'id': 'card',
        'name': 'Credit / Debit Card',
        'icon': Icons.credit_card,
        'description': 'Secure online card payment powered by Stripe',
      },
    {
      'id': 'direct',
      'name': 'Arrange with seller',
      'icon': Icons.handshake_outlined,
      'description': 'Place your order, then agree on payment directly with the seller.',
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final checkoutState = ref.read(checkoutProviderNotifier);
      setState(() {
        final availableMethods = _paymentMethods.map((method) => method['id']).toSet();
    _selectedMethod = availableMethods.contains(checkoutState.paymentMethod)
        ? checkoutState.paymentMethod
        : 'direct';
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
      final cartState = ref.read(cartProviderNotifier);
      final cartItems = cartState.items;
      final amount = widget.amount ??
          cartItems.fold<double>(
            0,
            (total, item) => total + (item.price * item.quantity),
          );
      if (amount <= 0) {
        throw Exception('The order total is unavailable. Return to checkout and try again.');
      }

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

      // Persist the order before starting any future online payment. This
      // ensures the Stripe PaymentIntent is bound to a real order ID.
      final isDirectArrangement = _selectedMethod == 'direct';
      if (!isDirectArrangement && _selectedMethod != 'card') {
        throw UnsupportedError('This payment method is not available.');
      }

      final orderResult = await ref
          .read(orderProvider.notifier)
          .createOrder(
            orderItems: orderItems,
            paymentMethod: _selectedMethod!,
            taxPrice: taxPrice,
            totalPrice: totalPrice,
            currency: cartItems.first.currency,
            paymentResult: isDirectArrangement
                ? {
                    'method': 'direct',
                    'status': 'not_collected',
                    'message': 'Buyer and seller arrange payment directly.',
                  }
                : null,
          );

      if (orderResult == null) {
        throw Exception('Failed to create order.');
      }

      if (_selectedMethod == 'card') {
        final paymentService = ref.read(paymentServiceProvider);
        await paymentService.processCardPayment(
          totalPrice,
          orderId: orderResult.id,
        );
      }

      if (orderResult != null) {
        ref.read(cartProviderNotifier.notifier).clearCart();

        try {
          final analyticsService = await AnalyticsService.getInstance();
          if (_selectedMethod == 'card') {
            await analyticsService.logPurchase(
              orderId: orderResult.id,
              value: totalPrice,
              currency: cartItems.first.currency,
              itemCount: orderItems.length,
              tax: taxPrice,
            );
          } else {
            // An order placed for direct seller settlement is not a completed
            // purchase and must not be reported as revenue.
            await analyticsService.logEvent(
              'order_placed',
              parameters: {
                'order_id': orderResult.id,
                'payment_method': 'direct',
                'item_count': orderItems.length,
              },
            );
          }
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
                      currency: cartItems.first.currency,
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
            backgroundColor: AppDesignSystem.error,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'DISMISS',
              textColor: AppDesignSystem.onPrimary,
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
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppDesignSystem.background,
        appBar: AppBar(
          backgroundColor: AppDesignSystem.surface,
          elevation: 1,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppDesignSystem.heading),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Select Payment Method',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppDesignSystem.heading, fontSize: 18),
          ),
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              WebLayout.constrain(
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Breadcrumbs
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.of(context).pop(),
                                child: Text('Checkout', style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary)),
                              ),
                              Text(' / ', style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary)),
                              Text(
                                'Payment Method',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppDesignSystem.heading),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          if (_errorMessage != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 20),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.errorContainer,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppDesignSystem.error),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.error_outline, color: AppDesignSystem.error),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(_errorMessage!, style: TextStyle(color: AppDesignSystem.error)),
                                  ),
                                ],
                              ),
                            ),

                          Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppDesignSystem.border),
                              boxShadow: [
                                BoxShadow(
                                  color: AppDesignSystem.border,
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Choose How to Pay',
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Choose one of the payment methods currently available for this checkout.',
                                  style: TextStyle(color: AppDesignSystem.onSurfaceSecondary, fontSize: 13),
                                ),
                                const SizedBox(height: 24),
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _paymentMethods.length,
                                  itemBuilder: (context, index) {
                                    final method = _paymentMethods[index];
                                    final isSelected = method['id'] == _selectedMethod;

                                    return Card(
                                      color: AppDesignSystem.surface,
                                      margin: const EdgeInsets.only(bottom: 14),
                                      elevation: isSelected ? 3 : 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: BorderSide(
                                          color: isSelected ? theme.primaryColor : AppDesignSystem.onSurfaceSecondary,
                                          width: isSelected ? 2 : 1,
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
                                          padding: const EdgeInsets.all(18.0),
                                          child: Row(
                                            children: [
                                              Icon(
                                                method['icon'] as IconData,
                                                size: 30,
                                                color: isSelected ? theme.primaryColor : AppDesignSystem.onSurfaceSecondary,
                                              ),
                                              const SizedBox(width: 18),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      method['name'],
                                                      style: TextStyle(
                                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                                        fontSize: 15,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      method['description'],
                                                      style: TextStyle(color: AppDesignSystem.onSurfaceSecondary, fontSize: 13),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (isSelected)
                                                Icon(Icons.check_circle, color: theme.primaryColor, size: 24)
                                              else
                                                Icon(Icons.radio_button_unchecked, color: AppDesignSystem.border, size: 24),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 24),
                                SizedBox(
                                  height: 52,
                                  child: ElevatedButton(
                                    onPressed: _selectedMethod == null
                                        ? null
                                        : (widget.directCheckout ? _processPayment : _continueToReview),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: theme.primaryColor,
                                      disabledBackgroundColor: AppDesignSystem.border,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    child: _isLoading
                                        ? CircularProgressIndicator(color: AppDesignSystem.onPrimary)
                                        : Text(
                                            widget.directCheckout ? 'Place Order' : 'Continue to Review Order',
                                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppDesignSystem.onPrimary),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const WebFooter(),
            ],
          ),
        ),
      );
    }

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
                color: AppDesignSystem.errorContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppDesignSystem.error),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: AppDesignSystem.error),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: AppDesignSystem.error),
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
                  color: AppDesignSystem.surface,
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
                                    color: AppDesignSystem.onSurfaceSecondary,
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
              color: AppDesignSystem.surface,
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.onSurfaceSecondary.withValues(alpha: 0.3),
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
                  disabledBackgroundColor: AppDesignSystem.border,
                ),
                child:
                    _isLoading
                        ? CircularProgressIndicator(color: AppDesignSystem.onPrimary)
                        : Text(
                          widget.directCheckout
                              ? 'Place Order'
                              : 'Continue to Review',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppDesignSystem.onPrimary,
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
  final String currency;

  const PaymentSuccessPage({
    super.key,
    required this.amount,
    required this.paymentMethod,
    required this.orderId,
    this.currency = 'USD',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(paymentMethod == 'direct' ? 'Order placed' : 'Payment confirmed'),
          automaticallyImplyLeading: false,
          backgroundColor: AppDesignSystem.surface,
          foregroundColor: AppDesignSystem.heading,
          elevation: 0,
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
                  child: Icon(
                    Icons.check_circle_outline,
                    color: AppDesignSystem.success,
                    size: 80,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  paymentMethod == 'direct' ? 'Your order is placed' : 'Payment confirmed',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Text(
                  paymentMethod == 'direct'
                      ? 'Your order has been submitted. Arrange payment directly with the seller.'
                      : 'Your card payment of ${currency.toUpperCase()} ${amount.toStringAsFixed(2)} has been confirmed.',
                  style: TextStyle(fontSize: 16, color: AppDesignSystem.onSurfaceSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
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
                        style: TextStyle(color: AppDesignSystem.onSurfaceSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                Text(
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
