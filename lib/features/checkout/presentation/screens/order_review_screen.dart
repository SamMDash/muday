import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:zemen/features/orders/presentation/providers/order_provider.dart';
import 'package:zemen/features/checkout/presentation/screens/order_success_screen.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/shared/providers/currency_provider.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/core/design/app_design_system.dart';

class OrderReviewScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-review';

  const OrderReviewScreen({super.key});

  @override
  ConsumerState<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends ConsumerState<OrderReviewScreen> {
  bool _isPlacingOrder = false;

  @override
  void initState() {
    super.initState();

    // Calculate tax and shipping
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cartNotifier = ref.read(cartProviderNotifier.notifier);
      final checkoutNotifier = ref.read(checkoutProviderNotifier.notifier);

      final subtotal = cartNotifier.cartTotal;
      checkoutNotifier.calculateTax(subtotal);
      checkoutNotifier.calculateShipping(subtotal);
    });
  }

  Future<void> _placeOrder() async {
    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final cartNotifier = ref.read(cartProviderNotifier.notifier);
      final checkoutState = ref.read(checkoutProviderNotifier);
      final orderNotifier = ref.read(orderProvider.notifier);

      // Verify we have required information
      if (checkoutState.shippingAddress == null) {
        throw Exception('Shipping address is required');
      }

      if (checkoutState.paymentMethod == null) {
        throw Exception('Payment method is required');
      }

      if (cartNotifier.cartItems.isEmpty) {
        throw Exception('Your cart is empty');
      }

      // Prepare order items
      final orderItems =
          cartNotifier.cartItems
              .map(
                (item) => {
                  'product': item.productId,
                  'name': item.name,
                  'qty': item.quantity,
                  'price': item.price,
                  'image': item.imageUrl,
                },
              )
              .toList();

      // Place the order
      final order = await orderNotifier.createOrder(
        orderItems: orderItems,
        shippingAddress: checkoutState.shippingAddress!,
        paymentMethod: checkoutState.paymentMethod!,
        taxPrice: checkoutState.taxPrice,
        shippingPrice: checkoutState.shippingPrice,
        totalPrice:
            cartNotifier.cartTotal +
            checkoutState.taxPrice +
            checkoutState.shippingPrice,
      );

      // Handle success
      if (order != null) {
        // Clear cart
        cartNotifier.clearCart();

        // Reset checkout data
        ref.read(checkoutProviderNotifier.notifier).resetCheckout();

        // Navigate to success page
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            OrderSuccessScreen.routeName,
            (route) => false,
            arguments: order.id,
          );
        }
      } else {
        // Show error
        if (mounted) {
          final errorText =
              ref.read(orderProvider).error ??
              'Failed to place order. Please try again.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                errorText,
                style: const TextStyle(color: Colors.white),
              ),
              backgroundColor: AppDesignSystem.error,
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${error.toString()}',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppDesignSystem.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPlacingOrder = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkoutState = ref.watch(checkoutProviderNotifier);
    final cartNotifier = ref.watch(cartProviderNotifier.notifier);
    final cartItems = cartNotifier.cartItems;

    final subtotal = cartNotifier.cartTotal;
    final tax = checkoutState.taxPrice;
    final shipping = checkoutState.shippingPrice;
    final total = subtotal + tax + shipping;

    // Determine source currency from first cart item, or use USD
    final sourceCurrency =
        cartItems.isNotEmpty ? cartItems.first.currency : 'USD';

    return Scaffold(
      appBar: const CustomAppBar(title: 'Review Your Order'),
      body:
          cartItems.isEmpty
              ? const Center(child: Text('Your cart is empty.'))
              : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Order Items
                          const Text(
                            'Items',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: cartItems.length,
                            itemBuilder: (context, index) {
                              final item = cartItems[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Row(
                                    children: [
                                      // Product image
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child:
                                            item.imageUrl.isNotEmpty
                                                ? Image.network(
                                                  normalizeImageUrlForDisplay(
                                                    item.imageUrl,
                                                  ),
                                                  width: 60,
                                                  height: 60,
                                                  fit: BoxFit.cover,
                                                  errorBuilder:
                                                      (_, _, _) => const Icon(
                                                        Icons.image,
                                                        size: 60,
                                                      ),
                                                )
                                                : const Icon(
                                                  Icons.image,
                                                  size: 60,
                                                ),
                                      ),
                                      const SizedBox(width: 12),
                                      // Product details
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Text(
                                                  '${item.quantity} × ',
                                                  style: TextStyle(
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                                PriceDisplay(
                                                  item.price,
                                                  sourceCurrency: item.currency,
                                                  style: TextStyle(
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Item total
                                      PriceDisplay(
                                        item.quantity * item.price,
                                        sourceCurrency: item.currency,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          const Divider(height: 32),

                          // Shipping Address
                          const Text(
                            'Shipping Address',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${checkoutState.shippingAddress!['address']}',
                                  ),
                                  Text(
                                    '${checkoutState.shippingAddress!['city']}, '
                                    '${checkoutState.shippingAddress!['state']} '
                                    '${checkoutState.shippingAddress!['postalCode']}',
                                  ),
                                  Text(
                                    '${checkoutState.shippingAddress!['country']}',
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Payment Method
                          const Text(
                            'Payment Method',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  Icon(
                                    checkoutState.paymentMethod == 'card'
                                        ? Icons.credit_card
                                        : checkoutState.paymentMethod ==
                                            'paypal'
                                        ? Icons.paypal
                                        : checkoutState.paymentMethod ==
                                            'apple_pay'
                                        ? Icons.apple
                                        : checkoutState.paymentMethod ==
                                            'google_pay'
                                        ? Icons.g_mobiledata
                                        : Icons.money,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    checkoutState.paymentMethod == 'card'
                                        ? 'Credit/Debit Card'
                                        : checkoutState.paymentMethod ==
                                            'paypal'
                                        ? 'PayPal'
                                        : checkoutState.paymentMethod ==
                                            'apple_pay'
                                        ? 'Apple Pay'
                                        : checkoutState.paymentMethod ==
                                            'google_pay'
                                        ? 'Google Pay'
                                        : 'Cash on Delivery',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 32),

                          // Order Summary
                          const Text(
                            'Order Summary',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Subtotal',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      PriceDisplay(
                                        subtotal,
                                        sourceCurrency: sourceCurrency,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Tax',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      PriceDisplay(
                                        tax,
                                        sourceCurrency: sourceCurrency,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Shipping',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      shipping == 0
                                          ? const Text(
                                            'Free',
                                            style: TextStyle(
                                              color: AppDesignSystem.secondary,
                                            ),
                                          )
                                          : PriceDisplay(
                                            shipping,
                                            sourceCurrency: sourceCurrency,
                                          ),
                                    ],
                                  ),
                                  const Divider(height: 16),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Total',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      PriceDisplay(
                                        total,
                                        sourceCurrency: sourceCurrency,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary
                                              .withValues(alpha: 0.1),
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Place Order Button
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
                        onPressed: _isPlacingOrder ? null : _placeOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                        ),
                        child:
                            _isPlacingOrder
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : Consumer(
                                  builder: (context, ref, child) {
                                    final converter = ref.watch(
                                      currencyConverterProvider,
                                    );
                                    final convertedTotal = converter.convert(
                                      total,
                                      'USD',
                                    );
                                    final formattedPrice = converter
                                        .formatPrice(convertedTotal);
                                    return Text(
                                      'Place Order - $formattedPrice',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                      ),
                                    );
                                  },
                                ),
                      ),
                    ),
                  ),
                ],
              ),
    );
  }
}
