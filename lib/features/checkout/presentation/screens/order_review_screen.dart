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
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';

class OrderReviewScreen extends ConsumerStatefulWidget {
  static const routeName = '/order-review';

  const OrderReviewScreen({super.key});

  @override
  ConsumerState<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends ConsumerState<OrderReviewScreen> {
  bool _isPlacingOrder = false;
  bool _isLoadingAddress = true;
  Map<String, dynamic>? _defaultAddress;
  List<Map<String, dynamic>> _shippingAddresses = [];
  String? _selectedAddressId;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cartNotifier = ref.read(cartProviderNotifier.notifier);
      final checkoutNotifier = ref.read(checkoutProviderNotifier.notifier);
      checkoutNotifier.calculateTax(cartNotifier.cartTotal);

      try {
        final addresses = await ref.read(orderServiceProvider).getShippingAddresses();
        if (mounted) {
          setState(() {
            _shippingAddresses = addresses;
            _defaultAddress = addresses.isEmpty ? null : addresses.first;
            _selectedAddressId = _defaultAddress?['id']?.toString();
            _isLoadingAddress = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _isLoadingAddress = false);
      }
    });
  }

  Widget _buildDeliveryAddressPicker() {
    if (_isLoadingAddress) {
      return const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator());
    }
    if (_shippingAddresses.isEmpty) {
      return Text('No saved delivery address. Add one in Profile → Addresses.', style: TextStyle(color: AppDesignSystem.error, fontSize: 12));
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: PopupMenuButton<String>(
        tooltip: 'Choose delivery address',
        onSelected: (id) {
          final selected = _shippingAddresses.firstWhere((address) => address['id'].toString() == id);
          setState(() { _selectedAddressId = id; _defaultAddress = selected; });
        },
        itemBuilder: (context) => _shippingAddresses.map((address) {
          final id = address['id'].toString();
          final label = '${address['full_name']} · ${address['city']}, ${address['state']}';
          return PopupMenuItem<String>(
            value: id,
            child: Row(children: [
              if (id == _selectedAddressId) Icon(Icons.check, color: Theme.of(context).primaryColor, size: 18) else const SizedBox(width: 18),
              const SizedBox(width: 8),
              Flexible(child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis)),
            ]),
          );
        }).toList(),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.location_on_outlined, size: 16, color: Theme.of(context).primaryColor),
          const SizedBox(width: 4),
          Text('Change address', style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.w600)),
          const SizedBox(width: 4),
          const Icon(Icons.keyboard_arrow_down, size: 18),
        ]),
      ),
    );
  }
  Future<void> _placeOrder() async {
    if (_defaultAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a default delivery address in Profile → Addresses before placing an order.')),
      );
      return;
    }

    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final cartNotifier = ref.read(cartProviderNotifier.notifier);
      final checkoutState = ref.read(checkoutProviderNotifier);
      final orderNotifier = ref.read(orderProvider.notifier);

      if (cartNotifier.cartItems.isEmpty) {
        throw Exception('Your cart is empty');
      }

      final orderItems = cartNotifier.cartItems.map((item) => {
        'product': item.productId,
        'name': item.name,
        'qty': item.quantity,
        'price': item.price,
        'image': item.imageUrl,
      }).toList();

      final order = await orderNotifier.createOrder(
        orderItems: orderItems,
        paymentMethod: 'direct',
        shippingAddressId: _selectedAddressId,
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
                style: TextStyle(color: AppDesignSystem.onPrimary),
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
              style: TextStyle(color: AppDesignSystem.onPrimary),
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
    final addressText = '${_defaultAddress?['city'] ?? ''} ${_defaultAddress?['state'] ?? ''}'.toLowerCase();
    final deliveryZone = addressText.contains('addis') ? 'addis' : 'regional';
    final deliveryFee = _defaultAddress == null || subtotal >= 5000
        ? 0.0
        : deliveryZone == 'addis' ? 150.0 : 250.0;
    final total = subtotal + tax + deliveryFee;

    // Determine source currency from first cart item, or use USD
    final sourceCurrency =
        cartItems.isNotEmpty ? cartItems.first.currency : 'USD';

    if (cartItems.isEmpty) {
      return Scaffold(
        appBar: const CustomAppBar(title: 'Review Your Order'),
        body: const Center(child: Text('Your cart is empty.')),
      );
    }

    if (WebLayout.isDesktopWeb(context)) {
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
            'Review & Confirm Order',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppDesignSystem.heading, fontSize: 18),
          ),
          actions: const [],
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              WebLayout.constrain(
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDesignSystem.getResponsivePadding(context).left, vertical: 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Column: Items and Payment Summary
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Breadcrumbs
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => Navigator.of(context).pop(),
                                  child: Text('Payment', style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary)),
                                ),
                                Text(' / ', style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary)),
                                Text(
                                  'Review & Confirm',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppDesignSystem.heading),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Items Card
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppDesignSystem.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppDesignSystem.border,
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Order Items (${cartItems.length})',
                                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                      ),
                                      Text(
                                        'Your selected pieces',
                                        style: TextStyle(color: AppDesignSystem.onSurfaceSecondary, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 24),
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: cartItems.length,
                                    separatorBuilder: (_, __) => const Divider(height: 20),
                                    itemBuilder: (context, index) {
                                      final item = cartItems[index];
                                      return Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: item.imageUrl.isNotEmpty
                                                ? Image.network(
                                                    normalizeImageUrlForDisplay(item.imageUrl),
                                                    width: 72,
                                                    height: 72,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) => Container(
                                                      width: 72,
                                                      height: 72,
                                                      color: AppDesignSystem.surfaceVariant,
                                                      child: const Icon(Icons.image, size: 28),
                                                    ),
                                                  )
                                                : Container(
                                                    width: 72,
                                                    height: 72,
                                                    color: AppDesignSystem.surfaceVariant,
                                                    child: const Icon(Icons.image, size: 28),
                                                  ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.name,
                                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 6),
                                                Row(
                                                  children: [
                                                    Text(
                                                      'Qty: ${item.quantity}',
                                                      style: TextStyle(color: AppDesignSystem.onSurfaceSecondary, fontSize: 13),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Text(
                                                      '•',
                                                      style: TextStyle(color: AppDesignSystem.border),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    PriceDisplay(
                                                      item.price,
                                                      sourceCurrency: item.currency,
                                                      style: TextStyle(color: AppDesignSystem.onSurfaceSecondary, fontSize: 13),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          PriceDisplay(
                                            item.quantity * item.price,
                                            sourceCurrency: item.currency,
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Payment Method Selected
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.onPrimary,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppDesignSystem.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppDesignSystem.border,
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      checkoutState.paymentMethod == 'card'
                                          ? Icons.credit_card
                                          : checkoutState.paymentMethod == 'direct'
                                              ? Icons.handshake_outlined
                                              : Icons.help_outline,
                                      color: Theme.of(context).primaryColor,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Payment Method', style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary)),
                                        const SizedBox(height: 2),
                                        Text(
                                          checkoutState.paymentMethod == 'card'
                                              ? 'Credit / Debit Card'
                                              : checkoutState.paymentMethod == 'direct'
                                                  ? 'Arrange with seller'
                                                  : 'Unavailable payment method',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                        ),
                                      ],
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => Navigator.of(context).pop(),
                                    child: const Text('Change'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 32),

                      // Right Column: Sticky Summary & CTA
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.all(24),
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
                              Text('Payment Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 6),
                              Text(
                                _isLoadingAddress
                                    ? 'Loading your saved delivery address…'
                                    : _defaultAddress == null
                                        ? 'No saved delivery address. Add a default address in Profile → Addresses.'
                                        : 'Delivering to ${_defaultAddress?['city']}, ${_defaultAddress?['state']}',
                                style: TextStyle(color: AppDesignSystem.onSurfaceSecondary, fontSize: 12),
                              ),
                              _buildDeliveryAddressPicker(),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Subtotal', style: TextStyle(color: AppDesignSystem.onSurfaceSecondary)),
                                  PriceDisplay(subtotal, sourceCurrency: sourceCurrency),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Estimated Shipping', style: TextStyle(color: AppDesignSystem.onSurfaceSecondary)),
                                  deliveryFee == 0
                                      ? Text('FREE', style: TextStyle(fontWeight: FontWeight.bold, color: AppDesignSystem.success))
                                      : PriceDisplay(deliveryFee, sourceCurrency: sourceCurrency),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Estimated Tax', style: TextStyle(color: AppDesignSystem.onSurfaceSecondary)),
                                  PriceDisplay(tax, sourceCurrency: sourceCurrency),
                                ],
                              ),
                              const Divider(height: 32),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Order Total', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                                  PriceDisplay(
                                    total,
                                    sourceCurrency: sourceCurrency,
                                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: Theme.of(context).primaryColor),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 28),
                              SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _isPlacingOrder || _isLoadingAddress || _defaultAddress == null ? null : _placeOrder,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Theme.of(context).primaryColor,
                                    foregroundColor: AppDesignSystem.onPrimary,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  child: _isPlacingOrder
                                      ? CircularProgressIndicator(color: AppDesignSystem.onPrimary)
                                      : Consumer(
                                          builder: (context, ref, child) {
                                            final converter = ref.watch(currencyConverterProvider);
                                            final convertedTotal = converter.convert(total, 'USD');
                                            final formattedPrice = converter.formatPrice(convertedTotal);
                                            return Text(
                                              'Place Order • $formattedPrice',
                                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                            );
                                          },
                                        ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.lock_outline, size: 16, color: AppDesignSystem.onSurfaceSecondary),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Encrypted order placement',
                                    style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary),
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
              const WebFooter(),
            ],
          ),
        ),
      );
    }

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
                          Text(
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
                                                    color: AppDesignSystem.onSurfaceSecondary,
                                                  ),
                                                ),
                                                PriceDisplay(
                                                  item.price,
                                                  sourceCurrency: item.currency,
                                                  style: TextStyle(
                                                    color: AppDesignSystem.onSurfaceSecondary,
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

                          // Payment Method
                          Text(
                            'Payment Method',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isLoadingAddress
                                ? 'Loading your saved delivery address…'
                                : _defaultAddress == null
                                    ? 'No default delivery address. Add one in Profile → Addresses before ordering.'
                                    : 'Delivering to ${_defaultAddress?['city']}, ${_defaultAddress?['state']}',
                            style: TextStyle(color: AppDesignSystem.onSurfaceSecondary, fontSize: 12),
                          ),
                          _buildDeliveryAddressPicker(),
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  Icon(
                                    checkoutState.paymentMethod == 'card'
                                        ? Icons.credit_card
                                        : checkoutState.paymentMethod == 'direct'
                                            ? Icons.handshake_outlined
                                            : Icons.help_outline,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    checkoutState.paymentMethod == 'card'
                                        ? 'Credit/Debit Card'
                                        : checkoutState.paymentMethod == 'direct'
                                            ? 'Arrange with seller'
                                            : 'Unavailable payment method',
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
                          Text(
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
                                          color: AppDesignSystem.onSurfaceSecondary,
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
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Delivery',
                                        style: TextStyle(color: AppDesignSystem.onSurfaceSecondary),
                                      ),
                                      deliveryFee == 0
                                          ? const Text('FREE')
                                          : PriceDisplay(deliveryFee, sourceCurrency: sourceCurrency),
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
                                          color: AppDesignSystem.onSurfaceSecondary,
                                        ),
                                      ),
                                      PriceDisplay(
                                        tax,
                                        sourceCurrency: sourceCurrency,
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 16),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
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
                      color: AppDesignSystem.onPrimary,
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
                        onPressed: _isPlacingOrder || _isLoadingAddress || _defaultAddress == null ? null : _placeOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                        ),
                        child:
                            _isPlacingOrder
                                ? CircularProgressIndicator(
                                  color: AppDesignSystem.onPrimary,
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
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: AppDesignSystem.onPrimary,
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
