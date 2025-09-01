import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:zemen/features/checkout/presentation/widgets/order_summary_widget.dart';

/// Enhanced sticky checkout bar with professional order summary integration
class StickyCheckoutBar extends ConsumerWidget {
  final double subtotal;
  final VoidCallback onCheckout;
  final bool isLoading;
  final String? errorMessage;

  const StickyCheckoutBar({
    super.key,
    required this.subtotal,
    required this.onCheckout,
    this.isLoading = false,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkoutState = ref.watch(checkoutProviderNotifier);
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.2),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Compact order summary (clickable)
            CompactOrderSummary(
              subtotal: subtotal,
              checkoutState: checkoutState,
              onTap: () => _showDetailedBreakdown(context, checkoutState),
            ),
            
            // Error message (if any)
            if (errorMessage != null) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red[600], size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorMessage!,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.red[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            // Checkout button
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: _buildCheckoutButton(context, checkoutState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckoutButton(BuildContext context, CheckoutState checkoutState) {
    final theme = Theme.of(context);
    final isReady = checkoutState.isReadyForCheckout && !isLoading;
    final buttonText = _getButtonText(checkoutState);
    
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: isReady ? onCheckout : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: isReady ? theme.primaryColor : Colors.grey[400],
          disabledBackgroundColor: Colors.grey[300],
          foregroundColor: Colors.white,
          elevation: isReady ? 2 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Processing...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _getButtonIcon(checkoutState),
                    size: 20,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    buttonText,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  String _getButtonText(CheckoutState checkoutState) {
    if (checkoutState.shippingAddress == null) {
      return 'Add Shipping Address';
    } else if (checkoutState.selectedShippingOption == null) {
      return 'Select Shipping';
    } else if (checkoutState.paymentMethod == null) {
      return 'Add Payment Method';
    } else {
      return 'Place Order';
    }
  }

  IconData _getButtonIcon(CheckoutState checkoutState) {
    if (checkoutState.shippingAddress == null) {
      return Icons.location_on_outlined;
    } else if (checkoutState.selectedShippingOption == null) {
      return Icons.local_shipping_outlined;
    } else if (checkoutState.paymentMethod == null) {
      return Icons.payment_outlined;
    } else {
      return Icons.shopping_cart_checkout_outlined;
    }
  }

  void _showDetailedBreakdown(BuildContext context, CheckoutState checkoutState) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  
                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Order Summary',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  
                  // Detailed order summary
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      child: OrderSummaryWidget(
                        subtotal: subtotal,
                        checkoutState: checkoutState,
                        showTitle: false,
                      ),
                    ),
                  ),
                  
                  // Bottom actions
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Colors.grey[200]!),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Security indicator
                        if (checkoutState.paymentMethod != null) ...[
                          _buildSecurityIndicator(context),
                          const SizedBox(height: 12),
                        ],
                        
                        // Quick checkout options
                        _buildQuickPaymentOptions(context),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSecurityIndicator(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.security, color: Colors.green[600], size: 16),
          const SizedBox(width: 8),
          Text(
            'Secure checkout with end-to-end encryption',
            style: TextStyle(
              fontSize: 12,
              color: Colors.green[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPaymentOptions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Payment Options',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildPaymentOption(
                'Apple Pay',
                Icons.apple,
                Colors.black,
                () {
                  // Handle Apple Pay
                  Navigator.pop(context);
                  // Trigger Apple Pay flow
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildPaymentOption(
                'Google Pay',
                Icons.g_mobiledata,
                Colors.blue[600]!,
                () {
                  // Handle Google Pay
                  Navigator.pop(context);
                  // Trigger Google Pay flow
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildPaymentOption(
                'PayPal',
                Icons.paypal,
                Colors.blue[800]!,
                () {
                  // Handle PayPal
                  Navigator.pop(context);
                  // Trigger PayPal flow
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPaymentOption(String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
