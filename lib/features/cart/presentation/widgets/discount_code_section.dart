import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:zemen/features/checkout/services/discount_service.dart';
import 'package:zemen/features/cart/data/models/cart_item.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/coupon_service.dart';
import '../../../core/models/coupon.dart';

/// Enhanced discount code section with coupon management
class DiscountCodeSection extends ConsumerStatefulWidget {
  final VoidCallback? onApplyDiscount;
  final Function(double)? onDiscountApplied;
  final double subtotal;
  final List<CartItem> cartItems;
  final bool isFirstTimeCustomer;
  final bool isStudentVerified;
  final double orderAmount;
  final List<String> itemCategories;

  const DiscountCodeSection({
    super.key,
    this.onApplyDiscount,
    this.onDiscountApplied,
    required this.subtotal,
    this.cartItems = const [],
    this.isFirstTimeCustomer = false,
    this.isStudentVerified = false,
    this.orderAmount = 0.0,
    this.itemCategories = const [],
  });

  @override
  ConsumerState<DiscountCodeSection> createState() => _DiscountCodeSectionState();
}

class _DiscountCodeSectionState extends ConsumerState<DiscountCodeSection> {
  final TextEditingController _discountController = TextEditingController();
  bool _isApplying = false;
  bool _showAvailableCoupons = false;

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
    final checkoutState = ref.watch(checkoutProviderNotifier);
    final hasAppliedDiscount = checkoutState.appliedDiscount != null;

    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Applied coupon display
          if (_appliedCoupon != null) _buildAppliedCoupon(),

          // Current discount display (if applied via checkout provider)
          if (hasAppliedDiscount) ...[
            _buildAppliedDiscountCard(checkoutState),
            const SizedBox(height: 16),
          ],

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
            color: Colors.red.withAlpha(80),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.local_offer, color: Colors.white, size: 24),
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
                    color: Colors.white.withAlpha(50),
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
            onPressed: () => _validateAndApplyCoupon(featuredCoupon.code),
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withAlpha(50),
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
        Expanded(
          child: TextField(
            controller: _discountController,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'Enter discount code',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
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
              filled: true,
              fillColor: Colors.white,
              prefixIcon: const Icon(Icons.local_offer_outlined, size: 20),
              errorText: ref.watch(checkoutProviderNotifier).error,
            ),
            style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500),
            onSubmitted: (value) => _validateAndApplyCoupon(value),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue[600]!, Colors.blue[700]!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextButton(
            onPressed: () {
              if (_discountController.text.isNotEmpty) {
                _validateAndApplyCoupon(_discountController.text);
              }
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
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
                  style: TextStyle(fontWeight: FontWeight.w600, color: Colors.green[700], fontSize: 14),
                ),
                Text(
                  _appliedCoupon!.description,
                  style: TextStyle(color: Colors.green[600], fontSize: 12),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_offer, color: Theme.of(context).primaryColor, size: 18),
            const SizedBox(width: 8),
            Text(
              'View All Coupons',
              style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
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

  void _validateAndApplyCoupon(String code) {
    final result = _couponService.validateCoupon(
      code,
      widget.orderAmount,
      widget.itemCategories,
      isFirstTimeUser: widget.isFirstTimeCustomer,
    );

    if (result.isValid && result.coupon != null) {
      setState(() {
        _appliedCoupon = result.coupon;
        _couponService.applyCoupon(result.coupon!);
      });

      widget.onDiscountApplied?.call(result.discountAmount);
      widget.onApplyDiscount?.call();

      _discountController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message), backgroundColor: Colors.green[700]),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message), backgroundColor: Colors.red[700]),
      );
    }
  }
}
