import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zemen/core/web/web_layout_utils.dart';
import 'package:zemen/features/shell/presentation/widgets/web_footer.dart';
import 'package:zemen/shared/utils/image_url_resolver.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';
import 'package:zemen/features/checkout/presentation/screens/payment_method_screen.dart';
import 'package:zemen/shared/widgets/app_bar_widget.dart';
import 'package:zemen/core/design/app_design_system.dart';

class CheckoutScreen extends ConsumerWidget {
  static const routeName = '/checkout';

  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartNotifier = ref.watch(cartProviderNotifier.notifier);
    final cartItems = cartNotifier.cartItems;
    final cartTotal = cartNotifier.cartTotal;
    final isDesktop = WebLayout.isDesktopWeb(context);

    if (cartItems.isEmpty) {
      return Scaffold(
        appBar: const CustomAppBar(title: 'Checkout'),
        body: _buildEmptyCart(context),
      );
    }

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppDesignSystem.background,
        appBar: AppBar(
          backgroundColor: AppDesignSystem.surface,
          elevation: 1,
          title: Row(
            children: [
              TextButton(
                onPressed: () => context.go('/'),
                child: Text(
                  'MUDAY',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: AppDesignSystem.heading,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Text(
                'Checkout',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppDesignSystem.heading,
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 24),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, size: 16, color: AppDesignSystem.success),
                  SizedBox(width: 6),
                  Text(
                    '256-bit Secure Checkout',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppDesignSystem.success,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              WebLayout.constrain(
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Column: Items review & Guarantees
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Breadcrumbs
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => context.go('/'),
                                  child: Text(
                                    'Home',
                                    style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary),
                                  ),
                                ),
                                Text(' / ', style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary)),
                                GestureDetector(
                                  onTap: () => Navigator.of(context).pop(),
                                  child: Text(
                                    'Shopping Bag',
                                    style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary),
                                  ),
                                ),
                                Text(' / ', style: TextStyle(fontSize: 12, color: AppDesignSystem.onSurfaceSecondary)),
                                Text(
                                  'Review Order',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppDesignSystem.heading),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Review Items (${cartItems.length})',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.of(context).pop(),
                                        child: const Text('Edit Bag'),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 24),
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: cartItems.length,
                                    separatorBuilder: (_, __) => const Divider(height: 24),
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
                                                    width: 80,
                                                    height: 80,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) => Container(
                                                      width: 80,
                                                      height: 80,
                                                      color: AppDesignSystem.surfaceVariant,
                                                      child: const Icon(Icons.image, size: 30),
                                                    ),
                                                  )
                                                : Container(
                                                    width: 80,
                                                    height: 80,
                                                    color: AppDesignSystem.surfaceVariant,
                                                    child: const Icon(Icons.image, size: 30),
                                                  ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                  ),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  'Quantity: ${item.quantity}',
                                                  style: TextStyle(
                                                    color: AppDesignSystem.onSurfaceSecondary,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  'Handcrafted & Inspected',
                                                  style: TextStyle(
                                                    color: AppDesignSystem.success,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '\$${(item.quantity * item.price).toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Heritage Assurance Strip
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppDesignSystem.surfaceVariant,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppDesignSystem.border.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.verified_outlined, color: AppDesignSystem.heading, size: 28),
                                  SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Direct Artisan Craftsmanship',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: AppDesignSystem.heading,
                                            fontSize: 14,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Your purchase supports traditional Ethiopian weavers, leatherworkers, and jewelry artisans directly.',
                                          style: TextStyle(fontSize: 12, color: AppDesignSystem.heading),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 32),

                      // Right Column: Order Summary & Action
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.onPrimary,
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
                                'Order Summary',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Subtotal (${cartItems.length} items)',
                                    style: TextStyle(color: AppDesignSystem.onSurfaceSecondary),
                                  ),
                                  Text(
                                    '\$${cartTotal.toStringAsFixed(2)}',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Shipping Estimate', style: TextStyle(color: AppDesignSystem.onSurfaceSecondary)),
                                  Text('FREE', style: TextStyle(fontWeight: FontWeight.bold, color: AppDesignSystem.success)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Estimated Tax', style: TextStyle(color: AppDesignSystem.onSurfaceSecondary)),
                                  Text('\$0.00', style: TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                              const Divider(height: 32),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Due',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 18,
                                    ),
                                  ),
                                  Text(
                                    '\$${cartTotal.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 22,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 28),
                              SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).pushNamed(PaymentMethodScreen.routeName);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Theme.of(context).primaryColor,
                                    foregroundColor: AppDesignSystem.onPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: Text(
                                    'Continue to Payment',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.shield_outlined, size: 16, color: AppDesignSystem.onSurfaceSecondary),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Safe & encrypted checkout guaranteed',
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

    // Mobile / Tablet view
    return Scaffold(
      appBar: const CustomAppBar(title: 'Checkout'),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Cart',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: item.imageUrl.isNotEmpty
                                    ? Image.network(
                                        normalizeImageUrlForDisplay(item.imageUrl),
                                        width: 70,
                                        height: 70,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.image,
                                          size: 70,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.image,
                                        size: 70,
                                      ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Text(
                                          '\$${item.price.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Text('Qty: ${item.quantity}'),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '\$${(item.quantity * item.price).toStringAsFixed(2)}',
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
                  const SizedBox(height: 16),
                  Text(
                    'Order Summary',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Subtotal (${cartItems.length} items)',
                                style: TextStyle(
                                  color: AppDesignSystem.onSurfaceSecondary,
                                ),
                              ),
                              Text(
                                '\$${cartTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Estimated Total',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '\$${cartTotal.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Theme.of(context).primaryColor,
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppDesignSystem.onPrimary,
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.onSurfaceSecondary.withAlpha((0.3 * 255).toInt()),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushNamed(PaymentMethodScreen.routeName);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'Continue to Payment',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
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

  Widget _buildEmptyCart(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 80,
              color: AppDesignSystem.border,
            ),
            const SizedBox(height: 24),
            Text(
              'Your cart is empty',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Browse our products and add items to your cart to continue checkout.',
              style: TextStyle(fontSize: 16, color: AppDesignSystem.onSurfaceSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
              child: Text(
                'Start Shopping',
                style: TextStyle(fontSize: 16, color: AppDesignSystem.onPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
