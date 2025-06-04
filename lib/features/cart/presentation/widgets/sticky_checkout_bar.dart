import 'package:flutter/material.dart';

/// Sticky checkout bar that remains fixed at the bottom of the screen
/// Shows checkout button and clickable total price that opens price breakdown
class StickyCheckoutBar extends StatelessWidget {
  final double total;
  final VoidCallback onCheckout;

  const StickyCheckoutBar({
    super.key,
    required this.total,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
            // Checkout button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: onCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Checkout',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Clickable total price (centered)
            GestureDetector(
              onTap: () => _showPriceBreakdown(context),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Total: ',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'KYD \$${total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 20,
                    color: Colors.black,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPriceBreakdown(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (BuildContext context) {
        return _PriceBreakdownSheet(total: total);
      },
    );
  }
}

/// Price breakdown bottom sheet widget
class _PriceBreakdownSheet extends StatelessWidget {
  final double total;

  const _PriceBreakdownSheet({required this.total});

  @override
  Widget build(BuildContext context) {
    // Calculate breakdown (you can customize these calculations as needed)
    final subtotal = total;
    const shipping = 0.0; // Free shipping or calculated
    const estimatedTaxes = 0.0; // Tax calculation

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with close button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'PRICE BREAKDOWN',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  letterSpacing: 0.5,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  Icons.close,
                  size: 24,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          // Price breakdown items
          _buildBreakdownItem('Subtotal', subtotal),
          const SizedBox(height: 16),
          _buildBreakdownItem('Shipping', shipping, isCalculated: true),
          const SizedBox(height: 16),
          _buildBreakdownItem('Estimated Taxes', estimatedTaxes, isCalculated: true),
          
          const SizedBox(height: 24),
          
          // Divider
          Container(
            height: 1,
            color: Colors.grey[300],
          ),
          
          const SizedBox(height: 24),
          
          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              Text(
                'KYD \$${total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          // Payment options text
          const Text(
            'Express payment options available at checkout',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 16),
          
          // Payment method icons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildPaymentIcon('PayPal', Colors.blue[800]!),
              const SizedBox(width: 16),
              _buildPaymentIcon('Shop Pay', Colors.purple[600]!),
              const SizedBox(width: 16),
              _buildPaymentIcon('Amazon Pay', Colors.orange[800]!),
            ],
          ),
          
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildBreakdownItem(String label, double amount, {bool isCalculated = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black87,
          ),
        ),
        Text(
          isCalculated 
            ? 'Calculated at Checkout'
            : 'KYD \$${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 16,
            color: isCalculated ? Colors.grey[600] : Colors.black87,
            fontWeight: isCalculated ? FontWeight.normal : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentIcon(String name, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        name,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
