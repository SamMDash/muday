import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'package:zemen/shared/widgets/price_display.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:go_router/go_router.dart';

/// Enhanced sticky checkout bar with improved design and functionality
class StickyCheckoutBar extends ConsumerWidget {
  final double total;
  final double subtotal;
  final double discountAmount;
  final VoidCallback onCheckout;

  const StickyCheckoutBar({
    super.key,
    required this.total,
    required this.subtotal,
    this.discountAmount = 0,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check preview mode
    final authState = ref.watch(authServiceProvider);
    final isPreview =
        !authState.isAuthenticated || authState.pendingRegistrationFee;
    final isLoggedInPendingPayment =
        authState.user != null && authState.pendingRegistrationFee;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            border: Border(
              top: BorderSide(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Enhanced checkout button with gradient
              Container(
                width: double.infinity,
                height: 44, // Reduced from 54 to make checkout bar more compact
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppDesignSystem.warmGold,
                      Color(0xFFE5C158),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(27),
                  boxShadow: [
                    BoxShadow(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed:
                      isPreview
                          ? () {
                            // Show dialog prompting to subscribe
                            showDialog(
                              context: context,
                              builder:
                                  (context) => AlertDialog(
                                    title: Text(
                                      isLoggedInPendingPayment
                                          ? 'Subscription Required'
                                          : 'Login Required',
                                    ),
                                    content: Text(
                                      isLoggedInPendingPayment
                                          ? 'Please complete your subscription payment to continue checkout.'
                                          : 'Please login or register to continue checkout.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Cancel'),
                                      ),
                                      FilledButton(
                                        onPressed: () {
                                          Navigator.pop(context);
                                          context.push(
                                            isLoggedInPendingPayment
                                                ? '/registration-fee'
                                                : '/register',
                                          );
                                        },
                                        child: Text(
                                          isLoggedInPendingPayment
                                              ? 'Subscribe'
                                              : 'Register',
                                        ),
                                      ),
                                    ],
                                  ),
                            );
                          }
                          : onCheckout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(27),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Proceed to Checkout',
                        style: AppDesignSystem.labelLarge.copyWith(
                          color: Colors.black87,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.black.withValues(alpha: 0.7),
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(
                height: 12,
              ), // Reduced from 16 to 12 for more compact design
              // Enhanced price breakdown with better design
              GestureDetector(
                onTap: () => _showPriceBreakdown(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppDesignSystem.warmGold.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Total: ',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[800],
                            ),
                          ),
                          PriceDisplay(
                            total,
                            sourceCurrency: 'ETB',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                      Icon(
                        Icons.keyboard_arrow_up,
                        size: 20,
                        color: Colors.grey[600],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
}

  void _showPriceBreakdown(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.8,
          builder: (context, scrollController) {
            return _PriceBreakdownSheet(
              total: total,
              subtotal: subtotal,
              discountAmount: discountAmount,
              scrollController: scrollController,
            );
          },
        );
      },
    );
  }
}

/// Enhanced price breakdown bottom sheet
class _PriceBreakdownSheet extends StatelessWidget {
  final double total;
  final double subtotal;
  final double discountAmount;
  final ScrollController scrollController;

  const _PriceBreakdownSheet({
    required this.total,
    required this.subtotal,
    this.discountAmount = 0,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate breakdown with discount
    final shipping = subtotal > 50 ? 0.0 : 9.99; // Free shipping over $50
    final taxableAmount = subtotal - discountAmount;
    final tax =
        taxableAmount > 0
            ? ((taxableAmount + shipping) * 0.12)
            : 0.0; // 12% tax
    final finalTotal = taxableAmount + shipping + tax;

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Header with drag indicator
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Order Summary',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 24),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Price breakdown items
          Expanded(
            child: ListView(
              controller: scrollController,
              children: [
                _buildBreakdownItem('Subtotal', subtotal),
                const SizedBox(height: 12),
                if (discountAmount > 0) ...[
                  _buildBreakdownItem(
                    'Discount',
                    -discountAmount, // Negative to show as reduction
                    isDiscount: true,
                  ),
                  const SizedBox(height: 12),
                ],
                _buildBreakdownItem(
                  shipping == 0 ? 'Shipping (Free)' : 'Shipping',
                  shipping,
                  subtitle:
                      shipping == 0
                          ? 'Orders over 50 Birr qualify for free shipping'
                          : null,
                  isFree: shipping == 0,
                ),
                const SizedBox(height: 12),
                _buildBreakdownItem('Tax (12%)', tax),
                const SizedBox(height: 16),

                // Divider
                Container(height: 1, color: Colors.grey[200]),

                const SizedBox(height: 16),

                // Total
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                    PriceDisplay(
                      finalTotal,
                      sourceCurrency: 'ETB',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Delivery info
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_shipping_outlined,
                        color: Colors.blue[700],
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estimated Delivery',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue[800],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '2-3 business days',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Payment methods
                const Text(
                  'Accepted Payment Methods',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildPaymentIcon('Visa', Colors.blue[700]!),
                    _buildPaymentIcon('Mastercard', Colors.red[600]!),
                    _buildPaymentIcon('PayPal', Colors.blue[800]!),
                    _buildPaymentIcon('Apple Pay', Colors.black),
                    _buildPaymentIcon('Google Pay', Colors.blue[600]!),
                  ],
                ),

                const SizedBox(height: 24),

                // Security note
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.security, color: Colors.green[700], size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Your payment information is secure and encrypted',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green[800],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownItem(
    String label,
    double amount, {
    String? subtitle,
    bool isFree = false,
    bool isDiscount = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[800],
                fontWeight: isFree ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            if (isFree)
              Text(
                'FREE',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.green[700],
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              PriceDisplay(
                isDiscount && amount < 0 ? -amount : amount,
                sourceCurrency: 'ETB',
                style: TextStyle(
                  fontSize: 16,
                  color: isDiscount ? Colors.green[600] : Colors.grey[800],
                  fontWeight: isDiscount ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPaymentIcon(String name, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        name,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
