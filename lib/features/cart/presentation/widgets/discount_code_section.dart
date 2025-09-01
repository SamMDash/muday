import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/coupons/presentation/providers/coupon_provider.dart';
import 'package:zemen/features/coupons/data/models/coupon.dart';
import 'package:zemen/features/auth/services/auth_service.dart';
import 'package:zemen/features/cart/presentation/providers/cart_provider.dart';

/// Discount code section that displays promotion banner and input field
class DiscountCodeSection extends ConsumerStatefulWidget {
  final Function(double discount)? onDiscountApplied;
  final VoidCallback? onDiscountRemoved;

  const DiscountCodeSection({
    super.key,
    this.onDiscountApplied,
    this.onDiscountRemoved,
  });

  @override
  ConsumerState<DiscountCodeSection> createState() => _DiscountCodeSectionState();
}

class _DiscountCodeSectionState extends ConsumerState<DiscountCodeSection> {
  final TextEditingController _discountController = TextEditingController();

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  Future<void> _applyCoupon() async {
    final code = _discountController.text.trim();
    if (code.isEmpty) return;

    final authState = ref.read(authServiceProvider);
    final cartState = ref.read(cartProviderNotifier);
    
    if (authState.user == null) {
      _showSnackBar('Please login to apply discount codes', isError: true);
      return;
    }

    final userId = authState.user!.uid;
    final cartTotal = cartState.cartTotal;
    final productIds = cartState.items.map((item) => item.productId).toList();
    final categoryIds = cartState.items.map((item) => item.category ?? '').where((c) => c.isNotEmpty).toList();

    final success = await ref.read(couponProvider.notifier).applyCoupon(
      couponCode: code,
      userId: userId,
      cartTotal: cartTotal,
      productIds: productIds,
      categoryIds: categoryIds,
    );

    if (success) {
      final discount = ref.read(couponProvider).discountAmount;
      widget.onDiscountApplied?.call(discount);
      _discountController.clear();
      
      final message = ref.read(couponProvider).successMessage ?? 'Discount applied successfully!';
      _showSnackBar(message, isError: false);
    } else {
      final error = ref.read(couponProvider).error ?? 'Failed to apply discount code';
      _showSnackBar(error, isError: true);
    }
  }

  void _removeCoupon() {
    ref.read(couponProvider.notifier).removeCoupon();
    widget.onDiscountRemoved?.call();
    _showSnackBar('Discount code removed', isError: false);
  }

  void _showSnackBar(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red[700] : Colors.green[700],
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final couponState = ref.watch(couponProvider);
    final appliedCoupon = couponState.appliedCoupon;
    
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Promotion banner
          _buildPromotionBanner(),
          const SizedBox(height: 16),
          
          // Applied coupon display or discount code input
          if (appliedCoupon != null)
            _buildAppliedCouponDisplay(appliedCoupon)
          else
            _buildDiscountInput(),
            
          // Loading indicator
          if (couponState.isLoading)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(),
            ),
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
                _applyCoupon();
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

  Widget _buildAppliedCouponDisplay(Coupon appliedCoupon) {
    final discountAmount = ref.watch(couponProvider).discountAmount;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle,
            color: Colors.green[700],
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Coupon Applied: ${appliedCoupon.code}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green[800],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You saved \$${discountAmount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.green[600],
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _removeCoupon,
            style: TextButton.styleFrom(
              foregroundColor: Colors.red[700],
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: const Text(
              'Remove',
              style: TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
