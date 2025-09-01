import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/coupon_service.dart';
import '../../../core/models/coupon.dart';

/// Discount code section that displays promotion banner and input field
class DiscountCodeSection extends StatefulWidget {
  final VoidCallback? onApplyDiscount;
  final Function(double)? onDiscountApplied;
  final double orderAmount;
  final List<String> itemCategories;

  const DiscountCodeSection({
    super.key,
    this.onApplyDiscount,
    this.onDiscountApplied,
    this.orderAmount = 0.0,
    this.itemCategories = const [],
  });

  @override
  State<DiscountCodeSection> createState() => _DiscountCodeSectionState();
}

class _DiscountCodeSectionState extends State<DiscountCodeSection> {
  final TextEditingController _discountController = TextEditingController();
  final CouponService _couponService = CouponService();
  Coupon? _appliedCoupon;

  @override
  void initState() {
    super.initState();
    _couponService.initialize();
    _appliedCoupon = _couponService.appliedCoupon;
  }

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Applied coupon display
          if (_appliedCoupon != null) _buildAppliedCoupon(),
          
          // Promotion banner
          _buildPromotionBanner(),
          const SizedBox(height: 16),
          // Discount code input
          _buildDiscountInput(),
          const SizedBox(height: 12),
          // View all coupons button
          _buildViewCouponsButton(),
        ],
      ),
    );
  }

  Widget _buildPromotionBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.red[100]!,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                ),
                children: [
                  const TextSpan(
                    text: 'Buy One, Get One FREE Tops & Bottoms! Use Code: ',
                  ),
                  WidgetSpan(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red[800],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'BOGO',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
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
            decoration: InputDecoration(
              hintText: 'Enter discount code',
              hintStyle: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[400]!),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
        ),
        
        const SizedBox(width: 8),
        
        // Apply button
        Container(
          decoration: BoxDecoration(
            color: Colors.green[700],
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextButton(
            onPressed: () {
              if (_discountController.text.isNotEmpty) {
                _validateAndApplyCoupon(_discountController.text);
              }
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
            ),
            child: const Text(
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

  Widget _buildAppliedCoupon() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green[300]!),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green[700], size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Coupon Applied: ${_appliedCoupon!.code}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.green[700],
                    fontSize: 14,
                  ),
                ),
                Text(
                  _appliedCoupon!.description,
                  style: TextStyle(
                    color: Colors.green[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _appliedCoupon = null;
                _couponService.removeAppliedCoupon();
                widget.onDiscountApplied?.call(0.0);
              });
            },
            icon: Icon(Icons.close, color: Colors.green[700], size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildViewCouponsButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () => context.push('/coupons'),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Theme.of(context).primaryColor),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_offer, color: Theme.of(context).primaryColor, size: 18),
            const SizedBox(width: 8),
            Text(
              'View All Coupons',
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _validateAndApplyCoupon(String code) {
    final result = _couponService.validateCoupon(
      code, 
      widget.orderAmount, 
      widget.itemCategories,
      isFirstTimeUser: false, // This would come from user service
    );

    if (result.isValid && result.coupon != null) {
      setState(() {
        _appliedCoupon = result.coupon;
        _couponService.applyCoupon(result.coupon!);
      });
      
      // Notify parent about discount
      widget.onDiscountApplied?.call(result.discountAmount);
      widget.onApplyDiscount?.call();
      
      // Clear input
      _discountController.clear();
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: Colors.green[700],
        ),
      );
    } else {
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: Colors.red[700],
        ),
      );
    }
  }
}
