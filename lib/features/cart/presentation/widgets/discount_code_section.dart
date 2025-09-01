import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:zemen/features/checkout/services/discount_service.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';

/// Enhanced discount code section with coupon management
class DiscountCodeSection extends ConsumerStatefulWidget {
  final VoidCallback? onApplyDiscount;
  final double subtotal;
  final List<CartItem> cartItems;
  final bool isFirstTimeCustomer;
  final bool isStudentVerified;

  const DiscountCodeSection({
    super.key,
    this.onApplyDiscount,
    required this.subtotal,
    this.cartItems = const [],
    this.isFirstTimeCustomer = false,
    this.isStudentVerified = false,
  });

  @override
  ConsumerState<DiscountCodeSection> createState() => _DiscountCodeSectionState();
}

class _DiscountCodeSectionState extends ConsumerState<DiscountCodeSection> {
  final TextEditingController _discountController = TextEditingController();
  bool _isApplying = false;
  bool _showAvailableCoupons = false;

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final checkoutState = ref.watch(checkoutProviderNotifier);
    final hasAppliedDiscount = checkoutState.appliedDiscount != null;
    
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Current discount display (if applied)
          if (hasAppliedDiscount) ...[
            _buildAppliedDiscountCard(checkoutState),
            const SizedBox(height: 16),
          ] else ...[
            // Promotion banner
            _buildPromotionBanner(),
            const SizedBox(height: 16),
            // Discount code input
            _buildDiscountInput(),
            const SizedBox(height: 12),
            // Available coupons toggle
            _buildAvailableCouponsToggle(),
            // Available coupons list
            if (_showAvailableCoupons) ...[
              const SizedBox(height: 12),
              _buildAvailableCoupons(),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildAppliedDiscountCard(CheckoutState checkoutState) {
    final discount = checkoutState.appliedDiscount!;
    final coupon = discount.coupon!;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green[200]!, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green[600], size: 20),
              const SizedBox(width: 8),
              Text(
                'Discount Applied',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.green[800],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _removeDiscount,
                child: Text(
                  'Remove',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green[100],
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              coupon.code,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.green[800],
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            coupon.description,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'You saved: ',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                '\$${discount.savings.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.green[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPromotionBanner() {
    // Get available coupons to show dynamic promotion
    final availableCoupons = DiscountService.getAvailableCoupons();
    if (availableCoupons.isEmpty) return const SizedBox.shrink();
    
    final featuredCoupon = availableCoupons.first;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red[400]!, Colors.red[600]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.local_offer,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  featuredCoupon.description,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Code: ${featuredCoupon.code}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _applyDiscountCode(featuredCoupon.code),
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Apply',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscountInput() {
    return Row(
      children: [
        // Discount code input field
        Expanded(
          child: TextField(
            controller: _discountController,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'Enter discount code',
              hintStyle: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blue, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              filled: true,
              fillColor: Colors.white,
              prefixIcon: const Icon(Icons.local_offer_outlined, size: 20),
              errorText: ref.watch(checkoutProviderNotifier).error,
            ),
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
            onSubmitted: (value) => _applyDiscountCode(value),
          ),
        ),
        
        const SizedBox(width: 12),
        
        // Apply button
        Container(
          height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue[600]!, Colors.blue[700]!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextButton(
            onPressed: _isApplying ? null : () => _applyDiscountCode(_discountController.text),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isApplying
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Apply',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildAvailableCouponsToggle() {
    return TextButton.icon(
      onPressed: () {
        setState(() {
          _showAvailableCoupons = !_showAvailableCoupons;
        });
      },
      icon: Icon(
        _showAvailableCoupons ? Icons.expand_less : Icons.expand_more,
        size: 20,
      ),
      label: Text(
        _showAvailableCoupons ? 'Hide available coupons' : 'View available coupons',
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
    );
  }

  Widget _buildAvailableCoupons() {
    final availableCoupons = DiscountService.getAvailableCoupons();
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Available Coupons',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          ...availableCoupons.take(3).map((coupon) => _buildCouponTile(coupon)),
        ],
      ),
    );
  }

  Widget _buildCouponTile(CouponData coupon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.blue[100],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              coupon.code,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.blue[800],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coupon.formattedValue,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (coupon.minimumAmount > 0) ...[
                  Text(
                    'Min. \$${coupon.minimumAmount.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ],
            ),
          ),
          TextButton(
            onPressed: () => _applyDiscountCode(coupon.code),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Apply',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _applyDiscountCode(String code) async {
    if (code.trim().isEmpty) return;

    setState(() {
      _isApplying = true;
    });

    try {
      await ref.read(checkoutProviderNotifier.notifier).applyDiscountCode(
        code.trim(),
        subtotal: widget.subtotal,
        cartItems: widget.cartItems,
        isFirstTimeCustomer: widget.isFirstTimeCustomer,
        isStudentVerified: widget.isStudentVerified,
      );

      final checkoutState = ref.read(checkoutProviderNotifier);
      if (checkoutState.appliedDiscount != null) {
        _discountController.clear();
        widget.onApplyDiscount?.call();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Discount applied! You saved \$${checkoutState.appliedDiscount!.savings.toStringAsFixed(2)}',
              ),
              backgroundColor: Colors.green[600],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isApplying = false;
        });
      }
    }
  }

  void _removeDiscount() {
    ref.read(checkoutProviderNotifier.notifier).removeDiscount();
    widget.onApplyDiscount?.call();
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Discount removed'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }
}
