import 'package:flutter/material.dart';
import 'package:zemen/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:zemen/features/checkout/services/tax_service.dart';
import 'package:zemen/features/checkout/services/shipping_service.dart';
import 'package:zemen/features/checkout/services/discount_service.dart';

class OrderSummaryWidget extends StatelessWidget {
  final double subtotal;
  final CheckoutState checkoutState;
  final bool showTitle;
  final bool isCollapsible;

  const OrderSummaryWidget({
    super.key,
    required this.subtotal,
    required this.checkoutState,
    this.showTitle = true,
    this.isCollapsible = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showTitle) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_outlined, 
                       color: theme.primaryColor, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'Order Summary',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Colors.grey[200]),
          ],
          
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Subtotal
                _buildSummaryRow(
                  label: 'Subtotal',
                  value: '\$${subtotal.toStringAsFixed(2)}',
                  isSubtitle: false,
                ),
                
                // Discount (if applied)
                if (checkoutState.appliedDiscount != null) ...[
                  const SizedBox(height: 8),
                  _buildDiscountSection(checkoutState.appliedDiscount!),
                ],
                
                const SizedBox(height: 8),
                
                // Tax breakdown
                if (checkoutState.taxDetails != null)
                  _buildTaxSection(checkoutState.taxDetails!)
                else
                  _buildSummaryRow(
                    label: 'Tax',
                    value: '\$${checkoutState.taxPrice.toStringAsFixed(2)}',
                    isSubtitle: true,
                  ),
                
                const SizedBox(height: 8),
                
                // Shipping
                _buildShippingSection(checkoutState),
                
                const SizedBox(height: 16),
                
                // Divider
                Container(
                  height: 1,
                  width: double.infinity,
                  color: Colors.grey[300],
                ),
                
                const SizedBox(height: 16),
                
                // Total
                _buildSummaryRow(
                  label: 'Total',
                  value: '\$${_calculateTotal().toStringAsFixed(2)}',
                  isTotal: true,
                ),
                
                // Savings summary (if applicable)
                if (checkoutState.totalDiscount > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.savings_outlined, 
                             color: Colors.green[600], size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'You saved \$${checkoutState.totalDiscount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.green[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String value,
    bool isSubtitle = false,
    bool isTotal = false,
    Widget? trailing,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            color: isSubtitle ? Colors.grey[600] : Colors.grey[800],
          ),
        ),
        if (trailing != null) trailing,
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            color: isTotal ? Colors.black : Colors.grey[800],
          ),
        ),
      ],
    );
  }

  Widget _buildDiscountSection(DiscountResult discount) {
    return Column(
      children: [
        _buildSummaryRow(
          label: 'Discount (${discount.coupon!.code})',
          value: '-\$${discount.discountAmount.toStringAsFixed(2)}',
          isSubtitle: true,
        ),
        if (discount.shippingDiscount > 0) ...[
          const SizedBox(height: 4),
          _buildSummaryRow(
            label: 'Shipping Discount',
            value: '-\$${discount.shippingDiscount.toStringAsFixed(2)}',
            isSubtitle: true,
          ),
        ],
      ],
    );
  }

  Widget _buildTaxSection(TaxDetails taxDetails) {
    if (taxDetails.taxBreakdown.isEmpty) {
      return _buildSummaryRow(
        label: 'Tax (${taxDetails.taxRatePercentage})',
        value: '\$${taxDetails.taxAmount.toStringAsFixed(2)}',
        isSubtitle: true,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tax breakdown
        ...taxDetails.taxBreakdown.map((breakdown) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _buildSummaryRow(
            label: '${breakdown.name} (${breakdown.ratePercentage})',
            value: '\$${breakdown.amount.toStringAsFixed(2)}',
            isSubtitle: true,
          ),
        )),
        
        // Tax exempt items (if any)
        if (taxDetails.hasTaxExemptItems) ...[
          const SizedBox(height: 4),
          _buildSummaryRow(
            label: 'Tax-exempt items',
            value: '\$${taxDetails.taxExemptAmount.toStringAsFixed(2)}',
            isSubtitle: true,
          ),
        ],
      ],
    );
  }

  Widget _buildShippingSection(CheckoutState checkoutState) {
    final selectedShipping = checkoutState.selectedShippingOption;
    
    if (selectedShipping == null) {
      return _buildSummaryRow(
        label: 'Shipping',
        value: '\$${checkoutState.shippingPrice.toStringAsFixed(2)}',
        isSubtitle: true,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSummaryRow(
          label: 'Shipping (${selectedShipping.description})',
          value: selectedShipping.isFree ? 'FREE' : '\$${selectedShipping.cost.toStringAsFixed(2)}',
          isSubtitle: true,
        ),
        if (selectedShipping.deliveryTime.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Estimated delivery: ${selectedShipping.deliveryTime}',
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

  double _calculateTotal() {
    double total = subtotal;
    
    // Apply discount
    if (checkoutState.appliedDiscount != null) {
      total -= checkoutState.appliedDiscount!.discountAmount;
    }
    
    // Add tax
    total += checkoutState.taxDetails?.taxAmount ?? checkoutState.taxPrice;
    
    // Add effective shipping cost (after shipping discount)
    total += checkoutState.effectiveShippingCost;
    
    return total;
  }
}

/// Compact version of order summary for checkout button areas
class CompactOrderSummary extends StatelessWidget {
  final double subtotal;
  final CheckoutState checkoutState;
  final VoidCallback? onTap;

  const CompactOrderSummary({
    super.key,
    required this.subtotal,
    required this.checkoutState,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final total = _calculateTotal();
    final savings = checkoutState.totalDiscount;
    
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Colors.grey[300]!, width: 1),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '\$${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (savings > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'You saved \$${savings.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.green[600],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              Icon(Icons.expand_less, color: Colors.grey[600]),
            ],
          ],
        ),
      ),
    );
  }

  double _calculateTotal() {
    double total = subtotal;
    
    // Apply discount
    if (checkoutState.appliedDiscount != null) {
      total -= checkoutState.appliedDiscount!.discountAmount;
    }
    
    // Add tax
    total += checkoutState.taxDetails?.taxAmount ?? checkoutState.taxPrice;
    
    // Add effective shipping cost
    total += checkoutState.effectiveShippingCost;
    
    return total;
  }
}