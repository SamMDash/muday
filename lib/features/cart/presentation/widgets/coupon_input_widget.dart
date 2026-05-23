import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/design/app_design_system.dart';
import 'dart:ui';
import '../providers/cart_provider.dart';
import 'package:zemen/features/marketing/data/models/coupon_models.dart';
import 'package:zemen/shared/widgets/price_display.dart';

/// Widget for entering and applying discount coupons
class CouponInputWidget extends ConsumerStatefulWidget {
  const CouponInputWidget({super.key});

  @override
  ConsumerState<CouponInputWidget> createState() => _CouponInputWidgetState();
}

class _CouponInputWidgetState extends ConsumerState<CouponInputWidget> {
  final TextEditingController _couponController = TextEditingController();
  bool _isValidating = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProviderNotifier);
    final hasAppliedCoupon = cartState.appliedCoupon != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppDesignSystem.warmGold.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Icon(
                      hasAppliedCoupon ? Icons.local_offer_rounded : Icons.card_giftcard_rounded,
                      size: 20,
                      color: hasAppliedCoupon ? Colors.green[700] : AppDesignSystem.warmGold,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      hasAppliedCoupon ? 'CULTURAL REWARD' : 'CURATED OFFER?',
                      style: AppDesignSystem.labelMedium.copyWith(
                        color: AppDesignSystem.warmBrown,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Applied discount display
                if (hasAppliedCoupon) ...[
                  _buildAppliedCoupon(cartState.appliedCoupon!),
                ] else ...[
                  // Coupon input form
                  _buildCouponInputForm(),
                ],

                // Status messages
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  _buildStatusMessage(_errorMessage!, isError: true),
                ],

                if (_successMessage != null) ...[
                  const SizedBox(height: 12),
                  _buildStatusMessage(_successMessage!, isError: false),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppliedCoupon(CouponApplication appliedCoupon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appliedCoupon.coupon.code.toUpperCase(),
                  style: AppDesignSystem.labelMedium.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Colors.green[800],
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  appliedCoupon.coupon.description,
                  style: AppDesignSystem.labelSmall.copyWith(
                    color: Colors.green[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SAVED: ',
                      style: AppDesignSystem.labelSmall.copyWith(
                        color: Colors.green[800],
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    PriceDisplay(
                      appliedCoupon.discountAmount,
                      sourceCurrency: 'ETB',
                      style: AppDesignSystem.labelSmall.copyWith(
                        color: Colors.green[800],
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _removeCoupon,
            icon: Icon(Icons.cancel_rounded, color: Colors.green[700], size: 22),
            tooltip: 'Remove',
          ),
        ],
      ),
    );
  }

  Widget _buildCouponInputForm() {
    return Row(
      children: [
        // Coupon code input
        Expanded(
          child: TextField(
            controller: _couponController,
            style: AppDesignSystem.labelMedium.copyWith(
              color: AppDesignSystem.warmBrown,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              hintText: 'ENTER CODE',
              hintStyle: AppDesignSystem.labelMedium.copyWith(
                color: AppDesignSystem.warmBrown.withValues(alpha: 0.3),
                fontWeight: FontWeight.w700,
              ),
              filled: true,
              fillColor: AppDesignSystem.warmGold.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppDesignSystem.warmGold.withValues(alpha: 0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppDesignSystem.warmGold, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _applyCoupon(),
          ),
        ),

        const SizedBox(width: 12),

        // Apply button
        SizedBox(
          height: 48,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppDesignSystem.warmGold, Color(0xFFE5C158)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppDesignSystem.warmGold.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _isValidating ? null : _applyCoupon,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24),
              ),
              child: _isValidating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black87),
                      ),
                    )
                  : Text(
                      'APPLY',
                      style: AppDesignSystem.labelSmall.copyWith(
                        fontWeight: FontWeight.w900,
                        color: Colors.black87,
                        letterSpacing: 1.0,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusMessage(String message, {required bool isError}) {
    final statusColor = isError ? AppDesignSystem.error : Colors.green[700]!;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: statusColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            size: 18,
            color: statusColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppDesignSystem.labelSmall.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _applyCoupon() async {
    final couponCode = _couponController.text.trim();
    if (couponCode.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a coupon code';
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _isValidating = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final cartNotifier = ref.read(cartProviderNotifier.notifier);
      await cartNotifier.applyCoupon(couponCode);
      
      final cartState = ref.read(cartProviderNotifier);
      
      if (cartState.appliedCoupon != null) {
        setState(() {
          _successMessage =
              'Coupon "${cartState.appliedCoupon!.coupon.code}" applied successfully! '
              'You saved ${cartState.appliedCoupon!.discountAmount.toStringAsFixed(2)} Birr';
          _errorMessage = null;
        });
        _couponController.clear();
      } else if (cartState.error != null) {
        setState(() {
          _errorMessage = cartState.error;
          _successMessage = null;
        });
      } else {
        setState(() {
          _errorMessage = 'Invalid coupon code';
          _successMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to apply coupon. Please try again.';
        _successMessage = null;
      });
    } finally {
      setState(() {
        _isValidating = false;
      });
    }
  }

  void _removeCoupon() {
    final cartNotifier = ref.read(cartProviderNotifier.notifier);
    cartNotifier.removeCoupon();

    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    // Show snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Coupon removed'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
